import 'dart:math';

import 'memory_game.dart';

/// Pictures on the table for each level. One of them is different.
const oddTileCounts = [3, 4, 6];

const oddRoundsToClear = 4;

/// A row of matching pictures with one stranger.
class OddPuzzle {
  const OddPuzzle({required this.tiles, required this.oddIndex});

  final List<String> tiles;
  final int oddIndex;

  bool correct(int index) => index == oddIndex;

  factory OddPuzzle.deal({required int tiles, Random? random}) {
    final rng = random ?? Random();
    final count = tiles < 3 ? 3 : tiles;
    final faces = [...memoryFaces]..shuffle(rng);
    final common = faces[0].emoji;
    final odd = faces[1].emoji;
    final board = List<String>.filled(count, common);
    final oddIndex = rng.nextInt(count);
    board[oddIndex] = odd;
    return OddPuzzle(tiles: board, oddIndex: oddIndex);
  }
}

/// Three across for a short row, two for a square, three again for six.
int oddGridColumns(int count) {
  if (count <= 3) return 3;
  if (count == 4) return 2;
  return 3;
}
