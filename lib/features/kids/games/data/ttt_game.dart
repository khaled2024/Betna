/// Kid vs parent on one phone. Kid is always first.
enum TttMark { empty, kid, parent }

enum TttWinner { none, kid, parent, draw }

class TttBoard {
  const TttBoard({this.cells = const [], this.kidTurn = true});

  final List<TttMark> cells;
  final bool kidTurn;

  factory TttBoard.empty() => const TttBoard(
    cells: [
      TttMark.empty,
      TttMark.empty,
      TttMark.empty,
      TttMark.empty,
      TttMark.empty,
      TttMark.empty,
      TttMark.empty,
      TttMark.empty,
      TttMark.empty,
    ],
  );

  TttWinner get winner {
    const lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (final line in lines) {
      final a = cells[line[0]];
      if (a == TttMark.empty) continue;
      if (a == cells[line[1]] && a == cells[line[2]]) {
        return a == TttMark.kid ? TttWinner.kid : TttWinner.parent;
      }
    }
    if (cells.every((c) => c != TttMark.empty)) return TttWinner.draw;
    return TttWinner.none;
  }

  bool get finished => winner != TttWinner.none;

  /// Places the current player's mark. Returns this board when the cell is taken.
  TttBoard play(int index) {
    if (finished || index < 0 || index >= cells.length) return this;
    if (cells[index] != TttMark.empty) return this;
    final next = [...cells];
    next[index] = kidTurn ? TttMark.kid : TttMark.parent;
    return TttBoard(cells: next, kidTurn: !kidTurn);
  }
}
