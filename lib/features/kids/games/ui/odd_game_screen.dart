import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/odd_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Tap the picture that does not match the others. Offline, no voice.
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
  var _won = false;

  @override
  void initState() {
    super.initState();
    _puzzle = _deal();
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
      showGameToast(
        context,
        emoji: _puzzle.tiles[index],
        message: copy.gameTryAgain,
      );
      return;
    }
    HapticFeedback.mediumImpact();
    if (_solved + 1 >= oddRoundsToClear) {
      setState(() {
        _solved++;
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
    final last = _level >= oddTileCounts.length - 1;

    return KidsPlayFrame(
      title: '${copy.oddGameTitle} · ${copy.memoryLevelName(_level)}',
      child: Column(
        children: [
          KidsRoundDots(
            filled: _solved,
            total: oddRoundsToClear,
            color: const Color(0xFFE06A4A),
          ),
          Text(
            copy.oddGamePrompt,
            style: const TextStyle(
              color: Color(0xFF3D3550),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = oddGridColumns(_puzzle.tiles.length);
                final board = min(constraints.maxWidth, 640.0);
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: board,
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 1,
                      ),
                      itemCount: _puzzle.tiles.length,
                      itemBuilder: (context, index) {
                        return Pressable(
                          key: ValueKey('odd-$index-$_salt'),
                          onTap: _won ? null : () => _tap(index),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Colors.white, Color(0xFFFFF1EA)],
                              ),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: const Color(0xFFFFD0C2),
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
                            child: Center(
                              child: EmojiIcon(
                                _puzzle.tiles[index],
                                size: columns == 2 ? 72 : 56,
                              ),
                            ),
                          ),
                        );
                      },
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
