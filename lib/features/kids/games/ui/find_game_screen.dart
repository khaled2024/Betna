import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/find_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Find the picture shown at the top. Offline, no voice.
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
  var _won = false;

  @override
  void initState() {
    super.initState();
    _puzzle = _deal();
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
      showGameToast(context, emoji: face.emoji, message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    if (_solved + 1 >= findRoundsToClear) {
      setState(() {
        _solved++;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearFindLevel(_level);
      return;
    }
    showGameToast(context, emoji: face.emoji, message: copy.gameCorrect);
    setState(() {
      _solved++;
      _salt++;
      _puzzle = _deal();
    });
  }

  void _again() {
    setState(() {
      _won = false;
      _solved = 0;
      _salt++;
      _puzzle = _deal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final last = _level >= findChoiceCounts.length - 1;

    return KidsPlayFrame(
      title: copy.findGameTitle,
      child: Column(
        children: [
          KidsRoundDots(
            filled: _solved,
            total: findRoundsToClear,
            color: const Color(0xFF3E8ED0),
          ),
          Text(
            copy.findGamePrompt,
            style: const TextStyle(
              color: Color(0xFF3D3550),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 260),
            child: KidsStage(
              key: ValueKey('find-target-$_salt'),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              color: const Color(0xFFE8F5FF),
              borderColor: const Color(0xFFA8D4F2),
              child: EmojiIcon(_puzzle.target.emoji, size: 72),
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
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: _puzzle.options.length,
                  itemBuilder: (context, index) {
                    final face = _puzzle.options[index];
                    return Pressable(
                      key: ValueKey('find-${face.emoji}-$_salt'),
                      onTap: _won ? null : () => _tap(index),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Colors.white, Color(0xFFF3FAFF)],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: const Color(0xFFD5E8F6),
                            width: 2.5,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x182A1E3C),
                              blurRadius: 12,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(child: EmojiIcon(face.emoji, size: 56)),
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
