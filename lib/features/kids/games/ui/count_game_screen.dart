import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/count_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Interactive Orchard Counting Game: kids can tap each item inside the
/// basket to count 1-2-3 with popping numbered bubbles, then tap the matching
/// 3D number key!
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
  var _streak = 0;
  var _won = false;
  int? _wrongChoice;
  final List<int> _countedOrder = [];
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
    if (widget.level >= countLevelMax.length) return countLevelMax.length - 1;
    return widget.level;
  }

  CountPuzzle _deal() => CountPuzzle.deal(
    maxCount: countLevelMax[_level],
    random: Random(
      (widget.seed ?? DateTime.now().microsecondsSinceEpoch) + _salt,
    ),
  );

  void _toggleCountItem(int idx) {
    if (_won) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_countedOrder.contains(idx)) {
        _countedOrder.remove(idx);
      } else {
        _countedOrder.add(idx);
      }
    });
  }

  void _tap(int choice) {
    if (_won) return;
    final copy = ref.read(appCopyProvider);
    if (choice != _puzzle.answer) {
      HapticFeedback.lightImpact();
      _wrongReset?.cancel();
      setState(() {
        _streak = 0;
        _wrongChoice = choice;
      });
      _wrongReset = Timer(const Duration(milliseconds: 420), () {
        if (mounted) setState(() => _wrongChoice = null);
      });
      showGameToast(context, emoji: _puzzle.emoji, message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    _wrongReset?.cancel();
    final nextStreak = _streak + 1;
    if (_solved + 1 >= countRoundsToClear) {
      setState(() {
        _solved++;
        _streak = nextStreak;
        _wrongChoice = null;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearCountLevel(_level);
      return;
    }
    showGameToast(context, emoji: _puzzle.emoji, message: copy.gameCorrect);
    setState(() {
      _solved++;
      _streak = nextStreak;
      _wrongChoice = null;
      _countedOrder.clear();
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
      _wrongChoice = null;
      _countedOrder.clear();
      _salt++;
      _puzzle = _deal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final dark = isDarkOf(context);
    final last = _level >= countLevelMax.length - 1;
    const orchardGreen = Color(0xFF43A047);
    const warmOrange = Color(0xFFE07A3D);

    return KidsPlayFrame(
      title: copy.memoryLevelName(_level),
      world: GameWorld.orchard,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KidsRoundDots(
                filled: _solved,
                total: countRoundsToClear,
                color: warmOrange,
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
            emoji: '👆',
            text: _countedOrder.isEmpty
                ? copy.t('اضغط على كل صورة وعدّهم', 'Tap each item to count')
                : copy.t(
                    'عدّيت ${_countedOrder.length} — اختار الرقم الصح!',
                    'Counted ${_countedOrder.length} — pick the number!',
                  ),
            accent: orchardGreen,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
              child: KidsStage(
                color: dark
                    ? const Color(0xFF1D281E)
                    : const Color(0xFFFFFBF2),
                borderColor: warmOrange.withValues(alpha: dark ? 0.5 : 0.45),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = (constraints.maxWidth / 4.8).clamp(44.0, 74.0);
                    return Center(
                      child: AnimatedSwitcher(
                        duration: Duration(
                          milliseconds: reduceMotion(context) ? 0 : 280,
                        ),
                        child: Wrap(
                          key: ValueKey('count-$_salt-${_puzzle.emoji}'),
                          alignment: WrapAlignment.center,
                          spacing: 14,
                          runSpacing: 14,
                          children: [
                            for (var i = 0; i < _puzzle.answer; i++)
                              _CountableItem(
                                emoji: _puzzle.emoji,
                                size: size,
                                orderNumber: _countedOrder.indexOf(i) + 1,
                                accent: orchardGreen,
                                onTap: () => _toggleCountItem(i),
                              ),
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Row(
                children: [
                  for (final n in _puzzle.choices) ...[
                    if (n != _puzzle.choices.first) const SizedBox(width: 12),
                    Expanded(
                      child: ArcadeTile3D(
                        key: ValueKey('count-$n'),
                        accent: accent,
                        state: _wrongChoice == n
                            ? ArcadeTileState.wrong
                            : (_won && n == _puzzle.answer)
                            ? ArcadeTileState.correct
                            : ArcadeTileState.idle,
                        radius: 26,
                        padding: EdgeInsets.zero,
                        onTap: _won ? null : () => _tap(n),
                        child: SizedBox(
                          height: 78,
                          child: Center(
                            child: Text(
                              '$n',
                              style: TextStyle(
                                fontFamily: appFont,
                                color: accent,
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                              ),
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

class _CountableItem extends StatelessWidget {
  const _CountableItem({
    required this.emoji,
    required this.size,
    required this.orderNumber,
    required this.accent,
    required this.onTap,
  });

  final String emoji;
  final double size;
  final int orderNumber;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final counted = orderNumber > 0;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        scale: counted ? 1.12 : 1.0,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: counted
                    ? accent.withValues(alpha: 0.16)
                    : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: counted ? accent : Colors.transparent,
                  width: 2.2,
                ),
              ),
              child: EmojiIcon(emoji, size: size),
            ),
            if (counted)
              PositionedDirectional(
                top: -4,
                end: -4,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$orderNumber',
                    style: const TextStyle(
                      fontFamily: appFont,
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
