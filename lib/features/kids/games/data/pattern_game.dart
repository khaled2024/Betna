import 'dart:math';

import '../../../../core/storage/storage.dart';
import 'memory_game.dart';

/// Rounds in one level.
const patternRoundsToClear = 4;

/// Repeat length for each level.
///
/// 0 repeats one picture. 1 takes turns. 2 is a trio.
const patternPeriods = [1, 2, 3];

/// Pictures already placed. The screen draws one more empty spot.
const patternShownCounts = [3, 4, 5];

/// Buttons under the row. Level 0 is two big ones.
const patternChoiceCounts = [2, 3, 3];

/// How many pattern levels are cleared. 1 means the first level is done.
const patternClearedKey = 'patternCleared';

int readPatternCleared() {
  if (!Storage.isReady) return 0;
  final raw = Storage.read(patternClearedKey);
  if (raw is int && raw > 0) return raw;
  return 0;
}

/// Keeps the furthest cleared level. Replaying an earlier one stays put.
Future<void> writePatternCleared(int level) async {
  if (!Storage.isReady) return;
  final safe = level < 0 ? 0 : level;
  final next = safe + 1;
  if (next <= readPatternCleared()) return;
  await Storage.write(patternClearedKey, next);
}

/// A row of pictures with the last place still empty.
class PatternPuzzle {
  const PatternPuzzle({
    required this.shown,
    required this.answer,
    required this.choices,
  });

  final List<String> shown;
  final String answer;
  final List<String> choices;

  bool correct(int index) =>
      index >= 0 && index < choices.length && choices[index] == answer;

  factory PatternPuzzle.deal({required int level, Random? random}) {
    final rng = random ?? Random();
    final safe = _patternLevel(level);
    final period = patternPeriods[safe];
    final faces = [for (final face in memoryFaces) face.emoji]..shuffle(rng);
    final cycle = faces.take(period).toList();
    final shownLength = patternShownCounts[safe];
    final shown = <String>[
      for (var i = 0; i < shownLength; i++) cycle[i % period],
    ];
    final answer = cycle[shownLength % period];
    final choices = <String>{answer};
    if (safe == 0) {
      choices.add(faces[1]);
    } else if (safe == 1) {
      choices.add(cycle[1]);
      choices.add(faces[2]);
    } else {
      choices.addAll(cycle);
    }
    final buttons = choices.toList()..shuffle(rng);
    assert(buttons.length == patternChoiceCounts[safe]);
    assert(buttons.where((emoji) => emoji == answer).length == 1);
    return PatternPuzzle(
      shown: List<String>.unmodifiable(shown),
      answer: answer,
      choices: List<String>.unmodifiable(buttons),
    );
  }
}

int _patternLevel(int level) {
  if (level < 0) return 0;
  if (level >= patternPeriods.length) return patternPeriods.length - 1;
  return level;
}
