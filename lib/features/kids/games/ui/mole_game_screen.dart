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
    setState(() {
      _round = MoleRound.spawn(holes: _holes, random: _rng);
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
                            Color(0xFFC8F0A0),
                            Color(0xFF8FD18A),
                            Color(0xFF6BB86F),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 18,
                            offset: Offset(0, 8),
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
    final tuft = Paint()..color = const Color(0x3380B84E);
    for (var i = 0; i < 18; i++) {
      final x = (i * 47 % size.width);
      final y = (i * 73 % size.height);
      canvas.drawCircle(Offset(x, y), 8 + (i % 4).toDouble(), tuft);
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
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF3D2414), Color(0xFF6B4226)],
              ),
              border: Border.all(color: const Color(0xFF2A160C), width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const SizedBox.expand(),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E1008).withValues(alpha: 0.55),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          ClipOval(
            child: SizedBox.expand(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedSlide(
                  offset: up ? const Offset(0, 0.08) : const Offset(0, 1.1),
                  duration: Duration(
                    milliseconds: reduceMotion(context) ? 0 : 280,
                  ),
                  curve: Curves.easeOutBack,
                  child: AnimatedScale(
                    scale: up ? 1 : 0.4,
                    duration: Duration(
                      milliseconds: reduceMotion(context) ? 0 : 240,
                    ),
                    curve: Curves.easeOutBack,
                    child: const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: EmojiIcon('🐹', size: 44),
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
