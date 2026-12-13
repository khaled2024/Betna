import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/game_sfx.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

enum _BalloonMode { numbers, letters, colors }

class _ColorTarget {
  const _ColorTarget(this.id, this.ar, this.en, this.color);
  final String id;
  final String ar;
  final String en;
  final Color color;
}

const _balloonColors = <_ColorTarget>[
  _ColorTarget('red', 'أحمر', 'Red', Color(0xFFEF4444)),
  _ColorTarget('blue', 'أزرق', 'Blue', Color(0xFF3B82F6)),
  _ColorTarget('green', 'أخضر', 'Green', Color(0xFF22C55E)),
  _ColorTarget('yellow', 'أصفر', 'Yellow', Color(0xFFF59E0B)),
  _ColorTarget('purple', 'بنفسجي', 'Purple', Color(0xFF8B5CF6)),
  _ColorTarget('pink', 'وردي', 'Pink', Color(0xFFEC4899)),
];

const _balloonNumbers = ['١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '١٠'];
const _balloonLetters = [
  'أ',
  'ب',
  'ت',
  'ث',
  'ج',
  'ح',
  'د',
  'ر',
  'س',
  'ش',
  'ع',
  'ف',
  'ك',
  'ل',
  'م',
  'ن',
  'و',
  'ي',
];

class _FlyingBalloon {
  _FlyingBalloon({
    required this.id,
    required this.label,
    required this.valueKey,
    required this.color,
    required this.x,
    required this.y,
    required this.speed,
    required this.phase,
  });

  final int id;
  final String label;
  final String valueKey;
  final Color color;
  double x;
  double y;
  final double speed;
  final double phase;
}

class _BurstParticle {
  _BurstParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.r,
    required this.life,
  });

  double x;
  double y;
  double vx;
  double vy;
  final Color color;
  final double r;
  double life;
}

/// Interactive Balloon Pop arcade game: glossy balloons float up carrying
/// numbers, Arabic letters, or colors — tap the target balloon for a colorful splash!
class BalloonPopGameScreen extends ConsumerStatefulWidget {
  const BalloonPopGameScreen({super.key});

  @override
  ConsumerState<BalloonPopGameScreen> createState() =>
      _BalloonPopGameScreenState();
}

class _BalloonPopGameScreenState extends ConsumerState<BalloonPopGameScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..addListener(_step);

  final _rng = math.Random();
  final List<_FlyingBalloon> _balloons = [];
  final List<_BurstParticle> _particles = [];

  _BalloonMode _mode = _BalloonMode.numbers;
  String _targetKey = '١';
  String _targetLabelAr = '١';
  String _targetLabelEn = '1';
  Color _targetColor = const Color(0xFFEF4444);

  int _score = 0;
  int _streak = 0;
  int _nextId = 0;
  double _lastTick = 0;
  double _time = 0;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _pickNewTarget();
    _seedBalloons();
    _ticker.repeat();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _pickNewTarget() {
    if (_mode == _BalloonMode.numbers) {
      final idx = _rng.nextInt(_balloonNumbers.length);
      _targetKey = _balloonNumbers[idx];
      _targetLabelAr = 'رقم ${_balloonNumbers[idx]}';
      _targetLabelEn = 'number ${idx + 1}';
      _targetColor = _balloonColors[idx % _balloonColors.length].color;
    } else if (_mode == _BalloonMode.letters) {
      final l = _balloonLetters[_rng.nextInt(_balloonLetters.length)];
      _targetKey = l;
      _targetLabelAr = 'حرف «$l»';
      _targetLabelEn = 'letter "$l"';
      _targetColor =
          _balloonColors[_rng.nextInt(_balloonColors.length)].color;
    } else {
      final c = _balloonColors[_rng.nextInt(_balloonColors.length)];
      _targetKey = c.id;
      _targetLabelAr = 'اللون ${c.ar}';
      _targetLabelEn = '${c.en} balloon';
      _targetColor = c.color;
    }
  }

  void _seedBalloons() {
    _balloons.clear();
    for (var i = 0; i < 6; i++) {
      _balloons.add(
        _makeBalloon(
          forceTarget: i == 1 || i == 4,
          startY: 0.28 + i * 0.14,
        ),
      );
    }
  }

  _FlyingBalloon _makeBalloon({required bool forceTarget, double? startY}) {
    final x = 0.14 + _rng.nextDouble() * 0.72;
    final y = startY ?? (1.08 + _rng.nextDouble() * 0.18);
    final speed = 0.11 + _rng.nextDouble() * 0.07;

    if (_mode == _BalloonMode.numbers) {
      final val = forceTarget
          ? _targetKey
          : _balloonNumbers[_rng.nextInt(_balloonNumbers.length)];
      final c = _balloonColors[_rng.nextInt(_balloonColors.length)].color;
      return _FlyingBalloon(
        id: _nextId++,
        label: val,
        valueKey: val,
        color: c,
        x: x,
        y: y,
        speed: speed,
        phase: _rng.nextDouble() * math.pi * 2,
      );
    }
    if (_mode == _BalloonMode.letters) {
      final val = forceTarget
          ? _targetKey
          : _balloonLetters[_rng.nextInt(_balloonLetters.length)];
      final c = _balloonColors[_rng.nextInt(_balloonColors.length)].color;
      return _FlyingBalloon(
        id: _nextId++,
        label: val,
        valueKey: val,
        color: c,
        x: x,
        y: y,
        speed: speed,
        phase: _rng.nextDouble() * math.pi * 2,
      );
    }

    final cObj = forceTarget
        ? _balloonColors.firstWhere((e) => e.id == _targetKey)
        : _balloonColors[_rng.nextInt(_balloonColors.length)];
    return _FlyingBalloon(
      id: _nextId++,
      label: '🎈',
      valueKey: cObj.id,
      color: cObj.color,
      x: x,
      y: y,
      speed: speed,
      phase: _rng.nextDouble() * math.pi * 2,
    );
  }

  void _step() {
    final now = _ticker.value * 60.0;
    var dt = now - _lastTick;
    _lastTick = now;
    if (dt < 0 || dt > 0.15) dt = 0.016;
    _time += dt;

    for (final b in _balloons) {
      b.y -= b.speed * dt;
      b.x += math.sin(_time * 2.2 + b.phase) * 0.015 * dt;
    }
    _balloons.removeWhere((b) => b.y < -0.15);

    while (_balloons.length < 6) {
      final hasTarget = _balloons.any((b) => b.valueKey == _targetKey);
      _balloons.add(_makeBalloon(forceTarget: !hasTarget));
    }

    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 0.65 * dt;
      p.life -= dt * 1.9;
    }
    _particles.removeWhere((p) => p.life <= 0);

    _version++;
    if (mounted) setState(() {});
  }

  Future<void> _onTapSky(Offset local, Size size) async {
    final copy = ref.read(appCopyProvider);
    for (var i = _balloons.length - 1; i >= 0; i--) {
      final b = _balloons[i];
      final center = Offset(b.x * size.width, b.y * size.height);
      if ((local - center).distance <= 48) {
        if (b.valueKey == _targetKey) {
          HapticFeedback.mediumImpact();
          GameSfx.balloonPop();
          // Colorful paint-splash burst!
          for (var k = 0; k < 14; k++) {
            final a = (k / 14.0) * math.pi * 2 + _rng.nextDouble() * 0.3;
            final sp = 0.16 + _rng.nextDouble() * 0.24;
            _particles.add(
              _BurstParticle(
                x: b.x,
                y: b.y,
                vx: math.cos(a) * sp,
                vy: math.sin(a) * sp - 0.10,
                color: k.isEven ? b.color : const Color(0xFFFFD54F),
                r: 4 + _rng.nextDouble() * 5,
                life: 1.0,
              ),
            );
          }
          _balloons.removeAt(i);
          _score++;
          _streak++;
          _pickNewTarget();
          // Guarantee target balloon is on screen
          if (!_balloons.any((e) => e.valueKey == _targetKey)) {
            _balloons.add(_makeBalloon(forceTarget: true, startY: 0.96));
          }
          if (_score % 6 == 0) {
            GameSfx.win();
            showConfettiBurst(context);
            try {
              await ref
                  .read(starsProvider.notifier)
                  .give(copy.t('فرقع البالونات 🎈', 'Balloon Pop 🎈'));
            } catch (_) {}
          }
          setState(() {});
        } else {
          HapticFeedback.lightImpact();
          GameSfx.wrong();
          setState(() => _streak = 0);
          showGameToast(
            context,
            emoji: '🎈',
            message: copy.t(
              'دور على $_targetLabelAr!',
              'Find $_targetLabelEn!',
            ),
          );
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final dark = isDarkOf(context);

    return KidsPlayFrame(
      title: copy.t('فرقع البالونات', 'Balloon Pop'),
      world: GameWorld.sky,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(
          children: [
            // Mode Switcher
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: cardColorOf(context).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: hairlineOf(context)),
              ),
              child: Row(
                children: [
                  for (final m in _BalloonMode.values)
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _mode = m;
                            _pickNewTarget();
                            _seedBalloons();
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _mode == m
                                ? const Color(0xFF0EA5E9)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            switch (m) {
                              _BalloonMode.numbers => copy.t('أرقام ١٢٣', '123'),
                              _BalloonMode.letters => copy.t('حروف أ ب', 'ABC'),
                              _BalloonMode.colors => copy.t('ألوان 🎨', 'Colors'),
                            },
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: _mode == m ? Colors.white : inkOf(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Target Banner + Streak
            Row(
              children: [
                Expanded(
                  child: ArcadePromptPill(
                    emoji: '🎈',
                    accent: _targetColor,
                    text: copy.t(
                      'فرقع $_targetLabelAr! (النتيجة: $_score)',
                      'Pop ${ar ? _targetLabelAr : _targetLabelEn}! ($_score)',
                    ),
                  ),
                ),
                if (_streak >= 2) ...[
                  const SizedBox(width: 6),
                  ArcadeStreakBadge(streak: _streak),
                ],
              ],
            ),

            const SizedBox(height: 10),

            // Animated Sky Stage
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: dark
                        ? const [Color(0xFF141B38), Color(0xFF1E294D)]
                        : const [Color(0xFF8CD6FF), Color(0xFFDFF4FF)],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: dark ? const Color(0xFF344570) : Colors.white,
                    width: 4,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x220284C7),
                      blurRadius: 18,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final sz = c.biggest;
                      return GestureDetector(
                        onTapDown: (d) => _onTapSky(d.localPosition, sz),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: sz,
                            painter: _BalloonSkyPainter(
                              balloons: _balloons,
                              particles: _particles,
                              t: _time,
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
          ],
        ),
      ),
    );
  }
}

class _BalloonSkyPainter extends CustomPainter {
  const _BalloonSkyPainter({
    required this.balloons,
    required this.particles,
    required this.t,
    required this.version,
  });

  final List<_FlyingBalloon> balloons;
  final List<_BurstParticle> particles;
  final double t;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft clouds
    final cp = Paint()..color = Colors.white.withValues(alpha: 0.45);
    for (var i = 0; i < 3; i++) {
      final cx = ((w * (0.2 + i * 0.35) + t * (10 + i * 3)) % (w + 100)) - 50;
      final cy = h * (0.16 + i * 0.24);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 72, height: 22),
          const Radius.circular(99),
        ),
        cp,
      );
      canvas.drawCircle(Offset(cx - 12, cy - 8), 14, cp);
      canvas.drawCircle(Offset(cx + 12, cy - 10), 16, cp);
    }

    // Glossy 3D Balloons
    for (final b in balloons) {
      final cx = b.x * w;
      final cy = b.y * h;
      const bw = 62.0;
      const bh = 74.0;

      // Swaying string
      final sway = math.sin(t * 3.5 + b.phase) * 7;
      final sp = Path()
        ..moveTo(cx, cy + bh * 0.5)
        ..quadraticBezierTo(cx + sway, cy + bh * 0.78, cx - sway * 0.5, cy + bh * 1.05);
      canvas.drawPath(
        sp,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = Colors.white.withValues(alpha: 0.75),
      );

      // Balloon knot
      final knot = Path()
        ..moveTo(cx - 5, cy + bh * 0.5 + 4)
        ..lineTo(cx + 5, cy + bh * 0.5 + 4)
        ..lineTo(cx, cy + bh * 0.48)
        ..close();
      canvas.drawPath(knot, Paint()..color = b.color);

      // Glossy oval body
      final rect = Rect.fromCenter(center: Offset(cx, cy), width: bw, height: bh);
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            radius: 0.9,
            colors: [
              Color.lerp(b.color, Colors.white, 0.38)!,
              b.color,
              Color.lerp(b.color, Colors.black, 0.22)!,
            ],
          ).createShader(rect),
      );
      // Specular shine
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - 13, cy - 16),
          width: 11,
          height: 20,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.38),
      );

      // Crisp label
      if (b.label != '🎈') {
        final tp = TextPainter(
          text: TextSpan(
            text: b.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              shadows: [Shadow(color: Color(0x66000000), blurRadius: 4)],
            ),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
      }
    }

    // Burst splash particles
    for (final p in particles) {
      canvas.drawCircle(
        Offset(p.x * w, p.y * h),
        p.r * p.life.clamp(0.2, 1.0),
        Paint()..color = p.color.withValues(alpha: p.life.clamp(0.0, 1.0)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BalloonSkyPainter old) =>
      old.version != version;
}
