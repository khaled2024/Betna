import 'dart:math';

import 'memory_game.dart';

/// Biggest group the child has to count on each level.
const countLevelMax = [3, 5, 8];

const countRoundsToClear = 4;

/// A pile of pictures and three number choices, one of them right.
class CountPuzzle {
  const CountPuzzle({
    required this.emoji,
    required this.answer,
    required this.choices,
  });

  final String emoji;
  final int answer;
  final List<int> choices;

  factory CountPuzzle.deal({required int maxCount, Random? random}) {
    final rng = random ?? Random();
    final max = maxCount < 3 ? 3 : maxCount;
    final answer = 1 + rng.nextInt(max);
    final choices = <int>{answer};
    while (choices.length < 3) {
      choices.add(1 + rng.nextInt(max));
    }
    final buttons = choices.toList()..shuffle(rng);
    final face = memoryFaces[rng.nextInt(memoryFaces.length)];
    return CountPuzzle(emoji: face.emoji, answer: answer, choices: buttons);
  }
}
