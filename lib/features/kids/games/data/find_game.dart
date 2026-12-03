import 'dart:math';

import 'memory_game.dart';

/// How many pictures are on the table for each level.
const findChoiceCounts = [2, 4, 6];

const findRoundsToClear = 4;

/// One picture to find among [options].
class FindPuzzle {
  const FindPuzzle({required this.target, required this.options});

  final MemoryFace target;
  final List<MemoryFace> options;

  bool correctIndex(int index) =>
      index >= 0 &&
      index < options.length &&
      options[index].emoji == target.emoji;

  factory FindPuzzle.deal({required int choices, Random? random}) {
    final rng = random ?? Random();
    final count = choices < 2
        ? 2
        : (choices > memoryFaces.length ? memoryFaces.length : choices);
    final faces = [...memoryFaces]..shuffle(rng);
    final options = faces.take(count).toList();
    final target = options[rng.nextInt(options.length)];
    return FindPuzzle(target: target, options: options);
  }
}

/// Two columns on a phone. A wide window fits three once there are enough pictures.
int findGridColumns(double width, int count) {
  if (count <= 2) return 2;
  if (width >= 600 && count >= 6) return 3;
  return 2;
}
