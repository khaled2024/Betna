import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../games/ui/kids_play_frame.dart';
import '../../ui/pin_dialog.dart';
import '../logic/bedtime_gate.dart';
import 'bedtime_parent_stories_sheet.dart';

const _nightDeep = Color(0xFF0E142E);
const _nightTop = Color(0xFF1A224A);
const _nightMid = Color(0xFF2B3566);
const _nightBottom = Color(0xFF45528A);
const _cream = Color(0xFFF6F1E7);
const _lilac = Color(0xFFD7C8F5);
const _moon = Color(0xFFFFE8A3);
const _ink = Color(0xFF231D46);

class _WindDownStep {
  const _WindDownStep({
    required this.arabic,
    required this.english,
    required this.hintAr,
    required this.hintEn,
  });

  final String arabic;
  final String english;
  final String hintAr;
  final String hintEn;
}

const _steps = <_WindDownStep>[
  _WindDownStep(
    arabic: 'نطفي النور شوية',
    english: 'Lights go soft',
    hintAr: 'النور بيهدى عشان نرتاح',
    hintEn: 'The light softens for rest',
  ),
  _WindDownStep(
    arabic: 'نفس هادي… وبهدوء',
    english: 'One slow breath…',
    hintAr: 'اتنفّس مع الدايرة براحة',
    hintEn: 'Breathe slowly with the glowing circle',
  ),
  _WindDownStep(
    arabic: 'تصبح على خير',
    english: 'Good night',
    hintAr: 'الفيديوهات والألعاب هتنام لحد ٧ الصبح',
    hintEn: 'Videos and games sleep until 7 AM',
  ),
];

/// Dreamy animated wind-down, then the night lock on videos and games.
class BedtimeStoryScreen extends ConsumerStatefulWidget {
  const BedtimeStoryScreen({super.key});

  @override
  ConsumerState<BedtimeStoryScreen> createState() => _BedtimeStoryScreenState();
}

class _BedtimeStoryScreenState extends ConsumerState<BedtimeStoryScreen>
    with TickerProviderStateMixin {
  late final AnimationController _skyLoop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  late final AnimationController _breathLoop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  var _page = 0;
  var _asleep = false;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _asleep = bedtimeBlocksPlay(
      childIndex: ref.read(activeChildIndexProvider),
    );
  }

  @override
  void dispose() {
    _skyLoop.dispose();
    _breathLoop.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.selectionClick();
    setState(() => _page++);
  }

  Future<void> _goodNight() async {
    if (_saving) return;
    setState(() => _saving = true);
    HapticFeedback.mediumImpact();
    await saveBedtimeLock(
      DateTime.now(),
      childIndex: ref.read(activeChildIndexProvider),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _asleep = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_asleep) return const BedtimeLockedScreen();
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final step = _steps[_page];
    final last = _page == _steps.length - 1;
    final dim = 0.25 + (_page / (_steps.length - 1)) * 0.75;

    return KidsPlayFrame(
      title: copy.t('وقت النوم', 'Bedtime'),
      child: _DreamyNightSheet(
        skyLoop: _skyLoop,
        dim: dim,
        child: Column(
          children: [
            const SizedBox(height: 14),
            _ProgressPills(filled: _page + 1, total: _steps.length),
            const Spacer(),

            // Step-specific animated centerpiece
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              transitionBuilder: (child, anim) {
                final fade = CurvedAnimation(
                  parent: anim,
                  curve: Curves.easeOutCubic,
                );
                return FadeTransition(
                  opacity: fade,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.86, end: 1.0).animate(fade),
                    child: child,
                  ),
                );
              },
              child: switch (_page) {
                0 => _SwayingLanternHero(
                  key: const ValueKey('step-lantern'),
                  loop: _skyLoop,
                ),
                1 => _GuidedBreathingHero(
                  key: const ValueKey('step-breath'),
                  loop: _breathLoop,
                  arabic: ar,
                ),
                _ => _SleepingMoonHero(
                  key: const ValueKey('step-moon'),
                  loop: _skyLoop,
                ),
              },
            ),

            const SizedBox(height: 22),

            // Animated Title & Hint
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              child: Column(
                key: ValueKey('text-$_page'),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Text(
                      copy.t(step.arabic, step.english),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _cream,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 34),
                    child: Text(
                      copy.t(step.hintAr, step.hintEn),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _cream.withValues(alpha: 0.8),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.38,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (last) ...[
              const SizedBox(height: 18),
              _LockPreview(
                videosLabel: copy.t('فيديوهات', 'Videos'),
                gamesLabel: copy.t('ألعاب', 'Games'),
              ),
            ],

            const Spacer(),

            // Parent Voice Stories Pill
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
              child: Pressable(
                onTap: () {
                  HapticFeedback.selectionClick();
                  openBedtimeParentStories(context);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _moon.withValues(alpha: 0.42),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.mic_rounded, color: _moon, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        copy.t(
                          'حواديت بصوت ماما وبابا',
                          'Mom & Dad’s voice stories',
                        ),
                        style: const TextStyle(
                          color: _moon,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Next / Good Night CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
              child: GlowButton(
                label: last
                    ? copy.g('نامي دلوقتي', 'نام دلوقتي', 'Sleep now')
                    : copy.t('التالي', 'Next'),
                emoji: last ? '🌙' : null,
                height: 68,
                colors: last ? const [_moon, _lilac] : const [_lilac, Color(0xFFBBA6EE)],
                foreground: _ink,
                loading: _saving,
                onTap: _saving ? null : (last ? _goodNight : _next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when videos and games are closed for the night.
class BedtimeLockedScreen extends ConsumerStatefulWidget {
  const BedtimeLockedScreen({super.key});

  @override
  ConsumerState<BedtimeLockedScreen> createState() =>
      _BedtimeLockedScreenState();
}

class _BedtimeLockedScreenState extends ConsumerState<BedtimeLockedScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _skyLoop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _skyLoop.dispose();
    super.dispose();
  }

  Future<void> _unlock(BuildContext context, WidgetRef ref) async {
    if (!await requestParentPin(context, ref) || !context.mounted) return;
    await clearBedtimeLock(childIndex: ref.read(activeChildIndexProvider));
    if (!context.mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    return KidsPlayFrame(
      title: copy.t('وقت النوم', 'Bedtime'),
      child: _DreamyNightSheet(
        skyLoop: _skyLoop,
        dim: 1,
        child: Column(
          children: [
            const Spacer(),
            _SleepingMoonHero(loop: _skyLoop, size: 175),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(
                copy.t('تصبح على خير', 'Good night'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _cream,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                copy.t(
                  'الفيديوهات والألعاب نايمة لحد ٧ الصبح.',
                  'Videos and games sleep until 7 AM.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _cream.withValues(alpha: 0.82),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _LockPreview(
              locked: true,
              videosLabel: copy.t('فيديوهات', 'Videos'),
              gamesLabel: copy.t('ألعاب', 'Games'),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: GlowButton(
                label: copy.t(
                  'اسمع حدوتة بصوت ماما وبابا 🎙️',
                  'Listen to Mom & Dad’s stories 🎙️',
                ),
                height: 60,
                colors: const [_moon, _lilac],
                foreground: _ink,
                onTap: () {
                  HapticFeedback.selectionClick();
                  openBedtimeParentStories(context);
                },
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => _unlock(context, ref),
              child: Text(
                copy.t('فتح ولي الأمر', 'Parent unlock'),
                style: const TextStyle(
                  color: Color(0xFFD5CDEA),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

// ============================================================ Step 1: Lantern

class _SwayingLanternHero extends StatelessWidget {
  const _SwayingLanternHero({super.key, required this.loop});

  final Animation<double> loop;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        final t = loop.value * 2 * math.pi;
        final angle = math.sin(t * 2) * 0.09;
        final glow = 0.55 + 0.35 * (0.5 + 0.5 * math.sin(t * 2));
        return SizedBox(
          width: 190,
          height: 190,
          child: Transform.rotate(
            angle: angle,
            alignment: Alignment.topCenter,
            child: CustomPaint(
              painter: _LanternPainter(glow: glow),
            ),
          ),
        );
      },
    );
  }
}

class _LanternPainter extends CustomPainter {
  const _LanternPainter({required this.glow});

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.56;

    // Warm dimming radial aura (RadialGradient avoids per-frame GPU blur pass)
    final auraR = 96 + glow * 20;
    canvas.drawCircle(
      Offset(cx, cy),
      auraR,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.0, 0.55, 1.0],
          colors: [
            const Color(0xFFFFE082).withValues(alpha: glow * 0.26),
            const Color(0xFFFFE082).withValues(alpha: glow * 0.10),
            const Color(0xFFFFE082).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: auraR)),
    );

    // Hanging cord
    canvas.drawLine(
      Offset(cx, 12),
      Offset(cx, cy - 44),
      Paint()
        ..color = const Color(0xFFD9C7F5).withValues(alpha: 0.7)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Lantern top cap
    final cap = Path()
      ..moveTo(cx - 26, cy - 26)
      ..quadraticBezierTo(cx, cy - 48, cx + 26, cy - 26)
      ..close();
    canvas.drawPath(cap, Paint()..color = const Color(0xFF47538C));

    // Glowing glass body
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy + 4), width: 62, height: 64),
      const Radius.circular(20),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF8D6),
            const Color(0xFFFFD56B).withValues(alpha: 0.55 + glow * 0.4),
          ],
        ).createShader(body.outerRect),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF6B77B5),
    );

    // Bottom base
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 38), width: 42, height: 10),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF47538C),
    );

    // Cute sleepy star inside lantern
    canvas.drawCircle(
      Offset(cx, cy + 4),
      10 + glow * 3,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
  }

  @override
  bool shouldRepaint(covariant _LanternPainter old) => old.glow != glow;
}

// ============================================================ Step 2: Breathing

class _GuidedBreathingHero extends StatelessWidget {
  const _GuidedBreathingHero({
    super.key,
    required this.loop,
    required this.arabic,
  });

  final Animation<double> loop;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        // Smooth 0 -> 1 -> 0 sine wave
        final wave = 0.5 - 0.5 * math.cos(loop.value * 2 * math.pi);
        final inhaling = loop.value < 0.5;
        final cue = inhaling
            ? (arabic ? 'خد نفس عميق…' : 'Breathe in…')
            : (arabic ? 'طلّعه بهدوء…' : 'Breathe out…');

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 196,
              height: 196,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer ripple ring
                  Container(
                    width: 112 + wave * 76,
                    height: 112 + wave * 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _lilac.withValues(alpha: 0.12 + wave * 0.10),
                      border: Border.all(
                        color: _lilac.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                  ),
                  // Mid glowing ring
                  Container(
                    width: 96 + wave * 52,
                    height: 96 + wave * 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _moon.withValues(alpha: 0.16 + wave * 0.12),
                    ),
                  ),
                  // Core breathing orb
                  Container(
                    width: 82 + wave * 28,
                    height: 82 + wave * 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_moon, _lilac],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _moon.withValues(alpha: 0.35 + wave * 0.25),
                          blurRadius: 24 + wave * 14,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      inhaling ? '🌬️' : '😌',
                      style: TextStyle(fontSize: 34 + wave * 8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                cue,
                style: const TextStyle(
                  color: _moon,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================ Step 3 & Locked: Sleeping Moon

class _SleepingMoonHero extends StatelessWidget {
  const _SleepingMoonHero({
    super.key,
    required this.loop,
    this.size = 185,
  });

  final Animation<double> loop;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        final t = loop.value;
        final bob = math.sin(t * 4 * math.pi) * 6;
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Rising floating Z z z particles
              for (var i = 0; i < 3; i++)
                _FloatingZ(
                  progress: (t * 2 + i / 3) % 1.0,
                  baseOffset: Offset(size * 0.24, -size * 0.14),
                  index: i,
                ),
              Transform.translate(
                offset: Offset(0, bob),
                child: CustomPaint(
                  size: Size(size, size),
                  painter: _SleepingMoonPainter(glow: 0.6 + 0.4 * math.sin(t * 2 * math.pi)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FloatingZ extends StatelessWidget {
  const _FloatingZ({
    required this.progress,
    required this.baseOffset,
    required this.index,
  });

  final double progress;
  final Offset baseOffset;
  final int index;

  @override
  Widget build(BuildContext context) {
    final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
    final dx = baseOffset.dx + progress * 24 + math.sin(progress * 6) * 5;
    final dy = baseOffset.dy - progress * 48;
    return Transform.translate(
      offset: Offset(dx, dy),
      child: Opacity(
        opacity: alpha * 0.9,
        child: Text(
          index == 0 ? 'Z' : 'z',
          style: TextStyle(
            color: _moon,
            fontSize: 16 + progress * 10,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _SleepingMoonPainter extends CustomPainter {
  const _SleepingMoonPainter({required this.glow});

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.48, size.height * 0.50);
    final r = size.width * 0.32;

    // Warm moon halo (RadialGradient avoids GPU blur pass)
    final haloR = r * 1.9;
    canvas.drawCircle(
      c,
      haloR,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.0, 0.55, 1.0],
          colors: [
            _moon.withValues(alpha: 0.22 + glow * 0.12),
            _moon.withValues(alpha: 0.08 + glow * 0.05),
            _moon.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: haloR)),
    );

    // Crescent moon body
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()
        ..addOval(
          Rect.fromCircle(
            center: c + Offset(r * 0.44, -r * 0.18),
            radius: r * 0.86,
          ),
        ),
    );
    canvas.drawPath(
      moon,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF6D1), Color(0xFFFFD86B)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Cute closed sleeping eye + rosy cheek on crescent
    final eyeCenter = c + Offset(-r * 0.34, r * 0.04);
    final eyePath = Path()
      ..moveTo(eyeCenter.dx - 7, eyeCenter.dy)
      ..quadraticBezierTo(eyeCenter.dx, eyeCenter.dy + 7, eyeCenter.dx + 7, eyeCenter.dy);
    canvas.drawPath(
      eyePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF4A3612),
    );
    canvas.drawOval(
      Rect.fromCenter(center: eyeCenter + const Offset(-4, 9), width: 10, height: 6),
      Paint()..color = const Color(0xFFFF8FA3).withValues(alpha: 0.55),
    );

    // Soft pillowy cloud cradling bottom of moon
    final cloudY = c.dy + r * 0.72;
    final cloudPaint = Paint()..color = _lilac.withValues(alpha: 0.88);
    canvas.drawCircle(Offset(c.dx - r * 0.52, cloudY + 4), r * 0.34, cloudPaint);
    canvas.drawCircle(Offset(c.dx, cloudY - 4), r * 0.44, cloudPaint);
    canvas.drawCircle(Offset(c.dx + r * 0.52, cloudY + 4), r * 0.36, cloudPaint);
  }

  @override
  bool shouldRepaint(covariant _SleepingMoonPainter old) => old.glow != glow;
}

// ============================================================ Dreamy Night Sky

class _DreamyNightSheet extends StatelessWidget {
  const _DreamyNightSheet({
    required this.skyLoop,
    required this.child,
    this.dim = 0.7,
  });

  final Animation<double> skyLoop;
  final Widget child;
  final double dim;

  @override
  Widget build(BuildContext context) {
    final top = Color.lerp(_nightTop, _nightDeep, dim.clamp(0.0, 1.0))!;
    final mid = Color.lerp(_nightBottom, _nightMid, dim.clamp(0.0, 1.0))!;
    final bottom = Color.lerp(_nightBottom, _nightTop, dim.clamp(0.0, 1.0))!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, mid, bottom],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: skyLoop,
                  builder: (context, _) => CustomPaint(
                    painter: _StarrySkyPainter(t: skyLoop.value),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _StarrySkyPainter extends CustomPainter {
  const _StarrySkyPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = t * 2 * math.pi;

    // Soft drifting aurora glow (RadialGradient avoids per-frame GPU blur pass)
    final auroraRect = Rect.fromCenter(
      center: Offset(
        size.width * (0.5 + 0.15 * math.sin(phase)),
        size.height * 0.24,
      ),
      width: size.width * 1.15,
      height: 220,
    );
    canvas.drawOval(
      auroraRect,
      Paint()
        ..shader = RadialGradient(
          stops: const [0.0, 0.55, 1.0],
          colors: [
            const Color(0xFF7B68EE).withValues(alpha: 0.18),
            const Color(0xFF7B68EE).withValues(alpha: 0.07),
            const Color(0xFF7B68EE).withValues(alpha: 0.0),
          ],
        ).createShader(auroraRect),
    );

    // 18 twinkling 4-point stars
    const stars = [
      (0.10, 0.08, 0.0, 6.0),
      (0.28, 0.14, 1.1, 4.5),
      (0.46, 0.07, 2.3, 5.5),
      (0.72, 0.10, 3.4, 7.0),
      (0.88, 0.16, 4.5, 5.0),
      (0.15, 0.26, 2.0, 4.0),
      (0.84, 0.29, 0.8, 6.0),
      (0.08, 0.44, 3.1, 5.0),
      (0.92, 0.48, 1.9, 4.5),
      (0.20, 0.62, 4.2, 4.0),
      (0.82, 0.65, 2.7, 5.5),
      (0.12, 0.78, 0.5, 4.5),
      (0.88, 0.82, 3.8, 5.0),
      (0.36, 0.20, 5.1, 3.5),
      (0.62, 0.18, 1.5, 4.0),
    ];
    for (final (sx, sy, off, r) in stars) {
      final tw = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(phase * 3 + off));
      final color = _moon.withValues(alpha: tw * 0.85);
      _drawSparkle(
        canvas,
        Offset(size.width * sx, size.height * sy),
        r * (0.65 + 0.4 * tw),
        Paint()..color = color,
      );
    }

    // Occasional gentle shooting star (0.15 -> 0.30 of each 12s cycle)
    if (t >= 0.15 && t <= 0.30) {
      final p = ((t - 0.15) / 0.15).clamp(0.0, 1.0);
      final alpha = math.sin(p * math.pi);
      final head = Offset(
        size.width * (0.18 + p * 0.62),
        size.height * (0.09 + p * 0.14),
      );
      final tail = Offset(head.dx - 64, head.dy - 14);
      final trail = Paint()
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            _moon.withValues(alpha: 0),
            _moon.withValues(alpha: alpha * 0.8),
          ],
        ).createShader(Rect.fromPoints(tail, head));
      canvas.drawLine(tail, head, trail);
      canvas.drawCircle(
        head,
        2.6,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }

    // Soft drifting horizon clouds at bottom
    final cloudDrift = math.sin(phase) * 18;
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.05);
    canvas.drawCircle(
      Offset(size.width * 0.18 + cloudDrift, size.height * 0.96),
      84,
      cloudPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.52 - cloudDrift * 0.7, size.height * 0.99),
      104,
      cloudPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.86 + cloudDrift * 0.8, size.height * 0.95),
      90,
      cloudPaint,
    );
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Paint paint) {
    final inner = r * 0.25;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + inner, c.dy - inner, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + inner, c.dy + inner, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - inner, c.dy + inner, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - inner, c.dy - inner, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StarrySkyPainter old) => old.t != t;
}

class _ProgressPills extends StatelessWidget {
  const _ProgressPills({required this.filled, required this.total});

  final int filled;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: i < filled ? 30 : 10,
            height: 10,
            decoration: BoxDecoration(
              color: i < filled ? _moon : _cream.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ],
    );
  }
}

class _LockPreview extends StatelessWidget {
  const _LockPreview({
    required this.videosLabel,
    required this.gamesLabel,
    this.locked = false,
  });

  final String videosLabel;
  final String gamesLabel;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final items = [('🎬', videosLabel), ('🧩', gamesLabel)];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        for (final item in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.$1, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  item.$2,
                  style: TextStyle(
                    color: _cream.withValues(alpha: 0.92),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  locked ? Icons.lock_rounded : Icons.lock_outline_rounded,
                  size: 14,
                  color: _moon,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
