import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';

const _coverAspect = 3 / 4;

/// Four shades in each column, light at the top.
const _palette = <Color>[
  Color(0xFFF8C9C9), Color(0xFFF07171), Color(0xFFE23B3B), Color(0xFF9E1B1B),
  Color(0xFFFDE2EE), Color(0xFFFF8FBF), Color(0xFFFF4F93), Color(0xFFC2185B),
  Color(0xFFFFE0C2), Color(0xFFFFB067), Color(0xFFFF8A1E), Color(0xFFD35400),
  Color(0xFFFFF3C4), Color(0xFFFFE56A), Color(0xFFFFD23F), Color(0xFFE09A00),
  Color(0xFFE7F8C8), Color(0xFFB6E36A), Color(0xFF7CB342), Color(0xFF3E6B12),
  Color(0xFFD4F5E2), Color(0xFF7DDEA0), Color(0xFF3CB44B), Color(0xFF1B7A32),
  Color(0xFFD5F7F2), Color(0xFF73D6C6), Color(0xFF2BB5A0), Color(0xFF0E6E60),
  Color(0xFFD7F3FF), Color(0xFF7DD3F5), Color(0xFF29B6F6), Color(0xFF0277BD),
  Color(0xFFD6E6FA), Color(0xFF8FB4EE), Color(0xFF3A7BD5), Color(0xFF1A3F86),
  Color(0xFFE6DEFB), Color(0xFFB49AFA), Color(0xFF7A5AF8), Color(0xFF4527A0),
  Color(0xFFF6E3D4), Color(0xFFE0AC8C), Color(0xFFC68642), Color(0xFF8A5A3A),
  Color(0xFFF3E0C8), Color(0xFFD2A679), Color(0xFFA67C52), Color(0xFF5D3A1A),
  Color(0xFFFFFFFF), Color(0xFFD0D0D0), Color(0xFF7A7A7A), Color(0xFF2C2C2C),
];

void openCoverColoring(
  BuildContext context, {
  required String title,
  required ImageProvider image,
  bool lineArt = false,
  String? caption,
  ImageProvider? colored,
  String? id,
}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CoverColoringScreen(
        title: title,
        image: image,
        lineArt: lineArt,
        caption: caption,
        colored: colored,
        id: id,
      ),
    ),
  );
}

/// Tap-to-fill coloring. The cover is split into big pieces.
class CoverColoringScreen extends StatefulWidget {
  const CoverColoringScreen({
    super.key,
    required this.title,
    required this.image,
    this.lineArt = false,
    this.caption,
    this.colored,
    this.id,
  });

  final String title;
  final ImageProvider image;
  final bool lineArt;
  final String? caption;
  final ImageProvider? colored;

  /// Stable id used as the persistence key. Falls back to [title] when null.
  final String? id;

  @override
  State<CoverColoringScreen> createState() => _CoverColoringScreenState();
}

class _CoverColoringScreenState extends State<CoverColoringScreen> {
  _Plate? _plate;
  Int32List? _paint;
  ui.Image? _overlay;
  final List<_PaintUndo> _history = [];
  Color _color = const Color(0xFFE23B3B);
  var _erasing = false;
  var _failed = false;
  var _fillToken = 0;
  var _painted = false;
  var _peeking = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _fillToken++;
    _overlay?.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final image = await _resolveImage(widget.image);
      final plate = await _samplePlate(image, lineArt: widget.lineArt);
      if (!mounted) return;
      final paint = Int32List(plate.width * plate.height);
      _restore(plate, paint);
      setState(() {
        _plate = plate;
        _paint = paint;
        _painted = paint.any((value) => value != 0);
      });
      await _syncFill();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  String get _key => 'coloring_${widget.id ?? widget.title}';

  /// Restore the user's last saved artwork for this story, if it still fits.
  void _restore(_Plate plate, Int32List paint) {
    try {
      final raw = Storage.read(_key);
      if (raw is! Map) return;
      final savedW = raw['w'];
      final savedH = raw['h'];
      final savedP = raw['p'];
      if (savedW != plate.width || savedH != plate.height) return;
      if (savedP is! List || savedP.length != paint.length) return;
      for (var i = 0; i < paint.length; i++) {
        final v = savedP[i];
        paint[i] = v is num ? v.toInt() : 0;
      }
    } catch (_) {
      // Ignore corrupt saved data; start from a blank canvas.
    }
  }

  /// Persist the user's last edit so it can be restored next time.
  Future<void> _persist() async {
    final plate = _plate;
    final paint = _paint;
    if (plate == null || paint == null) return;
    try {
      await Storage.write(_key, {
        'w': plate.width,
        'h': plate.height,
        'p': paint.toList(),
      });
    } catch (_) {
      // Storage may not be ready; saving is best-effort.
    }
  }

  void _fillAt(Offset point, Size box) {
    final plate = _plate;
    final paint = _paint;
    if (plate == null || paint == null || box.width <= 0 || box.height <= 0) {
      return;
    }
    final x = (point.dx / box.width * plate.width).floor();
    final y = (point.dy / box.height * plate.height).floor();
    if (x < 0 || y < 0 || x >= plate.width || y >= plate.height) return;
    final target = _erasing ? 0 : _color.toARGB32();
    final start = y * plate.width + x;
    if (paint[start] == target) return;
    final undo = _flood(plate, paint, start, target);
    if (undo.indexes.isEmpty) return;
    _history.add(undo);
    if (_history.length > 30) _history.removeAt(0);
    _painted = paint.any((value) => value != 0);
    HapticFeedback.selectionClick();
    _syncFill();
  }

  void _undo() {
    final paint = _paint;
    if (paint == null || _history.isEmpty) return;
    final step = _history.removeLast();
    for (var i = 0; i < step.indexes.length; i++) {
      paint[step.indexes[i]] = step.before[i];
    }
    _painted = paint.any((value) => value != 0);
    _syncFill();
  }

  void _clear() {
    final paint = _paint;
    if (paint == null || !_painted) return;
    final indexes = <int>[];
    final before = <int>[];
    for (var i = 0; i < paint.length; i++) {
      if (paint[i] == 0) continue;
      indexes.add(i);
      before.add(paint[i]);
      paint[i] = 0;
    }
    if (indexes.isEmpty) return;
    _history.add(_PaintUndo(indexes, before));
    _painted = false;
    _syncFill();
  }

  Future<void> _syncFill() async {
    final plate = _plate;
    final paint = _paint;
    if (plate == null || paint == null) return;
    final token = ++_fillToken;
    _persist();
    if (!_painted) {
      final old = _overlay;
      _overlay = null;
      if (mounted) setState(() {});
      old?.dispose();
      return;
    }
    final bytes = Uint8List(plate.width * plate.height * 4);
    for (var i = 0; i < paint.length; i++) {
      final argb = paint[i];
      if (argb == 0) continue;
      final o = i * 4;
      bytes[o] = (argb >> 16) & 0xFF;
      bytes[o + 1] = (argb >> 8) & 0xFF;
      bytes[o + 2] = argb & 0xFF;
      bytes[o + 3] = 214;
    }
    final image = await _rgbaImage(bytes, plate.width, plate.height);
    if (!mounted || token != _fillToken) {
      image.dispose();
      return;
    }
    final old = _overlay;
    setState(() => _overlay = image);
    old?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final ink = inkOf(context);
    final ready = _plate != null;
    final aspect = _plate == null ? _coverAspect : _plate!.width / _plate!.height;
    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: Row(
                children: [
                  _KidTool(
                    icon: AppIcons.back,
                    label: copy.back,
                    color: const Color(0xFF4C9DFF),
                    onTap: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  _KidTool(
                    icon: Icons.undo_rounded,
                    label: copy.t('تراجع', 'Undo'),
                    color: const Color(0xFFFFB703),
                    onTap: _history.isEmpty ? null : _undo,
                  ),
                  const SizedBox(width: 8),
                  _KidTool(
                    icon: Icons.delete_rounded,
                    label: copy.delete,
                    color: const Color(0xFFFF6B81),
                    onTap: _painted ? _clear : null,
                  ),
                  const SizedBox(width: 8),
                  _EraserButton(
                    label: copy.eraser,
                    selected: _erasing,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _erasing = true);
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
              child: Text(
                widget.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ),
            if (widget.caption != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
                child: Text(
                  widget.caption!,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
            ],
            if (widget.colored != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 16, bottom: 4),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: GestureDetector(
                    onPanDown: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _peeking = true);
                    },
                    onPanEnd: (_) => setState(() => _peeking = false),
                    onPanCancel: () => setState(() => _peeking = false),
                    child: _KidTool(
                      icon: Icons.photo_rounded,
                      label: copy.t('شوفها متلونة', 'See it colored'),
                      color: _peeking
                          ? const Color(0xFFFF5C8A)
                          : const Color(0xFFFF8FB1),
                      onTap: null,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final frame = _contain(constraints.biggest, aspect);
                    return Center(
                      child: SizedBox(
                        width: frame.width,
                        height: frame.height,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: const Color(0xFFFFE3C4),
                              width: 5,
                            ),
                            boxShadow: softShadowOf(context),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(23),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image(
                                  image: widget.image,
                                  fit: BoxFit.fill,
                                  gaplessPlayback: true,
                                ),
                                if (!widget.lineArt)
                                  const ColoredBox(color: Color(0x55FFFFFF)),
                                if (_overlay != null)
                                  RawImage(
                                    image: _overlay,
                                    fit: BoxFit.fill,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                if (!ready && !_failed)
                                  const Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                    ),
                                  ),
                                if (_failed)
                                  Center(
                                    child: Text(
                                      copy.t(
                                        'الصورة متعملتش',
                                        'The picture did not open',
                                      ),
                                      style: TextStyle(
                                        color: ink,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                if (_peeking && widget.colored != null)
                                  Image(
                                    image: widget.colored!,
                                    fit: BoxFit.fill,
                                    gaplessPlayback: true,
                                  ),
                                if (ready && !_peeking)
                                  Listener(
                                    behavior: HitTestBehavior.opaque,
                                    onPointerDown: (event) =>
                                        _fillAt(event.localPosition, frame.size),
                                    onPointerMove: (event) =>
                                        _fillAt(event.localPosition, frame.size),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Text(
              copy.colorWithFinger,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: mutedInkOf(context),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 168,
              child: GridView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 6,
                ),
                itemCount: _palette.length,
                itemBuilder: (context, index) {
                  final color = _palette[index];
                  return _ToolDot(
                    selected: !_erasing && color == _color,
                    fill: color,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _color = color;
                        _erasing = false;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

Future<ui.Image> _resolveImage(ImageProvider provider) {
  final completer = Completer<ui.Image>();
  final stream = provider.resolve(const ImageConfiguration());
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete(info.image);
    },
    onError: (error, stackTrace) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

Future<ui.Image> _rgbaImage(Uint8List bytes, int width, int height) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    bytes,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

class _PaintUndo {
  _PaintUndo(this.indexes, this.before);

  final List<int> indexes;
  final List<int> before;
}

class _Plate {
  _Plate({
    required this.width,
    required this.height,
    required this.rgb,
    required this.lineArt,
  });

  final int width;
  final int height;
  final Uint8List rgb;
  final bool lineArt;
}

Future<_Plate> _samplePlate(ui.Image image, {required bool lineArt}) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (data == null) throw StateError('empty cover');
  final src = data.buffer.asUint8List();
  final srcW = image.width;
  final srcH = image.height;
  final dstW = lineArt ? 560 : 400;
  final dstH = (srcH * dstW / srcW).round().clamp(1, 4000);
  final count = dstW * dstH;
  final rgb = Uint8List(count * 3);
  final stride = srcW * 4;
  for (var y = 0; y < dstH; y++) {
    final sy = (y * srcH / dstH).floor().clamp(0, srcH - 1);
    for (var x = 0; x < dstW; x++) {
      final sx = (x * srcW / dstW).floor().clamp(0, srcW - 1);
      final from = sy * stride + sx * 4;
      final to = (y * dstW + x) * 3;
      rgb[to] = src[from];
      rgb[to + 1] = src[from + 1];
      rgb[to + 2] = src[from + 2];
    }
  }
  if (!lineArt) _boxBlur(rgb, dstW, dstH);
  return _Plate(width: dstW, height: dstH, rgb: rgb, lineArt: lineArt);
}

void _boxBlur(Uint8List rgb, int width, int height) {
  final copy = Uint8List.fromList(rgb);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      var r = 0, g = 0, b = 0, n = 0;
      for (var dy = -1; dy <= 1; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= height) continue;
        for (var dx = -1; dx <= 1; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= width) continue;
          final o = (yy * width + xx) * 3;
          r += copy[o];
          g += copy[o + 1];
          b += copy[o + 2];
          n++;
        }
      }
      final to = (y * width + x) * 3;
      rgb[to] = r ~/ n;
      rgb[to + 1] = g ~/ n;
      rgb[to + 2] = b ~/ n;
    }
  }
}

_PaintUndo _flood(_Plate plate, Int32List paint, int start, int target) {
  final width = plate.width;
  final height = plate.height;
  final rgb = plate.rgb;
  final lineArt = plate.lineArt;
  bool ink(int index) {
    if (!lineArt) return false;
    final pixel = index * 3;
    return rgb[pixel] < 120 && rgb[pixel + 1] < 120 && rgb[pixel + 2] < 120;
  }

  if (lineArt && ink(start)) {
    final x0 = start % width;
    final y0 = start ~/ width;
    var found = -1;
    var best = 999;
    for (var dy = -8; dy <= 8; dy++) {
      for (var dx = -8; dx <= 8; dx++) {
        final x = x0 + dx;
        final y = y0 + dy;
        if (x < 0 || y < 0 || x >= width || y >= height) continue;
        final index = y * width + x;
        if (ink(index)) continue;
        final distance = dx.abs() + dy.abs();
        if (distance < best) {
          best = distance;
          found = index;
        }
      }
    }
    if (found < 0) return _PaintUndo(const [], const []);
    start = found;
  }

  final seen = Uint8List(width * height);
  final queue = Int32List(width * height);
  var head = 0;
  var tail = 0;
  queue[tail++] = start;
  seen[start] = 1;
  final indexes = <int>[];
  final before = <int>[];
  while (head < tail) {
    final i = queue[head++];
    if (paint[i] != target) {
      indexes.add(i);
      before.add(paint[i]);
      paint[i] = target;
    }
    final x = i % width;
    final y = i ~/ width;
    final origin = i * 3;
    void consider(int j) {
      if (seen[j] != 0 || ink(j)) return;
      if (!lineArt) {
        final pixel = j * 3;
        var diff = (rgb[origin] - rgb[pixel]).abs();
        final green = (rgb[origin + 1] - rgb[pixel + 1]).abs();
        if (green > diff) diff = green;
        final blue = (rgb[origin + 2] - rgb[pixel + 2]).abs();
        if (blue > diff) diff = blue;
        if (diff > 11) return;
      }
      seen[j] = 1;
      queue[tail++] = j;
    }

    if (x > 0) consider(i - 1);
    if (x + 1 < width) consider(i + 1);
    if (y > 0) consider(i - width);
    if (y + 1 < height) consider(i + width);
  }
  return _PaintUndo(indexes, before);
}

class _KidTool extends StatelessWidget {
  const _KidTool({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final face = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, size: 24, color: Colors.white),
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: onTap == null ? face : Pressable(onTap: onTap, child: face),
    );
  }
}

class _ToolDot extends StatelessWidget {
  const _ToolDot({
    required this.selected,
    required this.onTap,
    required this.fill,
  });

  final bool selected;
  final VoidCallback onTap;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? inkOf(context) : const Color(0x33000000),
            width: selected ? 3 : 1.5,
          ),
          boxShadow: softShadowOf(context),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _EraserButton extends StatelessWidget {
  const _EraserButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFF8FB1) : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Colors.white : const Color(0xFFFFD0DC),
              width: 3,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55FF8FB1),
                blurRadius: 0,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: SizedBox(
              width: 22,
              height: 14,
              child: CustomPaint(painter: _EraserMark(onPink: selected)),
            ),
          ),
        ),
      ),
    );
  }
}

class _EraserMark extends CustomPainter {
  const _EraserMark({required this.onPink});

  final bool onPink;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 1, size.width * 0.72, size.height - 2),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      body,
      Paint()..color = onPink ? Colors.white : const Color(0xFFFF8FB1),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.58, 1, size.width * 0.14, size.height - 2),
      Paint()..color = onPink ? const Color(0xFFFFD6E2) : Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.72, 1, size.width * 0.28, size.height - 2),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF8D8D8D),
    );
  }

  @override
  bool shouldRepaint(covariant _EraserMark oldDelegate) =>
      oldDelegate.onPink != onPink;
}

Rect _contain(Size space, double aspect) {
  var width = space.width;
  var height = width / aspect;
  if (height > space.height) {
    height = space.height;
    width = height * aspect;
  }
  return Rect.fromLTWH(0, 0, width, height);
}
