import 'dart:math';

/// Classic 10×10 board. Cells are 1…100.
const snakesBoardSize = 100;
const snakesColumns = 10;

/// Fewer ladders, spaced so their paths rarely cross on screen.
const snakesLadders = <int, int>{3: 21, 8: 30, 28: 48, 50: 69, 71: 92, 80: 99};

/// Fewer snakes, kept away from the ladder corridors.
const snakesSnakes = <int, int>{23: 4, 44: 25, 57: 38, 75: 53, 87: 66, 96: 77};

const snakesSnakePalette = <int>[
  0xFFE53935,
  0xFF43A047,
  0xFF00ACC1,
  0xFF8E24AA,
  0xFFFB8C00,
  0xFF5C6BC0,
];

class SnakesTurn {
  const SnakesTurn({
    required this.roll,
    required this.from,
    required this.landed,
    required this.finalCell,
    this.bonus,
  });

  final int roll;
  final int from;
  final int landed;
  final int finalCell;

  /// Ladder or snake destination when one fired.
  final int? bonus;

  bool get climbed => bonus != null && bonus! > landed;
  bool get slid => bonus != null && bonus! < landed;
  bool get won => finalCell >= snakesBoardSize;
}

/// One player on the board. Cell 0 means not started yet (marble sits on 1).
class SnakesBoard {
  const SnakesBoard({this.cell = 0});

  final int cell;

  /// Where the marble is drawn. Before the first roll it sits on 1.
  int get displayCell => cell == 0 ? 1 : cell;

  bool get won => cell >= snakesBoardSize;

  SnakesTurn roll({Random? random}) {
    final rng = random ?? Random();
    final dice = 1 + rng.nextInt(6);
    final from = cell;
    final landed = from + dice;
    if (landed > snakesBoardSize) {
      return SnakesTurn(roll: dice, from: from, landed: from, finalCell: from);
    }
    final bonus = snakesLadders[landed] ?? snakesSnakes[landed];
    final end = bonus ?? landed;
    return SnakesTurn(
      roll: dice,
      from: from,
      landed: landed,
      finalCell: end,
      bonus: bonus,
    );
  }

  SnakesBoard apply(SnakesTurn turn) => SnakesBoard(cell: turn.finalCell);

  /// Visual row/col for a 1-based cell. Row 0 is the bottom, zig-zag.
  static (int row, int col) rowCol(int cell) {
    if (cell < 1) return (0, 0);
    final index = cell - 1;
    final rowFromBottom = index ~/ snakesColumns;
    final inRow = index % snakesColumns;
    final col = rowFromBottom.isEven ? inRow : snakesColumns - 1 - inRow;
    return (rowFromBottom, col);
  }

  /// Normalized center (0…1) of [cell] inside the board, top-left origin.
  static (double x, double y) cellCenterNorm(int cell) {
    final (row, col) = rowCol(cell);
    final x = (col + 0.5) / snakesColumns;
    final y = (snakesColumns - 1 - row + 0.5) / snakesColumns;
    return (x, y);
  }
}
