import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/fancy.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'kids_play_frame.dart';

/// Pipe shape types: straight (Top-Bottom), corner (Top-Right), tee (Top-Right-Bottom).
enum _PipeType { straight, corner, tee, empty }

class _PipeCell {
  _PipeCell({required this.type, this.rot = 0});

  final _PipeType type;
  int rot; // 0, 1, 2, 3 (x90 deg clockwise)

  /// Open directions: 0=Top, 1=Right, 2=Bottom, 3=Left.
  Set<int> get openings {
    final base = switch (type) {
      _PipeType.straight => const [0, 2],
      _PipeType.corner => const [0, 1],
      _PipeType.tee => const [0, 1, 2],
      _PipeType.empty => const <int>[],
    };
    return {for (final d in base) (d + rot) % 4};
  }
}

class _PipeLevel {
  const _PipeLevel({required this.size, required this.grid});

  final int size;
  final List<List<_PipeType>> grid;
}

const _levels = <_PipeLevel>[
  // Level 1 (3x3 — friendly intro!)
  _PipeLevel(
    size: 3,
    grid: [
      [_PipeType.straight, _PipeType.corner, _PipeType.empty],
      [_PipeType.empty, _PipeType.straight, _PipeType.empty],
      [_PipeType.empty, _PipeType.corner, _PipeType.straight],
    ],
  ),
  // Level 2 (3x3 — zigzag garden)
  _PipeLevel(
    size: 3,
    grid: [
      [_PipeType.corner, _PipeType.straight, _PipeType.corner],
      [_PipeType.corner, _PipeType.straight, _PipeType.corner],
      [_PipeType.corner, _PipeType.straight, _PipeType.straight],
    ],
  ),
  // Level 3 (3x3 — fountain tee junction!)
  _PipeLevel(
    size: 3,
    grid: [
      [_PipeType.straight, _PipeType.tee, _PipeType.corner],
      [_PipeType.empty, _PipeType.straight, _PipeType.straight],
      [_PipeType.empty, _PipeType.corner, _PipeType.tee],
    ],
  ),
  // Level 4 (4x4 — winding garden steps)
  _PipeLevel(
    size: 4,
    grid: [
      [_PipeType.straight, _PipeType.corner, _PipeType.empty, _PipeType.empty],
      [_PipeType.empty, _PipeType.corner, _PipeType.corner, _PipeType.empty],
      [_PipeType.empty, _PipeType.empty, _PipeType.corner, _PipeType.corner],
      [_PipeType.empty, _PipeType.empty, _PipeType.empty, _PipeType.straight],
    ],
  ),
  // Level 5 (4x4 — oasis river)
  _PipeLevel(
    size: 4,
    grid: [
      [_PipeType.corner, _PipeType.empty, _PipeType.empty, _PipeType.empty],
      [_PipeType.corner, _PipeType.straight, _PipeType.corner, _PipeType.empty],
      [_PipeType.empty, _PipeType.empty, _PipeType.corner, _PipeType.corner],
      [_PipeType.empty, _PipeType.empty, _PipeType.empty, _PipeType.straight],
    ],
  ),
];

/// Rotating water pipe puzzle: tap pipes to rotate them until sparkling water
/// flows from the faucet to the thirsty flower!
class WaterPipesGameScreen extends ConsumerStatefulWidget {
  const WaterPipesGameScreen({super.key});

  @override
  ConsumerState<WaterPipesGameScreen> createState() =>
      _WaterPipesGameScreenState();
}

class _WaterPipesGameScreenState extends ConsumerState<WaterPipesGameScreen> {
  int _levelIdx = 0;
  int _moves = 0;
  late List<List<_PipeCell>> _cells;
  Set<(int, int)> _watered = {};
  bool _won = false;

  @override
  void initState() {
    super.initState();
    _loadLevel(0);
  }

  void _loadLevel(int idx) {
    final lvl = _levels[idx % _levels.length];
    final rng = math.Random(idx + 7);
    _levelIdx = idx % _levels.length;
    _moves = 0;
    _cells = [
      for (var r = 0; r < lvl.size; r++)
        [
          for (var c = 0; c < lvl.size; c++)
            _PipeCell(
              type: lvl.grid[r][c],
              rot: lvl.grid[r][c] == _PipeType.empty
                  ? 0
                  : (1 + rng.nextInt(3)) % 4,
            ),
        ],
    ];
    _won = false;
    _recomputeWater();
  }

  /// Runs BFS from top-left faucet (entering from Left=3 or Top=0) through connected pipes.
  void _recomputeWater() {
    final n = _cells.length;
    final visited = <(int, int)>{};
    final q = Queue<(int, int)>();

    final startOpen = _cells[0][0].openings;
    if (startOpen.contains(3) || startOpen.contains(0)) {
      visited.add((0, 0));
      q.add((0, 0));
    }

    const dr = [-1, 0, 1, 0];
    const dc = [0, 1, 0, -1];
    const opp = [2, 3, 0, 1];

    while (q.isNotEmpty) {
      final (r, c) = q.removeFirst();
      final opens = _cells[r][c].openings;
      for (final dir in opens) {
        final nr = r + dr[dir];
        final nc = c + dc[dir];
        if (nr < 0 || nc < 0 || nr >= n || nc >= n) continue;
        if (visited.contains((nr, nc))) continue;
        if (_cells[nr][nc].openings.contains(opp[dir])) {
          visited.add((nr, nc));
          q.add((nr, nc));
        }
      }
    }

    _watered = visited;
    final endCell = _cells[n - 1][n - 1];
    final reachedEnd =
        visited.contains((n - 1, n - 1)) &&
        (endCell.openings.contains(1) || endCell.openings.contains(2));
    if (reachedEnd && !_won) {
      _onWin();
    }
  }

  Future<void> _onWin() async {
    _won = true;
    HapticFeedback.heavyImpact();
    final copy = ref.read(appCopyProvider);
    showConfettiBurst(context);
    try {
      await ref
          .read(starsProvider.notifier)
          .give(copy.t('هيّا نسقي! 💧', 'Water the flower! 💧'));
    } catch (_) {}
    if (!mounted) return;
    showAppToast(
      context,
      copy.t(
        'الوردة اتفتّحت! كسبت نجمة 🌸⭐',
        'The flower bloomed! You earned a star 🌸⭐',
      ),
      celebrate: true,
    );
  }

  void _rotateCell(int r, int c) {
    if (_won || _cells[r][c].type == _PipeType.empty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _moves++;
      _cells[r][c].rot = _cells[r][c].rot + 1;
      _recomputeWater();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final n = _cells.length;
    final dark = isDarkOf(context);

    return KidsPlayFrame(
      title: copy.t('هيّا نسقي!', 'Water the Flower!'),
      world: GameWorld.ocean,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                KidsRoundDots(
                  filled: _levelIdx + (_won ? 1 : 0),
                  total: _levels.length,
                  color: const Color(0xFF0288D1),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0x330288D1)
                        : const Color(0xFFE0F4FF),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFF29B6F6).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    copy.t('حركات: $_moves', 'Moves: $_moves'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: dark
                          ? const Color(0xFF81D4FA)
                          : const Color(0xFF0277BD),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Header strip: Faucet -> Prompt -> Flower + Reset
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: cardColorOf(context).withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: dark
                      ? hairlineOf(context)
                      : const Color(0xFFB3E5FC),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: dark
                        ? const Color(0x38000000)
                        : const Color(0x140277BD),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Text('🚰', style: TextStyle(fontSize: 26)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      copy.t(
                        'لفّ المواسير عشان المية توصل للوردة! (مستوى ${_levelIdx + 1})',
                        'Tap pipes to bring water to the flower! (Lv ${_levelIdx + 1})',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: dark
                            ? const Color(0xFF8CE3F5)
                            : const Color(0xFF0F4C64),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedScale(
                    duration: const Duration(milliseconds: 350),
                    scale: _won ? 1.35 : 1.0,
                    child: Text(
                      _won ? '🌸' : '🌱',
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _loadLevel(_levelIdx));
                    },
                    tooltip: copy.t('إعادة المستوى', 'Reset level'),
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Garden Pipe Grid
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: dark
                            ? const [Color(0xFF122836), Color(0xFF10202C)]
                            : const [Color(0xFFC8F3E6), Color(0xFFB7E5FA)],
                      ),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: dark
                            ? const Color(0xFF285166)
                            : Colors.white,
                        width: dark ? 3 : 4.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: dark
                              ? const Color(0xFF091620)
                              : const Color(0xFF7CC6E8),
                          blurRadius: 0,
                          offset: const Offset(0, 6),
                        ),
                        BoxShadow(
                          color: dark
                              ? const Color(0x48000000)
                              : const Color(0x1E0277BD),
                          blurRadius: 20,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: n * n,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: n,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemBuilder: (_, idx) {
                          final r = idx ~/ n;
                          final c = idx % n;
                          final cell = _cells[r][c];
                          final watered = _watered.contains((r, c));
                          final isStart = r == 0 && c == 0;
                          final isEnd = r == n - 1 && c == n - 1;
                          return GestureDetector(
                            onTap: () => _rotateCell(r, c),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: cell.type == _PipeType.empty
                                    ? (dark
                                          ? Colors.white.withValues(alpha: 0.04)
                                          : Colors.white.withValues(
                                              alpha: 0.32,
                                            ))
                                    : (watered
                                          ? (dark
                                                ? const Color(0xFF15344A)
                                                : const Color(0xFFEAF8FF))
                                          : (dark
                                                ? const Color(0xFF202A3B)
                                                : Colors.white)),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: watered
                                      ? const Color(0xFF29B6F6)
                                      : (dark
                                            ? const Color(0xFF34455E)
                                            : const Color(0xFFD6EAF0)),
                                  width: watered ? 2.6 : 1.5,
                                ),
                                boxShadow: cell.type == _PipeType.empty
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: watered
                                              ? const Color(
                                                  0xFF29B6F6,
                                                ).withValues(alpha: 0.28)
                                              : Colors.black.withValues(
                                                  alpha: dark ? 0.25 : 0.06,
                                                ),
                                          blurRadius: watered ? 10 : 4,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (cell.type != _PipeType.empty)
                                    AnimatedRotation(
                                      turns: cell.rot * 0.25,
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      curve: Curves.easeOutBack,
                                      child: CustomPaint(
                                        painter: _PipeTilePainter(
                                          type: cell.type,
                                          watered: watered,
                                        ),
                                      ),
                                    ),
                                  if (isStart)
                                    const Positioned(
                                      top: 4,
                                      left: 5,
                                      child: Text(
                                        '🚰',
                                        style: TextStyle(fontSize: 15),
                                      ),
                                    ),
                                  if (isEnd)
                                    Positioned(
                                      bottom: 4,
                                      right: 5,
                                      child: Text(
                                        _won ? '🌸' : '🌱',
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            if (_won)
              GlowButton(
                label: copy.t('المستوى الجاي! 🌸', 'Next level! 🌸'),
                height: 60,
                colors: const [Color(0xFF0EA5E9), Color(0xFF14B8A6)],
                foreground: Colors.white,
                onTap: () => setState(() => _loadLevel(_levelIdx + 1)),
              ),
          ],
        ),
      ),
    );
  }
}

class _PipeTilePainter extends CustomPainter {
  const _PipeTilePainter({required this.type, required this.watered});

  final _PipeType type;
  final bool watered;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // 3D pipe outer rim shadow
    final rim = Paint()
      ..color = watered ? const Color(0xFF01579B) : const Color(0xFF607D8B)
      ..strokeWidth = size.width * 0.36
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Main pipe barrel
    final outer = Paint()
      ..color = watered ? const Color(0xFF0288D1) : const Color(0xFF90A4AE)
      ..strokeWidth = size.width * 0.29
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Inner water channel
    final inner = Paint()
      ..color = watered ? const Color(0xFF81D4FA) : const Color(0xFFECEFF1)
      ..strokeWidth = size.width * 0.16
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Glossy specular sheen line
    final sheen = Paint()
      ..color = Colors.white.withValues(alpha: watered ? 0.55 : 0.35)
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    switch (type) {
      case _PipeType.straight:
        path
          ..moveTo(cx, 0)
          ..lineTo(cx, size.height);
      case _PipeType.corner:
        path
          ..moveTo(cx, 0)
          ..quadraticBezierTo(cx, cy, size.width, cy);
      case _PipeType.tee:
        path
          ..moveTo(cx, 0)
          ..lineTo(cx, size.height)
          ..moveTo(cx, cy)
          ..lineTo(size.width, cy);
      case _PipeType.empty:
        return;
    }

    canvas.drawPath(path, rim);
    canvas.drawPath(path, outer);
    canvas.drawPath(path, inner);
    canvas.drawPath(path, sheen);

    // Metallic pipe flange collars at openings
    final collar = Paint()
      ..color = watered ? const Color(0xFF0277BD) : const Color(0xFF78909C);
    final flangeW = size.width * 0.42;
    final flangeT = size.width * 0.08;
    void drawTopCollar() => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - flangeW / 2, 0, flangeW, flangeT),
        const Radius.circular(4),
      ),
      collar,
    );
    void drawBottomCollar() => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          cx - flangeW / 2,
          size.height - flangeT,
          flangeW,
          flangeT,
        ),
        const Radius.circular(4),
      ),
      collar,
    );
    void drawRightCollar() => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width - flangeT,
          cy - flangeW / 2,
          flangeT,
          flangeW,
        ),
        const Radius.circular(4),
      ),
      collar,
    );

    switch (type) {
      case _PipeType.straight:
        drawTopCollar();
        drawBottomCollar();
      case _PipeType.corner:
        drawTopCollar();
        drawRightCollar();
      case _PipeType.tee:
        drawTopCollar();
        drawBottomCollar();
        drawRightCollar();
      case _PipeType.empty:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _PipeTilePainter old) =>
      old.type != type || old.watered != watered;
}
