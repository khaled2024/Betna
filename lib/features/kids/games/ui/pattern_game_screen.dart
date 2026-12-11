import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/pattern_game.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

const _patternBlue = Color(0xFF6B5CE7);

/// Magic Pattern Train sequence game with linked slot track, pulsing mystery box,
/// 3D tactile choice blocks, wrong-tap shake, and combo streaks.
class PatternGameScreen extends ConsumerStatefulWidget {
  const PatternGameScreen({super.key, this.level = 0, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<PatternGameScreen> createState() => _PatternGameScreenState();
}

class _PatternGameScreenState extends ConsumerState<PatternGameScreen> {
  late PatternPuzzle _puzzle;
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
    if (widget.level >= patternPeriods.length) {
      return patternPeriods.length - 1;
    }
    return widget.level;
  }

  PatternPuzzle _deal() => PatternPuzzle.deal(
    level: _level,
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
        emoji: _puzzle.choices[index],
        message: copy.gameTryAgain,
      );
      return;
    }
    HapticFeedback.mediumImpact();
    _wrongReset?.cancel();
    final nextStreak = _streak + 1;
    if (_solved + 1 >= patternRoundsToClear) {
      setState(() {
        _solved++;
        _streak = nextStreak;
        _wrongIndex = null;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      writePatternCleared(_level);
      return;
    }
    showGameToast(
      context,
      emoji: _puzzle.choices[index],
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
    final last = _level >= patternPeriods.length - 1;
    final blank = copy.t('؟', '?');
    final buttonH = _puzzle.choices.length == 2 ? 112.0 : 96.0;

    return KidsPlayFrame(
      title:
          '${copy.t('إيه اللي بعد كده', 'What next')} · ${copy.memoryLevelName(_level)}',
      world: GameWorld.candy,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              KidsRoundDots(
                filled: _solved,
                total: patternRoundsToClear,
                color: _patternBlue,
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
            emoji: '🚂',
            text: copy.t('كمّل الصف', 'Finish the row'),
            accent: _patternBlue,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: KidsStage(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    color: dark
                        ? const Color(0xFF231D32)
                        : const Color(0xFFFFFFFF),
                    borderColor: _patternBlue.withValues(alpha: dark ? 0.55 : 0.35),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return AnimatedSwitcher(
                          duration: Duration(
                            milliseconds: reduceMotion(context) ? 0 : 260,
                          ),
                          child: _PatternRow(
                            key: ValueKey('pattern-row-$_salt'),
                            shown: _puzzle.shown,
                            blank: blank,
                            maxWidth: constraints.maxWidth,
                            maxHeight: constraints.maxHeight,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SizedBox(
                  height: buttonH,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _puzzle.choices.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: ArcadeTile3D(
                            key: ValueKey('pattern-choice-$i-$_salt'),
                            accent: accent,
                            state: _wrongIndex == i
                                ? ArcadeTileState.wrong
                                : (_won && _puzzle.correct(i))
                                ? ArcadeTileState.correct
                                : ArcadeTileState.idle,
                            radius: 26,
                            padding: const EdgeInsets.all(8),
                            onTap: _won ? null : () => _tap(i),
                            child: FittedBox(
                              child: EmojiIcon(_puzzle.choices[i], size: 78),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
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
                        builder: (_) => PatternGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _PatternRow extends StatelessWidget {
  const _PatternRow({
    super.key,
    required this.shown,
    required this.blank,
    required this.maxWidth,
    required this.maxHeight,
  });

  final List<String> shown;
  final String blank;
  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final slots = shown.length + 1;
    const gap = 8.0;
    final room = maxWidth - gap * (slots - 1);
    final byWidth = room <= 0 ? 0.0 : room / slots;
    final side = min(124.0, min(maxHeight, byWidth));
    return SizedBox(
      width: maxWidth,
      height: side,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Connecting train track rail behind sequence tiles
          Positioned(
            left: 16,
            right: 16,
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: _patternBlue.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < slots; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                Expanded(
                  child: i < shown.length
                      ? _FaceTile(emoji: shown[i])
                      : _BlankTile(mark: blank),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _FaceTile extends StatelessWidget {
  const _FaceTile({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF2D2642), Color(0xFF231D35)]
              : const [Colors.white, Color(0xFFF0ECFF)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _patternBlue.withValues(alpha: dark ? 0.45 : 0.32),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _patternBlue.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: FittedBox(child: EmojiIcon(emoji, size: 70)),
      ),
    );
  }
}

class _BlankTile extends StatelessWidget {
  const _BlankTile({required this.mark});

  final String mark;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [const Color(0xFF392B5C), const Color(0xFF2B2047)]
              : [const Color(0xFFEDE8FF), const Color(0xFFDCD3FF)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _patternBlue, width: 2.6),
        boxShadow: [
          BoxShadow(
            color: _patternBlue.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: FittedBox(
          child: Text(
            mark,
            style: TextStyle(
              fontFamily: appFont,
              color: dark ? Colors.white : _patternBlue,
              fontSize: 48,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}
