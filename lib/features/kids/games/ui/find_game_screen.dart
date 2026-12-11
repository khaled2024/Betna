import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/find_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Safari Explorer Find-the-Match game with glowing target radar,
/// 3D tactile tiles, wrong-tap shake, and live combo streaks.
class FindGameScreen extends ConsumerStatefulWidget {
  const FindGameScreen({super.key, required this.level, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<FindGameScreen> createState() => _FindGameScreenState();
}

class _FindGameScreenState extends ConsumerState<FindGameScreen> {
  late FindPuzzle _puzzle;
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
    if (widget.level >= findChoiceCounts.length) {
      return findChoiceCounts.length - 1;
    }
    return widget.level;
  }

  FindPuzzle _deal() => FindPuzzle.deal(
    choices: findChoiceCounts[_level],
    random: Random(
      (widget.seed ?? DateTime.now().microsecondsSinceEpoch) + _salt,
    ),
  );

  void _tap(int index) {
    if (_won) return;
    final copy = ref.read(appCopyProvider);
    final face = _puzzle.options[index];
    if (!_puzzle.correctIndex(index)) {
      HapticFeedback.lightImpact();
      _wrongReset?.cancel();
      setState(() {
        _streak = 0;
        _wrongIndex = index;
      });
      _wrongReset = Timer(const Duration(milliseconds: 420), () {
        if (mounted) setState(() => _wrongIndex = null);
      });
      showGameToast(context, emoji: face.emoji, message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    _wrongReset?.cancel();
    final nextStreak = _streak + 1;
    if (_solved + 1 >= findRoundsToClear) {
      setState(() {
        _solved++;
        _streak = nextStreak;
        _wrongIndex = null;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearFindLevel(_level);
      return;
    }
    showGameToast(context, emoji: face.emoji, message: copy.gameCorrect);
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
    final last = _level >= findChoiceCounts.length - 1;
    const safariGold = Color(0xFFE68A2E);

    return KidsPlayFrame(
      title: copy.findGameTitle,
      world: GameWorld.safari,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KidsRoundDots(
                filled: _solved,
                total: findRoundsToClear,
                color: safariGold,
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
            emoji: '🧭',
            text: copy.findGamePrompt,
            accent: safariGold,
          ),
          const SizedBox(height: 10),
          // Explorer Target Medallion Pedestal
          AnimatedSwitcher(
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 260),
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Stack(
              key: ValueKey('find-target-$_salt'),
              clipBehavior: Clip.none,
              children: [
                KidsStage(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 14,
                  ),
                  color: dark ? const Color(0xFF2A211B) : const Color(0xFFFFFBF2),
                  borderColor: safariGold.withValues(alpha: dark ? 0.65 : 0.48),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              safariGold.withValues(alpha: 0.24),
                              safariGold.withValues(alpha: 0.04),
                            ],
                          ),
                        ),
                        alignment: Alignment.center,
                        child: EmojiIcon(_puzzle.target.emoji, size: 62),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: -8,
                  end: -8,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: safariGold,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: safariGold.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text('🔎', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = findGridColumns(
                  constraints.maxWidth,
                  _puzzle.options.length,
                );
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                  ),
                  itemCount: _puzzle.options.length,
                  itemBuilder: (context, index) {
                    final face = _puzzle.options[index];
                    final state = _wrongIndex == index
                        ? ArcadeTileState.wrong
                        : ArcadeTileState.idle;
                    return ArcadeTile3D(
                      key: ValueKey('find-${face.emoji}-$_salt'),
                      accent: safariGold,
                      state: state,
                      radius: 26,
                      onTap: _won ? null : () => _tap(index),
                      child: Center(
                        child: EmojiIcon(
                          face.emoji,
                          size: columns <= 2 ? 62 : 52,
                        ),
                      ),
                    );
                  },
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
                        builder: (_) => FindGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
