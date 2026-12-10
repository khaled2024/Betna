import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/color_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Match the big color. Offline, no voice.
class ColorGameScreen extends ConsumerStatefulWidget {
  const ColorGameScreen({super.key, required this.level, this.seed});

  final int level;
  final int? seed;

  @override
  ConsumerState<ColorGameScreen> createState() => _ColorGameScreenState();
}

class _ColorGameScreenState extends ConsumerState<ColorGameScreen> {
  late ColorPuzzle _puzzle;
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
    if (widget.level >= colorChoiceCounts.length) {
      return colorChoiceCounts.length - 1;
    }
    return widget.level;
  }

  ColorPuzzle _deal() => ColorPuzzle.deal(
    choices: colorChoiceCounts[_level],
    random: Random(
      (widget.seed ?? DateTime.now().microsecondsSinceEpoch) + _salt,
    ),
  );

  void _tap(int index) {
    if (_won) return;
    final copy = ref.read(appCopyProvider);
    if (!_puzzle.correct(index)) {
      HapticFeedback.lightImpact();
      showGameToast(context, emoji: '🎨', message: copy.gameTryAgain);
      return;
    }
    HapticFeedback.mediumImpact();
    if (_solved + 1 >= colorRoundsToClear) {
      setState(() {
        _solved++;
        _won = true;
      });
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).clearColorLevel(_level);
      return;
    }
    showGameToast(context, emoji: '🎨', message: copy.gameCorrect);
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
    final last = _level >= colorChoiceCounts.length - 1;
    final label = _puzzle.target.label(copy.isArabic);

    return KidsPlayFrame(
      title: '${copy.colorGameTitle} · ${copy.memoryLevelName(_level)}',
      child: Column(
        children: [
          KidsRoundDots(
            filled: _solved,
            total: colorRoundsToClear,
            color: const Color(0xFF7A6AD8),
          ),
          Text(
            copy.colorGamePrompt,
            style: const TextStyle(
              color: Color(0xFF3D3550),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          KidsStage(
            key: ValueKey('color-target-$_salt'),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            color: const Color(0xFFF7F4FF),
            borderColor: const Color(0xFFD9D0F5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Swatch(argb: _puzzle.target.argb, size: 92),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF3D3550),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Row(
                  children: [
                    for (var i = 0; i < _puzzle.choices.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: Pressable(
                          key: ValueKey('color-$i-$_salt'),
                          onTap: _won ? null : () => _tap(i),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: const Color(0xFFE4DEF6),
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
                                child: _Swatch(
                                  argb: _puzzle.choices[i].argb,
                                  size: 64,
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
                        builder: (_) => ColorGameScreen(level: _level + 1),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.argb, required this.size});

  final int argb;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color(argb),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
    );
  }
}
