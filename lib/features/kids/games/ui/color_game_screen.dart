import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/color_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Artist Paint-Splash Color Match studio with glossy liquid paint orbs,
/// wrong-tap shake, live combo streaks, and Light/Dark support.
class ColorGameScreen extends ConsumerStatefulWidget {
  const ColorGameScreen({super.key, required this.level, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<ColorGameScreen> createState() => _ColorGameScreenState();
}

class _ColorGameScreenState extends ConsumerState<ColorGameScreen> {
  late ColorPuzzle _puzzle;
  var _salt = 0;
  var _solved = 0;
  var _streak = 0;
  var _won = false;
  int? _wrongIndex;
  Timer? _wrongReset;

  @override
  void initState() {
    super.initState();
    _puzzle = _deal();
  }

  @override
  void dispose() {
    _wrongReset?.cancel();
    super.dispose();
  }

  int get _level {
    if (widget.level < 0) return 0;
    if (widget.level >= colorChoiceCounts.length) {
      return colorChoiceCounts.length - 1;
    }
    return widget.level;
  }

  ColorPuzzle _deal() => ColorPuzzle.deal(
    choices: colorChoiceCounts[_level],
    random: Random(
      (widget.seed ?? DateTime.now().microsecondsSinceEpoch) + _salt,
    ),
  );

  void _tap(int index) {
    if (_won) return;
    final copy = ref.read(appCopyProvider);
    if (!_puzzle.correct(index)) {
      HapticFeedback.lightImpact();
      _wrongReset?.cancel();
      setState(() {
        _streak = 0;
        _wrongIndex = index;
      });
      _wrongReset = Timer(const Duration(milliseconds: 420), () {
        if (mounted) setState(() => _wrongIndex = null);
      });
      showGameToast(context, emoji: '🎨', message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    _wrongReset?.cancel();
    final nextStreak = _streak + 1;
    if (_solved + 1 >= colorRoundsToClear) {
      setState(() {
        _solved++;
        _streak = nextStreak;
        _wrongIndex = null;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearColorLevel(_level);
      return;
    }
    showGameToast(context, emoji: '🎨', message: copy.gameCorrect);
    setState(() {
      _solved++;
      _streak = nextStreak;
      _wrongIndex = null;
      _salt++;
      _puzzle = _deal();
    });
  }

  void _again() {
    _wrongReset?.cancel();
    setState(() {
      _won = false;
      _solved = 0;
      _streak = 0;
      _wrongIndex = null;
      _salt++;
      _puzzle = _deal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final dark = isDarkOf(context);
    final last = _level >= colorChoiceCounts.length - 1;
    final label = _puzzle.target.label(copy.isArabic);
    final targetColor = Color(_puzzle.target.argb);

    return KidsPlayFrame(
      title: '${copy.colorGameTitle} · ${copy.memoryLevelName(_level)}',
      world: GameWorld.candy,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KidsRoundDots(
                filled: _solved,
                total: colorRoundsToClear,
                color: targetColor,
              ),
              if (_streak >= 2) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ArcadeStreakBadge(streak: _streak),
                ),
              ],
            ],
          ),
          ArcadePromptPill(
            emoji: '🎨',
            text: copy.colorGamePrompt,
            accent: targetColor,
          ),
          const SizedBox(height: 12),
          // Glossy Artist Paint Target Pedestal
          AnimatedSwitcher(
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 280),
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: KidsStage(
              key: ValueKey('color-target-$_salt'),
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 18),
              color: dark ? const Color(0xFF231D30) : Colors.white,
              borderColor: targetColor.withValues(alpha: dark ? 0.65 : 0.45),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _GlossyPaintOrb(color: targetColor, size: 96),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: targetColor.withValues(alpha: dark ? 0.24 : 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: appFont,
                        color: inkOf(context),
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          // 3D Paint Pot Choice Row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: Row(
                  children: [
                    for (var i = 0; i < _puzzle.choices.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ArcadeTile3D(
                            key: ValueKey('color-$i-$_salt'),
                            accent: Color(_puzzle.choices[i].argb),
                            state: _wrongIndex == i
                                ? ArcadeTileState.wrong
                                : (_won && _puzzle.correct(i))
                                ? ArcadeTileState.correct
                                : ArcadeTileState.idle,
                            radius: 28,
                            onTap: _won ? null : () => _tap(i),
                            child: Center(
                              child: _GlossyPaintOrb(
                                color: Color(_puzzle.choices[i].argb),
                                size: 62,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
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
                        builder: (_) => ColorGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

/// 3D liquid paint drop orb with radial sheen and crisp specular catchlight.
class _GlossyPaintOrb extends StatelessWidget {
  const _GlossyPaintOrb({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final light = Color.lerp(color, Colors.white, 0.35)!;
    final deep = Color.lerp(color, Colors.black, 0.24)!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.3),
          radius: 0.9,
          colors: [light, color, deep],
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(color: Colors.white, width: 3.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.42),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Align(
        alignment: const Alignment(-0.42, -0.42),
        child: Container(
          width: size * 0.26,
          height: size * 0.16,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}
