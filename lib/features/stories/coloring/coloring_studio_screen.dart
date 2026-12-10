import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../kids/logic/stars_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import 'coloring_engine.dart';
import 'coloring_gallery_screen.dart';
import 'coloring_export.dart';
import 'coloring_models.dart';
import 'coloring_palettes.dart';
import 'coloring_store.dart';

/// Professional coloring studio for stories.
///
/// Features: tap-to-fill + free-draw, undo/redo, zoom/pan, harmonious &
/// color-blind-safe palettes + custom palettes, auto-color, versioned saves
/// (not just last edit), PNG export/share/save, printable blank + colored
/// reference, offline storage, optional daily star.
class ColoringStudioScreen extends ConsumerStatefulWidget {
  const ColoringStudioScreen({
    super.key,
    required this.title,
    required this.image,
    this.lineArt = false,
    this.caption,
    this.colored,
    this.id,
    this.storyId,
    this.awardDailyStar = false,
  });

  final String title;
  final ImageProvider image;
  final bool lineArt;
  final String? caption;
  final ImageProvider? colored;
  final String? id;
  final String? storyId;
  final bool awardDailyStar;

  @override
  ConsumerState<ColoringStudioScreen> createState() => _ColoringStudioScreenState();
}

class _UndoFrame {
  _UndoFrame(this.paint, this.strokes);
  final List<int> paint;
  final List<ColoringStroke> strokes;
}

class _ColoringStudioScreenState extends ConsumerState<ColoringStudioScreen> {
  ColoringPlate? _plate;
  ui.Image? _image;
  Int32List? _paint;
  ui.Image? _overlay;

  final _strokes = <ColoringStroke>[];
  final _undoStack = <_UndoFrame>[];
  final _redoStack = <_UndoFrame>[];
  final _transform = TransformationController();

  Color _color = const Color(0xFFE23B3B);
  var _erasing = false;
  var _drawMode = false;
  var _zoomMode = false;
  var _failed = false;
  var _painted = false;
  var _fillToken = 0;
  var _starred = false;
  double _brushWidth = 6;

  ColoringStroke? _activeStroke;

  String get _key => ColoringStore.keyFor(widget.id ?? widget.title);

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _fillToken++;
    _overlay?.dispose();
    _image?.dispose();
    _transform.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final image = await resolveImage(widget.image);
      final plate = await samplePlate(image, lineArt: widget.lineArt);
      if (!mounted) return;
      final paint = Int32List(plate.width * plate.height);
      final saved = ColoringStore.restoreLastEdit(_key, plate.width, plate.height);
      if (saved != null) {
        for (var i = 0; i < paint.length; i++) {
          paint[i] = saved.paint[i];
        }
        _strokes
          ..clear()
          ..addAll(saved.strokes.map(_cloneStroke));
      }
      setState(() {
        _image = image;
        _plate = plate;
        _paint = paint;
        _painted = paint.any((v) => v != 0);
      });
      await _syncFill();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  ColoringStroke _cloneStroke(ColoringStroke s) =>
      ColoringStroke(color: s.color, width: s.width, points: List<Offset>.from(s.points));

  ColoringArt _art() {
    final plate = _plate!;
    return ColoringArt(
      width: plate.width,
      height: plate.height,
      paint: _paint!.toList(),
      strokes: _strokes.map(_cloneStroke).toList(),
    );
  }

  // ------------------------------------------------------------- history

  _UndoFrame _frame() => _UndoFrame(_paint!.toList(), _strokes.map(_cloneStroke).toList());

  void _snapshot() {
    _undoStack.add(_frame());
    if (_undoStack.length > 60) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void _restoreFrame(_UndoFrame f) {
    _paint = Int32List.fromList(f.paint);
    _strokes
      ..clear()
      ..addAll(f.strokes.map(_cloneStroke));
    _painted = _paint!.any((v) => v != 0);
  }

  Future<void> _undo() async {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_frame());
    _restoreFrame(_undoStack.removeLast());
    await _syncFill();
    await _persist();
  }

  Future<void> _redo() async {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_frame());
    _restoreFrame(_redoStack.removeLast());
    await _syncFill();
    await _persist();
  }

  // ------------------------------------------------------------- painting

  Offset _toPlate(Offset local, Size box, Size frame) {
    // local is inside the (possibly transformed) frame; map back to plate px.
    final plate = _plate!;
    final x = (local.dx / frame.width * plate.width);
    final y = (local.dy / frame.height * plate.height);
    return Offset(x, y);
  }

  void _fillAt(Offset point, Size frame) {
    final plate = _plate;
    final paint = _paint;
    if (plate == null || paint == null || frame.width <= 0 || frame.height <= 0) return;
    final x = (point.dx / frame.width * plate.width).floor();
    final y = (point.dy / frame.height * plate.height).floor();
    if (x < 0 || y < 0 || x >= plate.width || y >= plate.height) return;
    final target = _erasing ? 0 : _color.toARGB32();
    final start = y * plate.width + x;
    if (paint[start] == target) return;
    _snapshot();
    final undo = flood(plate, paint, start, target);
    if (undo.indexes.isEmpty) {
      _undoStack.removeLast();
      return;
    }
    _painted = paint.any((v) => v != 0);
    HapticFeedback.selectionClick();
    _syncFill();
    _persist();
  }

  // free-hand drawing
  void _drawStart(Offset local, Size frame) {
    final plate = _plate;
    if (plate == null) return;
    _snapshot();
    final p = _toPlate(local, Size.zero, frame);
    setState(() {
      _activeStroke = ColoringStroke(
        color: _color.toARGB32(),
        width: _brushWidth,
        points: [p],
      );
    });
  }

  void _drawMove(Offset local, Size frame) {
    final s = _activeStroke;
    final plate = _plate;
    if (s == null || plate == null) return;
    final p = _toPlate(local, Size.zero, frame);
    setState(() {
      _activeStroke = ColoringStroke(color: s.color, width: s.width, points: [...s.points, p]);
    });
  }

  Future<void> _drawEnd() async {
    final s = _activeStroke;
    if (s == null) return;
    _strokes.add(s);
    setState(() => _activeStroke = null);
    await _persist();
  }

  Future<void> _syncFill() async {
    final plate = _plate;
    final paint = _paint;
    if (plate == null || paint == null) return;
    final token = ++_fillToken;
    if (!_painted && _strokes.isEmpty) {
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
    final image = await rgbaImage(bytes, plate.width, plate.height);
    if (!mounted || token != _fillToken) {
      image.dispose();
      return;
    }
    final old = _overlay;
    setState(() => _overlay = image);
    old?.dispose();
  }

  Future<void> _clear() async {
    final paint = _paint;
    if (paint == null) return;
    if (!_painted && _strokes.isEmpty) return;
    _snapshot();
    for (var i = 0; i < paint.length; i++) {
      paint[i] = 0;
    }
    _strokes.clear();
    _painted = false;
    await _syncFill();
    await _persist();
  }

  Future<void> _autoColor() async {
    final plate = _plate;
    final paint = _paint;
    if (plate == null || paint == null) return;
    final palette = _activePalette.colors.map((c) => c.toARGB32()).toList();
    _snapshot();
    final filled = autoColorPlate(plate, palette);
    for (var i = 0; i < paint.length; i++) {
      paint[i] = filled[i];
    }
    _painted = paint.any((v) => v != 0);
    await _syncFill();
    await _persist();
  }

  // ---------------------------------------------------------- persistence

  Future<void> _persist() async {
    final plate = _plate;
    if (plate == null || _paint == null) return;
    try {
      await ColoringStore.saveLastEdit(
        _key,
        title: widget.title,
        storyId: widget.storyId ?? widget.id,
        art: _art(),
      );
    } catch (_) {}
  }

  Future<void> _saveVersion() async {
    final plate = _plate;
    if (plate == null || _paint == null) return;
    final name = await _askVersionName();
    if (name == null) return;
    await ColoringStore.addVersion(
      _key,
      title: widget.title,
      storyId: widget.storyId ?? widget.id,
      name: name,
      art: _art(),
    );
    if (mounted) _toast('حفظت نسخة "${name.isEmpty ? 'بدون اسم' : name}"');
    _maybeAwardStar();
  }

  Future<String?> _askVersionName() {
    final controller = TextEditingController(text: 'نسخة ${_undoStack.length}');
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اسم النسخة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثلاً: محاولة ١'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  void _maybeAwardStar() {
    if (!widget.awardDailyStar || _starred) return;
    _starred = true;
    try {
      ref.read(starsProvider.notifier).give('تلوين اليوم');
    } catch (_) {}
  }

  // --------------------------------------------------------------- export

  Future<Uint8List?> _renderPng({bool blank = false}) async {
    final plate = _plate;
    final image = _image;
    final paint = _paint;
    if (plate == null || image == null || paint == null) return null;
    if (blank) {
      return renderBlankSheetPng(base: image, width: plate.width, height: plate.height, lineArt: widget.lineArt);
    }
    return renderColoringPng(
      base: image,
      width: plate.width,
      height: plate.height,
      paint: paint.toList(),
      strokes: _strokes,
      lineArt: widget.lineArt,
    );
  }

  Future<void> _savePng() async {
    final bytes = await _renderPng();
    if (bytes == null) return;
    final path = await savePngToDocuments(bytes, '${_key}_${DateTime.now().millisecondsSinceEpoch}');
    _toast('حفظت الصورة: $path');
  }

  Future<void> _sharePng() async {
    final bytes = await _renderPng();
    if (bytes == null) return;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${_key}_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes, flush: true);
    await sharePngFile(file.path, subject: widget.title);
  }

  Future<void> _exportBlank() async {
    final bytes = await _renderPng(blank: true);
    if (bytes == null) return;
    final path = await savePngToDocuments(bytes, '${_key}_blank');
    _toast('حفظت ورقة تلوين فاضية: $path');
  }

  Future<void> _exportColoredReference() async {
    final colored = widget.colored;
    if (colored == null) {
      _toast('مفيش نسخة ملونة مرجعية للقصة دي');
      return;
    }
    try {
      final image = await resolveImage(colored);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final path = await savePngToDocuments(data.buffer.asUint8List(), '${_key}_reference');
      _toast('حفظت النسخة الملونة المرجعية: $path');
    } catch (_) {
      _toast('معرفتش أحفظ النسخة الملونة');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ------------------------------------------------------------- palettes

  late ColorPalette _activePalette = coloringPalettes.first;

  List<ColorPalette> get _allPalettes => [...coloringPalettes, ...ColoringStore.customPalettes()];

  Future<void> _saveCustomPalette() async {
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    await ColoringStore.saveCustomPalette(ColorPalette(id: id, name: 'لوحتي', colors: [_color, ..._activePalette.colors.take(11)]));
    _toast('حفظت لوحة ألوان');
  }

  // ---------------------------------------------------------------- zoom

  void _zoomBy(double factor) {
    final m = _transform.value.clone()..multiply(Matrix4.diagonal3Values(factor, factor, 1));
    _transform.value = m;
  }

  void _zoomReset() => _transform.value = Matrix4.identity();

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final ready = _plate != null;
    final aspect = _plate == null ? 3 / 4 : _plate!.width / _plate!.height;
    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            _toolbar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: inkOf(context))),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final frame = contain(constraints.biggest, aspect);
                    return Center(
                      child: SizedBox(
                        width: frame.width,
                        height: frame.height,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: InteractiveViewer(
                            transformationController: _transform,
                            minScale: 1,
                            maxScale: 6,
                            panEnabled: _zoomMode,
                            scaleEnabled: true,
                            child: SizedBox(
                              width: frame.width,
                              height: frame.height,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Container(color: Colors.white),
                                  Image(image: widget.image, fit: BoxFit.fill, gaplessPlayback: true),
                                  if (!widget.lineArt) const ColoredBox(color: Color(0x55FFFFFF)),
                                  if (_overlay != null) RawImage(image: _overlay, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                                  // free-hand strokes
                                  CustomPaint(
                                    painter: _StrokePainter(
                                      [..._strokes, ?_activeStroke],
                                      plateSize: _plate == null
                                          ? frame.size
                                          : Size(_plate!.width.toDouble(), _plate!.height.toDouble()),
                                    ),
                                  ),
                                  if (ready && !_zoomMode)
                                    _drawMode
                                        ? Listener(
                                            behavior: HitTestBehavior.opaque,
                                            onPointerDown: (e) => _drawStart(e.localPosition, frame.size),
                                            onPointerMove: (e) => _drawMove(e.localPosition, frame.size),
                                            onPointerUp: (_) => _drawEnd(),
                                            onPointerCancel: (_) => _drawEnd(),
                                          )
                                        : Listener(
                                            behavior: HitTestBehavior.opaque,
                                            onPointerDown: (e) => _fillAt(e.localPosition, frame.size),
                                          ),
                                  if (!ready && !_failed) const Center(child: CircularProgressIndicator(strokeWidth: 3)),
                                  if (_failed) Center(child: Text(copy.t('الصورة متعملتش', 'The picture did not open'))),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            _modeRow(),
            _paletteRow(),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _toolbar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _icon(AppIcons.back, () => Navigator.pop(context)),
          _icon(Icons.undo_rounded, _undoStack.isEmpty ? null : _undo),
          _icon(Icons.redo_rounded, _redoStack.isEmpty ? null : _redo),
          _icon(Icons.delete_rounded, (_painted || _strokes.isNotEmpty) ? _clear : null),
          _icon(Icons.auto_fix_high_rounded, _autoColor),
          _icon(Icons.save_rounded, _saveVersion),
          _icon(Icons.download_rounded, _savePng),
          _icon(Icons.share_rounded, _sharePng),
          _icon(Icons.print_rounded, _exportBlank),
          _icon(Icons.photo_rounded, _exportColoredReference),
          _icon(Icons.photo_library_rounded, () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ColoringGalleryScreen()));
          }),
          _icon(Icons.zoom_in_rounded, () => setState(() => _zoomMode = true)),
          _icon(Icons.zoom_out_rounded, () => _zoomBy(1 / 1.2)),
          _icon(Icons.zoom_in_map_rounded, _zoomReset),
        ],
      ),
    );
  }

  Widget _modeRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ChoiceChip(
            label: const Text('تلوين'),
            selected: !_drawMode && !_erasing,
            onSelected: (_) => setState(() {
              _drawMode = false;
              _erasing = false;
            }),
          ),
          ChoiceChip(
            label: const Text('رسم حر'),
            selected: _drawMode && !_erasing,
            onSelected: (_) => setState(() {
              _drawMode = true;
              _erasing = false;
            }),
          ),
          ChoiceChip(
            label: const Text('ممحاة'),
            selected: _erasing,
            onSelected: (_) => setState(() {
              _erasing = true;
              _drawMode = false;
            }),
          ),
          if (_drawMode) ...[
            const Text('القلم'),
            SizedBox(width: 100, child: Slider(value: _brushWidth, min: 2, max: 24, onChanged: (v) => setState(() => _brushWidth = v))),
          ],
          ChoiceChip(label: const Text('تحريك'), selected: _zoomMode, onSelected: (v) => setState(() => _zoomMode = v)),
        ],
      ),
    );
  }

  Widget _paletteRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final p in _allPalettes)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(p.colorBlindSafe ? '${p.name} ♿' : p.name),
                    selected: _activePalette.id == p.id,
                    onSelected: (_) => setState(() => _activePalette = p),
                  ),
                ),
              ActionChip(label: const Text('حفظ لون +'), onPressed: _saveCustomPalette),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final c in _activePalette.colors)
                GestureDetector(
                  onTap: () => setState(() {
                    _color = c;
                    _erasing = false;
                  }),
                  child: Container(
                    width: 34, height: 34, margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: c, shape: BoxShape.circle,
                      border: Border.all(color: !_erasing && c == _color ? inkOf(context) : const Color(0x33000000), width: !_erasing && c == _color ? 3 : 1),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _icon(IconData icon, VoidCallback? onTap) => IconButton(
        icon: Icon(icon),
        onPressed: onTap,
        iconSize: 22,
        visualDensity: VisualDensity.compact,
      );
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.strokes, {required this.plateSize});
  final List<ColoringStroke> strokes;
  final Size plateSize;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final sx = plateSize.width == 0 ? 1.0 : canvasSize.width / plateSize.width;
    final sy = plateSize.height == 0 ? 1.0 : canvasSize.height / plateSize.height;
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      paint
        ..color = Color(s.color)
        ..strokeWidth = s.width * sx;
      final path = Path()..moveTo(s.points.first.dx * sx, s.points.first.dy * sy);
      for (final p in s.points.skip(1)) {
        path.lineTo(p.dx * sx, p.dy * sy);
      }
      canvas.drawPath(path, paint);
      if (s.points.length == 1) {
        canvas.drawCircle(Offset(s.points.first.dx * sx, s.points.first.dy * sy), s.width * sx / 2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter old) => true;
}
