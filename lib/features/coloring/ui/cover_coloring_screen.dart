import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../app/theme.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/motion.dart';
import '../logic/kid_art_store.dart';
import '../../kids/logic/stars_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import 'coloring_studio_widgets.dart';

const _coverAspect = 3 / 4;

/// Four shades in each column, light at the top.
const _palette = <Color>[
  // ~30 distinct hues; four shades in each column, light at the top.
  Color(0xFFF8C9C9),
  Color(0xFFF07171),
  Color(0xFFE23B3B),
  Color(0xFF9E1B1B),

  Color(0xFFF6D4DC),
  Color(0xFFE58A9E),
  Color(0xFF8E1346),
  Color(0xFF7A0F38),

  Color(0xFFFFE3DC),
  Color(0xFFFF9E85),
  Color(0xFFF8594C),
  Color(0xFFC0293C),

  Color(0xFFFFE8D9),
  Color(0xFFFFC9A8),
  Color(0xFFFF9E6D),
  Color(0xFFD9743F),

  Color(0xFFFFF0DB),
  Color(0xFFFFD9A0),
  Color(0xFFFFB74D),
  Color(0xFFD98B1F),

  Color(0xFFFFE0C2),
  Color(0xFFFFB067),
  Color(0xFFFF8A1E),
  Color(0xFFD35400),

  Color(0xFFFFF3C4),
  Color(0xFFFFE56A),
  Color(0xFFFFD23F),
  Color(0xFFE09A00),

  Color(0xFFFFF9D6),
  Color(0xFFFFEFA0),
  Color(0xFFFDD835),
  Color(0xFFC9A100),

  Color(0xFFF0FFE3),
  Color(0xFFD0F5A4),
  Color(0xFFA6E22E),
  Color(0xFF689F00),

  Color(0xFFE7F8C8),
  Color(0xFFB6E36A),
  Color(0xFF7CB342),
  Color(0xFF3E6B12),

  Color(0xFFD4F5E2),
  Color(0xFF7DDEA0),
  Color(0xFF3CB44B),
  Color(0xFF1B7A32),

  Color(0xFFD8EEDC),
  Color(0xFF8FC9A0),
  Color(0xFF4E9B5F),
  Color(0xFF2F6B3C),

  Color(0xFFD5F7F2),
  Color(0xFF73D6C6),
  Color(0xFF2BB5A0),
  Color(0xFF0E6E60),

  Color(0xFFE0FBFF),
  Color(0xFF8FE3F2),
  Color(0xFF22C3E5),
  Color(0xFF007E9E),

  Color(0xFFD7F3FF),
  Color(0xFF7DD3F5),
  Color(0xFF29B6F6),
  Color(0xFF0277BD),

  Color(0xFFD6E6FA),
  Color(0xFF8FB4EE),
  Color(0xFF3A7BD5),
  Color(0xFF1A3F86),

  Color(0xFFE3E8FF),
  Color(0xFF9FB3E8),
  Color(0xFF4A6FC2),
  Color(0xFF16265A),

  Color(0xFFE6DEFB),
  Color(0xFFB49AFA),
  Color(0xFF7A5AF8),
  Color(0xFF4527A0),

  Color(0xFFEDE7FB),
  Color(0xFFC9B9F2),
  Color(0xFF9A7AE8),
  Color(0xFF5B3FA3),

  Color(0xFFF3E0FF),
  Color(0xFFD9B3F0),
  Color(0xFFA64FC2),
  Color(0xFF6B1E9C),

  Color(0xFFFDE6F4),
  Color(0xFFF7A9D4),
  Color(0xFFE91E8C),
  Color(0xFFA0005C),

  Color(0xFFFDE2EE),
  Color(0xFFFF8FBF),
  Color(0xFFFF4F93),
  Color(0xFFC2185B),

  Color(0xFFFFE4EC),
  Color(0xFFF7A3BC),
  Color(0xFFE55F8A),
  Color(0xFFA52A52),

  Color(0xFFF0D9DE),
  Color(0xFFC98A99),
  Color(0xFF8E3B52),
  Color(0xFF5A1530),

  Color(0xFFF6E3D4),
  Color(0xFFE0AC8C),
  Color(0xFFC68642),
  Color(0xFF8A5A3A),

  Color(0xFFF3E0C8),
  Color(0xFFD2A679),
  Color(0xFFA67C52),
  Color(0xFF5D3A1A),

  Color(0xFFF4EFE6),
  Color(0xFFE3D5C3),
  Color(0xFFC9B29B),
  Color(0xFF8E7A66),

  Color(0xFFFFF3D6),
  Color(0xFFFFE9B3),
  Color(0xFFF0D59A),
  Color(0xFFB8935A),

  Color(0xFFFFE0C9),
  Color(0xFFF0C4A8),
  Color(0xFFD99A6C),
  Color(0xFF8D5524),

  Color(0xFFFFF1E0),
  Color(0xFFF7D7B5),
  Color(0xFFE7B98F),
  Color(0xFFC6865A),

  Color(0xFFF3F3F3),
  Color(0xFFCFCFCF),
  Color(0xFF8A8A8A),
  Color(0xFF2C2C2C),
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

/// Opens a crisp blank white canvas for freehand drawing with crayons,
/// rainbow magic brush, and stamps.
void openBlankColoring(BuildContext context) {
  final copy = currentAppCopy();
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CoverColoringScreen(
        title: copy.t('ورقة بيضاء', 'Blank Canvas'),
        blankCanvas: true,
        id: 'blank_free_draw',
      ),
    ),
  );
}

enum _StudioTool { bucket, brush, rainbow, stamp, eraser, zoom }

class _FreeStroke {
  _FreeStroke({
    required this.points,
    required this.colors,
    required this.width,
  });

  final List<Offset> points;
  final List<Color> colors;
  final double width;
}

class _PlacedStamp {
  const _PlacedStamp({
    required this.emoji,
    required this.normPos,
    required this.size,
  });

  final String emoji;
  final Offset normPos;
  final double size;
}

enum _UndoKind { fill, stroke, stamp, clearAll }

class _StudioUndo {
  _StudioUndo.fill(this.paintUndo)
    : kind = _UndoKind.fill,
      clearedStrokes = null,
      clearedStamps = null;
  _StudioUndo.stroke()
    : kind = _UndoKind.stroke,
      paintUndo = null,
      clearedStrokes = null,
      clearedStamps = null;
  _StudioUndo.stamp()
    : kind = _UndoKind.stamp,
      paintUndo = null,
      clearedStrokes = null,
      clearedStamps = null;
  _StudioUndo.clearAll(this.paintUndo, this.clearedStrokes, this.clearedStamps)
    : kind = _UndoKind.clearAll;

  final _UndoKind kind;
  final _PaintUndo? paintUndo;
  final List<_FreeStroke>? clearedStrokes;
  final List<_PlacedStamp>? clearedStamps;
}

/// Full kids art & coloring studio: tap-to-fill, crayons, brush, rainbow pen,
/// cute stamps, eraser, pinch-zoom, and blank canvas support.
class CoverColoringScreen extends ConsumerStatefulWidget {
  const CoverColoringScreen({
    super.key,
    required this.title,
    this.image,
    this.lineArt = false,
    this.blankCanvas = false,
    this.caption,
    this.colored,
    this.id,
  });

  final String title;
  final ImageProvider? image;
  final bool lineArt;
  final bool blankCanvas;
  final String? caption;
  final ImageProvider? colored;

  /// Stable id used as the persistence key. Falls back to [title] when null.
  final String? id;

  @override
  ConsumerState<CoverColoringScreen> createState() =>
      _CoverColoringScreenState();
}

class _CoverColoringScreenState extends ConsumerState<CoverColoringScreen> {
  _Plate? _plate;
  Int32List? _paint;
  ui.Image? _overlay;

  final List<_StudioUndo> _undoStack = [];
  final List<_FreeStroke> _strokes = [];
  final List<_PlacedStamp> _stamps = [];
  final _transform = TransformationController();

  _FreeStroke? _activeStroke;
  Color _color = const Color(0xFFE53935);
  late _StudioTool _tool = widget.blankCanvas
      ? _StudioTool.brush
      : _StudioTool.bucket;
  double _brushSize = 10;
  String _selectedStamp = kidColoringStamps.first;
  double _rainbowHue = 0;

  var _failed = false;
  var _painted = false;
  var _fillToken = 0;
  var _peeking = false;

  /// Wraps the canvas so the finished drawing can be snapshotted for the fridge.
  final _artKey = GlobalKey();

  /// Blank-canvas drawings share one persistence id, so each fresh drawing
  /// (after clearing) gets its own fridge slot instead of replacing the last.
  var _fridgeSession = DateTime.now().millisecondsSinceEpoch;

  String get _fridgeKey =>
      widget.blankCanvas ? '${_key}_$_fridgeSession' : _key;
  bool get _hasAnyArt => _painted || _strokes.isNotEmpty || _stamps.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (!widget.blankCanvas && widget.image != null) {
      _prepare();
    }
  }

  @override
  void dispose() {
    _fillToken++;
    _overlay?.dispose();
    _transform.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final image = await _resolveImage(widget.image!);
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
    } catch (_) {}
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
    } catch (_) {}
  }

  void _fillAt(Offset point, Size box, {bool erase = false}) {
    final plate = _plate;
    final paint = _paint;
    if (plate == null || paint == null || box.width <= 0 || box.height <= 0) {
      return;
    }
    final x = (point.dx / box.width * plate.width).floor();
    final y = (point.dy / box.height * plate.height).floor();
    if (x < 0 || y < 0 || x >= plate.width || y >= plate.height) return;
    final target = erase ? 0 : _color.toARGB32();
    final start = y * plate.width + x;
    if (paint[start] == target) return;
    final undo = _flood(plate, paint, start, target);
    if (undo.indexes.isEmpty) return;
    _undoStack.add(_StudioUndo.fill(undo));
    if (_undoStack.length > 40) _undoStack.removeAt(0);
    _painted = paint.any((value) => value != 0);
    HapticFeedback.selectionClick();
    _syncFill();
  }

  Color _nextBrushColor() {
    if (_tool == _StudioTool.eraser) return Colors.white;
    if (_tool == _StudioTool.rainbow) {
      _rainbowHue = (_rainbowHue + 7) % 360;
      return HSLColor.fromAHSL(1, _rainbowHue, 0.92, 0.56).toColor();
    }
    return _color;
  }

  void _onPointerDown(Offset local, Size box) {
    if (box.width <= 0 || box.height <= 0) return;
    final norm = Offset(
      (local.dx / box.width).clamp(0.0, 1.0),
      (local.dy / box.height).clamp(0.0, 1.0),
    );
    switch (_tool) {
      case _StudioTool.bucket:
        _fillAt(local, box);
      case _StudioTool.stamp:
        HapticFeedback.lightImpact();
        setState(() {
          _stamps.add(
            _PlacedStamp(
              emoji: _selectedStamp,
              normPos: norm,
              size: 28 + _brushSize * 1.4,
            ),
          );
          _undoStack.add(_StudioUndo.stamp());
        });
      case _StudioTool.brush:
      case _StudioTool.rainbow:
      case _StudioTool.eraser:
        if (_tool == _StudioTool.eraser &&
            !widget.blankCanvas &&
            _strokes.isEmpty) {
          _fillAt(local, box, erase: true);
          return;
        }
        setState(() {
          _activeStroke = _FreeStroke(
            points: [norm],
            colors: [_nextBrushColor()],
            width: _tool == _StudioTool.eraser ? _brushSize * 1.6 : _brushSize,
          );
        });
      case _StudioTool.zoom:
        break;
    }
  }

  void _onPointerMove(Offset local, Size box) {
    if (box.width <= 0 || box.height <= 0) return;
    if (_tool == _StudioTool.bucket) {
      _fillAt(local, box);
      return;
    }
    final active = _activeStroke;
    if (active == null) return;
    final norm = Offset(
      (local.dx / box.width).clamp(0.0, 1.0),
      (local.dy / box.height).clamp(0.0, 1.0),
    );
    setState(() {
      active.points.add(norm);
      active.colors.add(_nextBrushColor());
    });
  }

  void _onPointerUp() {
    final active = _activeStroke;
    if (active == null) return;
    setState(() {
      _strokes.add(active);
      _activeStroke = null;
      _undoStack.add(_StudioUndo.stroke());
      if (_undoStack.length > 40) _undoStack.removeAt(0);
    });
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    HapticFeedback.selectionClick();
    final step = _undoStack.removeLast();
    switch (step.kind) {
      case _UndoKind.fill:
        final paint = _paint;
        final u = step.paintUndo;
        if (paint != null && u != null) {
          for (var i = 0; i < u.indexes.length; i++) {
            paint[u.indexes[i]] = u.before[i];
          }
          _painted = paint.any((v) => v != 0);
          _syncFill();
        }
      case _UndoKind.stroke:
        if (_strokes.isNotEmpty) {
          setState(() => _strokes.removeLast());
        }
      case _UndoKind.stamp:
        if (_stamps.isNotEmpty) {
          setState(() => _stamps.removeLast());
        }
      case _UndoKind.clearAll:
        final paint = _paint;
        final u = step.paintUndo;
        if (paint != null && u != null) {
          for (var i = 0; i < u.indexes.length; i++) {
            paint[u.indexes[i]] = u.before[i];
          }
          _painted = paint.any((v) => v != 0);
          _syncFill();
        }
        setState(() {
          if (step.clearedStrokes != null)
            _strokes.addAll(step.clearedStrokes!);
          if (step.clearedStamps != null) _stamps.addAll(step.clearedStamps!);
        });
    }
  }

  void _clear() {
    _fridgeSession = DateTime.now().millisecondsSinceEpoch;
    if (!_hasAnyArt) return;
    HapticFeedback.mediumImpact();
    _PaintUndo? paintUndo;
    final paint = _paint;
    if (paint != null && _painted) {
      final indexes = <int>[];
      final before = <int>[];
      for (var i = 0; i < paint.length; i++) {
        if (paint[i] == 0) continue;
        indexes.add(i);
        before.add(paint[i]);
        paint[i] = 0;
      }
      if (indexes.isNotEmpty) paintUndo = _PaintUndo(indexes, before);
      _painted = false;
      _syncFill();
    }
    final oldStrokes = List<_FreeStroke>.of(_strokes);
    final oldStamps = List<_PlacedStamp>.of(_stamps);
    setState(() {
      _strokes.clear();
      _stamps.clear();
      _undoStack.add(_StudioUndo.clearAll(paintUndo, oldStrokes, oldStamps));
    });
  }

  Future<void> _saveToFridge() async {
    final peeking = _peeking;
    if (peeking) setState(() => _peeking = false);
    await WidgetsBinding.instance.endOfFrame;
    final png = await captureBoundaryPng(_artKey);
    if (png == null) return;
    try {
      await ref
          .read(kidArtProvider.notifier)
          .save(
            png: png,
            key: _fridgeKey,
            title: widget.title,
            source: KidArtSource.studio,
          );
    } catch (_) {}
  }

  /// "انتهيت!" — finish: persist + reward (star once per story) + confetti!
  Future<void> _complete() async {
    if (!_hasAnyArt) {
      showAppToast(
        context,
        currentAppCopy().t(
          'ارسم أو لوّن حاجة الأول 🎨',
          'Draw or color something first 🎨',
        ),
        icon: Icons.brush_rounded,
      );
      return;
    }
    await _persist();
    HapticFeedback.heavyImpact();
    await _saveToFridge();

    final rewardedKey = 'coloring_rewarded_$_key';
    var alreadyRewarded = false;
    try {
      alreadyRewarded = Storage.read(rewardedKey) == true;
    } catch (_) {}

    if (!alreadyRewarded) {
      try {
        await ref
            .read(starsProvider.notifier)
            .give(currentAppCopy().t('تلوين ورسم 🎨', 'Coloring art 🎨'));
        await Storage.write(rewardedKey, true);
      } catch (_) {}
    }

    if (!mounted) return;
    showAppToast(
      context,
      alreadyRewarded
          ? currentAppCopy().t(
              'تحفة فنية! رسمك محفوظ 🎉',
              'Masterpiece! Saved 🎉',
            )
          : currentAppCopy().t(
              'تحفة فنية! نجمة وأكل لصاحبك ⭐️',
              'Masterpiece! Star + pet treat ⭐️',
            ),
      icon: AppIcons.sparkle,
      celebrate: true,
    );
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
    final ready = widget.blankCanvas || _plate != null;
    final aspect = widget.blankCanvas
        ? 4 / 5
        : (_plate == null ? _coverAspect : _plate!.width / _plate!.height);

    return Scaffold(
      body: DoodleStudioBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Playful Top Studio Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                child: Row(
                  children: [
                    _GlossyCircleBtn(
                      icon: AppIcons.back,
                      color: const Color(0xFF7CB342),
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: inkOf(context),
                            ),
                          ),
                          if (widget.caption != null)
                            Text(
                              widget.caption!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: mutedInkOf(context),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _MiniActionPill(
                      icon: Icons.undo_rounded,
                      color: const Color(0xFFFFB703),
                      onTap: _undoStack.isEmpty ? null : _undo,
                    ),
                    const SizedBox(width: 6),
                    _MiniActionPill(
                      icon: Icons.delete_outline_rounded,
                      color: const Color(0xFFFF5C77),
                      onTap: _hasAnyArt ? _clear : null,
                    ),
                    if (widget.colored != null) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onPanDown: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _peeking = true);
                        },
                        onPanEnd: (_) => setState(() => _peeking = false),
                        onPanCancel: () => setState(() => _peeking = false),
                        child: _MiniActionPill(
                          icon: Icons.visibility_rounded,
                          color: _peeking
                              ? const Color(0xFFE45C8A)
                              : const Color(0xFF7C4DFF),
                          onTap: () {},
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Pressable(
                      onTap: _complete,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1F7A54), Color(0xFF2FA86E)],
                          ),
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1F7A54)
                                  .withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              copy.t('انتهيت!', 'Done!'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Main Drawing / Coloring Canvas
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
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
                              border: Border.all(color: Colors.white, width: 5),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x202A1E3C),
                                  blurRadius: 24,
                                  offset: Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(23),
                              child: InteractiveViewer(
                                transformationController: _transform,
                                minScale: 1,
                                maxScale: 4,
                                panEnabled: _tool == _StudioTool.zoom,
                                scaleEnabled: _tool == _StudioTool.zoom,
                                child: RepaintBoundary(
                                  key: _artKey,
                                  child: SizedBox(
                                    width: frame.width,
                                    height: frame.height,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        const ColoredBox(color: Colors.white),
                                        if (!widget.blankCanvas &&
                                            widget.image != null)
                                          Image(
                                            image: widget.image!,
                                            fit: BoxFit.fill,
                                            gaplessPlayback: true,
                                          ),
                                        if (!widget.blankCanvas &&
                                            !widget.lineArt)
                                          const ColoredBox(
                                            color: Color(0x55FFFFFF),
                                          ),
                                        if (_overlay != null)
                                          RawImage(
                                            image: _overlay,
                                            fit: BoxFit.fill,
                                            filterQuality: FilterQuality.medium,
                                          ),
                                        // Freehand brush + rainbow strokes
                                        CustomPaint(
                                          painter: _FreehandPainter(
                                            strokes: [
                                              ..._strokes,
                                              if (_activeStroke != null)
                                                _activeStroke!,
                                            ],
                                          ),
                                        ),
                                        // Cute stamps
                                        for (final st in _stamps)
                                          Positioned(
                                            left:
                                                st.normPos.dx * frame.width -
                                                st.size / 2,
                                            top:
                                                st.normPos.dy * frame.height -
                                                st.size / 2,
                                            child: IgnorePointer(
                                              child: Text(
                                                st.emoji,
                                                style: TextStyle(
                                                  fontSize: st.size,
                                                  height: 1,
                                                ),
                                              ),
                                            ),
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
                                              style: const TextStyle(
                                                color: Color(0xFF2B2440),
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
                                        if (ready &&
                                            !_peeking &&
                                            _tool != _StudioTool.zoom)
                                          Listener(
                                            behavior: HitTestBehavior.opaque,
                                            onPointerDown: (e) =>
                                                _onPointerDown(
                                                  e.localPosition,
                                                  frame.size,
                                                ),
                                            onPointerMove: (e) =>
                                                _onPointerMove(
                                                  e.localPosition,
                                                  frame.size,
                                                ),
                                            onPointerUp: (_) => _onPointerUp(),
                                            onPointerCancel: (_) =>
                                                _onPointerUp(),
                                          ),
                                      ],
                                    ),
                                  ),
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

              // Tool Dock + Sub-options (Brush Sizes or Stamps)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                decoration: BoxDecoration(
                  color: isDarkOf(context)
                      ? const Color(0xEE221D2E)
                      : Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(26),
                  border: isDarkOf(context)
                      ? Border.all(color: hairlineOf(context))
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: isDarkOf(context)
                          ? const Color(0x48000000)
                          : const Color(0x162A1E3C),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Tool buttons row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        if (!widget.blankCanvas)
                          _StudioToolBtn(
                            icon: Icons.format_color_fill_rounded,
                            label: copy.t('دلو', 'Fill'),
                            selected: _tool == _StudioTool.bucket,
                            accent: const Color(0xFF7C4DFF),
                            onTap: () =>
                                setState(() => _tool = _StudioTool.bucket),
                          ),
                        _StudioToolBtn(
                          icon: Icons.brush_rounded,
                          label: copy.t('فرشاة', 'Brush'),
                          selected: _tool == _StudioTool.brush,
                          accent: const Color(0xFFE45C8A),
                          onTap: () =>
                              setState(() => _tool = _StudioTool.brush),
                        ),
                        _StudioToolBtn(
                          icon: Icons.auto_awesome_rounded,
                          label: copy.t('سحري', 'Magic'),
                          selected: _tool == _StudioTool.rainbow,
                          accent: const Color(0xFFFF8C42),
                          onTap: () =>
                              setState(() => _tool = _StudioTool.rainbow),
                        ),
                        _StudioToolBtn(
                          icon: Icons.star_rounded,
                          label: copy.t('أختام', 'Stamps'),
                          selected: _tool == _StudioTool.stamp,
                          accent: const Color(0xFFE09A00),
                          onTap: () =>
                              setState(() => _tool = _StudioTool.stamp),
                        ),
                        _StudioToolBtn(
                          icon: Icons.cleaning_services_rounded,
                          label: copy.t('ممحاة', 'Erase'),
                          selected: _tool == _StudioTool.eraser,
                          accent: const Color(0xFF4C9DFF),
                          onTap: () =>
                              setState(() => _tool = _StudioTool.eraser),
                        ),
                        _StudioToolBtn(
                          icon: _tool == _StudioTool.zoom
                              ? Icons.zoom_out_map_rounded
                              : Icons.zoom_in_rounded,
                          label: copy.t('تكبير', 'Zoom'),
                          selected: _tool == _StudioTool.zoom,
                          accent: const Color(0xFF2AA86B),
                          onTap: () {
                            if (_tool == _StudioTool.zoom) {
                              _transform.value = Matrix4.identity();
                              setState(
                                () => _tool = widget.blankCanvas
                                    ? _StudioTool.brush
                                    : _StudioTool.bucket,
                              );
                            } else {
                              setState(() => _tool = _StudioTool.zoom);
                            }
                          },
                        ),
                      ],
                    ),

                    // Sub-bar: Stamp picker OR Brush sizes
                    if (_tool == _StudioTool.stamp) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          for (final st in kidColoringStamps)
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedStamp = st);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 42,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: _selectedStamp == st
                                      ? (isDarkOf(context)
                                            ? const Color(0x33F59E0B)
                                            : const Color(0xFFFFF1C9))
                                      : (isDarkOf(context)
                                            ? const Color(0xFF2D273E)
                                            : const Color(0xFFF6F5FA)),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _selectedStamp == st
                                        ? const Color(0xFFE09A00)
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  st,
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ] else if (_tool == _StudioTool.brush ||
                        _tool == _StudioTool.rainbow ||
                        _tool == _StudioTool.eraser) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final sz in const [5.0, 11.0, 20.0]) ...[
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _brushSize = sz);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 38,
                                height: 32,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _brushSize == sz
                                      ? (isDarkOf(context)
                                            ? const Color(0x337C4DFF)
                                            : const Color(0xFFEDE7FF))
                                      : (isDarkOf(context)
                                            ? const Color(0xFF2D273E)
                                            : const Color(0xFFF6F5FA)),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _brushSize == sz
                                        ? const Color(0xFF7C4DFF)
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Container(
                                  width: sz * 0.85 + 4,
                                  height: sz * 0.85 + 4,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _tool == _StudioTool.eraser
                                        ? const Color(0xFF4C9DFF)
                                        : _color,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],

                    const SizedBox(height: 6),

                    // Playful Crayon Palette
                    CrayonPaletteBar(
                      selected: _color,
                      onSelect: (c) {
                        setState(() {
                          _color = c;
                          if (_tool == _StudioTool.eraser ||
                              _tool == _StudioTool.zoom) {
                            _tool = widget.blankCanvas
                                ? _StudioTool.brush
                                : _StudioTool.bucket;
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreehandPainter extends CustomPainter {
  const _FreehandPainter({required this.strokes});

  final List<_FreeStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final segPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dotPaint = Paint();
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      if (s.points.length == 1) {
        final pt = Offset(
          s.points.first.dx * size.width,
          s.points.first.dy * size.height,
        );
        dotPaint.color = s.colors.first;
        canvas.drawCircle(pt, s.width / 2, dotPaint);
        continue;
      }
      segPaint.strokeWidth = s.width;
      for (var i = 0; i < s.points.length - 1; i++) {
        final p1 = Offset(
          s.points[i].dx * size.width,
          s.points[i].dy * size.height,
        );
        final p2 = Offset(
          s.points[i + 1].dx * size.width,
          s.points[i + 1].dy * size.height,
        );
        segPaint.color = s.colors[i];
        canvas.drawLine(p1, p2, segPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FreehandPainter old) => true;
}

class _GlossyCircleBtn extends StatelessWidget {
  const _GlossyCircleBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.22)!, color],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.32),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _MiniActionPill extends StatelessWidget {
  const _MiniActionPill({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isDarkOf(context) ? const Color(0xFF282236) : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: color.withValues(alpha: isDarkOf(context) ? 0.5 : 0.35),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isDarkOf(context)
                    ? const Color(0x38000000)
                    : const Color(0x14000000),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }
}

class _StudioToolBtn extends StatelessWidget {
  const _StudioToolBtn({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? accent
              : (dark ? const Color(0xFF2D273E) : const Color(0xFFF5F4FA)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: selected
                  ? Colors.white
                  : (dark ? inkOf(context) : const Color(0xFF443C58)),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: selected
                    ? Colors.white
                    : (dark ? inkOf(context) : const Color(0xFF443C58)),
              ),
            ),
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
  final rgb = await Isolate.run(
    () => _downsampleCoverRgba(src, srcW, srcH, dstW, dstH, lineArt),
  );
  return _Plate(width: dstW, height: dstH, rgb: rgb, lineArt: lineArt);
}

Uint8List _downsampleCoverRgba(
  Uint8List src,
  int srcW,
  int srcH,
  int dstW,
  int dstH,
  bool lineArt,
) {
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
  return rgb;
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
