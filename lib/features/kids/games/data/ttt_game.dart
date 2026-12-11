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

  static const _lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  /// Returns the 3 winning cell indices if someone won, else empty.
  List<int> get winningLine {
    for (final line in _lines) {
      final a = cells[line[0]];
      if (a == TttMark.empty) continue;
      if (a == cells[line[1]] && a == cells[line[2]]) return line;
    }
    return const [];
  }

  TttWinner get winner {
    final line = winningLine;
    if (line.isNotEmpty) {
      return cells[line[0]] == TttMark.kid ? TttWinner.kid : TttWinner.parent;
    }
    if (cells.every((c) => c != TttMark.empty)) return TttWinner.draw;
    return TttWinner.none;
  }

  /// Friendly bot move: takes a winning line, blocks an obvious threat,
  /// otherwise prefers center/corners or an open square.
  int? pickBotMove(int seed) {
    if (finished) return null;
    final empty = [
      for (var i = 0; i < cells.length; i++)
        if (cells[i] == TttMark.empty) i,
    ];
    if (empty.isEmpty) return null;

    int? findFinish(TttMark mark) {
      for (final line in _lines) {
        var count = 0;
        int? spot;
        for (final idx in line) {
          if (cells[idx] == mark) {
            count++;
          } else if (cells[idx] == TttMark.empty) {
            spot = idx;
          }
        }
        if (count == 2 && spot != null) return spot;
      }
      return null;
    }

    // 1. Win if possible
    final win = findFinish(TttMark.parent);
    if (win != null) return win;
    // 2. Block kid 75% of the time so games stay fun and winnable
    if (seed % 4 != 0) {
      final block = findFinish(TttMark.kid);
      if (block != null) return block;
    }
    // 3. Center or random empty cell
    if (cells[4] == TttMark.empty && seed.isEven) return 4;
    return empty[seed % empty.length];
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
