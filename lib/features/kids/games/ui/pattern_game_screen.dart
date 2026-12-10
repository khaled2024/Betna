import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/pattern_game.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

const _patternBlue = Color(0xFF3A9AD0);

/// Finish the picture row.
///
/// [level] defaults to 0 so the hub can open `const PatternGameScreen()`.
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
  var _won = false;

  @override
  void initState() {
    super.initState();
    _puzzle = _deal();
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
      showGameToast(
        context,
        emoji: _puzzle.choices[index],
        message: copy.gameTryAgain,
      );
      return;
    }
    HapticFeedback.mediumImpact();
    if (_solved + 1 >= patternRoundsToClear) {
      setState(() {
        _solved++;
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
    final last = _level >= patternPeriods.length - 1;
    final blank = copy.t('؟', '?');
    final buttonH = _puzzle.choices.length == 2 ? 112.0 : 96.0;

    return KidsPlayFrame(
      title:
          '${copy.t('إيه اللي بعد كده', 'What next')} · ${copy.memoryLevelName(_level)}',
      child: Column(
        children: [
          KidsRoundDots(
            filled: _solved,
            total: patternRoundsToClear,
            color: _patternBlue,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              copy.t('كمّل الصف', 'Finish the row'),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF3D3550),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SizedBox(
                  height: buttonH,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _puzzle.choices.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: _ChoiceButton(
                            key: ValueKey('pattern-choice-$i-$_salt'),
                            emoji: _puzzle.choices[i],
                            accent: accent,
                            onTap: _won ? null : () => _tap(i),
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
    final side = min(132.0, min(maxHeight, byWidth));
    return SizedBox(
      width: maxWidth,
      height: side,
      child: Row(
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
    );
  }
}

class _FaceTile extends StatelessWidget {
  const _FaceTile({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFE4F4FF)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFB7DFF3), width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x142A1E3C),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: FittedBox(child: EmojiIcon(emoji, size: 72)),
      ),
    );
  }
}

class _BlankTile extends StatelessWidget {
  const _BlankTile({required this.mark});

  final String mark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF3FAFF),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF7EC4E8), width: 2.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: FittedBox(
          child: Text(
            mark,
            style: const TextStyle(
              color: _patternBlue,
              fontSize: 48,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    super.key,
    required this.emoji,
    required this.accent,
    required this.onTap,
  });

  final String emoji;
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
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: accent.withValues(alpha: 0.4), width: 2.5),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.16),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: FittedBox(child: EmojiIcon(emoji, size: 80)),
        ),
      ),
    );
  }
}
