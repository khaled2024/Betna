import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/more_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Orchard VS Battle Arena: two 3D tactile baskets with a glowing VS medallion,
/// wrong-tap shake, and live combo streaks.
class MoreGameScreen extends ConsumerStatefulWidget {
  const MoreGameScreen({super.key, required this.level, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<MoreGameScreen> createState() => _MoreGameScreenState();
}

class _MoreGameScreenState extends ConsumerState<MoreGameScreen> {
  late MorePuzzle _puzzle;
  var _salt = 0;
  var _solved = 0;
  var _streak = 0;
  var _won = false;
  int? _wrongSide;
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
    if (widget.level >= moreMinGap.length) return moreMinGap.length - 1;
    return widget.level;
  }

  MorePuzzle _deal() => MorePuzzle.deal(
    minGap: moreMinGap[_level],
    maxCount: moreMaxCount[_level],
    random: Random(
      (widget.seed ?? DateTime.now().microsecondsSinceEpoch) + _salt,
    ),
  );

  void _tap(int side) {
    if (_won) return;
    final copy = ref.read(appCopyProvider);
    if (side != _puzzle.answer) {
      HapticFeedback.lightImpact();
      _wrongReset?.cancel();
      setState(() {
        _streak = 0;
        _wrongSide = side;
      });
      _wrongReset = Timer(const Duration(milliseconds: 420), () {
        if (mounted) setState(() => _wrongSide = null);
      });
      showGameToast(context, emoji: _puzzle.emoji, message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    _wrongReset?.cancel();
    final nextStreak = _streak + 1;
    if (_solved + 1 >= moreRoundsToClear) {
      setState(() {
        _solved++;
        _streak = nextStreak;
        _wrongSide = null;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearMoreLevel(_level);
      return;
    }
    showGameToast(context, emoji: _puzzle.emoji, message: copy.gameCorrect);
    setState(() {
      _solved++;
      _streak = nextStreak;
      _wrongSide = null;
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
      _wrongSide = null;
      _salt++;
      _puzzle = _deal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final last = _level >= moreMinGap.length - 1;
    const mint = Color(0xFF2E9E76);

    return KidsPlayFrame(
      title: '${copy.moreGameTitle} · ${copy.memoryLevelName(_level)}',
      world: GameWorld.orchard,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KidsRoundDots(
                filled: _solved,
                total: moreRoundsToClear,
                color: mint,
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
            emoji: '🧺',
            text: copy.moreGamePrompt,
            accent: mint,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = min(constraints.maxWidth - 28, 720.0);
                final height = min(constraints.maxHeight - 18, 440.0);
                return Center(
                  child: SizedBox(
                    width: width,
                    height: height < 120 ? constraints.maxHeight : height,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _Pile(
                                key: ValueKey('more-left-$_salt'),
                                emoji: _puzzle.emoji,
                                count: _puzzle.left,
                                accent: const Color(0xFF2E9E76),
                                state: _wrongSide == 0
                                    ? ArcadeTileState.wrong
                                    : (_won && _puzzle.answer == 0)
                                    ? ArcadeTileState.correct
                                    : ArcadeTileState.idle,
                                onTap: _won ? null : () => _tap(0),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _Pile(
                                key: ValueKey('more-right-$_salt'),
                                emoji: _puzzle.emoji,
                                count: _puzzle.right,
                                accent: const Color(0xFF3E8ED0),
                                state: _wrongSide == 1
                                    ? ArcadeTileState.wrong
                                    : (_won && _puzzle.answer == 1)
                                    ? ArcadeTileState.correct
                                    : ArcadeTileState.idle,
                                onTap: _won ? null : () => _tap(1),
                              ),
                            ),
                          ],
                        ),
                        // Glowing central VS medallion
                        IgnorePointer(
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFD54F), Color(0xFFFF8F00)],
                              ),
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x40FF8F00),
                                  blurRadius: 14,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'VS',
                              style: TextStyle(
                                fontFamily: appFont,
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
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
                        builder: (_) => MoreGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _Pile extends StatelessWidget {
  const _Pile({
    super.key,
    required this.emoji,
    required this.count,
    required this.accent,
    required this.state,
    required this.onTap,
  });

  final String emoji;
  final int count;
  final Color accent;
  final ArcadeTileState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ArcadeTile3D(
      accent: accent,
      state: state,
      radius: 30,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final rows = count <= 3 ? 1 : 2;
          final byWidth = constraints.maxWidth / (count <= 2 ? 2 : 3);
          final byHeight = constraints.maxHeight / rows;
          var size = min(byWidth, byHeight) - 8;
          if (size < 24) size = 24;
          if (size > 62) size = 62;
          return Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < count; i++) EmojiIcon(emoji, size: size),
              ],
            ),
          );
        },
      ),
    );
  }
}
