import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/kids_providers.dart';
import '../../logic/stars_provider.dart';
import '../../ui/time_up_screen.dart';
import 'game_toast.dart';

/// Soft sky wash for kids games.
const kidsPlaySky = Color(0xFFEAF6FF);
const kidsPlaySkyDeep = Color(0xFFD7ECFF);

/// Shared kids-game chrome: daily time, eye break, and the night tint.
class KidsPlayFrame extends ConsumerStatefulWidget {
  const KidsPlayFrame({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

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

  int? _secondsLeft() {
    final settings = ref.read(kidSettingsProvider);
    if (settings.dailyLimitMinutes == 0) return null;
    final limit =
        (settings.dailyLimitMinutes + ref.read(starsProvider).bonusMinutes) *
        60;
    return (limit - _usage.todaySeconds).clamp(0, limit);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    ref.watch(watchUsageProvider);
    final left = _secondsLeft();
    final night = ref.watch(kidSettingsProvider).isNight(DateTime.now());

    return PopScope(
      canPop: !_leaving,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF3FBFF),
                kidsPlaySky,
                Color(0xFFFFF6F0),
                kidsPlaySkyDeep,
              ],
              stops: [0, 0.35, 0.72, 1],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(child: _SkyBubbles()),
                ),
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 16, 0),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(AppIcons.back, color: accent),
                            tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                          ),
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF243047),
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (left != null && left <= 10 * 60)
                            Text(
                              copy.minutesLeftShort((left / 60).ceil()),
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w700,
                              ),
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

/// Soft white stage used to hold game content.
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: borderColor ?? const Color(0x66FFFFFF),
          width: 3,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x182A1E3C),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Round progress dots shared by count / find / mole.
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
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            AnimatedContainer(
              duration: Duration(milliseconds: reduceMotion(context) ? 0 : 220),
              width: i < filled ? 18 : 12,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: i < filled ? color : color.withValues(alpha: 0.22),
              ),
            ),
          ],
        ],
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: KidsStage(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            color: const Color(0xFFFFF8EF),
            borderColor: accent.withValues(alpha: 0.28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EmojiIcon('🎉', size: 44),
                const SizedBox(height: 6),
                Text(
                  copy.memoryWinTitle,
                  style: const TextStyle(
                    color: Color(0xFF243047),
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                GlowButton(
                  label: copy.memoryPlayAgain,
                  colors: const [Colors.white],
                  foreground: const Color(0xFF1F1B24),
                  onTap: onAgain,
                ),
                if (onNext != null) ...[
                  const SizedBox(height: 10),
                  GlowButton(
                    label: copy.memoryNextLevel,
                    colors: [accent],
                    onTap: onNext,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkyBubbles extends StatelessWidget {
  const _SkyBubbles();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _SkyBubblesPainter());
  }
}

class _SkyBubblesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final soft = Paint()..color = const Color(0x33FFFFFF);
    final blush = Paint()..color = const Color(0x22FFD6E7);
    canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.18), 54, soft);
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.14), 42, blush);
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.78), 70, soft);
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.86), 48, blush);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
