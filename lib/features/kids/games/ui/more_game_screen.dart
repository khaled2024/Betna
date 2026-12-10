import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/more_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Tap the pile that has more pictures. Offline, no voice.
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
  var _won = false;

  @override
  void initState() {
    super.initState();
    _puzzle = _deal();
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
      showGameToast(context, emoji: _puzzle.emoji, message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    if (_solved + 1 >= moreRoundsToClear) {
      setState(() {
        _solved++;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearMoreLevel(_level);
      return;
    }
    showGameToast(context, emoji: _puzzle.emoji, message: copy.gameCorrect);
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
    final last = _level >= moreMinGap.length - 1;

    return KidsPlayFrame(
      title: '${copy.moreGameTitle} · ${copy.memoryLevelName(_level)}',
      child: Column(
        children: [
          KidsRoundDots(
            filled: _solved,
            total: moreRoundsToClear,
            color: const Color(0xFF3AAA8A),
          ),
          Text(
            copy.moreGamePrompt,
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
                final width = min(constraints.maxWidth - 32, 720.0);
                final height = min(constraints.maxHeight - 16, 460.0);
                return Center(
                  child: SizedBox(
                    width: width,
                    height: height < 120 ? constraints.maxHeight : height,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _Pile(
                            key: ValueKey('more-left-$_salt'),
                            emoji: _puzzle.emoji,
                            count: _puzzle.left,
                            onTap: _won ? null : () => _tap(0),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Pile(
                            key: ValueKey('more-right-$_salt'),
                            emoji: _puzzle.emoji,
                            count: _puzzle.right,
                            onTap: _won ? null : () => _tap(1),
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
    required this.onTap,
  });

  final String emoji;
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE7F8F1)],
          ),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFB7E6D4), width: 3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x182A1E3C),
              blurRadius: 14,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SizedBox.expand(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final rows = count <= 3 ? 1 : 2;
                final byWidth = constraints.maxWidth / (count <= 2 ? 2 : 3);
                final byHeight = constraints.maxHeight / rows;
                var size = min(byWidth, byHeight) - 8;
                if (size < 24) size = 24;
                if (size > 64) size = 64;
                return Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < count; i++)
                        EmojiIcon(emoji, size: size),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
