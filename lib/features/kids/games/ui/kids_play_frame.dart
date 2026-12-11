import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/kids_providers.dart';
import '../../logic/stars_provider.dart';
import '../../ui/time_up_screen.dart';
import 'game_arcade_kit.dart';
import 'game_toast.dart';

export 'game_arcade_kit.dart';

/// Soft sky wash for kids games.
const kidsPlaySky = Color(0xFFEAF6FF);
const kidsPlaySkyDeep = Color(0xFFD7ECFF);

/// Shared kids-game chrome: scenic sky backdrop, 3D back button, daily time
/// pill, eye break, and the night tint.
class KidsPlayFrame extends ConsumerStatefulWidget {
  const KidsPlayFrame({
    super.key,
    required this.title,
    required this.child,
    this.world = GameWorld.sky,
  });

  final String title;
  final Widget child;
  final GameWorld world;

  @override
  ConsumerState<KidsPlayFrame> createState() => _KidsPlayFrameState();
}

class _KidsPlayFrameState extends ConsumerState<KidsPlayFrame> {
  static const _breakSeconds = 20;

  late final WatchUsageNotifier _usage;
  Timer? _ticker;
  var _ticks = 0;
  var _sinceBreak = 0;
  var _resting = false;
  var _restLeft = 0;
  var _leaving = false;

  @override
  void initState() {
    super.initState();
    _usage = ref.read(watchUsageProvider.notifier);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkTime();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _usage.save();
    dismissGameToast();
    super.dispose();
  }

  void _checkTime() {
    final settings = ref.read(kidSettingsProvider);
    final timeUp = isTimeUp(
      settings,
      _usage.todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    );
    if (!timeUp) return;
    _leaving = true;
    replaceKidsWithTimeUp(context);
  }

  void _onTick() {
    if (!mounted || _leaving) return;
    final settings = ref.read(kidSettingsProvider);
    if (_resting) {
      if (_restLeft > 0) setState(() => _restLeft--);
      return;
    }
    _ticks++;
    _usage.addSecond(persist: _ticks % 5 == 0);
    final timeUp = isTimeUp(
      settings,
      _usage.todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    );
    if (timeUp) {
      _leaving = true;
      _usage.save();
      replaceKidsWithTimeUp(context);
      return;
    }
    final breakMinutes = settings.breakEveryMinutes;
    if (breakMinutes > 0 && ++_sinceBreak >= breakMinutes * 60) {
      _sinceBreak = 0;
      setState(() {
        _resting = true;
        _restLeft = _breakSeconds;
      });
    }
  }

  int _totalLimitSeconds() {
    final settings = ref.read(kidSettingsProvider);
    return (settings.dailyLimitMinutes + ref.read(starsProvider).bonusMinutes) *
        60;
  }

  int? _secondsLeft() {
    final settings = ref.read(kidSettingsProvider);
    if (settings.dailyLimitMinutes == 0) return null;
    final limit = _totalLimitSeconds();
    return (limit - _usage.todaySeconds).clamp(0, limit);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    ref.watch(watchUsageProvider);
    final left = _secondsLeft();
    final night = ref.watch(kidSettingsProvider).isNight(DateTime.now());
    final dark = isDarkOf(context);

    return PopScope(
      canPop: !_leaving,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: widget.world.gradient(dark),
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: widget.world == GameWorld.sky
                        ? _SkyBackdrop(dark: dark)
                        : GameWorldBackdrop(world: widget.world, dark: dark),
                  ),
                ),
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 14, 4),
                      child: Row(
                        children: [
                          Tooltip(
                            message: copy.g('ارجعي', 'ارجع', 'Back'),
                            child: Pressable(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.pop(context);
                              },
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: dark
                                      ? const Color(0xFF231E2E)
                                      : Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: accent.withValues(
                                      alpha: dark ? 0.38 : 0.2,
                                    ),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accent.withValues(
                                        alpha: dark ? 0.22 : 0.18,
                                      ),
                                      blurRadius: 0,
                                      offset: const Offset(0, 3),
                                    ),
                                    BoxShadow(
                                      color: dark
                                          ? const Color(0x40000000)
                                          : const Color(0x16243047),
                                      blurRadius: 10,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  AppIcons.back,
                                  color: accent,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: inkOf(context),
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (left != null)
                            _GameTimePill(
                              secondsLeft: left,
                              totalSeconds: _totalLimitSeconds(),
                              label: copy.minutesLeftShort((left / 60).ceil()),
                              accent: accent,
                            ),
                        ],
                      ),
                    ),
                    Expanded(child: widget.child),
                  ],
                ),
                if (_resting)
                  _EyeRest(
                    secondsLeft: _restLeft,
                    onResume: _restLeft == 0
                        ? () => setState(() => _resting = false)
                        : null,
                  ),
                if (night)
                  const IgnorePointer(
                    child: ColoredBox(color: Color(0x4D2A1400)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameTimePill extends StatelessWidget {
  const _GameTimePill({
    required this.secondsLeft,
    required this.totalSeconds,
    required this.label,
    required this.accent,
  });

  final int secondsLeft;
  final int totalSeconds;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final soon = secondsLeft <= 5 * 60;
    final ratio = totalSeconds <= 0
        ? 0.0
        : (secondsLeft / totalSeconds).clamp(0.0, 1.0);
    final barColor = soon ? const Color(0xFFF59E0B) : accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dark
            ? const Color(0xE8231E2E)
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: barColor.withValues(alpha: dark ? 0.42 : 0.3),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: dark ? const Color(0x38000000) : const Color(0x14243047),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(soon ? '🌙' : '⏳', style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          SizedBox(
            width: 28,
            height: 6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: ColoredBox(
                color: barColor.withValues(alpha: 0.18),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: ratio,
                    child: ColoredBox(color: barColor),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: barColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tactile 3D toy board stage used to hold game content.
class KidsStage extends StatelessWidget {
  const KidsStage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final isLightSurface = color.computeLuminance() > 0.72;
    final baseColor = dark && isLightSurface
        ? (color == Colors.white
              ? const Color(0xFF1F1B2B)
              : Color.lerp(const Color(0xFF1F1B2B), color, 0.1)!)
        : color;
    final topColor = dark && isLightSurface
        ? Color.lerp(baseColor, const Color(0xFF2D273D), 0.55) ?? baseColor
        : Color.lerp(baseColor, Colors.white, 0.35) ?? baseColor;
    final resolvedBorder = dark
        ? (borderColor != null && borderColor!.computeLuminance() < 0.72
              ? borderColor!.withValues(alpha: 0.55)
              : const Color(0xFF352E44))
        : (borderColor ?? Colors.white);
    final rim = dark
        ? const Color(0xFF0B0912)
        : (borderColor ?? const Color(0xFFE4DDD4));
    final lip = dark
        ? const Color(0xFF0A0810)
        : (Color.lerp(rim, const Color(0xFF4A3B52), 0.18) ?? rim);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, baseColor],
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: resolvedBorder, width: dark ? 2.0 : 3.5),
        boxShadow: [
          // Crisp 3D physical toy bottom edge
          BoxShadow(
            color: lip.withValues(alpha: dark ? 0.65 : 0.42),
            blurRadius: 0,
            offset: const Offset(0, 6),
          ),
          // Soft ambient tabletop shadow
          BoxShadow(
            color: dark ? const Color(0x48000000) : const Color(0x1E2A1E3C),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Glossy 3D progress beads shared by count / find / mole / color / odd.
class KidsRoundDots extends StatelessWidget {
  const KidsRoundDots({
    super.key,
    required this.filled,
    required this.total,
    this.color = const Color(0xFFE45C8A),
  });

  final int filled;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: dark
              ? const Color(0xCC231E2E)
              : Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(99),
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x38000000) : const Color(0x12243047),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0) const SizedBox(width: 7),
              AnimatedContainer(
                duration: Duration(
                  milliseconds: reduceMotion(context) ? 0 : 240,
                ),
                curve: Curves.easeOutCubic,
                width: i < filled ? 22 : 12,
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: i < filled
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.lerp(color, Colors.white, 0.25)!,
                            color,
                          ],
                        )
                      : null,
                  color: i < filled ? null : color.withValues(alpha: 0.18),
                  boxShadow: i < filled
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.38),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class KidsWinBar extends StatelessWidget {
  const KidsWinBar({
    super.key,
    required this.accent,
    required this.onAgain,
    this.onNext,
  });

  final Color accent;
  final VoidCallback onAgain;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final dark = isDarkOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              KidsStage(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
                color: dark ? const Color(0xFF241E30) : const Color(0xFFFFFAF2),
                borderColor: dark
                    ? const Color(0x88FFD57E)
                    : const Color(0xFFFFD57E),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFE59E), Color(0xFFFFB347)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFB347).withValues(alpha: 0.4),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const FloatingMotion(
                        distance: 4,
                        child: EmojiIcon('🏆', size: 40),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      copy.memoryWinTitle,
                      style: TextStyle(
                        color: inkOf(context),
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: GlowButton(
                            label: copy.memoryPlayAgain,
                            colors: dark
                                ? const [Color(0xFF2E273D)]
                                : const [Colors.white],
                            foreground: inkOf(context),
                            onTap: onAgain,
                          ),
                        ),
                        if (onNext != null) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlowButton(
                              label: copy.memoryNextLevel,
                              colors: [accent],
                              onTap: onNext,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(child: _WinConfetti()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WinConfetti extends StatefulWidget {
  const _WinConfetti();

  @override
  State<_WinConfetti> createState() => _WinConfettiState();
}

class _WinConfettiState extends State<_WinConfetti>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => CustomPaint(painter: _ConfettiPainter(_c.value)),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.t);

  final double t;

  static const _colors = [
    Color(0xFFFF6F9C),
    Color(0xFFFFB703),
    Color(0xFF4B8FE8),
    Color(0xFF2FA86E),
    Color(0xFF8E6CF0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1 - ((t - 0.65) / 0.35).clamp(0.0, 1.0));
    if (fade <= 0) return;
    final origin = Offset(size.width * 0.5, 46);
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi * (0.1 + (i / 15) * 0.8);
      final speed = 70 + (i % 4) * 32.0;
      final p = Curves.easeOut.transform(t);
      final dx = math.cos(angle) * speed * p;
      final dy = math.sin(angle) * speed * p + 95 * t * t;
      final pt = origin + Offset(dx, dy);
      canvas.save();
      canvas.translate(pt.dx, pt.dy);
      canvas.rotate(t * (i.isEven ? 6 : -6));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -2.5, 8, 5),
          const Radius.circular(2),
        ),
        Paint()..color = _colors[i % _colors.length].withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}

class _SkyBackdrop extends StatelessWidget {
  const _SkyBackdrop({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _SkyBackdropPainter(dark: dark));
  }
}

class _SkyBackdropPainter extends CustomPainter {
  const _SkyBackdropPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (dark) {
      // Soft moonlight glow in top-right corner
      final moonCenter = Offset(size.width * 0.86, size.height * 0.09);
      canvas.drawCircle(
        moonCenter,
        88,
        Paint()
          ..shader = RadialGradient(
            colors: const [Color(0x33B8A6FF), Color(0x00B8A6FF)],
          ).createShader(Rect.fromCircle(center: moonCenter, radius: 88)),
      );
      // Gentle night stars
      final starPaint = Paint()..color = const Color(0x45FFF4D2);
      for (final pos in [
        Offset(size.width * 0.14, size.height * 0.12),
        Offset(size.width * 0.28, size.height * 0.22),
        Offset(size.width * 0.52, size.height * 0.15),
        Offset(size.width * 0.74, size.height * 0.19),
        Offset(size.width * 0.90, size.height * 0.28),
        Offset(size.width * 0.18, size.height * 0.36),
        Offset(size.width * 0.64, size.height * 0.32),
      ]) {
        canvas.drawCircle(pos, 2.2, starPaint);
      }
      // Subtle twilight rolling hills
      final hill1 = Path()
        ..moveTo(0, size.height)
        ..lineTo(0, size.height * 0.88)
        ..quadraticBezierTo(
          size.width * 0.3,
          size.height * 0.82,
          size.width * 0.65,
          size.height * 0.9,
        )
        ..quadraticBezierTo(
          size.width * 0.86,
          size.height * 0.94,
          size.width,
          size.height * 0.86,
        )
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(hill1, Paint()..color = const Color(0x284D7C6B));

      final hill2 = Path()
        ..moveTo(0, size.height)
        ..lineTo(0, size.height * 0.93)
        ..quadraticBezierTo(
          size.width * 0.52,
          size.height * 0.87,
          size.width,
          size.height * 0.94,
        )
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(hill2, Paint()..color = const Color(0x33355B4E));
      return;
    }

    // Soft warm sun glow in top-right corner
    final sunCenter = Offset(size.width * 0.88, size.height * 0.08);
    canvas.drawCircle(
      sunCenter,
      95,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0x55FFE082),
            Color(0x00FFE082),
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: 95)),
    );

    // Fluffy stylized clouds
    void cloud(Offset c, double s, double alpha) {
      final p = Paint()..color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(c, s * 0.36, p);
      canvas.drawCircle(c + Offset(-s * 0.34, s * 0.1), s * 0.28, p);
      canvas.drawCircle(c + Offset(s * 0.34, s * 0.1), s * 0.26, p);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: c + Offset(0, s * 0.22),
            width: s * 0.96,
            height: s * 0.34,
          ),
          Radius.circular(s * 0.2),
        ),
        p,
      );
    }

    cloud(Offset(size.width * 0.16, size.height * 0.14), 68, 0.55);
    cloud(Offset(size.width * 0.82, size.height * 0.24), 56, 0.45);

    // Gentle sunlit rolling meadow hills at the bottom
    final hill1 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height * 0.82,
        size.width * 0.65,
        size.height * 0.9,
      )
      ..quadraticBezierTo(
        size.width * 0.86,
        size.height * 0.94,
        size.width,
        size.height * 0.86,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(hill1, Paint()..color = const Color(0x389AD9A6));

    final hill2 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.93)
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * 0.87,
        size.width,
        size.height * 0.94,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(hill2, Paint()..color = const Color(0x457BC98B));
  }

  @override
  bool shouldRepaint(covariant _SkyBackdropPainter oldDelegate) =>
      oldDelegate.dark != dark;
}

class _EyeRest extends StatelessWidget {
  const _EyeRest({required this.secondsLeft, required this.onResume});

  final int secondsLeft;
  final VoidCallback? onResume;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final done = secondsLeft == 0;
    return ColoredBox(
      color: const Color(0xFF4FACFE),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              EmojiIcon(done ? '🤩' : '👀', size: 96),
              const SizedBox(height: 16),
              Text(
                done ? copy.eyeBreakGreatJob : copy.eyeBreak,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                done ? copy.eyeBreakRested : copy.eyeBreakLookAway,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 17),
              ),
              const Spacer(),
              if (done)
                GlowButton(
                  label: copy.letsContinue,
                  colors: const [Colors.white],
                  foreground: const Color(0xFF1F1B24),
                  onTap: onResume,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
