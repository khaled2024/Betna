import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../../coloring/data/coloring_models.dart';
import '../../../coloring/logic/coloring_store.dart';
import '../data/puzzle_game.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Tap pieces back into the picture. Four big pieces, then six.
class PuzzleGameScreen extends ConsumerStatefulWidget {
  const PuzzleGameScreen({super.key, this.seed});

  /// Fixed shuffle for tests. Null deals a new board every time.
  final int? seed;

  @override
  ConsumerState<PuzzleGameScreen> createState() => _PuzzleGameScreenState();
}

class _PuzzleGameScreenState extends ConsumerState<PuzzleGameScreen> {
  late PuzzleBoard _board;
  ColoringArt? _coloring;
  var _round = 0;
  var _salt = 0;
  var _useColoring = false;
  int? _pickedLoose;
  int? _pickedSlot;

  @override
  void initState() {
    super.initState();
    _coloring = _savedColoring();
    _board = _deal(0);
  }

  PuzzleShape get _shape => puzzleRoundShapes[_round];

  ColoringArt? get _art => _useColoring ? _coloring : null;

  PuzzleBoard _deal(int round) {
    final shape = puzzleRoundShapes[round];
    final base = widget.seed ?? DateTime.now().microsecondsSinceEpoch;
    return PuzzleBoard.shuffled(
      columns: shape.columns,
      rows: shape.rows,
      random: Random(base + _salt * 31 + round * 7),
    );
  }

  void _tapLoose(int piece) {
    if (_board.solved) return;
    setState(() {
      _pickedSlot = null;
      _pickedLoose = _pickedLoose == piece ? null : piece;
    });
  }

  void _tapSlot(int slot) {
    if (_board.solved) return;
    final loose = _pickedLoose;
    final from = _pickedSlot;
    final occupant = _board.pieceAt(slot);

    if (loose != null) {
      if (occupant != null) return;
      final next = _board.place(loose, slot);
      if (identical(next, _board)) return;
      _commit(next);
      return;
    }

    if (from == null) {
      if (occupant == null) return;
      setState(() => _pickedSlot = slot);
      return;
    }
    if (from == slot) {
      setState(() => _pickedSlot = null);
      return;
    }

    final next = occupant == null
        ? _board.move(from, slot)
        : _board.swap(from, slot);
    if (identical(next, _board)) return;
    _commit(next);
  }

  void _commit(PuzzleBoard next) {
    final wasSolved = _board.solved;
    setState(() {
      _board = next;
      _pickedLoose = null;
      _pickedSlot = null;
    });
    if (wasSolved || !next.solved || !mounted) return;
    HapticFeedback.mediumImpact();
    showGameToast(
      context,
      emoji: '🎉',
      message: ref.read(appCopyProvider).t('برافو!', 'Great!'),
    );
  }

  void _again() {
    setState(() {
      _salt++;
      _pickedLoose = null;
      _pickedSlot = null;
      _board = _deal(_round);
    });
  }

  void _nextRound() {
    if (_round >= puzzleRoundShapes.length - 1) return;
    setState(() {
      _round++;
      _pickedLoose = null;
      _pickedSlot = null;
      _board = _deal(_round);
    });
  }

  String _prompt(AppCopy copy) {
    if (_board.solved) return copy.t('الصورة رجعت', 'The picture is back');
    final count = _round == 0
        ? copy.t('٤ قطع كبيرة', '4 big pieces')
        : copy.t('٦ قطع', '6 pieces');
    final how = _board.loose.isEmpty && !_board.slots.contains(null)
        ? copy.t('دوس قطعتين عشان تبدّلهم', 'Tap two pieces to swap')
        : copy.t(
            'دوس قطعة وبعدين المكان الفاضي',
            'Tap a piece, then the empty spot',
          );
    return '$count. $how';
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final solved = _board.solved;
    final last = _round >= puzzleRoundShapes.length - 1;
    final armed = _pickedLoose != null || _pickedSlot != null;

    return KidsPlayFrame(
      title: copy.t('البازل', 'Puzzle'),
      world: GameWorld.royal,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = min(constraints.maxWidth, 640.0);
          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: Column(
                children: [
                  KidsRoundDots(
                    filled: _round + (solved ? 1 : 0),
                    total: puzzleRoundShapes.length,
                    color: const Color(0xFFE07A3D),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: ArcadePromptPill(
                      emoji: solved ? '🎉' : '🧩',
                      text: _prompt(copy),
                      accent: const Color(0xFFE07A3D),
                    ),
                  ),
                  if (_coloring != null) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _PictureChip(
                              label: copy.t('الحديقة', 'Garden'),
                              selected: !_useColoring,
                              accent: accent,
                              onTap: () => setState(() => _useColoring = false),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PictureChip(
                              label: copy.t('رسمتي', 'My drawing'),
                              selected: _useColoring,
                              accent: accent,
                              onTap: () => setState(() => _useColoring = true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, space) {
                        final showGoal = space.maxHeight >= 200;
                        final loose = _board.loose;
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                          child: Column(
                            children: [
                              if (showGoal) ...[
                                SizedBox(
                                  height: 72,
                                  child: _Goal(
                                    label: copy.t(
                                      'الصورة كاملة',
                                      'The whole picture',
                                    ),
                                    columns: _shape.columns,
                                    rows: _shape.rows,
                                    art: _art,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              Expanded(
                                flex: _shape.rows * 3,
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: _slotGrid(accent, armed, solved),
                                ),
                              ),
                              if (loose.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Expanded(
                                  flex: _trayRows(loose.length) * 2,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: _looseGrid(accent, solved),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (solved)
                    KidsWinBar(
                      accent: accent,
                      onAgain: _again,
                      onNext: last ? null : _nextRound,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _slotGrid(Color accent, bool armed, bool solved) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: _grid(
        columns: _shape.columns,
        rows: _shape.rows,
        gap: 12,
        item: (index) {
          final piece = _board.pieceAt(index);
          final selected = _pickedSlot == index;
          final hint = armed && piece == null && !selected;
          return _Tile(
            key: Key('puzzle-slot-$index'),
            size: 148,
            accent: accent,
            selected: selected || hint,
            onTap: solved ? null : () => _tapSlot(index),
            child: _PieceFace(
              columns: _shape.columns,
              rows: _shape.rows,
              piece: piece ?? index,
              art: _art,
              ghost: piece == null,
            ),
          );
        },
      ),
    );
  }

  Widget _looseGrid(Color accent, bool solved) {
    final loose = _board.loose;
    final columns = _trayColumns(loose.length);
    final rows = _trayRows(loose.length);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: _grid(
        columns: columns,
        rows: rows,
        gap: 12,
        item: (index) {
          if (index >= loose.length) {
            return const SizedBox(width: 132, height: 132);
          }
          final piece = loose[index];
          return _Tile(
            key: Key('puzzle-loose-$piece'),
            size: 132,
            accent: accent,
            selected: _pickedLoose == piece,
            lifted: true,
            onTap: solved ? null : () => _tapLoose(piece),
            child: _PieceFace(
              columns: _shape.columns,
              rows: _shape.rows,
              piece: piece,
              art: _art,
            ),
          );
        },
      ),
    );
  }
}

int _trayColumns(int count) {
  if (count <= 1) return 1;
  if (count <= 4) return count;
  return 3;
}

int _trayRows(int count) {
  if (count <= 0) return 1;
  return (count / _trayColumns(count)).ceil();
}

Widget _grid({
  required int columns,
  required int rows,
  required double gap,
  required Widget Function(int index) item,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var row = 0; row < rows; row++) ...[
        if (row > 0) SizedBox(height: gap),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) SizedBox(width: gap),
              item(row * columns + column),
            ],
          ],
        ),
      ],
    ],
  );
}

class _Goal extends StatelessWidget {
  const _Goal({
    required this.label,
    required this.columns,
    required this.rows,
    required this.art,
  });

  final String label;
  final int columns;
  final int rows;
  final ColoringArt? art;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Semantics(
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF272138) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: dark ? const Color(0xFF5A4870) : const Color(0xFFFFD7B0),
            width: 2.2,
          ),
          boxShadow: [
            BoxShadow(
              color: dark
                  ? const Color(0x40000000)
                  : const Color(0x16000000),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: _grid(
                columns: columns,
                rows: rows,
                gap: 2,
                item: (index) => SizedBox(
                  width: 48,
                  height: 48,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: _PieceFace(
                      columns: columns,
                      rows: rows,
                      piece: index,
                      art: art,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.size,
    required this.accent,
    required this.selected,
    required this.onTap,
    required this.child,
    this.lifted = false,
  });

  final double size;
  final Color accent;
  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected && lifted ? 1.06 : 1,
        duration: Duration(milliseconds: reduce ? 0 : 160),
        child: AnimatedContainer(
          duration: Duration(milliseconds: reduce ? 0 : 160),
          width: size,
          height: size,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF28223A) : const Color(0xFFFFF6EA),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: selected
                  ? accent
                  : (dark
                        ? const Color(0xFF4B4068)
                        : const Color(0xFFFFD0A8)),
              width: selected ? 4 : 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? Color.lerp(accent, Colors.black, 0.3)!
                    : (dark
                          ? const Color(0xFF130F1E)
                          : const Color(0xFFE5BE96)),
                blurRadius: 0,
                offset: Offset(0, lifted ? 5 : 3),
              ),
              if (lifted || selected)
                BoxShadow(
                  color: selected
                      ? accent.withValues(alpha: 0.34)
                      : const Color(0x1E2A1E3C),
                  blurRadius: selected ? 16 : 10,
                  offset: const Offset(0, 8),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PictureChip extends StatelessWidget {
  const _PictureChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? accent : cardColorOf(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? accent
                : (dark ? const Color(0xFF4B4068) : const Color(0xFFFFD0A8)),
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? Colors.white : inkOf(context),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _PieceFace extends StatelessWidget {
  const _PieceFace({
    required this.columns,
    required this.rows,
    required this.piece,
    required this.art,
    this.ghost = false,
  });

  final int columns;
  final int rows;
  final int piece;
  final ColoringArt? art;
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final painter = art == null
        ? _ScenePainter(columns: columns, rows: rows, index: piece)
        : _ColoringSlicePainter(
            art: art!,
            columns: columns,
            rows: rows,
            index: piece,
          );
    return Opacity(
      opacity: ghost ? 0.38 : 1,
      child: ColoredBox(
        color: const Color(0xFFFFF6EA),
        child: CustomPaint(painter: painter, child: const SizedBox.expand()),
      ),
    );
  }
}

ColoringArt? _savedColoring() {
  try {
    for (final entry in ColoringStore.listEntries()) {
      final art = _usableColoring(entry.lastEdit);
      if (art != null) return art;
      if (entry.versions.isEmpty) continue;
      final saved = _usableColoring(entry.versions.last.art);
      if (saved != null) return saved;
    }
  } on Object {
    return null;
  }
  return null;
}

ColoringArt? _usableColoring(ColoringArt? art) {
  if (art == null || art.isEmpty) return null;
  if (art.width < 2 || art.height < 2) return null;
  if (art.width > 800 || art.height > 1600) return null;
  if (art.paint.length != art.width * art.height) return null;
  return art;
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({
    required this.columns,
    required this.rows,
    required this.index,
  });

  final int columns;
  final int rows;
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final column = index % columns;
    final row = index ~/ columns;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(-column * size.width, -row * size.height);
    _drawPuzzleScene(
      canvas,
      Size(size.width * columns, size.height * rows),
      columns,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) =>
      oldDelegate.columns != columns ||
      oldDelegate.rows != rows ||
      oldDelegate.index != index;
}

void _drawPuzzleScene(Canvas canvas, Size size, int columns) {
  final sky = Rect.fromLTWH(0, 0, size.width, size.height * 0.5);
  final ground = Rect.fromLTWH(
    0,
    size.height * 0.5,
    size.width,
    size.height * 0.5,
  );
  canvas.drawRect(
    sky,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF79C6FF), Color(0xFFD7F2FF)],
      ).createShader(sky),
  );
  canvas.drawRect(
    ground,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFB6E7A0), Color(0xFF67B85C)],
      ).createShader(ground),
  );

  final cell = size.width / columns;
  if (columns <= 2) {
    _sun(canvas, _cellCenter(0, 0, size, columns), cell);
    _cloud(canvas, _cellCenter(1, 0, size, columns), cell);
    _tree(canvas, _cellCenter(0, 1, size, columns), cell);
    _house(canvas, _cellCenter(1, 1, size, columns), cell);
    return;
  }
  _sun(canvas, _cellCenter(0, 0, size, columns), cell);
  _cloud(canvas, _cellCenter(1, 0, size, columns), cell);
  _rainbow(canvas, _cellCenter(2, 0, size, columns), cell);
  _tree(canvas, _cellCenter(0, 1, size, columns), cell);
  _flowerBed(canvas, _cellCenter(1, 1, size, columns), cell);
  _house(canvas, _cellCenter(2, 1, size, columns), cell);
}

Offset _cellCenter(int column, int row, Size size, int columns) {
  final cellW = size.width / columns;
  final cellH = size.height / 2;
  return Offset(cellW * (column + 0.5), cellH * (row + 0.5));
}

void _sun(Canvas canvas, Offset center, double cell) {
  final radius = cell * 0.2;
  final ray = Paint()
    ..color = const Color(0xFFFFD15C)
    ..strokeWidth = radius * 0.18
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 8; i++) {
    final angle = i * pi / 4;
    final dir = Offset(cos(angle), sin(angle));
    canvas.drawLine(
      center + dir * radius * 1.2,
      center + dir * radius * 1.65,
      ray,
    );
  }
  canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFFFE08A));
  canvas.drawCircle(
    center,
    radius * 0.86,
    Paint()..color = const Color(0xFFFFD15C),
  );
  final eye = Paint()..color = const Color(0xFF6A4A32);
  canvas.drawCircle(
    center + Offset(-radius * 0.28, -radius * 0.08),
    radius * 0.09,
    eye,
  );
  canvas.drawCircle(
    center + Offset(radius * 0.28, -radius * 0.08),
    radius * 0.09,
    eye,
  );
  canvas.drawArc(
    Rect.fromCircle(
      center: center + Offset(0, radius * 0.12),
      radius: radius * 0.36,
    ),
    0.2,
    pi - 0.4,
    false,
    Paint()
      ..color = const Color(0xFF6A4A32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.08
      ..strokeCap = StrokeCap.round,
  );
}

void _cloud(Canvas canvas, Offset center, double cell) {
  final paint = Paint()..color = Colors.white;
  canvas.drawCircle(center + Offset(0, cell * 0.02), cell * 0.14, paint);
  canvas.drawCircle(
    center + Offset(-cell * 0.14, cell * 0.06),
    cell * 0.1,
    paint,
  );
  canvas.drawCircle(
    center + Offset(cell * 0.14, cell * 0.06),
    cell * 0.11,
    paint,
  );
}

void _tree(Canvas canvas, Offset center, double cell) {
  final trunk = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: center + Offset(0, cell * 0.16),
      width: cell * 0.12,
      height: cell * 0.28,
    ),
    Radius.circular(cell * 0.04),
  );
  canvas.drawRRect(trunk, Paint()..color = const Color(0xFF8D5A3C));
  final canopy = center + Offset(0, -cell * 0.08);
  canvas.drawCircle(
    canopy,
    cell * 0.2,
    Paint()..color = const Color(0xFF2F8F4E),
  );
  canvas.drawCircle(
    canopy + Offset(-cell * 0.12, cell * 0.04),
    cell * 0.13,
    Paint()..color = const Color(0xFF3EAD62),
  );
  canvas.drawCircle(
    canopy + Offset(cell * 0.12, cell * 0.02),
    cell * 0.12,
    Paint()..color = const Color(0xFF67C57A),
  );
}

void _house(Canvas canvas, Offset center, double cell) {
  final body = Rect.fromCenter(
    center: center + Offset(0, cell * 0.08),
    width: cell * 0.46,
    height: cell * 0.36,
  );
  final roof = Path()
    ..moveTo(body.left - cell * 0.04, body.top)
    ..lineTo(body.center.dx, body.top - cell * 0.2)
    ..lineTo(body.right + cell * 0.04, body.top)
    ..close();
  canvas.drawPath(roof, Paint()..color = const Color(0xFFE15B5B));
  canvas.drawRRect(
    RRect.fromRectAndRadius(body, Radius.circular(cell * 0.03)),
    Paint()..color = const Color(0xFFFFC48A),
  );
  final door = Rect.fromCenter(
    center: Offset(body.center.dx, body.bottom - body.height * 0.28),
    width: body.width * 0.28,
    height: body.height * 0.5,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(door, Radius.circular(door.width * 0.25)),
    Paint()..color = const Color(0xFF8D5A3C),
  );
  canvas.drawCircle(
    door.center + Offset(door.width * 0.22, 0),
    cell * 0.015,
    Paint()..color = const Color(0xFFFFE08A),
  );
  final window = Rect.fromCenter(
    center: Offset(body.center.dx, body.top + body.height * 0.32),
    width: body.width * 0.32,
    height: body.width * 0.32,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(window, Radius.circular(cell * 0.02)),
    Paint()..color = const Color(0xFFBEE7FF),
  );
}

void _rainbow(Canvas canvas, Offset center, double cell) {
  const colors = [Color(0xFFE45C5C), Color(0xFFFFC857), Color(0xFF3EAD62)];
  final base = center + Offset(0, cell * 0.12);
  for (var i = 0; i < colors.length; i++) {
    canvas.drawArc(
      Rect.fromCircle(center: base, radius: cell * 0.26 - i * cell * 0.05),
      pi,
      -pi,
      false,
      Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.035
        ..strokeCap = StrokeCap.round,
    );
  }
}

void _flowerBed(Canvas canvas, Offset center, double cell) {
  _flower(
    canvas,
    center + Offset(-cell * 0.16, cell * 0.06),
    cell * 0.11,
    const Color(0xFFFF8FB8),
  );
  _flower(
    canvas,
    center + Offset(0, -cell * 0.02),
    cell * 0.13,
    const Color(0xFFFFD15C),
  );
  _flower(
    canvas,
    center + Offset(cell * 0.16, cell * 0.06),
    cell * 0.11,
    const Color(0xFFB388FF),
  );
}

void _flower(Canvas canvas, Offset center, double radius, Color color) {
  canvas.drawLine(
    center,
    center + Offset(0, radius * 1.15),
    Paint()
      ..color = const Color(0xFF2F7D32)
      ..strokeWidth = radius * 0.18
      ..strokeCap = StrokeCap.round,
  );
  for (var i = 0; i < 5; i++) {
    final angle = -pi / 2 + i * 2 * pi / 5;
    canvas.drawCircle(
      center + Offset(cos(angle), sin(angle)) * radius * 0.62,
      radius * 0.42,
      Paint()..color = color,
    );
  }
  canvas.drawCircle(
    center,
    radius * 0.28,
    Paint()..color = const Color(0xFFFFF6EA),
  );
}

class _ColoringSlicePainter extends CustomPainter {
  const _ColoringSlicePainter({
    required this.art,
    required this.columns,
    required this.rows,
    required this.index,
  });

  final ColoringArt art;
  final int columns;
  final int rows;
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final column = index % columns;
    final row = index ~/ columns;
    final x0 = (art.width * column / columns).floor();
    var x1 = (art.width * (column + 1) / columns).ceil();
    final y0 = (art.height * row / rows).floor();
    var y1 = (art.height * (row + 1) / rows).ceil();
    if (x1 <= x0) x1 = min(art.width, x0 + 1);
    if (y1 <= y0) y1 = min(art.height, y0 + 1);
    if (x0 >= art.width || y0 >= art.height) return;
    final regionW = max(1, x1 - x0);
    final regionH = max(1, y1 - y0);
    final stepsX = min(regionW, 32);
    final stepsY = min(regionH, 32);
    final cellW = size.width / stepsX;
    final cellH = size.height / stepsY;
    final fill = Paint();
    for (var sy = 0; sy < stepsY; sy++) {
      final py = min(art.height - 1, y0 + (sy * regionH ~/ stepsY));
      for (var sx = 0; sx < stepsX; sx++) {
        final px = min(art.width - 1, x0 + (sx * regionW ~/ stepsX));
        final argb = art.paint[py * art.width + px];
        if (argb == 0) continue;
        fill.color = Color(argb);
        canvas.drawRect(
          Rect.fromLTWH(sx * cellW, sy * cellH, cellW + 0.6, cellH + 0.6),
          fill,
        );
      }
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / regionW, size.height / regionH);
    canvas.translate(-x0.toDouble(), -y0.toDouble());
    for (final stroke in art.strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = Color(stroke.color)
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, stroke.width / 2, paint);
        continue;
      }
      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (final point in stroke.points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint..style = PaintingStyle.stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ColoringSlicePainter oldDelegate) =>
      oldDelegate.art != art ||
      oldDelegate.columns != columns ||
      oldDelegate.rows != rows ||
      oldDelegate.index != index;
}
