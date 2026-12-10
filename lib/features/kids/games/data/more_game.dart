import 'dart:math';

import 'memory_game.dart';

/// Smallest gap between the two piles on each level.
const moreMinGap = [3, 2, 1];

/// Biggest pile on each level.
const moreMaxCount = [5, 6, 6];

const moreRoundsToClear = 4;

/// Two piles of the same picture. One side has more.
class MorePuzzle {
  const MorePuzzle({
    required this.emoji,
    required this.left,
    required this.right,
  });

  final String emoji;
  final int left;
  final int right;

  /// 0 when the left pile is bigger, 1 when the right pile is bigger.
  int get answer => left > right ? 0 : 1;

  factory MorePuzzle.deal({
    required int minGap,
    required int maxCount,
    Random? random,
  }) {
    final rng = random ?? Random();
    final gap = minGap < 1 ? 1 : minGap;
    final max = maxCount < gap + 1 ? gap + 1 : maxCount;
    final smaller = 1 + rng.nextInt(max - gap);
    var bigger = smaller + gap;
    if (bigger < max) bigger += rng.nextInt(max - bigger + 1);
    final leftMore = rng.nextBool();
    final face = memoryFaces[rng.nextInt(memoryFaces.length)];
    return MorePuzzle(
      emoji: face.emoji,
      left: leftMore ? bigger : smaller,
      right: leftMore ? smaller : bigger,
    );
  }
}
