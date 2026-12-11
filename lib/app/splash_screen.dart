import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../core/storage/storage.dart';
import '../core/ui/motion.dart';
import '../features/profiles/data/profile.dart';
import '../features/profiles/logic/profiles_provider.dart';
import '../features/profiles/ui/avatar_view.dart';
import '../features/profiles/ui/profiles_screen.dart';
import '../features/settings/logic/app_language_provider.dart';
import '../features/settings/logic/splash_sound_provider.dart';
import 'onboarding_screen.dart';
import 'theme.dart';

/// Morning jingle (Proposal 1: Warm Home Kalimba & Harp — 05:00 to 17:59).
const splashMorningAudioAsset = 'assets/audio/splash/betna_morning.m4a';

/// Evening jingle (Proposal 4: Cinematic Piano & Starlight — 18:00 to 04:59).
const splashEveningAudioAsset = 'assets/audio/splash/betna_evening.m4a';

/// Selects the morning or evening Betna sonic logo based on local time.
String splashAudioAssetFor(DateTime now) =>
    (now.hour >= 5 && now.hour < 18)
        ? splashMorningAudioAsset
        : splashEveningAudioAsset;

/// Cinematic animated splash screen for Betna / Our Home.
/// Features a path-drawn cozy home emblem, rising heart chimney puffs,
/// rotating luminous halo, twinkling 4-point stars + shooting star,
/// shimmering calligraphy title, and staggered live family avatars.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _timeline = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  Timer? _navTimer;
  bool _navigated = false;
  AudioPlayer? _audioPlayer;
  bool _audioStarted = false;

  // Stage 1: Emblem container pop-in
  late final Animation<double> _badgeScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.35,
        end: 1.08,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 60,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.08,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 40,
    ),
  ]).animate(
    CurvedAnimation(parent: _timeline, curve: const Interval(0.0, 0.34)),
  );

  late final Animation<double> _badgeOpacity = CurvedAnimation(
    parent: _timeline,
    curve: const Interval(0.0, 0.22, curve: Curves.easeOut),
  );

  // Stage 2: Vector stroke draw of the house roof + walls (0.14 -> 0.56)
  late final Animation<double> _houseDraw = CurvedAnimation(
    parent: _timeline,
    curve: const Interval(0.14, 0.56, curve: Curves.easeInOutCubic),
  );

  // Stage 3: Warm heart bloom inside the house (0.46 -> 0.72)
  late final Animation<double> _heartBloom = CurvedAnimation(
    parent: _timeline,
    curve: const Interval(0.46, 0.72, curve: Curves.elasticOut),
  );

  // Stage 4: Expanding ripple rings (0.12 -> 0.78)
  late final Animation<double> _ripple = CurvedAnimation(
    parent: _timeline,
    curve: const Interval(0.12, 0.78, curve: Curves.easeOutQuart),
  );

  // Stage 5: Brand title slide & fade (0.42 -> 0.72)
  late final Animation<double> _titleOpacity = CurvedAnimation(
    parent: _timeline,
    curve: const Interval(0.42, 0.70, curve: Curves.easeOut),
  );
  late final Animation<Offset> _titleSlide = Tween<Offset>(
    begin: const Offset(0, 0.38),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.42, 0.72, curve: Curves.easeOutCubic),
    ),
  );

  // Stage 6: Subtitle & family pill (0.58 -> 0.92)
  late final Animation<double> _subOpacity = CurvedAnimation(
    parent: _timeline,
    curve: const Interval(0.58, 0.84, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    _timeline.forward();
    _loop.repeat();
    final soundOn = ref.read(splashSoundEnabledProvider);
    if (soundOn) unawaited(_playJingle());
    _navTimer = Timer(
      Duration(milliseconds: soundOn ? 3500 : 2850),
      _goHome,
    );
  }

  Future<void> _playJingle() async {
    try {
      final player = AudioPlayer();
      _audioPlayer = player;
      final asset = splashAudioAssetFor(DateTime.now());
      await player.setAsset(asset);
      if (!mounted) {
        await player.dispose();
        return;
      }
      await player.setVolume(0.86);
      _audioStarted = true;
      unawaited(player.play());
    } catch (_) {
      // Silently ignore on platforms/tests without native audio plugins.
      _audioStarted = false;
    }
  }

  Future<void> _fadeOutAndDispose(AudioPlayer player) async {
    try {
      for (final vol in const [0.62, 0.38, 0.18, 0.0]) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await player.setVolume(vol);
      }
      await player.stop();
    } catch (_) {
      // Ignore audio errors on teardown.
    } finally {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context) && !_navigated) {
      _timeline.value = 1;
      _loop.stop();
      _navTimer?.cancel();
      _navTimer = Timer(const Duration(milliseconds: 850), _goHome);
    }
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _navTimer?.cancel();
    final needsTour =
        Storage.isReady && Storage.read(StorageKeys.onboardingDone) != true;
    final Widget destination = needsTour
        ? const OnboardingScreen()
        : const ProfilesScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 560),
        pageBuilder: (_, _, _) => destination,
        transitionsBuilder: (_, animation, _, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final scale = Tween<double>(begin: 0.94, end: 1.0).animate(curve);
          return FadeTransition(
            opacity: curve,
            child: ScaleTransition(scale: scale, child: child),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _timeline.dispose();
    _loop.dispose();
    final player = _audioPlayer;
    _audioPlayer = null;
    if (player != null) {
      if (_audioStarted) {
        unawaited(_fadeOutAndDispose(player));
      } else {
        unawaited(player.dispose().catchError((_) {}));
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final dark = isDarkOf(context);
    final brand = brandOf(context);
    final profiles = ref.watch(profilesProvider);
    final mom = profiles[ProfileId.mom]!;
    final kids = ref.watch(kidProfilesProvider);
    final family = <Profile>[mom, ...kids.take(5)];

    final bgColors = dark
        ? const [Color(0xFF141122), Color(0xFF251B3D), Color(0xFF12101C)]
        : [
            const Color(0xFFFFFAF4),
            Color.alphaBlend(
              brand.withValues(alpha: 0.12),
              const Color(0xFFFFF4FA),
            ),
            const Color(0xFFF2EEFF),
          ];

    return GestureDetector(
      onTap: _goHome,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: bgColors,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Aurora sky + 4-point twinkling stars + shooting star comet
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_loop, _timeline]),
                  builder: (context, _) => CustomPaint(
                    painter: _CinematicBackdropPainter(
                      loop: _loop.value,
                      intro: _timeline.value,
                      brand: brand,
                      dark: dark,
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 3),

                    // Hero animated emblem
                    SizedBox(
                      width: 240,
                      height: 240,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Rippling halo rings
                          AnimatedBuilder(
                            animation: Listenable.merge([_ripple, _loop]),
                            builder: (context, _) {
                              final wave = math.sin(_loop.value * 2 * math.pi);
                              return CustomPaint(
                                size: const Size(240, 240),
                                painter: _HaloRingsPainter(
                                  expand: _ripple.value,
                                  spin: _loop.value * 2 * math.pi,
                                  pulse: wave,
                                  brand: brand,
                                  dark: dark,
                                ),
                              );
                            },
                          ),

                          // Rising heart/sparkle puffs from chimney
                          AnimatedBuilder(
                            animation: Listenable.merge([_timeline, _loop]),
                            builder: (context, _) {
                              if (_timeline.value < 0.45) {
                                return const SizedBox.shrink();
                              }
                              return CustomPaint(
                                size: const Size(220, 220),
                                painter: _ChimneyPuffsPainter(
                                  t: _loop.value,
                                  fadeIn: ((_timeline.value - 0.45) / 0.25)
                                      .clamp(0.0, 1.0),
                                  brand: brand,
                                ),
                              );
                            },
                          ),

                          // Main Emblem Medallion
                          FadeTransition(
                            opacity: _badgeOpacity,
                            child: ScaleTransition(
                              scale: _badgeScale,
                              child: Container(
                                width: 132,
                                height: 132,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      brand,
                                      Color.lerp(
                                        brand,
                                        const Color(0xFFFFB347),
                                        0.42,
                                      )!,
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    width: 2.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: brand.withValues(alpha: 0.42),
                                      blurRadius: 36,
                                      offset: const Offset(0, 16),
                                    ),
                                    BoxShadow(
                                      color: const Color(
                                        0xFFFFB347,
                                      ).withValues(alpha: 0.22),
                                      blurRadius: 24,
                                      offset: const Offset(0, -6),
                                    ),
                                  ],
                                ),
                                child: AnimatedBuilder(
                                  animation: Listenable.merge([
                                    _houseDraw,
                                    _heartBloom,
                                    _loop,
                                  ]),
                                  builder: (context, _) {
                                    final beat =
                                        1.0 +
                                        0.06 *
                                            math.sin(
                                              _loop.value * 4 * math.pi,
                                            );
                                    return CustomPaint(
                                      painter: _AnimatedHousePainter(
                                        drawProgress: _houseDraw.value,
                                        heartScale:
                                            _heartBloom.value.clamp(0.0, 1.4) *
                                            beat,
                                        brand: brand,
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

                    const SizedBox(height: 6),

                    // Rich Brand-Tinted Shimmering Title (high-contrast rose/blue, never harsh black)
                    FadeTransition(
                      opacity: _titleOpacity,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              child: Text(
                                ar ? 'بيتنا' : 'Our Home',
                                style: TextStyle(
                                  fontFamily: ar ? 'ArefRuqaa' : appFont,
                                  fontSize: ar ? 58 : 44,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.transparent,
                                  height: ar ? 1.45 : 1.2,
                                  shadows: [
                                    Shadow(
                                      color: brand.withValues(
                                        alpha: dark ? 0.45 : 0.22,
                                      ),
                                      blurRadius: dark ? 22 : 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            AnimatedBuilder(
                              animation: _loop,
                              builder: (context, child) {
                                final sweep = (_loop.value * 2.4) - 0.7;
                                final deepBrand = Color.lerp(
                                  brand,
                                  const Color(0xFF2B1330),
                                  0.26,
                                )!;
                                final highlightBrand = Color.lerp(
                                  brand,
                                  Colors.white,
                                  0.28,
                                )!;
                                return ShaderMask(
                                  blendMode: BlendMode.srcIn,
                                  shaderCallback: (bounds) => LinearGradient(
                                    begin: Alignment(sweep - 0.55, -0.3),
                                    end: Alignment(sweep + 0.55, 0.3),
                                    colors: dark
                                        ? const [
                                            Colors.white,
                                            Color(0xFFFFE59E),
                                            Colors.white,
                                          ]
                                        : [
                                            deepBrand,
                                            brand,
                                            highlightBrand,
                                            brand,
                                            deepBrand,
                                          ],
                                  ).createShader(bounds.inflate(24)),
                                  child: child,
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                child: Text(
                                  ar ? 'بيتنا' : 'Our Home',
                                  style: TextStyle(
                                    fontFamily: ar ? 'ArefRuqaa' : appFont,
                                    fontSize: ar ? 58 : 44,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: ar ? 1.45 : 1.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 2),

                    // Warm subtitle
                    FadeTransition(
                      opacity: _subOpacity,
                      child: Text(
                        ar
                            ? 'بيتك الدافي في إيدك ✨'
                            : 'Your warm family home ✨',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ),

                    const Spacer(flex: 2),

                    // Staggered Frosted Family Pill
                    FadeTransition(
                      opacity: _subOpacity,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: cardColorOf(context).withValues(
                                alpha: dark ? 0.55 : 0.78,
                              ),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: brand.withValues(alpha: 0.2),
                                width: 1.2,
                              ),
                              boxShadow: softShadowOf(context),
                            ),
                            child: AnimatedBuilder(
                              animation: _timeline,
                              builder: (context, _) {
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var i = 0; i < family.length; i++) ...[
                                      if (i > 0) const SizedBox(width: 8),
                                      _StaggeredAvatar(
                                        profile: family[i],
                                        color: i == 0
                                            ? brand
                                            : family[i].accent,
                                        progress: ((_timeline.value -
                                                    (0.58 + i * 0.06)) /
                                                0.22)
                                            .clamp(0.0, 1.0),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Subtle glowing progress bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 110),
                      child: AnimatedBuilder(
                        animation: _timeline,
                        builder: (context, _) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: _timeline.value,
                              minHeight: 3.5,
                              backgroundColor: brand.withValues(alpha: 0.14),
                              valueColor: AlwaysStoppedAnimation(
                                brand.withValues(alpha: 0.72),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 28),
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

class _StaggeredAvatar extends StatelessWidget {
  const _StaggeredAvatar({
    required this.profile,
    required this.color,
    required this.progress,
  });

  final Profile profile;
  final Color color;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final eased = Curves.easeOutBack.transform(progress);
    return Opacity(
      opacity: progress.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 0.4 + 0.6 * eased,
        child: AvatarView(profile: profile, size: 36, color: color),
      ),
    );
  }
}

/// Draws the house stroke-by-stroke using PathMetrics, then blooms the heart.
class _AnimatedHousePainter extends CustomPainter {
  const _AnimatedHousePainter({
    required this.drawProgress,
    required this.heartScale,
    required this.brand,
  });

  final double drawProgress;
  final double heartScale;
  final Color brand;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Subtle glass sheen arc at top of medallion
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.48));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy - 30), width: 88, height: 42),
      sheenPaint,
    );

    // 1) Animated roof stroke
    final roof = Path()
      ..moveTo(cx - 35, cy - 2)
      ..lineTo(cx, cy - 31)
      ..lineTo(cx + 35, cy - 2);

    // 2) Animated house walls + rounded bottom
    final walls = Path()
      ..moveTo(cx - 24, cy - 4)
      ..lineTo(cx - 24, cy + 23)
      ..quadraticBezierTo(cx - 24, cy + 31, cx - 15, cy + 31)
      ..lineTo(cx + 15, cy + 31)
      ..quadraticBezierTo(cx + 24, cy + 31, cx + 24, cy + 23)
      ..lineTo(cx + 24, cy - 4);

    // Soft white fill fades in once walls are mostly drawn
    final fillAlpha = ((drawProgress - 0.55) / 0.45).clamp(0.0, 1.0);
    if (fillAlpha > 0) {
      final fillPath = Path()
        ..moveTo(cx - 24, cy - 4)
        ..lineTo(cx, cy - 24)
        ..lineTo(cx + 24, cy - 4)
        ..lineTo(cx + 24, cy + 23)
        ..quadraticBezierTo(cx + 24, cy + 31, cx + 15, cy + 31)
        ..lineTo(cx - 15, cy + 31)
        ..quadraticBezierTo(cx - 24, cy + 31, cx - 24, cy + 23)
        ..close();
      canvas.drawPath(
        fillPath,
        Paint()..color = Colors.white.withValues(alpha: fillAlpha * 0.96),
      );
    }

    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    _drawPartialPath(canvas, roof, (drawProgress * 1.4).clamp(0.0, 1.0), strokePaint);
    _drawPartialPath(
      canvas,
      walls,
      ((drawProgress - 0.25) / 0.75).clamp(0.0, 1.0),
      strokePaint,
    );

    // 3) Glowing beating heart inside
    if (heartScale > 0.01) {
      canvas.save();
      canvas.translate(cx, cy + 12);
      canvas.scale(heartScale);

      final heart = Path()
        ..moveTo(0, 11)
        ..cubicTo(-16, 1, -15, -12, 0, -4.5)
        ..cubicTo(15, -12, 16, 1, 0, 11);

      // Soft warm glow behind heart
      canvas.drawPath(
        heart,
        Paint()
          ..color = brand.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawPath(heart, Paint()..color = brand);
      canvas.restore();
    }
  }

  void _drawPartialPath(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    for (final metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * t);
      canvas.drawPath(extract, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedHousePainter old) =>
      old.drawProgress != drawProgress ||
      old.heartScale != heartScale ||
      old.brand != brand;
}

class _HaloRingsPainter extends CustomPainter {
  const _HaloRingsPainter({
    required this.expand,
    required this.spin,
    required this.pulse,
    required this.brand,
    required this.dark,
  });

  final double expand;
  final double spin;
  final double pulse;
  final Color brand;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Rotating luminous sweep ring
    final ringRadius = 78 + expand * 16 + pulse * 3;
    final sweepPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: 2 * math.pi,
        transform: GradientRotation(spin),
        colors: [
          brand.withValues(alpha: 0.0),
          brand.withValues(alpha: 0.55),
          const Color(0xFFFFB347).withValues(alpha: 0.7),
          brand.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: ringRadius));
    canvas.drawCircle(center, ringRadius, sweepPaint);

    // Outer soft ripple
    final outerRadius = 92 + expand * 26 - pulse * 2;
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = brand.withValues(alpha: (1 - expand * 0.55) * 0.24),
    );

    // Inner ambient glow disc (RadialGradient avoids per-frame GPU blur pass)
    final glowRadius = 90 + pulse * 3;
    canvas.drawCircle(
      center,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            brand.withValues(alpha: dark ? 0.20 : 0.11),
            brand.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
    );
  }

  @override
  bool shouldRepaint(covariant _HaloRingsPainter old) =>
      old.expand != expand ||
      old.spin != spin ||
      old.pulse != pulse ||
      old.brand != brand;
}

class _ChimneyPuffsPainter extends CustomPainter {
  const _ChimneyPuffsPainter({
    required this.t,
    required this.fadeIn,
    required this.brand,
  });

  final double t;
  final double fadeIn;
  final Color brand;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(size.width / 2 + 24, size.height / 2 - 58);
    for (var i = 0; i < 3; i++) {
      final p = (t * 1.5 + i / 3) % 1.0;
      final alpha = (math.sin(p * math.pi) * fadeIn * 0.75).clamp(0.0, 1.0);
      final pos = Offset(
        base.dx + math.sin(p * math.pi * 2) * 8 + p * 12,
        base.dy - p * 44,
      );
      final r = 4.5 + p * 5.0;
      canvas.drawCircle(
        pos,
        r,
        Paint()..color = Color.lerp(brand, const Color(0xFFFFB347), p)!
            .withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ChimneyPuffsPainter old) =>
      old.t != t || old.fadeIn != fadeIn;
}

class _CinematicBackdropPainter extends CustomPainter {
  const _CinematicBackdropPainter({
    required this.loop,
    required this.intro,
    required this.brand,
    required this.dark,
  });

  final double loop;
  final double intro;
  final Color brand;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = loop * 2 * math.pi;

    // Soft drifting aurora orbs rendered via RadialGradient (10x faster than GPU MaskFilter.blur)
    void drawOrb(Offset center, double radius, Color color, double alpha) {
      final r = radius * 1.45;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            stops: const [0.0, 0.52, 1.0],
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.42),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }

    drawOrb(
      Offset(
        size.width * 0.16 + math.cos(phase) * 22,
        size.height * 0.2 + math.sin(phase) * 16,
      ),
      128,
      brand,
      dark ? 0.20 : 0.14,
    );
    drawOrb(
      Offset(
        size.width * 0.86 + math.sin(phase) * 18,
        size.height * 0.28 + math.cos(phase) * 20,
      ),
      118,
      const Color(0xFFFFB347),
      dark ? 0.15 : 0.16,
    );
    drawOrb(
      Offset(
        size.width * 0.5 + math.cos(phase * 0.8) * 26,
        size.height * 0.82 + math.sin(phase * 0.8) * 16,
      ),
      142,
      const Color(0xFF7B68EE),
      dark ? 0.18 : 0.12,
    );

    // 4-point twinkling sparkles
    const sparkles = [
      (0.14, 0.16, 0.0, 9.0),
      (0.84, 0.17, 1.3, 11.0),
      (0.22, 0.66, 2.4, 8.0),
      (0.80, 0.62, 3.6, 10.0),
      (0.11, 0.42, 4.2, 7.5),
      (0.89, 0.45, 5.1, 8.5),
      (0.50, 0.11, 2.9, 7.0),
    ];
    for (final (sx, sy, off, r) in sparkles) {
      final twinkle = 0.2 + 0.8 * (0.5 + 0.5 * math.sin(phase * 2 + off));
      final color = (dark ? const Color(0xFFFFE8A3) : brand).withValues(
        alpha: twinkle * (dark ? 0.8 : 0.42),
      );
      _drawFourPointStar(
        canvas,
        Offset(size.width * sx, size.height * sy),
        r * (0.65 + 0.45 * twinkle),
        Paint()..color = color,
      );
    }

    // Gentle shooting star gliding across top sky during intro (0.18 -> 0.55)
    if (intro >= 0.18 && intro <= 0.58) {
      final p = ((intro - 0.18) / 0.40).clamp(0.0, 1.0);
      final alpha = math.sin(p * math.pi);
      final head = Offset(
        size.width * (0.12 + p * 0.72),
        size.height * (0.11 + p * 0.14),
      );
      final tail = Offset(head.dx - 70, head.dy - 14);
      final trailPaint = Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            (dark ? const Color(0xFFFFE8A3) : brand).withValues(alpha: 0),
            (dark ? const Color(0xFFFFE8A3) : brand).withValues(
              alpha: alpha * 0.75,
            ),
          ],
        ).createShader(Rect.fromPoints(tail, head));
      canvas.drawLine(tail, head, trailPaint);
      canvas.drawCircle(
        head,
        3.0,
        Paint()
          ..color = (dark ? Colors.white : const Color(0xFFFFB347))
              .withValues(alpha: alpha),
      );
    }
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final inner = radius * 0.24;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy - inner,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner,
        center.dy + inner,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy + inner,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner,
        center.dy - inner,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CinematicBackdropPainter old) =>
      old.loop != loop ||
      old.intro != intro ||
      old.brand != brand ||
      old.dark != dark;
}
