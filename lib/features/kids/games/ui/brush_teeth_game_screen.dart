import 'dart:async';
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

class _BrushLevel {
  const _BrushLevel({
    required this.number,
    required this.titleAr,
    required this.titleEn,
    required this.germCount,
    required this.maxHealth,
    required this.hasBoss,
    required this.hasSugarSpots,
  });

  final int number;
  final String titleAr;
  final String titleEn;
  final int germCount;
  final double maxHealth;
  final bool hasBoss;
  final bool hasSugarSpots;
}

const _levels = <_BrushLevel>[
  _BrushLevel(
    number: 1,
    titleAr: 'صباح الفل ☀️',
    titleEn: 'Morning Brush ☀️',
    germCount: 6,
    maxHealth: 1.0,
    hasBoss: false,
    hasSugarSpots: false,
  ),
  _BrushLevel(
    number: 2,
    titleAr: 'بعد الحلوى 🍬',
    titleEn: 'After Candy 🍬',
    germCount: 8,
    maxHealth: 1.2,
    hasBoss: false,
    hasSugarSpots: true,
  ),
  _BrushLevel(
    number: 3,
    titleAr: 'حفلة الجراثيم 🦠',
    titleEn: 'Germ Party 🦠',
    germCount: 10,
    maxHealth: 1.4,
    hasBoss: true,
    hasSugarSpots: true,
  ),
  _BrushLevel(
    number: 4,
    titleAr: 'دكتور الأسنان السوبر 👑',
    titleEn: 'Super Dentist 👑',
    germCount: 12,
    maxHealth: 1.65,
    hasBoss: true,
    hasSugarSpots: true,
  ),
];

class _ToothGerm {
  _ToothGerm({
    required this.toothIndex,
    required this.pos,
    required this.color,
    required this.phase,
    required this.maxHealth,
    this.boss = false,
  }) : health = maxHealth;

  final int toothIndex; // 0..5 upper, 6..11 lower
  final Offset pos; // normalized 0..1 inside mouth canvas
  final Color color;
  final double phase;
  final double maxHealth;
  final bool boss;
  double health;
  double hitFlash = 0; // timestamp of last scrub hit
}

class _FoamBubble {
  _FoamBubble({
    required this.pos,
    required this.radius,
    required this.bornAt,
    required this.driftX,
  });

  final Offset pos;
  final double radius;
  final double bornAt;
  final double driftX;
}

class _PopBurst {
  _PopBurst({
    required this.pos,
    required this.color,
    required this.bornAt,
  });

  final Offset pos;
  final Color color;
  final double bornAt;
}

const _brushColors = <Color>[
  Color(0xFF1E88E5), // Classic bright blue (like reference)
  Color(0xFFEC407A), // Berry pink
  Color(0xFF00ACC1), // Mint cyan
  Color(0xFF8E24AA), // Royal purple
];

const _germPalette = <Color>[
  Color(0xFF7CB342), // Lime green
  Color(0xFF8E24AA), // Cartoon purple
  Color(0xFFFB8C00), // Bright orange
  Color(0xFF039BE5), // Ocean blue
];

/// Interactive 3D-shaded Brush Your Teeth game with 4 progressive levels,
/// upper & lower tooth rows, expressive cartoon germs, foam bubbles, pop bursts,
/// and a glossy animated toothbrush!
class BrushTeethGameScreen extends ConsumerStatefulWidget {
  const BrushTeethGameScreen({super.key});

  @override
  ConsumerState<BrushTeethGameScreen> createState() =>
      _BrushTeethGameScreenState();
}

class _BrushTeethGameScreenState extends ConsumerState<BrushTeethGameScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  final List<_ToothGerm> _germs = [];
  final List<_FoamBubble> _bubbles = [];
  final List<_PopBurst> _pops = [];
  final List<double> _toothClean = List<double>.filled(12, 0.0);

  Offset? _brushPos;
  Offset _brushVel = Offset.zero;
  Color _brushColor = _brushColors.first;
  int _levelIdx = 0;
  int _clearedLevels = 0;
  bool _won = false;
  Timer? _nextTimer;

  _BrushLevel get _level => _levels[_levelIdx];

  @override
  void initState() {
    super.initState();
    _loadLevel(0);
  }

  @override
  void dispose() {
    _nextTimer?.cancel();
    _loop.dispose();
    super.dispose();
  }

  /// Normalized centers of the 12 teeth (6 upper, 6 lower) matching the wide mouth painter.
  static const List<Offset> _toothCenters = [
    // Upper row (left -> right)
    Offset(0.155, 0.28),
    Offset(0.292, 0.255),
    Offset(0.43, 0.245),
    Offset(0.57, 0.245),
    Offset(0.708, 0.255),
    Offset(0.845, 0.28),
    // Lower row (left -> right)
    Offset(0.165, 0.72),
    Offset(0.298, 0.75),
    Offset(0.432, 0.765),
    Offset(0.568, 0.765),
    Offset(0.702, 0.75),
    Offset(0.835, 0.72),
  ];

  void _loadLevel(int index) {
    _nextTimer?.cancel();
    _levelIdx = index.clamp(0, _levels.length - 1);
    final lvl = _levels[_levelIdx];
    final rng = math.Random(_levelIdx * 31 + 7);
    final slots = List<int>.generate(12, (i) => i)..shuffle(rng);

    _germs.clear();
    for (var i = 0; i < lvl.germCount; i++) {
      final toothIdx = slots[i % slots.length];
      final base = _toothCenters[toothIdx];
      final jitter = Offset(
        (rng.nextDouble() - 0.5) * 0.032,
        (rng.nextDouble() - 0.5) * 0.035,
      );
      final isBoss = lvl.hasBoss && i < (_levelIdx >= 3 ? 3 : 2);
      _germs.add(
        _ToothGerm(
          toothIndex: toothIdx,
          pos: base + jitter,
          color: _germPalette[i % _germPalette.length],
          phase: rng.nextDouble() * 2 * math.pi,
          maxHealth: isBoss ? lvl.maxHealth * 1.35 : lvl.maxHealth,
          boss: isBoss,
        ),
      );
    }

    for (var i = 0; i < _toothClean.length; i++) {
      final hasGerm = _germs.any((g) => g.toothIndex == i);
      _toothClean[i] = hasGerm ? 0.0 : 0.75;
    }

    _bubbles.clear();
    _pops.clear();
    _brushPos = null;
    _brushVel = Offset.zero;
    _won = false;
  }

  double get _cleanProgress {
    if (_germs.isEmpty) return 1.0;
    final rem = _germs.fold<double>(0, (s, g) => s + g.health);
    final maxTotal = _germs.fold<double>(0, (s, g) => s + g.maxHealth);
    if (maxTotal <= 0) return 1.0;
    return (1.0 - rem / maxTotal).clamp(0.0, 1.0);
  }

  int get _remainingGerms => _germs.where((g) => g.health > 0.01).length;

  void _scrub(Offset local, Size size) {
    if (_won || size.width <= 0 || size.height <= 0) return;
    final norm = Offset(
      (local.dx / size.width).clamp(0.04, 0.96),
      (local.dy / size.height).clamp(0.08, 0.92),
    );
    final prev = _brushPos ?? norm;
    _brushVel = norm - prev;

    final now = DateTime.now().millisecondsSinceEpoch / 1000.0;
    var hitAny = false;
    var poppedAny = false;

    for (final g in _germs) {
      if (g.health <= 0) continue;
      if ((g.pos - norm).distance < 0.125) {
        final wasAlive = g.health > 0;
        g.health = (g.health - 0.13).clamp(0.0, g.maxHealth);
        g.hitFlash = now;
        hitAny = true;
        if (wasAlive && g.health <= 0) {
          poppedAny = true;
          _pops.add(_PopBurst(pos: g.pos, color: g.color, bornAt: now));
          // Mark that tooth sparkling clean if no other germs remain on it
          if (!_germs.any((o) => o.toothIndex == g.toothIndex && o.health > 0)) {
            _toothClean[g.toothIndex] = 1.0;
          }
        }
      }
    }

    // Polish any tooth brushed over
    for (var i = 0; i < _toothCenters.length; i++) {
      if ((_toothCenters[i] - norm).distance < 0.11) {
        _toothClean[i] = (_toothClean[i] + 0.08).clamp(0.0, 1.0);
      }
    }

    _bubbles.removeWhere((b) => now - b.bornAt > 0.8);
    _pops.removeWhere((p) => now - p.bornAt > 0.65);

    if (_bubbles.length < 44) {
      final rng = math.Random();
      _bubbles.add(
        _FoamBubble(
          pos: norm +
              Offset(
                (rng.nextDouble() - 0.5) * 0.075,
                (rng.nextDouble() - 0.5) * 0.065,
              ),
          radius: 5.5 + rng.nextDouble() * 10.5,
          bornAt: now,
          driftX: (rng.nextDouble() - 0.5) * 18,
        ),
      );
    }

    if (poppedAny) {
      HapticFeedback.mediumImpact();
    } else if (hitAny) {
      HapticFeedback.selectionClick();
    }

    setState(() => _brushPos = norm);

    if (_germs.every((g) => g.health <= 0) && !_won) {
      _onLevelComplete();
    }
  }

  Future<void> _onLevelComplete() async {
    setState(() {
      _won = true;
      _brushPos = null;
      if (_levelIdx + 1 > _clearedLevels) {
        _clearedLevels = _levelIdx + 1;
      }
      for (var i = 0; i < _toothClean.length; i++) {
        _toothClean[i] = 1.0;
      }
    });
    HapticFeedback.heavyImpact();
    final copy = ref.read(appCopyProvider);
    showConfettiBurst(context);
    try {
      await ref
          .read(starsProvider.notifier)
          .give(copy.t('تنظيف الأسنان 🦷', 'Brushed teeth 🦷'));
    } catch (_) {}
    if (!mounted) return;
    final isLast = _levelIdx >= _levels.length - 1;
    showAppToast(
      context,
      isLast
          ? copy.t(
              'أنت دكتور أسنان سوبر! خلّصت كل المستويات 👑🦷✨',
              'Super Dentist! You cleared all levels 👑🦷✨',
            )
          : copy.t(
              'واااو! سنانك بتلمع — يلا عالمستوى الجاي ✨🦷',
              'Sparkling clean! Moving to next level ✨🦷',
            ),
      celebrate: true,
    );

    if (!isLast) {
      _nextTimer?.cancel();
      _nextTimer = Timer(const Duration(milliseconds: 1250), () {
        if (!mounted) return;
        setState(() => _loadLevel(_levelIdx + 1));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final pct = (_cleanProgress * 100).round();
    final dark = isDarkOf(context);
    final isLastLevel = _levelIdx >= _levels.length - 1;

    return KidsPlayFrame(
      title: copy.t('نظّف أسنانك', 'Brush Your Teeth'),
      world: GameWorld.ocean,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
        child: Column(
          children: [
            // Top Cleanliness Bar + Brush Color Switcher
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: cardColorOf(context),
                borderRadius: BorderRadius.circular(22),
                border: dark ? Border.all(color: hairlineOf(context)) : null,
                boxShadow: [
                  BoxShadow(
                    color: dark
                        ? const Color(0x38000000)
                        : const Color(0x14000000),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0x337CB342)
                          : const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '🦠 $_remainingGerms',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: dark
                            ? const Color(0xFFA5D6A7)
                            : const Color(0xFF2E7D32),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _cleanProgress,
                        minHeight: 11,
                        backgroundColor: dark
                            ? const Color(0xFF233640)
                            : const Color(0xFFE0F7FA),
                        valueColor: AlwaysStoppedAnimation(_brushColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: dark
                          ? const Color(0xFF4DD0E1)
                          : const Color(0xFF00838F),
                    ),
                  ),
                  const SizedBox(width: 8),
                  for (final col in _brushColors)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _brushColor = col);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: _brushColor == col ? 22 : 17,
                        height: _brushColor == col ? 22 : 17,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _brushColor == col
                                ? (dark ? Colors.white : const Color(0xFF1F1B24))
                                : Colors.white.withValues(alpha: 0.7),
                            width: _brushColor == col ? 2.4 : 1.2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Level Title + 4-Star Level Bar (inspired by screenshot!)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF251F33)
                        : const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFFFFB74D).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    '${copy.t('المستوى ${_level.number}', 'Level ${_level.number}')}: ${ar ? _level.titleAr : _level.titleEn}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: dark
                          ? const Color(0xFFFFD166)
                          : const Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Interactive Full 3D Open-Mouth Stage (wide panoramic smile!)
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: dark
                        ? const [Color(0xFF2E1E2A), Color(0xFF211726)]
                        : const [Color(0xFFFFDCC4), Color(0xFFFFCEB0)],
                  ),
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(
                    color: dark
                        ? const Color(0xFF4A3348)
                        : Colors.white.withValues(alpha: 0.9),
                    width: dark ? 2.5 : 4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: dark
                          ? const Color(0x52000000)
                          : const Color(0x26D96B6B),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1.24,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final sz = constraints.biggest;
                          return GestureDetector(
                            onPanDown: (d) => _scrub(d.localPosition, sz),
                            onPanUpdate: (d) => _scrub(d.localPosition, sz),
                            onPanEnd: (_) => setState(() {
                              _brushPos = null;
                              _brushVel = Offset.zero;
                            }),
                            child: AnimatedBuilder(
                              animation: _loop,
                              builder: (context, _) => CustomPaint(
                                size: sz,
                                painter: _MouthStagePainter(
                                  t: _loop.value,
                                  germs: _germs,
                                  bubbles: _bubbles,
                                  pops: _pops,
                                  toothClean: _toothClean,
                                  toothCenters: _toothCenters,
                                  brushPos: _brushPos,
                                  brushVel: _brushVel,
                                  brushColor: _brushColor,
                                  hasSugarSpots: _level.hasSugarSpots,
                                  won: _won,
                                ),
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

            const SizedBox(height: 12),

            // 4-Star Interactive Level Selector Strip
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _levels.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _loadLevel(i));
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: i == _levelIdx
                            ? const Color(0xFFFFB703)
                            : (dark
                                  ? const Color(0xFF252033)
                                  : Colors.white.withValues(alpha: 0.9)),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: i < _clearedLevels || i == _levelIdx
                              ? const Color(0xFFFFB703)
                              : (dark
                                    ? const Color(0xFF3E3652)
                                    : const Color(0xFFE2DCEB)),
                          width: 1.6,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            i < _clearedLevels || (i == _levelIdx && _won)
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 18,
                            color: i == _levelIdx
                                ? Colors.white
                                : (i < _clearedLevels
                                      ? const Color(0xFFFFB703)
                                      : mutedInkOf(context)),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: i == _levelIdx
                                  ? Colors.white
                                  : inkOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 10),

            if (_won && isLastLevel)
              GlowButton(
                label: copy.t('العب من الأول! 👑🦷', 'Play again! 👑🦷'),
                height: 58,
                colors: const [Color(0xFF00ACC1), Color(0xFF26C6DA)],
                foreground: Colors.white,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _loadLevel(0));
                },
              )
            else if (_won)
              Text(
                copy.t(
                  'ممتاز! داخلين على المستوى ${_levelIdx + 2}... ✨🦷',
                  'Awesome! Loading Level ${_levelIdx + 2}... ✨🦷',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: dark
                      ? const Color(0xFFFFD166)
                      : const Color(0xFF00838F),
                ),
              )
            else
              Text(
                copy.t(
                  'حرّك الفرشاة على السنان عشان تطرد كل الجراثيم! 🪥🫧',
                  'Drag the toothbrush over the teeth to scrub away every germ! 🪥🫧',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: inkOf(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MouthStagePainter extends CustomPainter {
  const _MouthStagePainter({
    required this.t,
    required this.germs,
    required this.bubbles,
    required this.pops,
    required this.toothClean,
    required this.toothCenters,
    required this.brushPos,
    required this.brushVel,
    required this.brushColor,
    required this.hasSugarSpots,
    required this.won,
  });

  final double t;
  final List<_ToothGerm> germs;
  final List<_FoamBubble> bubbles;
  final List<_PopBurst> pops;
  final List<double> toothClean;
  final List<Offset> toothCenters;
  final Offset? brushPos;
  final Offset brushVel;
  final Color brushColor;
  final bool hasSugarSpots;
  final bool won;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = t * 2 * math.pi;
    final now = DateTime.now().millisecondsSinceEpoch / 1000.0;

    // 1. Outer Plump Wide 3D Lips Frame (matching the wide cartoon smile in the screenshot)
    final outerLips = Path()
      ..moveTo(w * 0.015, h * 0.44)
      ..cubicTo(w * 0.015, h * 0.05, w * 0.32, h * 0.03, w * 0.50, h * 0.06)
      ..cubicTo(w * 0.68, h * 0.03, w * 0.985, h * 0.05, w * 0.985, h * 0.44)
      ..cubicTo(w * 0.985, h * 0.89, w * 0.74, h * 0.96, w * 0.50, h * 0.96)
      ..cubicTo(w * 0.26, h * 0.96, w * 0.015, h * 0.89, w * 0.015, h * 0.44)
      ..close();

    // Soft outer lip drop shadow
    canvas.save();
    canvas.translate(0, 8);
    canvas.drawPath(
      outerLips,
      Paint()
        ..color = const Color(0x308B2635)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.restore();

    canvas.drawPath(
      outerLips,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFF8590),
            Color(0xFFF66575),
            Color(0xFFE85265),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Glossy lip highlight arc at bottom lip
    canvas.drawArc(
      Rect.fromLTWH(w * 0.22, h * 0.84, w * 0.56, h * 0.11),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.26),
    );

    // 2. Inner Open Mouth Cavity (extra wide!)
    final mouthPath = Path()
      ..moveTo(w * 0.065, h * 0.44)
      ..cubicTo(w * 0.065, h * 0.13, w * 0.34, h * 0.11, w * 0.50, h * 0.12)
      ..cubicTo(w * 0.66, h * 0.11, w * 0.935, h * 0.13, w * 0.935, h * 0.44)
      ..cubicTo(w * 0.935, h * 0.81, w * 0.72, h * 0.88, w * 0.50, h * 0.88)
      ..cubicTo(w * 0.28, h * 0.88, w * 0.065, h * 0.81, w * 0.065, h * 0.44)
      ..close();

    canvas.save();
    canvas.clipPath(mouthPath);

    // Deep warm mouth background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.05),
          radius: 0.78,
          colors: [Color(0xFF9E1F34), Color(0xFF6B1022)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // 3. Cute Glossy Curved Pink Tongue in Center
    final tonguePath = Path()
      ..moveTo(w * 0.20, h * 0.76)
      ..cubicTo(w * 0.26, h * 0.48, w * 0.44, h * 0.47, w * 0.50, h * 0.54)
      ..cubicTo(w * 0.56, h * 0.47, w * 0.74, h * 0.48, w * 0.80, h * 0.76)
      ..lineTo(w * 0.80, h * 0.92)
      ..lineTo(w * 0.20, h * 0.92)
      ..close();
    canvas.drawPath(
      tonguePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF8DA1), Color(0xFFE04868)],
        ).createShader(Rect.fromLTWH(w * 0.2, h * 0.46, w * 0.6, h * 0.45)),
    );
    // Tongue center dimple line
    canvas.drawLine(
      Offset(w * 0.50, h * 0.54),
      Offset(w * 0.50, h * 0.69),
      Paint()
        ..color = const Color(0x559E1F34)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    // Tongue glossy highlight ovals
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.37, h * 0.57),
        width: w * 0.11,
        height: h * 0.04,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.63, h * 0.57),
        width: w * 0.11,
        height: h * 0.04,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // 4. Soft Pink Upper & Lower Gums
    canvas.drawRect(
      Rect.fromLTWH(w * 0.08, h * 0.08, w * 0.84, h * 0.14),
      Paint()..color = const Color(0xFFFF8F9B),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.08, h * 0.79, w * 0.84, h * 0.14),
      Paint()..color = const Color(0xFFFF8F9B),
    );

    // 5. Draw Two Glossy 3D Rows of 6 Teeth (12 Teeth Total!)
    for (var i = 0; i < 12; i++) {
      final isUpper = i < 6;
      final col = i % 6;
      final center = Offset(toothCenters[i].dx * w, toothCenters[i].dy * h);
      final isOuter = col == 0 || col == 5;
      final tw = w * (isOuter ? 0.126 : 0.138);
      final th = h * (isOuter ? 0.23 : 0.26);
      final rect = Rect.fromCenter(center: center, width: tw, height: th);

      final clean = toothClean[i];
      final dirtyTint = hasSugarSpots
          ? const Color(0xFFFFEDC2)
          : const Color(0xFFFFF6DF);
      final topColor = Color.lerp(dirtyTint, Colors.white, clean)!;
      final bottomColor = Color.lerp(
        const Color(0xFFF3DCAC),
        const Color(0xFFEDF3F8),
        clean,
      )!;

      final rrect = RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(isUpper ? tw * 0.26 : tw * 0.42),
        topRight: Radius.circular(isUpper ? tw * 0.26 : tw * 0.42),
        bottomLeft: Radius.circular(isUpper ? tw * 0.42 : tw * 0.26),
        bottomRight: Radius.circular(isUpper ? tw * 0.42 : tw * 0.26),
      );

      // Tooth drop shadow into mouth cavity
      canvas.drawRRect(
        rrect.shift(Offset(0, isUpper ? 4 : -4)),
        Paint()..color = const Color(0x38380814),
      );

      // 3D Glossy Tooth Body
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: isUpper ? Alignment.topCenter : Alignment.bottomCenter,
            end: isUpper ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [topColor, bottomColor],
          ).createShader(rect),
      );

      // Crisp subtle tooth outline
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0x3364748B),
      );

      // Glossy top-left enamel highlight pill
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            rect.left + tw * 0.18,
            rect.top + th * 0.14,
            tw * 0.22,
            th * 0.42,
          ),
          const Radius.circular(99),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.72),
      );

      // Sugar spots on dirty teeth in Level 2+
      if (hasSugarSpots && clean < 0.65) {
        final spotAlpha = (1.0 - clean / 0.65) * 0.45;
        canvas.drawCircle(
          center + Offset(tw * 0.16, th * 0.1),
          tw * 0.14,
          Paint()..color = const Color(0xFFD97706).withValues(alpha: spotAlpha),
        );
      }

      // Sparkling shine star on super-clean teeth!
      if (won || clean >= 0.99) {
        final sparkleScale = 0.55 + 0.45 * math.sin(phase * 2.5 + i * 0.9);
        if (sparkleScale > 0.72 || won) {
          _drawSparkle(
            canvas,
            center + Offset(tw * 0.24, isUpper ? th * 0.2 : -th * 0.2),
            (won ? 10.5 : 7.5) * sparkleScale,
            const Color(0xFFFFD54F),
          );
        }
      }
    }

    // 6. Expressive Bouncy Cartoon Germs (Green, Purple, Orange, Blue)
    for (final g in germs) {
      if (g.health <= 0.01) continue;
      final ratio = (g.health / g.maxHealth).clamp(0.0, 1.0);
      final beingHit = (now - g.hitFlash) < 0.18;
      final wobbleSpeed = beingHit ? 6.0 : 2.0;
      final wobbleAmp = beingHit ? 5.0 : 2.6;
      final c = Offset(
        g.pos.dx * w + math.sin(phase * wobbleSpeed + g.phase) * wobbleAmp,
        g.pos.dy * h + math.cos(phase * wobbleSpeed + g.phase) * wobbleAmp,
      );
      final baseR = (g.boss ? 21.0 : 16.5) * (0.45 + 0.55 * ratio);
      final r = baseR + 1.8 * math.sin(phase * 2 + g.phase);

      // Spiky antenna knobs around body (just like the reference screenshot!)
      final spikePaint = Paint()
        ..color = Color.lerp(g.color, Colors.black, 0.14)!
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      for (var k = 0; k < 8; k++) {
        final a = k * math.pi / 4 + phase * 0.35 + g.phase;
        final p1 = Offset(c.dx + math.cos(a) * r * 0.85, c.dy + math.sin(a) * r * 0.85);
        final p2 = Offset(c.dx + math.cos(a) * r * 1.32, c.dy + math.sin(a) * r * 1.32);
        canvas.drawLine(p1, p2, spikePaint);
        canvas.drawCircle(p2, r * 0.19, Paint()..color = g.color);
      }

      // Main glossy germ body
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [
              Color.lerp(g.color, Colors.white, 0.35)!,
              g.color,
              Color.lerp(g.color, Colors.black, 0.22)!,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );

      // Boss crown for tough germs in Level 3 & 4
      if (g.boss) {
        final crown = Path()
          ..moveTo(c.dx - r * 0.45, c.dy - r * 0.85)
          ..lineTo(c.dx - r * 0.35, c.dy - r * 1.35)
          ..lineTo(c.dx, c.dy - r * 1.05)
          ..lineTo(c.dx + r * 0.35, c.dy - r * 1.35)
          ..lineTo(c.dx + r * 0.45, c.dy - r * 0.85)
          ..close();
        canvas.drawPath(crown, Paint()..color = const Color(0xFFFFD54F));
      }

      // Big expressive cartoon eyes looking toward brush!
      var look = Offset.zero;
      if (brushPos != null) {
        final dir = Offset(brushPos!.dx * w, brushPos!.dy * h) - c;
        if (dir.distance > 1) {
          look = (dir / dir.distance) * (r * 0.09);
        }
      }
      final eyeDx = r * 0.32;
      final eyeY = c.dy - r * 0.1;
      for (final s in const [-1.0, 1.0]) {
        final ec = Offset(c.dx + s * eyeDx, eyeY);
        canvas.drawCircle(ec, r * 0.24, Paint()..color = Colors.white);
        canvas.drawCircle(ec + look, r * 0.13, Paint()..color = const Color(0xFF1E1B2E));
        canvas.drawCircle(
          ec + look + Offset(-r * 0.04, -r * 0.04),
          r * 0.045,
          Paint()..color = Colors.white,
        );
      }

      // Expressive mouth (surprised 'O' when scrubbed, cheeky grin otherwise!)
      if (beingHit) {
        canvas.drawCircle(
          Offset(c.dx, c.dy + r * 0.32),
          r * 0.18,
          Paint()..color = const Color(0xFF2B1020),
        );
      } else {
        final mouthRect = Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.28),
          width: r * 0.56,
          height: r * 0.34,
        );
        canvas.drawArc(
          mouthRect,
          0,
          math.pi,
          true,
          Paint()..color = const Color(0xFF2B1020),
        );
      }
    }

    // 7. Germ POP Burst Rings & Confetti Sparks
    for (final p in pops) {
      final age = ((now - p.bornAt) / 0.65).clamp(0.0, 1.0);
      final alpha = (1.0 - age).clamp(0.0, 1.0);
      final c = Offset(p.pos.dx * w, p.pos.dy * h);
      canvas.drawCircle(
        c,
        10 + age * 36,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5 * alpha
          ..color = p.color.withValues(alpha: alpha * 0.8),
      );
      for (var k = 0; k < 6; k++) {
        final a = k * math.pi / 3 + age * 0.5;
        final pt = c + Offset(math.cos(a) * (12 + age * 34), math.sin(a) * (12 + age * 34));
        canvas.drawCircle(
          pt,
          4.5 * alpha,
          Paint()..color = const Color(0xFFFFD54F).withValues(alpha: alpha),
        );
      }
    }

    // 8. Minty Foam Bubbles
    for (final b in bubbles) {
      final age = ((now - b.bornAt) / 0.8).clamp(0.0, 1.0);
      final alpha = (1.0 - age) * 0.9;
      final c = Offset(
        b.pos.dx * w + b.driftX * age,
        b.pos.dy * h - age * 26,
      );
      final r = b.radius * (0.65 + age * 0.45);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [
              Colors.white.withValues(alpha: alpha),
              const Color(0xFFB2EBF2).withValues(alpha: alpha * 0.85),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: alpha),
      );
    }

    canvas.restore(); // End mouth cavity clip so toothbrush can overlap lips naturally!

    // 9. Glossy 3D Toothbrush (follows finger, or floats invitingly at rest)
    final bp = brushPos != null
        ? Offset(brushPos!.dx * w, brushPos!.dy * h)
        : Offset(
            w * 0.64 + math.sin(phase) * 8,
            h * 0.53 + math.cos(phase * 2) * 4,
          );
    final scrubTilt = brushPos != null
        ? (-0.28 + (brushVel.dx * 2.5).clamp(-0.22, 0.22) + math.sin(phase * 10) * 0.05)
        : -0.24;
    _drawToothbrush(canvas, bp, scrubTilt, brushColor);
  }

  void _drawToothbrush(Canvas canvas, Offset headCenter, double angle, Color col) {
    canvas.save();
    canvas.translate(headCenter.dx, headCenter.dy);
    canvas.rotate(angle);

    final darkCol = Color.lerp(col, Colors.black, 0.28)!;
    final lightCol = Color.lerp(col, Colors.white, 0.38)!;

    // Soft drop shadow beneath toothbrush
    canvas.save();
    canvas.translate(4, 10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-180, -10, 204, 20),
        const Radius.circular(12),
      ),
      Paint()
        ..color = const Color(0x30000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.restore();

    // Ergonomic curved handle extending left from head
    final handle = Path()
      ..moveTo(22, -6)
      ..lineTo(-32, -5)
      ..quadraticBezierTo(-55, -5, -72, -11)
      ..lineTo(-168, -14)
      ..quadraticBezierTo(-188, -14, -188, 0)
      ..quadraticBezierTo(-188, 14, -168, 14)
      ..lineTo(-72, 11)
      ..quadraticBezierTo(-55, 6, -32, 6)
      ..lineTo(22, 7)
      ..quadraticBezierTo(30, 7, 30, 0)
      ..quadraticBezierTo(30, -6, 22, -6)
      ..close();

    canvas.drawPath(
      handle,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [lightCol, col, darkCol],
        ).createShader(const Rect.fromLTWH(-190, -15, 225, 30)),
    );

    // Glossy white streak along handle
    canvas.drawLine(
      const Offset(-168, -6),
      const Offset(-76, -4),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.48)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );

    // Rubber grip ribs on neck
    final gripPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (final gx in const [-46.0, -54.0, -62.0]) {
      canvas.drawLine(Offset(gx, -6), Offset(gx, 6), gripPaint);
    }

    // Two-tone layered bristle tufts sitting on top of the brush head!
    for (var i = 0; i < 6; i++) {
      final bx = -16.0 + i * 7.2;
      final isBlue = i.isEven;
      final tuftRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(bx, -26, 6.0, 21),
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
      );
      canvas.drawRRect(
        tuftRect,
        Paint()..color = isBlue ? const Color(0xFF4FC3F7) : Colors.white,
      );
      canvas.drawRRect(
        tuftRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = const Color(0x330288D1),
      );
    }

    // Minty toothpaste swirl on top of bristles!
    final paste = Path()
      ..moveTo(-14, -24)
      ..cubicTo(-4, -34, 14, -34, 24, -24)
      ..quadraticBezierTo(6, -21, -14, -24)
      ..close();
    canvas.drawPath(paste, Paint()..color = const Color(0xFFE0F7FA));

    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    final sp = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(sp, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MouthStagePainter old) => true;
}
