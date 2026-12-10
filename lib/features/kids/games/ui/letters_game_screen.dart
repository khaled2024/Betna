import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/letters_game.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Slow tracing. One huge letter, no clock and no fail state.
class LettersGameScreen extends ConsumerWidget {
  const LettersGameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    return KidsPlayFrame(
      title: copy.t('الحروف', 'Letters'),
      child: const _LetterTracePlay(),
    );
  }
}

class _LetterTracePlay extends ConsumerStatefulWidget {
  const _LetterTracePlay();

  @override
  ConsumerState<_LetterTracePlay> createState() => _LetterTracePlayState();
}

class _LetterTracePlayState extends ConsumerState<_LetterTracePlay> {
  final List<List<LetterGuidePoint>> _ink = [];
  Timer? _advance;
  var _index = 0;
  var _mark = 0;
  var _holding = false;
  var _ignorePointer = false;
  int? _pointer;

  TraceLetter get _letter => traceLetterAt(_index);

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  void _down(PointerDownEvent event, Size size) {
    if (_holding || _ignorePointer || _pointer != null) return;
    _pointer = event.pointer;
    _add(_point(event.localPosition, size), fresh: true);
  }

  void _move(PointerMoveEvent event, Size size) {
    if (_holding || _ignorePointer || event.pointer != _pointer) return;
    _add(_point(event.localPosition, size), fresh: false);
  }

  void _up(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _ignorePointer = false;
  }

  LetterGuidePoint _point(Offset local, Size size) {
    final x = size.width == 0 ? 0.0 : local.dx / size.width;
    final y = size.height == 0 ? 0.0 : local.dy / size.height;
    return LetterGuidePoint(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
  }

  void _add(LetterGuidePoint point, {required bool fresh}) {
    if (!fresh && _ink.isNotEmpty && _ink.last.isNotEmpty) {
      final last = _ink.last.last;
      final dx = point.x - last.x;
      final dy = point.y - last.y;
      if (dx * dx + dy * dy < 0.000064) return;
    }
    final stroke = fresh || _ink.isEmpty
        ? <LetterGuidePoint>[point]
        : traceSegment(from: _ink.last.last, to: point);
    if (!fresh && stroke.isEmpty) return;
    setState(() {
      if (fresh || _ink.isEmpty) {
        _ink.add(stroke);
      } else {
        _ink.last.addAll(stroke);
      }
      _mark++;
    });
    if (letterTraceComplete(guide: _letter.guide, finger: _samples())) {
      _finish();
    }
  }

  List<LetterGuidePoint> _samples() => [for (final stroke in _ink) ...stroke];

  void _finish() {
    if (_holding) return;
    _ignorePointer = true;
    final glyph = _letter.glyph;
    final copy = ref.read(appCopyProvider);
    setState(() => _holding = true);
    HapticFeedback.mediumImpact();
    showGameToast(
      context,
      emoji: '🎉',
      message: copy.t('يا سلام $glyph', 'Lovely $glyph'),
    );
    _advance?.cancel();
    _advance = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _index++;
        _ink.clear();
        _holding = false;
        _mark++;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final extra = traceLetterIsExtra(_index);
    final prompt = extra
        ? copy.t('كمان ${_letter.nameAr}', 'Another ${_letter.nameEn}')
        : copy.t('ارسم ${_letter.nameAr}', 'Trace ${_letter.nameEn}');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            prompt,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF5C6B82),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        KidsRoundDots(
          filled: traceRoundFilled(_index),
          total: traceRoundTotal(_index),
          color: accent,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: KidsStage(
              padding: const EdgeInsets.all(8),
              color: const Color(0xFFF7FBFF),
              borderColor: const Color(0xFFD5E6F8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final height = constraints.maxHeight;
                  if (width < 8 || height < 8) return const SizedBox.shrink();
                  final side = width < height ? width : height;
                  return Center(
                    child: SizedBox(
                      key: const Key('letter-trace-pad'),
                      width: side,
                      height: side,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) =>
                            _down(event, Size(side, side)),
                        onPointerMove: (event) =>
                            _move(event, Size(side, side)),
                        onPointerUp: _up,
                        onPointerCancel: _up,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _LetterTracePainter(
                              letter: _letter,
                              ink: _ink,
                              accent: accent,
                              mark: _mark,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LetterTracePainter extends CustomPainter {
  const _LetterTracePainter({
    required this.letter,
    required this.ink,
    required this.accent,
    required this.mark,
  });

  final TraceLetter letter;
  final List<List<LetterGuidePoint>> ink;
  final Color accent;
  final int mark;

  Offset _at(LetterGuidePoint point, Size size) =>
      Offset(point.x * size.width, point.y * size.height);

  @override
  void paint(Canvas canvas, Size size) {
    final guideWidth = size.shortestSide * 0.1;
    final guidePaint = Paint()
      ..color = const Color(0xFFD7E6F8)
      ..strokeWidth = guideWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()..color = const Color(0xFF8FB0D0);
    final inkPaint = Paint()
      ..color = accent
      ..strokeWidth = guideWidth * 0.62
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final glowPaint = Paint()
      ..color = accent.withValues(alpha: 0.28)
      ..strokeWidth = guideWidth * 0.95
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in letter.strokes) {
      if (stroke.points.isEmpty) continue;
      if (stroke.dot) {
        canvas.drawCircle(
          _at(stroke.points.first, size),
          guideWidth * 0.42,
          dotPaint,
        );
        continue;
      }
      canvas.drawPath(_path(stroke.points, size), guidePaint);
      final step = stroke.points.length < 8 ? 1 : stroke.points.length ~/ 8;
      for (var i = 0; i < stroke.points.length; i += step) {
        canvas.drawCircle(
          _at(stroke.points[i], size),
          guideWidth * 0.16,
          dotPaint,
        );
      }
    }

    final body = letter.strokes.where((stroke) => stroke.points.isNotEmpty);
    if (body.isNotEmpty) {
      canvas.drawCircle(
        _at(body.first.points.first, size),
        guideWidth * 0.34,
        Paint()..color = const Color(0xFFFFC857),
      );
    }

    for (final stroke in ink) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          _at(stroke.first, size),
          guideWidth * 0.31,
          Paint()..color = accent,
        );
        continue;
      }
      final path = _path(stroke, size);
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, inkPaint);
    }
  }

  Path _path(List<LetterGuidePoint> points, Size size) {
    final path = Path();
    final first = _at(points.first, size);
    path.moveTo(first.dx, first.dy);
    for (final point in points.skip(1)) {
      final offset = _at(point, size);
      path.lineTo(offset.dx, offset.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant _LetterTracePainter oldDelegate) =>
      oldDelegate.mark != mark ||
      oldDelegate.letter != letter ||
      oldDelegate.accent != accent;
}
