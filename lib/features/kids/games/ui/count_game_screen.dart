import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/count_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Count the pictures, then tap the right number. Offline, no voice.
class CountGameScreen extends ConsumerStatefulWidget {
  const CountGameScreen({super.key, required this.level, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<CountGameScreen> createState() => _CountGameScreenState();
}

class _CountGameScreenState extends ConsumerState<CountGameScreen> {
  late CountPuzzle _puzzle;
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
    if (widget.level >= countLevelMax.length) return countLevelMax.length - 1;
    return widget.level;
  }

  CountPuzzle _deal() => CountPuzzle.deal(
    maxCount: countLevelMax[_level],
    random: Random(
      (widget.seed ?? DateTime.now().microsecondsSinceEpoch) + _salt,
    ),
  );

  void _tap(int choice) {
    if (_won) return;
    final copy = ref.read(appCopyProvider);
    if (choice != _puzzle.answer) {
      HapticFeedback.lightImpact();
      showGameToast(context, emoji: _puzzle.emoji, message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    if (_solved + 1 >= countRoundsToClear) {
      setState(() {
        _solved++;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearCountLevel(_level);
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
    final last = _level >= countLevelMax.length - 1;

    return KidsPlayFrame(
      title: copy.memoryLevelName(_level),
      child: Column(
        children: [
          KidsRoundDots(
            filled: _solved,
            total: countRoundsToClear,
            color: const Color(0xFFE07A3D),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: KidsStage(
                color: const Color(0xFFFFF4E8),
                borderColor: const Color(0xFFFFD7B0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = (constraints.maxWidth / 5).clamp(44.0, 78.0);
                    return Center(
                      child: AnimatedSwitcher(
                        duration: Duration(
                          milliseconds: reduceMotion(context) ? 0 : 280,
                        ),
                        child: Wrap(
                          key: ValueKey('count-$_salt-${_puzzle.emoji}'),
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (var i = 0; i < _puzzle.answer; i++)
                              EmojiIcon(_puzzle.emoji, size: size),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                for (final n in _puzzle.choices) ...[
                  if (n != _puzzle.choices.first) const SizedBox(width: 10),
                  Expanded(
                    child: _NumberKey(
                      key: ValueKey('count-$n'),
                      number: n,
                      accent: accent,
                      onTap: _won ? null : () => _tap(n),
                    ),
                  ),
                ],
              ],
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
                        builder: (_) => CountGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _NumberKey extends StatelessWidget {
  const _NumberKey({
    super.key,
    required this.number,
    required this.accent,
    required this.onTap,
  });

  final int number;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color.lerp(accent, Colors.white, 0.88)!],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: accent.withValues(alpha: 0.35), width: 2.5),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.18),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: SizedBox(
          height: 78,
          child: Center(
            child: Text(
              '$number',
              style: TextStyle(
                color: accent,
                fontSize: 36,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
