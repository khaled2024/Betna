import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/speak.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

const _arabicAlphabet = <(String, String)>[
  ('أ', 'ألف'),
  ('ب', 'باء'),
  ('ت', 'تاء'),
  ('ث', 'ثاء'),
  ('ج', 'جيم'),
  ('ح', 'حاء'),
  ('خ', 'خاء'),
  ('د', 'دال'),
  ('ر', 'راء'),
  ('س', 'سين'),
  ('ش', 'شين'),
  ('ص', 'صاد'),
  ('ع', 'عين'),
  ('ف', 'فاء'),
  ('ق', 'قاف'),
  ('ك', 'كاف'),
  ('ل', 'لام'),
  ('م', 'ميم'),
  ('ن', 'نون'),
  ('هـ', 'هاء'),
  ('و', 'واو'),
  ('ي', 'ياء'),
];

const _waterLineFrac = 0.24;

enum _CastPhase { idle, casting, reelingCatch, reelingEmpty }

class _FishPalette {
  const _FishPalette({
    required this.dorsal,
    required this.mid,
    required this.belly,
    required this.fin,
  });

  final Color dorsal;
  final Color mid;
  final Color belly;
  final Color fin;
}

const _fishPalettes = <_FishPalette>[
  // Clown / Sunset Coral fish
  _FishPalette(
    dorsal: Color(0xFFD84315),
    mid: Color(0xFFFF7043),
    belly: Color(0xFFFFD8C2),
    fin: Color(0xFFFFAB91),
  ),
  // Golden Tang
  _FishPalette(
    dorsal: Color(0xFFE68A00),
    mid: Color(0xFFFFCA28),
    belly: Color(0xFFFFF5CC),
    fin: Color(0xFFFFB300),
  ),
  // Magenta Anthias
  _FishPalette(
    dorsal: Color(0xFFAD1457),
    mid: Color(0xFFEC407A),
    belly: Color(0xFFFFD6E5),
    fin: Color(0xFFF48FB1),
  ),
  // Royal Violet Gramma
  _FishPalette(
    dorsal: Color(0xFF6A1B9A),
    mid: Color(0xFFAB47BC),
    belly: Color(0xFFF3D9FA),
    fin: Color(0xFFCE93D8),
  ),
  // Emerald Reef Wrasse
  _FishPalette(
    dorsal: Color(0xFF00695C),
    mid: Color(0xFF26A69A),
    belly: Color(0xFFC8F7F2),
    fin: Color(0xFF80CBC4),
  ),
];

class _SwimFish {
  _SwimFish({
    required this.letter,
    required this.name,
    required this.palette,
    required this.x,
    required this.y,
    required this.speed,
    required this.goingRight,
    required this.phase,
    required this.scale,
  }) : facing = goingRight ? 1.0 : -1.0;

  final String letter;
  final String name;
  final _FishPalette palette;
  double x; // normalized 0..1 (can enter from -0.08 or 1.08)
  double y; // normalized 0.34..0.85
  final double speed;
  bool goingRight;
  double facing; // smoothly lerps between -1 and +1 on turn
  final double phase;
  final double scale;
  double spookTimer = 0; // seconds of burst swim when tapped wrong
  double swimPhase = 0; // advances faster during spook/catch
  bool caught = false;
  double caughtAngle = 0;
}

class _Bubble {
  _Bubble({
    required this.x,
    required this.y,
    required this.r,
    required this.vy,
    required this.wobble,
  });

  double x;
  double y;
  final double r;
  final double vy;
  final double wobble;
}

class _SplashDrop {
  _SplashDrop({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.color,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life; // 1 -> 0
  final Color color;
}

class _SurfaceRipple {
  _SurfaceRipple({required this.x, required this.y, required this.life});

  final double x;
  final double y;
  double life; // 1 -> 0
}

/// Realistic animated Letter Fishing arcade game:
/// a bobbing wooden boat on rolling ocean waves casts a bending fishing rod,
/// bobber, and splash ripples to reel in anatomically animated Arabic-letter fish!
class LetterFishingGameScreen extends ConsumerStatefulWidget {
  const LetterFishingGameScreen({super.key});

  @override
  ConsumerState<LetterFishingGameScreen> createState() =>
      _LetterFishingGameScreenState();
}

class _LetterFishingGameScreenState
    extends ConsumerState<LetterFishingGameScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..addListener(_stepSimulation);

  final _speaker = ArabicSpeaker();
  final _rng = math.Random();
  final List<_SwimFish> _fish = [];
  final List<_Bubble> _bubbles = [];
  final List<_SplashDrop> _splashes = [];
  final List<_SurfaceRipple> _ripples = [];

  (String, String) _target = _arabicAlphabet.first;
  int _score = 0;
  int _streak = 0;

  // Casting & Reeling physics state
  _CastPhase _castPhase = _CastPhase.idle;
  double _castT = 0; // 0..1 within current cast phase
  Offset _castStart = const Offset(0.42, 0.14);
  Offset _castTarget = const Offset(0.5, 0.5);
  _SwimFish? _hookedFish;
  bool _breachSplashed = false;

  double _time = 0;
  double _lastTick = 0;
  int _paintVersion = 0;

  @override
  void initState() {
    super.initState();
    _seedAmbientBubbles();
    _newRound(enterFromEdges: false);
    _ticker.repeat();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _speaker.dispose();
    super.dispose();
  }

  void _seedAmbientBubbles() {
    _bubbles.clear();
    for (var i = 0; i < 14; i++) {
      _bubbles.add(
        _Bubble(
          x: 0.08 + _rng.nextDouble() * 0.84,
          y: _waterLineFrac + 0.08 + _rng.nextDouble() * 0.65,
          r: 2.2 + _rng.nextDouble() * 4.2,
          vy: 0.05 + _rng.nextDouble() * 0.07,
          wobble: _rng.nextDouble() * math.pi * 2,
        ),
      );
    }
  }

  void _newRound({bool enterFromEdges = true}) {
    final pool = List<(String, String)>.of(_arabicAlphabet)..shuffle(_rng);
    final chosen = pool.take(5).toList();
    _target = chosen[_rng.nextInt(chosen.length)];
    const lanes = [0.36, 0.48, 0.60, 0.72, 0.83];
    _fish
      ..clear()
      ..addAll([
        for (var i = 0; i < chosen.length; i++)
          _SwimFish(
            letter: chosen[i].$1,
            name: chosen[i].$2,
            palette: _fishPalettes[i % _fishPalettes.length],
            x: enterFromEdges
                ? (i.isEven ? -0.06 - i * 0.03 : 1.06 + i * 0.03)
                : (0.16 + _rng.nextDouble() * 0.68),
            y: lanes[i],
            speed: 0.075 + _rng.nextDouble() * 0.055,
            goingRight: i.isEven,
            phase: _rng.nextDouble() * math.pi * 2,
            scale: 0.94 + _rng.nextDouble() * 0.14,
          ),
      ]);
    _hookedFish = null;
    _castPhase = _CastPhase.idle;
    _castT = 0;
  }

  Offset _rodTipNorm(double t) {
    // Matches the bobbing wooden boat + arched bamboo rod tip
    final bob = math.sin(t * 2.2) * 0.009;
    final bend = _castPhase == _CastPhase.reelingCatch
        ? 0.045 * math.sin(_castT * math.pi)
        : (_castPhase == _CastPhase.casting ? 0.02 * _castT : 0.0);
    return Offset(0.41, 0.11 + bob + bend);
  }

  void _spawnSplash(double nx, double ny, {int count = 10, bool gold = false}) {
    _ripples.add(_SurfaceRipple(x: nx, y: ny, life: 1.0));
    for (var i = 0; i < count; i++) {
      final spread = (_rng.nextDouble() - 0.5) * 0.45;
      _splashes.add(
        _SplashDrop(
          x: nx,
          y: ny,
          vx: spread,
          vy: -(0.18 + _rng.nextDouble() * 0.24),
          life: 1.0,
          color: gold && i.isEven
              ? const Color(0xFFFFE082)
              : const Color(0xFFE0F7FA),
        ),
      );
    }
  }

  void _spawnFishBubbles(_SwimFish f, {int count = 3}) {
    final mouthX = f.x + f.facing * 0.055;
    for (var i = 0; i < count; i++) {
      _bubbles.add(
        _Bubble(
          x: mouthX + (_rng.nextDouble() - 0.5) * 0.02,
          y: f.y + (_rng.nextDouble() - 0.5) * 0.015,
          r: 2.0 + _rng.nextDouble() * 3.0,
          vy: 0.08 + _rng.nextDouble() * 0.06,
          wobble: _rng.nextDouble() * math.pi * 2,
        ),
      );
    }
  }

  void _stepSimulation() {
    final now = _ticker.value * 60.0;
    var dt = now - _lastTick;
    _lastTick = now;
    if (dt < 0 || dt > 0.15) dt = 0.016;
    _time += dt;

    // 1. Update swimming fish
    for (final f in _fish) {
      if (f.caught) {
        f.swimPhase += dt * 18.0; // lively wiggle on the hook!
        continue;
      }

      if (f.spookTimer > 0) {
        f.spookTimer = (f.spookTimer - dt).clamp(0.0, 2.0);
      }
      final boost = f.spookTimer > 0 ? 2.4 : 1.0;
      f.swimPhase += dt * (5.2 + f.speed * 22.0) * boost;

      // Move smoothly; turn around gracefully near reef edges
      final dir = f.goingRight ? 1.0 : -1.0;
      f.x += dir * f.speed * boost * dt;
      if (f.goingRight && f.x > 0.87) {
        f.goingRight = false;
      } else if (!f.goingRight && f.x < 0.13) {
        f.goingRight = true;
      }

      // Smooth facing turn interpolation (no harsh instant flip!)
      final targetFacing = f.goingRight ? 1.0 : -1.0;
      f.facing += (targetFacing - f.facing) * (dt * 9.5).clamp(0.0, 1.0);

      // Occasional mouth bubble
      if (_bubbles.length < 36 && _rng.nextDouble() < dt * 0.42) {
        _spawnFishBubbles(f, count: 1);
      }
    }

    // 2. Update bubbles
    for (final b in _bubbles) {
      b.y -= b.vy * dt;
      b.x += math.sin(_time * 3.0 + b.wobble) * 0.012 * dt;
    }
    _bubbles.removeWhere((b) => b.y <= _waterLineFrac + 0.01);
    while (_bubbles.length < 12) {
      _bubbles.add(
        _Bubble(
          x: 0.08 + _rng.nextDouble() * 0.84,
          y: 0.90 + _rng.nextDouble() * 0.06,
          r: 2.0 + _rng.nextDouble() * 3.8,
          vy: 0.05 + _rng.nextDouble() * 0.07,
          wobble: _rng.nextDouble() * math.pi * 2,
        ),
      );
    }

    // 3. Update water splash droplets (gravity parabola!)
    for (final d in _splashes) {
      d.x += d.vx * dt;
      d.y += d.vy * dt;
      d.vy += 0.82 * dt; // realistic downward gravity
      d.life -= dt * 1.45;
    }
    _splashes.removeWhere((d) => d.life <= 0);

    // 4. Update expanding surface ripples
    for (final r in _ripples) {
      r.life -= dt * 1.1;
    }
    _ripples.removeWhere((r) => r.life <= 0);

    // 5. Casting & Reeling physics state machine
    if (_castPhase == _CastPhase.casting) {
      _castT = (_castT + dt / 0.28).clamp(0.0, 1.0);
      if (_hookedFish != null) {
        _castTarget = Offset(_hookedFish!.x, _hookedFish!.y);
      }
      if (_castT >= 1.0) {
        _resolveHookArrival();
      }
    } else if (_castPhase == _CastPhase.reelingCatch) {
      _castT = (_castT + dt / 0.82).clamp(0.0, 1.0);
      final ease = Curves.easeInOutCubic.transform(_castT);
      final tip = _rodTipNorm(_time);
      final targetBoat = Offset(tip.dx - 0.08, tip.dy + 0.08);
      final pos = Offset.lerp(_castStart, targetBoat, ease)!;
      if (_hookedFish != null) {
        _hookedFish!.x = pos.dx;
        _hookedFish!.y = pos.dy;
        _hookedFish!.caughtAngle =
            math.sin(_castT * math.pi * 7) * 0.24 - 0.35;
      }
      // Dramatic surface breach splash when the fish breaks out of the water!
      if (!_breachSplashed && pos.dy <= _waterLineFrac + 0.02) {
        _breachSplashed = true;
        HapticFeedback.mediumImpact();
        _spawnSplash(pos.dx, _waterLineFrac, count: 16, gold: true);
      }
      if (_castT >= 1.0) {
        _completeCatch();
      }
    } else if (_castPhase == _CastPhase.reelingEmpty) {
      _castT = (_castT + dt / 0.38).clamp(0.0, 1.0);
      if (_castT >= 1.0) {
        _castPhase = _CastPhase.idle;
        _castT = 0;
        _hookedFish = null;
      }
    }

    _paintVersion++;
    if (mounted) setState(() {});
  }

  void _resolveHookArrival() {
    final f = _hookedFish;
    final copy = ref.read(appCopyProvider);
    if (f != null && f.letter == _target.$1) {
      HapticFeedback.heavyImpact();
      f.caught = true;
      _castPhase = _CastPhase.reelingCatch;
      _castT = 0;
      _castStart = Offset(f.x, f.y);
      _breachSplashed = false;
      _spawnFishBubbles(f, count: 6);
      showGameToast(
        context,
        emoji: '🎣',
        message: copy.t(
          'برافو! اصطدت حرف ${f.letter} 🐟',
          'Great catch! Letter ${f.letter} 🐟',
        ),
      );
    } else {
      HapticFeedback.lightImpact();
      if (f != null) {
        f.spookTimer = 1.2;
        f.goingRight = !f.goingRight;
        _spawnFishBubbles(f, count: 5);
        showGameToast(
          context,
          emoji: '🐟',
          message: copy.t(
            'ده حرف ${f.letter}، دور على حرف ${_target.$1}!',
            'That’s ${f.letter}, find ${_target.$1}!',
          ),
        );
      }
      _streak = 0;
      _castPhase = _CastPhase.reelingEmpty;
      _castT = 0;
      _castStart = _castTarget;
      _hookedFish = null;
    }
  }

  Future<void> _completeCatch() async {
    _score++;
    _streak++;
    final earnedStar = _score % 5 == 0;
    final copy = ref.read(appCopyProvider);
    _newRound(enterFromEdges: true);
    if (earnedStar && mounted) {
      showConfettiBurst(context);
      try {
        await ref
            .read(starsProvider.notifier)
            .give(copy.t('صيد الحروف 🎣', 'Letter Fishing 🎣'));
      } catch (_) {}
    }
  }

  Future<void> _speakTarget() async {
    HapticFeedback.selectionClick();
    try {
      await _speaker.speak('حرف ${_target.$2}', allowSystemFallback: true);
    } catch (_) {}
  }

  void _onTapOcean(Offset local, Size size) {
    if (_castPhase != _CastPhase.idle) return;
    if (size.width <= 0 || size.height <= 0) return;

    // Find closest tapped fish within generous touch radius
    _SwimFish? best;
    var bestDist = 58.0;
    for (final f in _fish) {
      if (f.caught) continue;
      final bobY = math.sin(f.swimPhase * 0.5 + f.phase) * 5.0;
      final center = Offset(f.x * size.width, f.y * size.height + bobY);
      final d = (local - center).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = f;
      }
    }

    final tapNx = (local.dx / size.width).clamp(0.08, 0.92);
    final tapNy = (local.dy / size.height).clamp(_waterLineFrac + 0.06, 0.90);

    HapticFeedback.selectionClick();
    _castStart = _rodTipNorm(_time);
    _castTarget = best != null ? Offset(best.x, best.y) : Offset(tapNx, tapNy);
    _hookedFish = best;
    _castPhase = _CastPhase.casting;
    _castT = 0;
    // Water entry splash right where the line & bobber hit the surface!
    _spawnSplash(_castTarget.dx, _waterLineFrac, count: 10);

    if (reduceMotion(context)) {
      _castT = 1.0;
      _resolveHookArrival();
      if (_castPhase == _CastPhase.reelingCatch) {
        _completeCatch();
      } else {
        _castPhase = _CastPhase.idle;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final dark = isDarkOf(context);
    final starProgress = _score % 5;

    return KidsPlayFrame(
      title: copy.t('صيد الحروف', 'Letter Fishing'),
      world: GameWorld.ocean,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                KidsRoundDots(
                  filled: starProgress,
                  total: 5,
                  color: const Color(0xFF0EA5E9),
                ),
                if (_streak >= 2) ...[
                  const SizedBox(width: 8),
                  ArcadeStreakBadge(streak: _streak),
                ],
              ],
            ),
            const SizedBox(height: 8),

            // Target Letter Buoy Bar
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
                        : const Color(0x160277BD),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD54F), Color(0xFFF59E0B)],
                      ),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '🐟 $_score',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x380284C7),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            _target.$1,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            copy.t(
                              'اصطاد حرف ${_target.$2}',
                              'Catch "${_target.$1}"',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: dark
                                  ? const Color(0xFF81D4FA)
                                  : const Color(0xFF0C4A6E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: _speakTarget,
                    tooltip: copy.t('اسمع الحرف', 'Hear letter'),
                    icon: const Icon(Icons.volume_up_rounded),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Realistic Sky + Bobbing Boat + Underwater Reef Stage
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: dark ? const Color(0xFF2A587A) : Colors.white,
                    width: dark ? 3 : 4.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: dark
                          ? const Color(0xFF061729)
                          : const Color(0xFF0284C7),
                      blurRadius: 0,
                      offset: const Offset(0, 6),
                    ),
                    const BoxShadow(
                      color: Color(0x280277BD),
                      blurRadius: 22,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final sz = constraints.biggest;
                      return GestureDetector(
                        onTapDown: (d) => _onTapOcean(d.localPosition, sz),
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: sz,
                            painter: _RealisticOceanFishingPainter(
                              fish: _fish,
                              bubbles: _bubbles,
                              splashes: _splashes,
                              ripples: _ripples,
                              t: _time,
                              castPhase: _castPhase,
                              castT: _castT,
                              castStart: _castStart,
                              castTarget: _castTarget,
                              rodTip: _rodTipNorm(_time),
                              hookedFish: _hookedFish,
                              dark: dark,
                              version: _paintVersion,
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

class _RealisticOceanFishingPainter extends CustomPainter {
  const _RealisticOceanFishingPainter({
    required this.fish,
    required this.bubbles,
    required this.splashes,
    required this.ripples,
    required this.t,
    required this.castPhase,
    required this.castT,
    required this.castStart,
    required this.castTarget,
    required this.rodTip,
    required this.hookedFish,
    required this.dark,
    required this.version,
  });

  final List<_SwimFish> fish;
  final List<_Bubble> bubbles;
  final List<_SplashDrop> splashes;
  final List<_SurfaceRipple> ripples;
  final double t;
  final _CastPhase castPhase;
  final double castT;
  final Offset castStart;
  final Offset castTarget;
  final Offset rodTip;
  final _SwimFish? hookedFish;
  final bool dark;
  final int version;

  double _waveOffset(double x, double w) =>
      math.sin(x * 0.028 + t * 2.4) * 4.5 + math.cos(x * 0.015 - t * 1.6) * 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final waterY = h * _waterLineFrac;

    // 1. Coastal Sky above water
    final skyRect = Rect.fromLTWH(0, 0, w, waterY + 18);
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF0B1933), Color(0xFF163254), Color(0xFF1F4B6E)]
              : const [Color(0xFF60C5FA), Color(0xFFBAE6FD), Color(0xFFFFF3D6)],
        ).createShader(skyRect),
    );

    // Sun glow or Moon + Stars
    if (dark) {
      canvas.drawCircle(
        Offset(w * 0.84, waterY * 0.36),
        16,
        Paint()..color = const Color(0xFFFFF3C4),
      );
      canvas.drawCircle(
        Offset(w * 0.84 + 6, waterY * 0.36 - 4),
        14,
        Paint()..color = const Color(0xFF0E203F),
      );
      final starP = Paint()..color = Colors.white.withValues(alpha: 0.7);
      for (final s in const [
        Offset(0.12, 0.18),
        Offset(0.32, 0.25),
        Offset(0.56, 0.15),
        Offset(0.68, 0.32),
      ]) {
        final twinkle = 1.4 + 0.9 * math.sin(t * 3.0 + s.dx * 20);
        canvas.drawCircle(Offset(w * s.dx, waterY * s.dy), twinkle, starP);
      }
    } else {
      final sunCenter = Offset(w * 0.84, waterY * 0.38);
      canvas.drawCircle(
        sunCenter,
        36,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFF1A8).withValues(alpha: 0.7),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: sunCenter, radius: 36)),
      );
      canvas.drawCircle(sunCenter, 15, Paint()..color = const Color(0xFFFFE57F));
    }

    // Soft drifting clouds
    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: dark ? 0.14 : 0.72);
    for (var i = 0; i < 2; i++) {
      final cx = ((w * (0.25 + i * 0.48) + t * (8 + i * 4)) % (w + 90)) - 45;
      final cy = waterY * (0.28 + i * 0.22);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 58, height: 18),
          const Radius.circular(99),
        ),
        cloudPaint,
      );
      canvas.drawCircle(Offset(cx - 10, cy - 6), 11, cloudPaint);
      canvas.drawCircle(Offset(cx + 8, cy - 8), 13, cloudPaint);
    }

    // Distant gliding seagulls
    final gullPaint = Paint()
      ..color = (dark ? Colors.white60 : const Color(0xFF335C7A))
          .withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 2; i++) {
      final gx = ((w * (0.62 + i * 0.14) - t * (14 + i * 3)) % (w + 60)) - 20;
      final gy = waterY * (0.34 + i * 0.16) + math.sin(t * 3 + i) * 3;
      final flap = math.sin(t * 7 + i * 2) * 3.5;
      final gull = Path()
        ..moveTo(gx - 9, gy + flap)
        ..quadraticBezierTo(gx - 4, gy - 4, gx, gy)
        ..quadraticBezierTo(gx + 4, gy - 4, gx + 9, gy + flap);
      canvas.drawPath(gull, gullPaint);
    }

    // 2. Deep Underwater Ocean Gradient (clipped by animated wave surface)
    final oceanPath = Path()..moveTo(0, waterY);
    for (var x = 0.0; x <= w; x += 14) {
      oceanPath.lineTo(x, waterY + _waveOffset(x, w));
    }
    oceanPath
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final oceanRect = Rect.fromLTWH(0, waterY - 12, w, h - waterY + 12);
    canvas.drawPath(
      oceanPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [
                  Color(0xFF0E4A6B),
                  Color(0xFF0A3154),
                  Color(0xFF061E38),
                  Color(0xFF041326),
                ]
              : const [
                  Color(0xFF38BDF8),
                  Color(0xFF0EA5E9),
                  Color(0xFF0284C7),
                  Color(0xFF074E7D),
                ],
        ).createShader(oceanRect),
    );

    // 3. Shimmering underwater sunlight caustic rays
    canvas.save();
    canvas.clipPath(oceanPath);
    final rayPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: dark ? 0.08 : 0.22),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, waterY, w, h * 0.55));
    for (var i = 0; i < 4; i++) {
      final sway = math.sin(t * 0.9 + i * 1.4) * 18;
      final startX = w * (0.10 + i * 0.27) + sway;
      final ray = Path()
        ..moveTo(startX, waterY)
        ..lineTo(startX + 34, waterY)
        ..lineTo(startX + 108, h * 0.80)
        ..lineTo(startX + 26, h * 0.80)
        ..close();
      canvas.drawPath(ray, rayPaint);
    }

    // 4. Sandy seabed, reef rocks, coral branches, and swaying kelp
    _drawSeabed(canvas, w, h);

    // 5. Rising underwater bubbles
    for (final b in bubbles) {
      final bc = Offset(b.x * w, b.y * h);
      canvas.drawCircle(
        bc,
        b.r,
        Paint()..color = Colors.white.withValues(alpha: 0.24),
      );
      canvas.drawCircle(
        bc,
        b.r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Colors.white.withValues(alpha: 0.58),
      );
      canvas.drawCircle(
        bc + Offset(-b.r * 0.3, -b.r * 0.3),
        b.r * 0.28,
        Paint()..color = Colors.white.withValues(alpha: 0.78),
      );
    }

    // 6. Draw underwater swimming fish (excluding a caught fish once above water)
    for (final f in fish) {
      if (f.caught && f.y < _waterLineFrac + 0.02) continue;
      _drawRealisticFish(canvas, f, w, h);
    }
    canvas.restore();

    // 7. Bobbing Wooden Fishing Boat & Flexible Rod on the waves
    _drawBoatAndRod(canvas, w, h, waterY);

    // 8. Foamy wave crest ribbon overlapping boat base for realism
    final foamPath = Path()..moveTo(0, waterY + _waveOffset(0, w));
    for (var x = 0.0; x <= w; x += 12) {
      foamPath.lineTo(x, waterY + _waveOffset(x, w));
    }
    canvas.drawPath(
      foamPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..color = Colors.white.withValues(alpha: dark ? 0.35 : 0.72),
    );

    // 9. Expanding surface ripple rings
    for (final r in ripples) {
      final p = 1.0 - r.life;
      final rx = r.x * w;
      final ry = r.y * h + _waveOffset(rx, w);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(rx, ry),
          width: 18 + p * 74,
          height: 6 + p * 20,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * r.life
          ..color = Colors.white.withValues(alpha: r.life * 0.8),
      );
    }

    // 10. Fishing Line, Floating Red/White Bobber & J-Hook
    _drawFishingLineAndHook(canvas, w, h, waterY);

    // 11. Caught fish breaching ABOVE the water surface!
    if (hookedFish != null &&
        hookedFish!.caught &&
        hookedFish!.y < _waterLineFrac + 0.02) {
      _drawRealisticFish(canvas, hookedFish!, w, h);
    }

    // 12. Parabolic water splash droplets
    for (final d in splashes) {
      final r = 2.5 + 3.2 * d.life;
      canvas.drawCircle(
        Offset(d.x * w, d.y * h),
        r,
        Paint()..color = d.color.withValues(alpha: d.life.clamp(0.0, 1.0)),
      );
    }
  }

  void _drawSeabed(Canvas canvas, double w, double h) {
    // Distant background sand ridge
    final backSand = Path()
      ..moveTo(0, h * 0.90)
      ..quadraticBezierTo(w * 0.28, h * 0.84, w * 0.56, h * 0.89)
      ..quadraticBezierTo(w * 0.82, h * 0.93, w, h * 0.86)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      backSand,
      Paint()
        ..color = dark
            ? const Color(0xFF102A3C)
            : const Color(0xFFC5A46B).withValues(alpha: 0.65),
    );

    // Coral branches on left & right reef
    final coralPaint1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..color = dark
          ? const Color(0xFF7B284D).withValues(alpha: 0.65)
          : const Color(0xFFFF7A8A).withValues(alpha: 0.72);
    final coralX = w * 0.86;
    canvas.drawLine(Offset(coralX, h), Offset(coralX, h - 46), coralPaint1);
    canvas.drawLine(
      Offset(coralX, h - 22),
      Offset(coralX - 16, h - 42),
      coralPaint1,
    );
    canvas.drawLine(
      Offset(coralX, h - 28),
      Offset(coralX + 14, h - 48),
      coralPaint1,
    );

    // Swaying ocean kelp blades
    final kelpPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..color = dark
          ? const Color(0xFF145E52).withValues(alpha: 0.78)
          : const Color(0xFF10B981).withValues(alpha: 0.62);
    for (var i = 0; i < 5; i++) {
      final bx = w * (0.09 + i * 0.21);
      final bh = 54.0 + (i % 3) * 18.0;
      final sway = math.sin(t * 2.0 + i * 1.3) * 11;
      final kp = Path()
        ..moveTo(bx, h)
        ..quadraticBezierTo(bx + sway, h - bh * 0.55, bx - sway * 0.6, h - bh);
      canvas.drawPath(kp, kelpPaint);
    }

    // Foreground golden reef sand
    final frontSand = Path()
      ..moveTo(0, h * 0.94)
      ..quadraticBezierTo(w * 0.35, h * 0.90, w * 0.72, h * 0.95)
      ..quadraticBezierTo(w * 0.90, h * 0.97, w, h * 0.93)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      frontSand,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF1D3546), Color(0xFF11222E)]
              : const [Color(0xFFF3D59B), Color(0xFFD6AE68)],
        ).createShader(Rect.fromLTWH(0, h * 0.90, w, h * 0.10)),
    );
  }

  void _drawBoatAndRod(Canvas canvas, double w, double h, double waterY) {
    final boatX = w * 0.23;
    final wyLeft = waterY + _waveOffset(boatX - 28, w);
    final wyRight = waterY + _waveOffset(boatX + 28, w);
    final boatY = (wyLeft + wyRight) / 2 - 4;
    final tilt = math.atan2(wyRight - wyLeft, 56) * 0.75;

    canvas.save();
    canvas.translate(boatX, boatY);
    canvas.rotate(tilt);

    // Little fisherman sitting in boat (cute sunhat + shirt)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-10, -28, 20, 20),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFEF4444),
    );
    canvas.drawCircle(
      const Offset(0, -34),
      8.5,
      Paint()..color = const Color(0xFFFED7AA),
    );
    // Straw sun hat
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -40), width: 26, height: 6.5),
      Paint()..color = const Color(0xFFFBBF24),
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, -40), width: 16, height: 11),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFF59E0B),
    );

    // Classic curved wooden hull
    final hull = Path()
      ..moveTo(-46, -12)
      ..lineTo(48, -12)
      ..quadraticBezierTo(40, 10, 22, 12)
      ..lineTo(-26, 12)
      ..quadraticBezierTo(-42, 10, -46, -12)
      ..close();
    canvas.drawPath(
      hull,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC87D4B), Color(0xFF8D4E2A), Color(0xFF5D3219)],
        ).createShader(const Rect.fromLTWH(-46, -12, 94, 24)),
    );
    // Crisp white/cream gunwale trim stripe
    canvas.drawLine(
      const Offset(-45, -10),
      const Offset(47, -10),
      Paint()
        ..color = const Color(0xFFFFF4E0)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    // Wooden plank seam
    canvas.drawLine(
      const Offset(-38, 1),
      const Offset(39, 1),
      Paint()
        ..color = const Color(0x553E1E0B)
        ..strokeWidth = 1.6,
    );
    canvas.restore();

    // Flexible Bamboo Fishing Rod extending from boat to dynamic rodTip
    final rodBase = Offset(boatX + 12, boatY - 18);
    final tipPx = Offset(rodTip.dx * w, rodTip.dy * h);
    final bendCtrl = Offset(
      (rodBase.dx + tipPx.dx) * 0.54,
      math.min(rodBase.dy, tipPx.dy) - 22,
    );
    final rodPath = Path()
      ..moveTo(rodBase.dx, rodBase.dy)
      ..quadraticBezierTo(bendCtrl.dx, bendCtrl.dy, tipPx.dx, tipPx.dy);
    canvas.drawPath(
      rodPath,
      Paint()
        ..color = const Color(0xFF78350F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      rodPath,
      Paint()
        ..color = const Color(0xFFD97706)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFishingLineAndHook(
    Canvas canvas,
    double w,
    double h,
    double waterY,
  ) {
    final tipPx = Offset(rodTip.dx * w, rodTip.dy * h);
    Offset hookPx;

    if (castPhase == _CastPhase.idle) {
      // Gently swaying resting line dangling just above the waves
      hookPx = Offset(
        tipPx.dx + math.sin(t * 2.1) * 5,
        waterY - 6 + math.cos(t * 2.1) * 3,
      );
    } else if (castPhase == _CastPhase.casting) {
      final ease = Curves.easeOutCubic.transform(castT);
      final targetPx = Offset(castTarget.dx * w, castTarget.dy * h);
      hookPx = Offset.lerp(tipPx, targetPx, ease)!;
    } else if (castPhase == _CastPhase.reelingCatch && hookedFish != null) {
      hookPx = Offset(
        hookedFish!.x * w + hookedFish!.facing * 26,
        hookedFish!.y * h,
      );
    } else {
      // Reeling empty hook back to rod tip
      final ease = Curves.easeInCubic.transform(castT);
      final startPx = Offset(castStart.dx * w, castStart.dy * h);
      hookPx = Offset.lerp(startPx, tipPx, ease)!;
    }

    // Fine taut monofilament fishing line (slight natural curve when idle)
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9;
    final linePath = Path()..moveTo(tipPx.dx, tipPx.dy);
    if (castPhase == _CastPhase.idle) {
      linePath.quadraticBezierTo(
        (tipPx.dx + hookPx.dx) / 2 + 6,
        (tipPx.dy + hookPx.dy) / 2,
        hookPx.dx,
        hookPx.dy,
      );
    } else {
      linePath.lineTo(hookPx.dx, hookPx.dy);
    }
    canvas.drawPath(linePath, linePaint);

    // Classic Red & White Floating Bobber where line pierces water surface
    if (hookPx.dy > waterY + 8) {
      final frac = ((waterY - tipPx.dy) / (hookPx.dy - tipPx.dy)).clamp(
        0.0,
        1.0,
      );
      final bx = tipPx.dx + (hookPx.dx - tipPx.dx) * frac;
      final by = waterY + _waveOffset(bx, w);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(bx, by), radius: 7),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFFEF4444),
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(bx, by), radius: 7),
        0,
        math.pi,
        true,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(bx, by),
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0x44000000),
      );
    }

    // Metallic J-shaped fishing hook
    final hookPath = Path()
      ..moveTo(hookPx.dx, hookPx.dy)
      ..lineTo(hookPx.dx, hookPx.dy + 9)
      ..arcToPoint(
        Offset(hookPx.dx - 7, hookPx.dy + 9),
        radius: const Radius.circular(3.5),
      )
      ..lineTo(hookPx.dx - 7, hookPx.dy + 6);
    canvas.drawPath(
      hookPath,
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawRealisticFish(Canvas canvas, _SwimFish f, double w, double h) {
    final bobY = f.caught ? 0.0 : math.sin(f.swimPhase * 0.45 + f.phase) * 5.0;
    final cx = f.x * w;
    final cy = f.y * h + bobY;
    final pitch = f.caught
        ? f.caughtAngle
        : math.cos(f.swimPhase * 0.45 + f.phase) * 0.06 * f.facing;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(pitch);

    // Smooth horizontal orientation using f.facing (-1..1) with minimum squash floor
    final sx = f.facing.abs() < 0.25
        ? (f.facing >= 0 ? 0.25 : -0.25)
        : f.facing;
    canvas.scale(sx * f.scale, f.scale);

    final tailWag = math.sin(f.swimPhase) * 6.5;
    final finFlutter = math.sin(f.swimPhase * 1.2) * 3.5;

    // 1. Forked Caudal Tail Fin (swishing smoothly!)
    final tail = Path()
      ..moveTo(-26, 0)
      ..quadraticBezierTo(-39, -14 + tailWag * 0.6, -50, -19 + tailWag)
      ..quadraticBezierTo(-42, tailWag * 0.3, -44, tailWag * 0.2)
      ..quadraticBezierTo(-42, tailWag * 0.3, -50, 19 + tailWag)
      ..quadraticBezierTo(-39, 14 + tailWag * 0.6, -26, 0)
      ..close();
    canvas.drawPath(tail, Paint()..color = f.palette.fin);
    canvas.drawPath(
      tail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = f.palette.dorsal.withValues(alpha: 0.45),
    );

    // 2. Dorsal Fin (top crest) & Pelvic Fin (bottom)
    final dorsal = Path()
      ..moveTo(-16, -18)
      ..quadraticBezierTo(-2, -33 - finFlutter * 0.4, 14, -19)
      ..close();
    canvas.drawPath(dorsal, Paint()..color = f.palette.fin);

    final pelvic = Path()
      ..moveTo(-12, 18)
      ..quadraticBezierTo(-4, 29 + finFlutter * 0.3, 6, 18)
      ..close();
    canvas.drawPath(pelvic, Paint()..color = f.palette.fin);

    // 3. Hydrodynamic Tapered Fish Body (pointed nose, plump flank, narrow tail stem)
    final body = Path()
      ..moveTo(36, 0) // nose tip
      ..cubicTo(28, -23, -10, -26, -30, -5)
      ..lineTo(-30, 5)
      ..cubicTo(-10, 26, 28, 23, 36, 0)
      ..close();

    final bodyRect = const Rect.fromLTWH(-32, -25, 70, 50);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.48, 1.0],
          colors: [f.palette.dorsal, f.palette.mid, f.palette.belly],
        ).createShader(bodyRect),
    );

    // Subtle shimmering scale arcs clipped inside fish body
    canvas.save();
    canvas.clipPath(body);
    final scalePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.22);
    for (var row = -1; row <= 1; row++) {
      for (var col = -2; col <= 1; col++) {
        final sx0 = col * 11.0 + (row.isOdd ? 5.5 : 0.0);
        final sy0 = row * 9.0;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(sx0, sy0), width: 11, height: 10),
          -math.pi * 0.45,
          math.pi * 0.9,
          false,
          scalePaint,
        );
      }
    }
    // Wet dorsal sheen
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(2, -13), width: 32, height: 7),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.restore();

    // Crisp soft body outline
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = Colors.white.withValues(alpha: 0.65),
    );

    // 4. Delicate Gill Arc + Fluttering Pectoral Side Fin
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(15, 1), width: 11, height: 22),
      math.pi * 0.65,
      math.pi * 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = f.palette.dorsal.withValues(alpha: 0.5),
    );
    final pec = Path()
      ..moveTo(10, 6)
      ..quadraticBezierTo(-4, 15 + finFlutter, -8, 9 + finFlutter * 0.5)
      ..quadraticBezierTo(0, 4, 10, 6)
      ..close();
    canvas.drawPath(
      pec,
      Paint()..color = f.palette.fin.withValues(alpha: 0.85),
    );

    // 5. Expressive Glossy Eye & Cute Mouth
    canvas.drawCircle(
      const Offset(22, -5.5),
      6.2,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(24, -5.5),
      3.4,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawCircle(
      const Offset(25.2, -7.0),
      1.3,
      Paint()..color = Colors.white,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(30, 4), width: 10, height: 6),
      0.2,
      math.pi * 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = f.palette.dorsal,
    );

    // Un-flip text horizontally so the Arabic letter is ALWAYS read right-side-up!
    canvas.scale(sx >= 0 ? 1.0 : -1.0, 1.0);

    // Subtle pearlescent letter medallion for crisp legibility
    final badgeX = sx >= 0 ? -4.0 : 4.0;
    canvas.drawCircle(
      Offset(badgeX, 0),
      15.5,
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );

    final tp = TextPainter(
      text: TextSpan(
        text: f.letter,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 23,
          fontWeight: FontWeight.w900,
          shadows: [
            Shadow(
              color: Color(0x88000000),
              blurRadius: 4,
              offset: Offset(0, 1.5),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(badgeX - tp.width / 2, -tp.height / 2));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RealisticOceanFishingPainter old) =>
      old.version != version || old.dark != dark;
}
