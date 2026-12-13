import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/game_sfx.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'kids_play_frame.dart';

class _Constellation {
  const _Constellation({
    required this.id,
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.fillColor,
    required this.accentColor,
    required this.points,
  });

  final String id;
  final String emoji;
  final String titleAr;
  final String titleEn;
  final Color fillColor;
  final Color accentColor;
  final List<Offset> points; // normalized 0..1
}

const _constellations = <_Constellation>[
  _Constellation(
    id: 'rocket',
    emoji: '🚀',
    titleAr: 'صاروخ الفضاء',
    titleEn: 'Space Rocket',
    fillColor: Color(0xFFEF4444),
    accentColor: Color(0xFF38BDF8),
    points: [
      Offset(0.50, 0.14),
      Offset(0.65, 0.34),
      Offset(0.65, 0.64),
      Offset(0.79, 0.79),
      Offset(0.60, 0.75),
      Offset(0.50, 0.85),
      Offset(0.40, 0.75),
      Offset(0.21, 0.79),
      Offset(0.35, 0.64),
      Offset(0.35, 0.34),
    ],
  ),
  _Constellation(
    id: 'butterfly',
    emoji: '🦋',
    titleAr: 'فراشة النجوم',
    titleEn: 'Star Butterfly',
    fillColor: Color(0xFFEC4899),
    accentColor: Color(0xFFFACC15),
    points: [
      Offset(0.50, 0.36),
      Offset(0.76, 0.20),
      Offset(0.86, 0.44),
      Offset(0.64, 0.54),
      Offset(0.78, 0.78),
      Offset(0.50, 0.68),
      Offset(0.22, 0.78),
      Offset(0.36, 0.54),
      Offset(0.14, 0.44),
      Offset(0.24, 0.20),
    ],
  ),
  _Constellation(
    id: 'boat',
    emoji: '⛵',
    titleAr: 'قارب النجوم',
    titleEn: 'Star Sailboat',
    fillColor: Color(0xFF0EA5E9),
    accentColor: Color(0xFFF472B6),
    points: [
      Offset(0.50, 0.14),
      Offset(0.76, 0.56),
      Offset(0.52, 0.56),
      Offset(0.84, 0.62),
      Offset(0.70, 0.83),
      Offset(0.30, 0.83),
      Offset(0.16, 0.62),
      Offset(0.46, 0.56),
      Offset(0.25, 0.52),
    ],
  ),
  _Constellation(
    id: 'house',
    emoji: '🏠',
    titleAr: 'بيتنا الدافي',
    titleEn: 'Cozy Home',
    fillColor: Color(0xFFF97316),
    accentColor: Color(0xFFFDE047),
    points: [
      Offset(0.50, 0.16),
      Offset(0.84, 0.46),
      Offset(0.74, 0.46),
      Offset(0.74, 0.83),
      Offset(0.26, 0.83),
      Offset(0.26, 0.46),
      Offset(0.16, 0.46),
    ],
  ),
  _Constellation(
    id: 'cat',
    emoji: '🐱',
    titleAr: 'قطة الفضاء',
    titleEn: 'Astro Kitty',
    fillColor: Color(0xFFF59E0B),
    accentColor: Color(0xFFF472B6),
    points: [
      Offset(0.26, 0.20),
      Offset(0.40, 0.32),
      Offset(0.60, 0.32),
      Offset(0.74, 0.20),
      Offset(0.80, 0.52),
      Offset(0.68, 0.78),
      Offset(0.50, 0.84),
      Offset(0.32, 0.78),
      Offset(0.20, 0.52),
    ],
  ),
  _Constellation(
    id: 'crown',
    emoji: '👑',
    titleAr: 'تاج البطل',
    titleEn: 'Hero Crown',
    fillColor: Color(0xFFFACC15),
    accentColor: Color(0xFFEC4899),
    points: [
      Offset(0.16, 0.34),
      Offset(0.34, 0.54),
      Offset(0.50, 0.22),
      Offset(0.66, 0.54),
      Offset(0.84, 0.34),
      Offset(0.78, 0.76),
      Offset(0.22, 0.76),
    ],
  ),
  _Constellation(
    id: 'whale',
    emoji: '🐋',
    titleAr: 'حوت المجرة',
    titleEn: 'Galaxy Whale',
    fillColor: Color(0xFF38BDF8),
    accentColor: Color(0xFF818CF8),
    points: [
      Offset(0.20, 0.56),
      Offset(0.30, 0.34),
      Offset(0.56, 0.34),
      Offset(0.70, 0.52),
      Offset(0.84, 0.38),
      Offset(0.82, 0.62),
      Offset(0.62, 0.74),
      Offset(0.28, 0.74),
    ],
  ),
  _Constellation(
    id: 'star',
    emoji: '⭐',
    titleAr: 'نجمة الأمنيات',
    titleEn: 'Wishing Star',
    fillColor: Color(0xFFFACC15),
    accentColor: Color(0xFFF59E0B),
    points: [
      Offset(0.50, 0.12),
      Offset(0.61, 0.38),
      Offset(0.88, 0.40),
      Offset(0.67, 0.57),
      Offset(0.74, 0.84),
      Offset(0.50, 0.69),
      Offset(0.26, 0.84),
      Offset(0.33, 0.57),
      Offset(0.12, 0.40),
      Offset(0.39, 0.38),
    ],
  ),
];

const _dotNumbers = ['١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '١٠'];
const _dotLetters = ['أ', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر'];

class _StarParticle {
  _StarParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.r,
    required this.color,
    required this.life,
  });

  double x;
  double y;
  double vx;
  double vy;
  double r;
  Color color;
  double life;
}

/// 60fps Deep-Space Connect-the-Stars Adventure:
/// Drag or tap glowing stars in order (1-2-3 or أ-ب-ت) with a live stardust
/// laser beam, shooting stars, and animated illustrated reveals!
class ConnectDotsGameScreen extends ConsumerStatefulWidget {
  const ConnectDotsGameScreen({super.key});

  @override
  ConsumerState<ConnectDotsGameScreen> createState() =>
      _ConnectDotsGameScreenState();
}

class _ConnectDotsGameScreenState extends ConsumerState<ConnectDotsGameScreen>
    with SingleTickerProviderStateMixin {
  final _rng = math.Random();
  late final AnimationController _sim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..addListener(_tick);

  int _level = 0;
  int _connected = 0;
  bool _useLetters = false;
  bool _won = false;
  double _revealProgress = 0.0; // 0 -> 1 smooth morph when completed
  Offset? _fingerPos; // live beam tracking finger!
  double _hintFlash = 0.0; // pulses target star if kid taps wrong star

  final List<_StarParticle> _particles = [];
  double _time = 0.0;
  double _lastTick = 0.0;
  int _version = 0;

  _Constellation get _current => _constellations[_level % _constellations.length];

  String _dotLabel(int index) => _useLetters
      ? _dotLetters[index % _dotLetters.length]
      : _dotNumbers[index % _dotNumbers.length];

  @override
  void initState() {
    super.initState();
    _sim.repeat();
  }

  @override
  void dispose() {
    _sim.dispose();
    super.dispose();
  }

  void _spawnBurst(double nx, double ny, Color color, {int count = 14}) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final sp = 0.08 + _rng.nextDouble() * 0.24;
      _particles.add(
        _StarParticle(
          x: nx,
          y: ny,
          vx: math.cos(a) * sp,
          vy: math.sin(a) * sp,
          r: 2.5 + _rng.nextDouble() * 3.8,
          color: i.isEven ? color : const Color(0xFFFFF59D),
          life: 1.0,
        ),
      );
    }
  }

  void _tick() {
    final now = _sim.value * 60.0;
    var dt = now - _lastTick;
    _lastTick = now;
    if (dt < 0 || dt > 0.15) dt = 0.016;
    _time += dt;

    if (_won && _revealProgress < 1.0) {
      _revealProgress = (_revealProgress + dt * 1.45).clamp(0.0, 1.0);
    }
    if (_hintFlash > 0) {
      _hintFlash = (_hintFlash - dt * 2.2).clamp(0.0, 1.0);
    }

    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vx *= 0.96;
      p.vy *= 0.96;
      p.life -= dt * 1.35;
    }
    _particles.removeWhere((p) => p.life <= 0);

    _version++;
    if (mounted) setState(() {});
  }

  Future<void> _handlePointer(Offset local, Size size, {required bool isTap}) async {
    if (_won || size.width <= 0 || size.height <= 0) return;
    _fingerPos = local;
    final pts = _current.points;
    if (_connected >= pts.length) return;

    final targetNorm = pts[_connected];
    final target = Offset(
      targetNorm.dx * size.width,
      targetNorm.dy * size.height,
    );
    if ((local - target).distance <= 48) {
      HapticFeedback.selectionClick();
      GameSfx.note(_connected % 8, instrument: SfxInstrument.musicBox);
      _spawnBurst(targetNorm.dx, targetNorm.dy, _current.accentColor);
      final next = _connected + 1;
      setState(() => _connected = next);
      if (next >= pts.length) {
        _fingerPos = null;
        await _onComplete();
      }
    } else if (isTap) {
      // Gentle cue toward the glowing next star
      _hintFlash = 1.0;
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _onComplete() async {
    setState(() {
      _won = true;
      _revealProgress = 0.0;
    });
    HapticFeedback.heavyImpact();
    GameSfx.win();
    _spawnBurst(0.5, 0.5, _current.fillColor, count: 28);
    final copy = ref.read(appCopyProvider);
    showConfettiBurst(context);
    try {
      await ref
          .read(starsProvider.notifier)
          .give(copy.t('توصيل النجوم ✨', 'Connect the Stars ✨'));
    } catch (_) {}
    if (!mounted) return;
    showAppToast(
      context,
      copy.t(
        'واااو! كوّنت ${_current.titleAr} ${_current.emoji} وكسبت نجمة ⭐',
        'Awesome! You revealed ${_current.titleEn} ${_current.emoji} + a star ⭐',
      ),
      celebrate: true,
    );
  }

  void _selectLevel(int idx) {
    HapticFeedback.selectionClick();
    GameSfx.pop();
    setState(() {
      _level = idx % _constellations.length;
      _connected = 0;
      _won = false;
      _revealProgress = 0.0;
      _fingerPos = null;
      _particles.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final c = _current;

    return KidsPlayFrame(
      title: copy.t('مغامرة توصيل النجوم ✨', 'Connect the Stars ✨'),
      world: GameWorld.arcade,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
        child: Column(
          children: [
            // Top bar: Constellation Selector + Numbers/Letters Toggle
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  Expanded(
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _constellations.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final item = _constellations[i];
                        final active = i == _level;
                        return Pressable(
                          onTap: () => _selectLevel(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              gradient: active
                                  ? LinearGradient(
                                      colors: [item.fillColor, item.accentColor],
                                    )
                                  : null,
                              color: active ? null : cardColorOf(context),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: active
                                    ? Colors.white
                                    : item.accentColor.withValues(alpha: 0.45),
                                width: active ? 2 : 1.3,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                EmojiIcon(item.emoji, size: 18),
                                if (active) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    ar ? item.titleAr : item.titleEn,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Pressable(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _useLetters = !_useLetters);
                    },
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: cardColorOf(context),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.7),
                          width: 1.8,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _useLetters ? '١٢٣' : 'أ ب ت',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: inkOf(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            KidsRoundDots(
              filled: _connected,
              total: c.points.length,
              color: const Color(0xFF38BDF8),
            ),
            const SizedBox(height: 6),
            ArcadePromptPill(
              emoji: _won ? c.emoji : '✨',
              accent: _won ? c.fillColor : const Color(0xFF8B5CF6),
              text: _won
                  ? copy.t(
                      'برافو! كوّنت ${c.titleAr} وبتتحرك في الفضاء! ${c.emoji}',
                      'Bravo! ${c.titleEn} came alive in space! ${c.emoji}',
                    )
                  : copy.t(
                      'اسحب أو اضغط على النجمة «${_dotLabel(_connected)}» بالترتيب!',
                      'Drag or tap star "${_dotLabel(_connected)}" in order!',
                    ),
            ),
            const SizedBox(height: 10),

            // 60fps Deep-Space Animated Constellation Canvas
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: _won
                        ? const Color(0xFFFFD54F)
                        : const Color(0xFF475AA6),
                    width: 4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x45090D24),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final sz = constraints.biggest;
                      return GestureDetector(
                        onTapDown: (d) =>
                            _handlePointer(d.localPosition, sz, isTap: true),
                        onPanStart: (d) =>
                            _handlePointer(d.localPosition, sz, isTap: false),
                        onPanUpdate: (d) =>
                            _handlePointer(d.localPosition, sz, isTap: false),
                        onPanEnd: (_) {
                          if (_fingerPos != null) {
                            setState(() => _fingerPos = null);
                          }
                        },
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: sz,
                            painter: _ProSpaceConstellationPainter(
                              constellation: c,
                              connected: _connected,
                              won: _won,
                              revealProgress: _revealProgress,
                              fingerPos: _fingerPos,
                              hintFlash: _hintFlash,
                              particles: _particles,
                              t: _time,
                              labelOf: _dotLabel,
                              version: _version,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            if (_won)
              GlowButton(
                label: copy.t(
                  'الشكل الجاي! ✨ (${ar ? _constellations[(_level + 1) % _constellations.length].titleAr : _constellations[(_level + 1) % _constellations.length].titleEn})',
                  'Next constellation! ✨',
                ),
                height: 56,
                colors: [c.fillColor, const Color(0xFF8B5CF6)],
                foreground: Colors.white,
                onTap: () => _selectLevel(_level + 1),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProSpaceConstellationPainter extends CustomPainter {
  const _ProSpaceConstellationPainter({
    required this.constellation,
    required this.connected,
    required this.won,
    required this.revealProgress,
    required this.fingerPos,
    required this.hintFlash,
    required this.particles,
    required this.t,
    required this.labelOf,
    required this.version,
  });

  final _Constellation constellation;
  final int connected;
  final bool won;
  final double revealProgress;
  final Offset? fingerPos;
  final double hintFlash;
  final List<_StarParticle> particles;
  final double t;
  final String Function(int) labelOf;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Rich Deep Cosmos Backdrop + Soft Glowing Nebulae
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF090E29),
            Color(0xFF1A144A),
            Color(0xFF0D234B),
          ],
        ).createShader(Offset.zero & size),
    );

    // Nebula cloud 1 (magenta/purple)
    canvas.drawCircle(
      Offset(w * 0.22, h * 0.24),
      w * 0.38,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF9333EA).withValues(alpha: 0.24),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.22, h * 0.24), radius: w * 0.38)),
    );
    // Nebula cloud 2 (cyan/teal)
    canvas.drawCircle(
      Offset(w * 0.80, h * 0.78),
      w * 0.40,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF06B6D4).withValues(alpha: 0.22),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.80, h * 0.78), radius: w * 0.40)),
    );

    // Cute glowing crescent moon in upper corner
    final moonC = Offset(w * 0.86, h * 0.12);
    canvas.drawCircle(
      moonC,
      19,
      Paint()..color = const Color(0xFFFFF59D).withValues(alpha: 0.90),
    );
    canvas.drawCircle(
      moonC + const Offset(-7, -4),
      16,
      Paint()..color = const Color(0xFF13153D),
    );

    // 2. Twinkling Background Starfield (42 stars)
    for (var i = 0; i < 42; i++) {
      final sx = ((i * 97 + 31) % 1000) / 1000.0 * w;
      final sy = ((i * 71 + 47) % 1000) / 1000.0 * h;
      final tw = 0.28 + 0.72 * ((math.sin(t * (1.8 + (i % 5) * 0.6) + i) + 1) / 2);
      final sr = (i % 7 == 0) ? 2.6 : (i % 3 == 0 ? 1.8 : 1.1);
      canvas.drawCircle(
        Offset(sx, sy),
        sr,
        Paint()..color = Colors.white.withValues(alpha: tw * 0.85),
      );
    }

    // Periodic Shooting Star streaking across the cosmos!
    final shootPhase = (t * 0.28) % 1.0;
    if (shootPhase < 0.28) {
      final u = shootPhase / 0.28;
      final sx = w * (0.12 + u * 0.68);
      final sy = h * (0.08 + u * 0.24);
      final tail = Offset(sx - 44, sy - 16);
      canvas.drawLine(
        tail,
        Offset(sx, sy),
        Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.transparent,
              const Color(0xFFFFF59D).withValues(alpha: (1 - u) * 0.85),
            ],
          ).createShader(Rect.fromPoints(tail, Offset(sx, sy)))
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(sx, sy),
        3.0,
        Paint()..color = Colors.white.withValues(alpha: 1 - u),
      );
    }

    final pts = [
      for (final p in constellation.points) Offset(p.dx * w, p.dy * h),
    ];

    // 3. Faint dotted guide constellation path (before completion)
    if (!won) {
      final guideP = Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      for (var i = 0; i < pts.length; i++) {
        final a = pts[i];
        final b = pts[(i + 1) % pts.length];
        _drawDashedLine(canvas, a, b, guideP);
      }
    }

    // 4. Glowing Connected Constellation Lines!
    if (connected > 1) {
      final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < connected; i++) {
        linePath.lineTo(pts[i].dx, pts[i].dy);
      }
      if (won) linePath.close();

      final glowAlpha = won ? (1.0 - revealProgress * 0.65) : 1.0;
      canvas.drawPath(
        linePath,
        Paint()
          ..color = constellation.accentColor.withValues(alpha: 0.35 * glowAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        linePath,
        Paint()
          ..color = const Color(0xFFFFF59D).withValues(alpha: 0.95 * glowAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // 5. Live Glowing Stardust Beam from Last Connected Star to Finger!
    if (!won && fingerPos != null && connected > 0 && connected < pts.length) {
      final from = pts[connected - 1];
      canvas.drawLine(
        from,
        fingerPos!,
        Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.40)
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        from,
        fingerPos!,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.90)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        fingerPos!,
        7,
        Paint()..color = const Color(0xFFFFF59D).withValues(alpha: 0.85),
      );
    }

    // 6. Animated Illustrated Reveal when Completed!
    if (won && revealProgress > 0.01) {
      final ease = Curves.elasticOut.transform(revealProgress.clamp(0.0, 1.0));
      final center = Offset(w / 2, h * 0.50);
      final rad = math.min(w, h) * 0.34;

      // Radiant cosmic halo behind revealed artwork
      canvas.drawCircle(
        center,
        rad * 1.25 * ease.clamp(0.5, 1.15),
        Paint()
          ..shader = RadialGradient(
            colors: [
              constellation.accentColor.withValues(alpha: 0.32),
              constellation.fillColor.withValues(alpha: 0.12),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: center, radius: rad * 1.3)),
      );

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(ease.clamp(0.05, 1.15));
      _drawAnimatedReveal(canvas, constellation.id, rad, t);
      canvas.restore();
    }

    // 7. Numbered / Lettered Glowing Star Nodes (fade smoothly during reveal)
    if (!won || revealProgress < 0.85) {
      final nodeAlpha = won ? (1.0 - revealProgress / 0.85).clamp(0.0, 1.0) : 1.0;
      for (var i = 0; i < pts.length; i++) {
        final p = pts[i];
        final isDone = i < connected;
        final isNext = !won && i == connected;
        final pulse = (math.sin(t * 5.0) + 1) / 2;

        if (isNext) {
          final boost = hintFlash * 10.0;
          canvas.drawCircle(
            p,
            26 + pulse * 8 + boost,
            Paint()
              ..color = const Color(0xFFFFD54F).withValues(alpha: 0.28 + pulse * 0.22),
          );
          canvas.drawCircle(
            p,
            20 + pulse * 3,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = const Color(0xFFFFF59D),
          );
        }

        final r = isNext ? 19.0 : (isDone ? 13.0 : 15.5);
        canvas.drawCircle(
          p,
          r,
          Paint()
            ..color = (isDone
                    ? const Color(0xFF22C55E)
                    : (isNext ? const Color(0xFFFFCA28) : const Color(0xFF24306B)))
                .withValues(alpha: nodeAlpha),
        );
        canvas.drawCircle(
          p,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = Colors.white.withValues(alpha: (isNext ? 1.0 : 0.72) * nodeAlpha),
        );

        final tp = TextPainter(
          text: TextSpan(
            text: labelOf(i),
            style: TextStyle(
              color: (isNext ? const Color(0xFF1B1F3A) : Colors.white)
                  .withValues(alpha: nodeAlpha),
              fontSize: isNext ? 15 : 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // 8. Stardust Burst Particles
    for (final p in particles) {
      final a = p.life.clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.x * w, p.y * h),
        p.r * (0.4 + 0.6 * a),
        Paint()..color = p.color.withValues(alpha: a),
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final dist = (b - a).distance;
    const step = 12.0;
    final count = (dist / step).floor();
    for (var i = 0; i < count; i += 2) {
      final t0 = i / math.max(1, count);
      final t1 = math.min(1.0, (i + 1) / math.max(1, count));
      canvas.drawLine(Offset.lerp(a, b, t0)!, Offset.lerp(a, b, t1)!, paint);
    }
  }

  /// Rich, lively, animated vector illustrations revealed upon connecting all stars!
  void _drawAnimatedReveal(Canvas canvas, String id, double r, double t) {
    final bob = math.sin(t * 3.0) * 6.0;
    canvas.translate(0, bob);

    switch (id) {
      case 'rocket':
        // Live flickering rocket exhaust flames!
        final fh = r * (0.46 + 0.16 * math.sin(t * 18).abs());
        canvas.drawPath(
          Path()
            ..moveTo(-r * 0.24, r * 0.56)
            ..quadraticBezierTo(0, r * 0.56 + fh, r * 0.24, r * 0.56)
            ..close(),
          Paint()..color = const Color(0xFFFF6D00),
        );
        canvas.drawPath(
          Path()
            ..moveTo(-r * 0.13, r * 0.56)
            ..quadraticBezierTo(0, r * 0.56 + fh * 0.65, r * 0.13, r * 0.56)
            ..close(),
          Paint()..color = const Color(0xFFFFF59D),
        );
        // Red side fins
        for (final s in const [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(s * r * 0.34, r * 0.14)
              ..lineTo(s * r * 0.72, r * 0.58)
              ..lineTo(s * r * 0.32, r * 0.52)
              ..close(),
            Paint()..color = const Color(0xFFEF4444),
          );
        }
        // Sleek white-silver rocket fuselage
        final body = Path()
          ..moveTo(0, -r * 0.92)
          ..quadraticBezierTo(r * 0.46, -r * 0.34, r * 0.36, r * 0.54)
          ..lineTo(-r * 0.36, r * 0.54)
          ..quadraticBezierTo(-r * 0.46, -r * 0.34, 0, -r * 0.92);
        canvas.drawPath(
          body,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFFFFFFF), Color(0xFFDCE6F5)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
        );
        // Red nosecone tip
        canvas.drawPath(
          Path()
            ..moveTo(0, -r * 0.92)
            ..quadraticBezierTo(r * 0.28, -r * 0.58, r * 0.28, -r * 0.42)
            ..lineTo(-r * 0.28, -r * 0.42)
            ..quadraticBezierTo(-r * 0.28, -r * 0.58, 0, -r * 0.92),
          Paint()..color = const Color(0xFFEF4444),
        );
        // Glowing blue porthole window
        canvas.drawCircle(
          Offset(0, -r * 0.06),
          r * 0.22,
          Paint()..color = const Color(0xFF334155),
        );
        canvas.drawCircle(
          Offset(0, -r * 0.06),
          r * 0.16,
          Paint()..color = const Color(0xFF38BDF8),
        );
        canvas.drawCircle(
          Offset(-r * 0.05, -r * 0.11),
          r * 0.05,
          Paint()..color = Colors.white.withValues(alpha: 0.8),
        );

      case 'butterfly':
        // Flapping radiant wings!
        final flap = 0.72 + 0.28 * math.sin(t * 7.5).abs();
        for (final s in const [-1.0, 1.0]) {
          canvas.save();
          canvas.scale(s * flap, 1.0);
          // Upper wing
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(r * 0.48, -r * 0.24),
              width: r * 0.86,
              height: r * 0.68,
            ),
            Paint()
              ..shader = const LinearGradient(
                colors: [Color(0xFFEC4899), Color(0xFF8B5CF6)],
              ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
          );
          // Lower wing
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(r * 0.36, r * 0.34),
              width: r * 0.64,
              height: r * 0.56,
            ),
            Paint()..color = const Color(0xFFF472B6),
          );
          // Golden wing spots
          canvas.drawCircle(
            Offset(r * 0.52, -r * 0.26),
            r * 0.14,
            Paint()..color = const Color(0xFFFDE047),
          );
          canvas.drawCircle(
            Offset(r * 0.38, r * 0.36),
            r * 0.10,
            Paint()..color = const Color(0xFF38BDF8),
          );
          canvas.restore();
        }
        // Body & cute antennae
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: r * 0.18, height: r * 0.92),
            const Radius.circular(14),
          ),
          Paint()..color = const Color(0xFF312E81),
        );
        for (final s in const [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(0, -r * 0.42)
              ..quadraticBezierTo(s * r * 0.16, -r * 0.72, s * r * 0.30, -r * 0.68),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = const Color(0xFFFDE047),
          );
          canvas.drawCircle(
            Offset(s * r * 0.30, -r * 0.68),
            4.5,
            Paint()..color = const Color(0xFFFDE047),
          );
        }

      case 'boat':
        canvas.rotate(math.sin(t * 2.4) * 0.06);
        // Mast
        canvas.drawLine(
          Offset(0, -r * 0.82),
          Offset(0, r * 0.26),
          Paint()
            ..color = const Color(0xFF92400E)
            ..strokeWidth = 5,
        );
        // Main sail
        canvas.drawPath(
          Path()
            ..moveTo(4, -r * 0.78)
            ..lineTo(r * 0.68, r * 0.14)
            ..lineTo(4, r * 0.14)
            ..close(),
          Paint()..color = Colors.white,
        );
        // Pink side sail
        canvas.drawPath(
          Path()
            ..moveTo(-4, -r * 0.56)
            ..lineTo(-r * 0.56, r * 0.14)
            ..lineTo(-4, r * 0.14)
            ..close(),
          Paint()..color = const Color(0xFFF472B6),
        );
        // Hull
        canvas.drawPath(
          Path()
            ..moveTo(-r * 0.80, r * 0.24)
            ..lineTo(r * 0.80, r * 0.24)
            ..lineTo(r * 0.56, r * 0.64)
            ..lineTo(-r * 0.56, r * 0.64)
            ..close(),
          Paint()..color = const Color(0xFF0EA5E9),
        );
        // Animated ocean wave ribbons underneath
        final wave = Path();
        for (var i = 0; i <= 16; i++) {
          final x = -r * 0.95 + (i / 16.0) * r * 1.9;
          final y = r * 0.68 + math.sin(i * 0.9 + t * 5) * 6;
          if (i == 0) {
            wave.moveTo(x, y);
          } else {
            wave.lineTo(x, y);
          }
        }
        canvas.drawPath(
          wave,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF38BDF8),
        );

      case 'house':
        // Curling chimney smoke puffs
        for (var i = 0; i < 3; i++) {
          final u = (t * 0.7 + i / 3.0) % 1.0;
          canvas.drawCircle(
            Offset(r * 0.42 + math.sin(u * 4) * 6, -r * 0.55 - u * 36),
            6 + u * 8,
            Paint()..color = Colors.white.withValues(alpha: (1 - u) * 0.5),
          );
        }
        // Chimney
        canvas.drawRect(
          Rect.fromLTWH(r * 0.30, -r * 0.66, r * 0.22, r * 0.36),
          Paint()..color = const Color(0xFFB91C1C),
        );
        // Warm cream walls
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, r * 0.24), width: r * 1.15, height: r * 0.92),
            const Radius.circular(14),
          ),
          Paint()..color = const Color(0xFFFFF3E0),
        );
        // Terracotta roof
        canvas.drawPath(
          Path()
            ..moveTo(0, -r * 0.82)
            ..lineTo(r * 0.78, -r * 0.14)
            ..lineTo(-r * 0.78, -r * 0.14)
            ..close(),
          Paint()..color = const Color(0xFFF97316),
        );
        // Glowing golden windows & cozy door
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, r * 0.42), width: r * 0.34, height: r * 0.52),
            const Radius.circular(14),
          ),
          Paint()..color = const Color(0xFF9A3412),
        );
        for (final sx in const [-0.34, 0.34]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(sx * r, r * 0.16), width: r * 0.24, height: r * 0.24),
              const Radius.circular(6),
            ),
            Paint()..color = const Color(0xFFFDE047),
          );
        }

      case 'cat':
        // Cute Astro Kitty ears
        for (final s in const [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(s * r * 0.18, -r * 0.44)
              ..lineTo(s * r * 0.64, -r * 0.80)
              ..lineTo(s * r * 0.66, -r * 0.16)
              ..close(),
            Paint()..color = const Color(0xFFF59E0B),
          );
          canvas.drawPath(
            Path()
              ..moveTo(s * r * 0.28, -r * 0.44)
              ..lineTo(s * r * 0.56, -r * 0.68)
              ..lineTo(s * r * 0.56, -r * 0.24)
              ..close(),
            Paint()..color = const Color(0xFFF9A8D4),
          );
        }
        // Round kitty head
        canvas.drawCircle(Offset.zero, r * 0.68, Paint()..color = const Color(0xFFFBBF24));
        // Blinking eyes!
        final blink = (t % 3.2) > 3.05;
        for (final s in const [-1.0, 1.0]) {
          final ec = Offset(s * r * 0.24, -r * 0.08);
          if (blink) {
            canvas.drawLine(
              ec + const Offset(-9, 0),
              ec + const Offset(9, 0),
              Paint()
                ..color = const Color(0xFF1F2937)
                ..strokeWidth = 3.5
                ..strokeCap = StrokeCap.round,
            );
          } else {
            canvas.drawCircle(ec, r * 0.11, Paint()..color = const Color(0xFF1F2937));
            canvas.drawCircle(ec + const Offset(-3, -3), r * 0.04, Paint()..color = Colors.white);
          }
          // Rosy cheeks
          canvas.drawOval(
            Rect.fromCenter(center: Offset(s * r * 0.36, r * 0.14), width: 16, height: 10),
            Paint()..color = const Color(0xFFF472B6).withValues(alpha: 0.6),
          );
        }
        // Pink nose & smile
        canvas.drawCircle(Offset(0, r * 0.10), 6, Paint()..color = const Color(0xFFEC4899));

      case 'crown':
        final cr = Path()
          ..moveTo(-r * 0.78, -r * 0.32)
          ..lineTo(-r * 0.36, r * 0.06)
          ..lineTo(0, -r * 0.62)
          ..lineTo(r * 0.36, r * 0.06)
          ..lineTo(r * 0.78, -r * 0.32)
          ..lineTo(r * 0.64, r * 0.54)
          ..lineTo(-r * 0.64, r * 0.54)
          ..close();
        canvas.drawPath(
          cr,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFFDE047), Color(0xFFF59E0B)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
        );
        // Sparkling gems
        canvas.drawCircle(Offset(0, r * 0.22), 11, Paint()..color = const Color(0xFFEC4899));
        canvas.drawCircle(Offset(-r * 0.36, r * 0.28), 8, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawCircle(Offset(r * 0.36, r * 0.28), 8, Paint()..color = const Color(0xFF22C55E));

      case 'whale':
        // Sparkling water spout fountain!
        for (final s in const [-1.0, 1.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(-r * 0.12, -r * 0.42)
              ..quadraticBezierTo(
                -r * 0.12 + s * r * 0.22,
                -r * 0.88 - math.sin(t * 6).abs() * 8,
                -r * 0.12 + s * r * 0.40,
                -r * 0.62,
              ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.5
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFF7DD3FC),
          );
        }
        // Plump whale body + tail
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-r * 0.08, r * 0.06), width: r * 1.32, height: r * 0.90),
          Paint()..color = const Color(0xFF0EA5E9),
        );
        canvas.drawPath(
          Path()
            ..moveTo(r * 0.42, r * 0.08)
            ..lineTo(r * 0.84, -r * 0.28)
            ..lineTo(r * 0.78, r * 0.26)
            ..close(),
          Paint()..color = const Color(0xFF0284C7),
        );
        canvas.drawCircle(Offset(-r * 0.36, 0), 7, Paint()..color = const Color(0xFF0F172A));
        canvas.drawCircle(Offset(-r * 0.38, -2), 2.5, Paint()..color = Colors.white);

      case 'star':
      default:
        // Spinning radiant starlight rays + smiling 3D star!
        canvas.save();
        canvas.rotate(t * 0.6);
        final rayP = Paint()
          ..color = const Color(0xFFFFF59D).withValues(alpha: 0.45)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            Offset(math.cos(a), math.sin(a)) * r * 0.88,
            Offset(math.cos(a), math.sin(a)) * r * 1.15,
            rayP,
          );
        }
        canvas.restore();
        final st = Path();
        for (var i = 0; i < 10; i++) {
          final a = -math.pi / 2 + i * math.pi / 5;
          final rad = i.isEven ? r * 0.88 : r * 0.40;
          final pt = Offset(math.cos(a) * rad, math.sin(a) * rad);
          if (i == 0) {
            st.moveTo(pt.dx, pt.dy);
          } else {
            st.lineTo(pt.dx, pt.dy);
          }
        }
        st.close();
        canvas.drawPath(
          st,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xFFFFF59D), Color(0xFFFACC15), Color(0xFFF59E0B)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
        );
        // Cute smiling face
        for (final s in const [-1.0, 1.0]) {
          canvas.drawCircle(Offset(s * r * 0.16, -r * 0.04), 5.5, Paint()..color = const Color(0xFF78350F));
        }
        canvas.drawArc(
          Rect.fromCenter(center: Offset(0, r * 0.06), width: r * 0.30, height: r * 0.22),
          0.1,
          math.pi - 0.2,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF78350F),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _ProSpaceConstellationPainter old) =>
      old.version != version ||
      old.connected != connected ||
      old.won != won ||
      old.constellation != constellation;
}
