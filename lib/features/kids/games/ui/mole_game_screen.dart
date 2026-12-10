import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  var _hits = 0;
  var _won = false;
  var _busy = false;
  var _lastHole = -1;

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
    setState(() {
      _round = round;
      _busy = false;
    });
    _hide?.cancel();
    _hide = Timer(Duration(milliseconds: moleStayFor(_level)), () {
      if (!mounted || _won) return;
      setState(() => _round = MoleRound.empty());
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
    final nextHits = _hits + 1;
    if (nextHits >= moleHitsFor(_level)) {
      setState(() {
        _hits = nextHits;
        _won = true;
        _round = MoleRound.empty();
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearMoleLevel(_level);
      return;
    }
    showGameToast(context, emoji: '🐹', message: copy.gameCorrect);
    setState(() {
      _hits = nextHits;
      _round = MoleRound.empty();
    });
    _scheduleSpawn(Duration(milliseconds: moleGapFor(_level)));
  }

  void _again() {
    _hide?.cancel();
    _spawn?.cancel();
    setState(() {
      _hits = 0;
      _won = false;
      _busy = false;
      _lastHole = -1;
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
    return KidsPlayFrame(
      title: '${copy.moleGameTitle} · ${copy.memoryLevelName(_level)}',
      child: Column(
        children: [
          KidsRoundDots(
            filled: _hits,
            total: need,
            color: const Color(0xFF5FA86A),
          ),
          Text(
            copy.moleGameHint(_hits, need),
            style: const TextStyle(
              color: Color(0xFF3D3550),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = min(
                  constraints.maxWidth - 28,
                  constraints.maxHeight - 8,
                );
                return Center(
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFB3E884),
                            Color(0xFF7CC868),
                            Color(0xFF53A355),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: const Color(0xFFC98B52),
                          width: 6,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF8C5A2B),
                            blurRadius: 0,
                            offset: Offset(0, 7),
                          ),
                          BoxShadow(
                            color: Color(0x2E000000),
                            blurRadius: 22,
                            offset: Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: IgnorePointer(child: _GrassDots()),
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
  const _GrassDots();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GrassPainter());
  }
}

class _GrassPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blade = Paint()
      ..color = const Color(0x553B7D38)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final lightBlade = Paint()
      ..color = const Color(0x44E6FFB8)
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

    // Tiny meadow wildflowers
    for (var i = 0; i < 6; i++) {
      final x = ((i * 89 + 34) % (size.width - 30)) + 15;
      final y = ((i * 67 + 28) % (size.height - 30)) + 15;
      canvas.drawCircle(Offset(x, y), 4.2, Paint()..color = Colors.white70);
      canvas.drawCircle(
        Offset(x, y),
        2.0,
        Paint()..color = i.isEven ? const Color(0xFFFFD54F) : const Color(0xFFFF80AB),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Hole extends StatelessWidget {
  const _Hole({super.key, required this.up, required this.onTap});

  final bool up;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Outer grass shadow ring
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x38204B1E),
                  blurRadius: 8,
                  offset: Offset(0, 5),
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
              border: Border.all(color: const Color(0xFF3A1F0F), width: 2.5),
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
                  colors: [
                    const Color(0xFF140A05),
                    const Color(0xFF2B160B),
                  ],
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
                  duration: Duration(
                    milliseconds: reduceMotion(context) ? 0 : 250,
                  ),
                  curve: Curves.easeOutBack,
                  child: AnimatedScale(
                    scale: up ? 1.04 : 0.4,
                    duration: Duration(
                      milliseconds: reduceMotion(context) ? 0 : 220,
                    ),
                    curve: Curves.easeOutBack,
                    child: const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: EmojiIcon('🐹', size: 54),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Front dirt lip so the mole genuinely emerges from behind the earth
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
        ],
      ),
    );
  }
}
