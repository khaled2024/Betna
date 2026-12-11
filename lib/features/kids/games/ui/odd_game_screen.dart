import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/odd_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Jungle Detective Odd-One-Out game with 3D spotlight tiles, wrong-tap shake,
/// and live combo streaks.
class OddGameScreen extends ConsumerStatefulWidget {
  const OddGameScreen({super.key, required this.level, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<OddGameScreen> createState() => _OddGameScreenState();
}

class _OddGameScreenState extends ConsumerState<OddGameScreen> {
  late OddPuzzle _puzzle;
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
    if (widget.level >= oddTileCounts.length) return oddTileCounts.length - 1;
    return widget.level;
  }

  OddPuzzle _deal() => OddPuzzle.deal(
    tiles: oddTileCounts[_level],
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
      showGameToast(
        context,
        emoji: _puzzle.tiles[index],
        message: copy.gameTryAgain,
      );
      return;
    }
    HapticFeedback.mediumImpact();
    _wrongReset?.cancel();
    final nextStreak = _streak + 1;
    if (_solved + 1 >= oddRoundsToClear) {
      setState(() {
        _solved++;
        _streak = nextStreak;
        _wrongIndex = null;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearOddLevel(_level);
      return;
    }
    showGameToast(
      context,
      emoji: _puzzle.tiles[index],
      message: copy.gameCorrect,
    );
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
    final last = _level >= oddTileCounts.length - 1;
    const coral = Color(0xFFE06A4A);

    return KidsPlayFrame(
      title: '${copy.oddGameTitle} · ${copy.memoryLevelName(_level)}',
      world: GameWorld.safari,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KidsRoundDots(
                filled: _solved,
                total: oddRoundsToClear,
                color: coral,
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
            emoji: '🕵️',
            text: copy.oddGamePrompt,
            accent: coral,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = oddGridColumns(_puzzle.tiles.length);
                final board = min(constraints.maxWidth, 620.0);
                return Center(
                  child: SizedBox(
                    width: board,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: KidsStage(
                        padding: const EdgeInsets.all(14),
                        color: dark
                            ? const Color(0xFF261E1B)
                            : const Color(0xFFFFFAF4),
                        borderColor: coral.withValues(alpha: dark ? 0.50 : 0.35),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: 1,
                              ),
                          itemCount: _puzzle.tiles.length,
                          itemBuilder: (context, index) {
                            final state = _wrongIndex == index
                                ? ArcadeTileState.wrong
                                : (_won && _puzzle.correct(index))
                                ? ArcadeTileState.correct
                                : ArcadeTileState.idle;
                            return ArcadeTile3D(
                              key: ValueKey('odd-$index-$_salt'),
                              accent: coral,
                              state: state,
                              radius: 26,
                              onTap: _won ? null : () => _tap(index),
                              child: Center(
                                child: EmojiIcon(
                                  _puzzle.tiles[index],
                                  size: columns == 2 ? 68 : 54,
                                ),
                              ),
                            );
                          },
                        ),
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
                        builder: (_) => OddGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
