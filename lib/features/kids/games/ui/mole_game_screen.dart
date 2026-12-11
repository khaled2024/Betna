import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/mole_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Tap the hamster when it peeks. Offline, no voice.
class MoleGameScreen extends ConsumerStatefulWidget {
  const MoleGameScreen({super.key, this.level = 0, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<MoleGameScreen> createState() => _MoleGameScreenState();
}

class _MoleGameScreenState extends ConsumerState<MoleGameScreen> {
  static const _holes = 9;
  late final Random _rng = Random(
    widget.seed ?? DateTime.now().microsecondsSinceEpoch,
  );
  MoleRound _round = MoleRound.empty();
  Timer? _hide;
  Timer? _spawn;
  Timer? _popClear;
  var _hits = 0;
  var _streak = 0;
  var _won = false;
  var _busy = false;
  var _lastHole = -1;
  var _isGolden = false;
  int? _popHole;
  bool _popWasGolden = false;

  int get _level {
    if (widget.level < 0) return 0;
    if (widget.level >= moleStayMs.length) return moleStayMs.length - 1;
    return widget.level;
  }

  @override
  void initState() {
    super.initState();
    _scheduleSpawn(const Duration(milliseconds: 600));
  }

  @override
  void dispose() {
    _hide?.cancel();
    _spawn?.cancel();
    _popClear?.cancel();
    super.dispose();
  }

  void _scheduleSpawn(Duration delay) {
    _spawn?.cancel();
    if (_won) return;
    _spawn = Timer(delay, _showMole);
  }

  void _showMole() {
    if (!mounted || _won) return;
    final round = MoleRound.spawn(
      holes: _holes,
      avoid: _lastHole,
      random: _rng,
    );
    _lastHole = round.active;
    final golden = _hits > 0 && _rng.nextInt(4) == 0;
    setState(() {
      _round = round;
      _isGolden = golden;
      _busy = false;
    });
    _hide?.cancel();
    _hide = Timer(Duration(milliseconds: moleStayFor(_level)), () {
      if (!mounted || _won) return;
      setState(() {
        _round = MoleRound.empty();
        _isGolden = false;
        _streak = 0;
      });
      final gap = moleGapFor(_level);
      _scheduleSpawn(Duration(milliseconds: gap + _rng.nextInt(gap)));
    });
  }

  void _tap(int index) {
    if (_won || _busy || !_round.hasMole || _round.active != index) return;
    _busy = true;
    _hide?.cancel();
    HapticFeedback.mediumImpact();
    final copy = ref.read(appCopyProvider);
    final wasGolden = _isGolden;
    final nextHits = _hits + 1;

    _popClear?.cancel();
    _popClear = Timer(const Duration(milliseconds: 480), () {
      if (mounted) setState(() => _popHole = null);
    });

    if (nextHits >= moleHitsFor(_level)) {
      setState(() {
        _hits = nextHits;
        _streak += 1;
        _won = true;
        _round = MoleRound.empty();
        _isGolden = false;
        _popHole = index;
        _popWasGolden = wasGolden;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearMoleLevel(_level);
      return;
    }

    showGameToast(
      context,
      emoji: wasGolden ? '👑' : '🐹',
      message: wasGolden
          ? copy.t('هامستر ذهبي! برافو ✨', 'Golden hamster! Awesome ✨')
          : copy.gameCorrect,
    );
    setState(() {
      _hits = nextHits;
      _streak += 1;
      _round = MoleRound.empty();
      _isGolden = false;
      _popHole = index;
      _popWasGolden = wasGolden;
    });
    _scheduleSpawn(Duration(milliseconds: moleGapFor(_level)));
  }

  void _again() {
    _hide?.cancel();
    _spawn?.cancel();
    _popClear?.cancel();
    setState(() {
      _hits = 0;
      _streak = 0;
      _won = false;
      _busy = false;
      _lastHole = -1;
      _isGolden = false;
      _popHole = null;
      _round = MoleRound.empty();
    });
    _scheduleSpawn(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final last = _level >= moleStayMs.length - 1;
    final need = moleHitsFor(_level);
    final dark = isDarkOf(context);

    return KidsPlayFrame(
      title: '${copy.moleGameTitle} · ${copy.memoryLevelName(_level)}',
      world: GameWorld.meadow,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KidsRoundDots(
                filled: _hits,
                total: need,
                color: const Color(0xFF39A85B),
              ),
              if (_streak >= 2) ...[
                const SizedBox(width: 8),
                ArcadeStreakBadge(streak: _streak),
              ],
            ],
          ),
          const SizedBox(height: 4),
          ArcadePromptPill(
            emoji: _isGolden ? '👑' : '🐹',
            text: copy.moleGameHint(_hits, need),
            accent: _isGolden
                ? const Color(0xFFF59E0B)
                : const Color(0xFF2E9E47),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = min(
                  constraints.maxWidth - 28,
                  constraints.maxHeight - 8,
                ).clamp(180.0, 520.0);
                return Center(
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: dark
                              ? const [
                                  Color(0xFF2B603A),
                                  Color(0xFF204D2F),
                                  Color(0xFF173A24),
                                ]
                              : const [
                                  Color(0xFFBCEE8E),
                                  Color(0xFF7FD06B),
                                  Color(0xFF4CA452),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: dark
                              ? const Color(0xFF7C5634)
                              : const Color(0xFFC98B52),
                          width: 6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: dark
                                ? const Color(0xFF472F1A)
                                : const Color(0xFF8C5A2B),
                            blurRadius: 0,
                            offset: const Offset(0, 7),
                          ),
                          const BoxShadow(
                            color: Color(0x2E000000),
                            blurRadius: 22,
                            offset: Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: RepaintBoundary(
                                child: _GrassDots(dark: dark),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: GridView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    mainAxisSpacing: 14,
                                    crossAxisSpacing: 14,
                                  ),
                              itemCount: _holes,
                              itemBuilder: (context, index) {
                                final up = _round.active == index;
                                return _Hole(
                                  key: ValueKey('mole-$index'),
                                  up: up,
                                  golden: up && _isGolden,
                                  justHit: _popHole == index,
                                  hitWasGolden: _popWasGolden,
                                  onTap: () => _tap(index),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_won)
            KidsWinBar(
              accent: accent,
              onAgain: _again,
              onNext: last
                  ? null
                  : () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => MoleGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _GrassDots extends StatelessWidget {
  const _GrassDots({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GrassPainter(dark: dark));
  }
}

class _GrassPainter extends CustomPainter {
  const _GrassPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final blade = Paint()
      ..color = dark ? const Color(0x4468C97E) : const Color(0x553B7D38)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final lightBlade = Paint()
      ..color = dark ? const Color(0x33A7F3B5) : const Color(0x44E6FFB8)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < 20; i++) {
      final x = ((i * 53 + 22) % size.width);
      final y = ((i * 79 + 18) % size.height);
      final p = i.isEven ? blade : lightBlade;
      canvas.drawLine(Offset(x, y), Offset(x - 4, y - 9), p);
      canvas.drawLine(Offset(x, y), Offset(x + 4, y - 8), p);
    }

    for (var i = 0; i < 6; i++) {
      final x = ((i * 89 + 34) % (size.width - 30)) + 15;
      final y = ((i * 67 + 28) % (size.height - 30)) + 15;
      canvas.drawCircle(
        Offset(x, y),
        4.2,
        Paint()..color = dark ? Colors.white38 : Colors.white70,
      );
      canvas.drawCircle(
        Offset(x, y),
        2.0,
        Paint()
          ..color = i.isEven
              ? const Color(0xFFFFD54F)
              : const Color(0xFFFF80AB),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrassPainter old) => old.dark != dark;
}

class _Hole extends StatelessWidget {
  const _Hole({
    super.key,
    required this.up,
    required this.golden,
    required this.justHit,
    required this.hitWasGolden,
    required this.onTap,
  });

  final bool up;
  final bool golden;
  final bool justHit;
  final bool hitWasGolden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduced = reduceMotion(context);
    return Pressable(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Outer grass shadow + golden glow when bonus hamster peeks
          AnimatedContainer(
            duration: Duration(milliseconds: reduced ? 0 : 200),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: golden
                      ? const Color(0xAAFFD54F)
                      : const Color(0x38204B1E),
                  blurRadius: golden ? 16 : 8,
                  spreadRadius: golden ? 2 : 0,
                  offset: Offset(0, golden ? 0 : 5),
                ),
              ],
            ),
          ),
          // Sculpted 3D dirt mound rim
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF9E6B43),
                  Color(0xFF6B4226),
                  Color(0xFF422514),
                ],
              ),
              border: Border.all(
                color: golden
                    ? const Color(0xFFFFD54F)
                    : const Color(0xFF3A1F0F),
                width: golden ? 3.2 : 2.5,
              ),
            ),
            child: const SizedBox.expand(),
          ),
          // Deep subterranean burrow interior
          Padding(
            padding: const EdgeInsets.all(8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(0, -0.25),
                  colors: golden
                      ? const [Color(0xFF3C2806), Color(0xFF1F1203)]
                      : const [Color(0xFF140A05), Color(0xFF2B160B)],
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          // Popping mole clipped cleanly to the burrow opening
          ClipOval(
            child: SizedBox.expand(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedSlide(
                  offset: up ? const Offset(0, 0.04) : const Offset(0, 1.15),
                  duration: Duration(milliseconds: reduced ? 0 : 240),
                  curve: Curves.easeOutBack,
                  child: AnimatedScale(
                    scale: up ? 1.05 : 0.4,
                    duration: Duration(milliseconds: reduced ? 0 : 210),
                    curve: Curves.easeOutBack,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Stack(
                        alignment: Alignment.topCenter,
                        clipBehavior: Clip.none,
                        children: [
                          const EmojiIcon('🐹', size: 52),
                          if (golden)
                            const Positioned(
                              top: -10,
                              child: EmojiIcon('👑', size: 22),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Front dirt lip so the mole emerges from behind the earth
          Positioned(
            bottom: 0,
            left: 8,
            right: 8,
            height: 14,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF8A5934), Color(0xFF5A361C)],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(30),
                    top: Radius.circular(8),
                  ),
                  border: Border.all(
                    color: const Color(0xFF3E2210),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          // Juicy +1 hit pop badge
          if (justHit)
            Positioned(
              top: -10,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: reduced ? 0 : 420),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, child) => Opacity(
                    opacity: (1 - t).clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(0, -18 * t),
                      child: Transform.scale(
                        scale: 0.85 + 0.35 * (1 - t),
                        child: child,
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: hitWasGolden
                            ? const [Color(0xFFFFD54F), Color(0xFFF59E0B)]
                            : const [Color(0xFF34D399), Color(0xFF10B981)],
                      ),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white, width: 1.6),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      hitWasGolden ? '✨ +1' : '+1 ⭐',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
