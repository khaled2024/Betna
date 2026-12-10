import 'dart:math';

/// First round is four big pieces. The next round is six.
const puzzleRoundShapes = <PuzzleShape>[PuzzleShape(2, 2), PuzzleShape(3, 2)];

/// Columns and rows of one puzzle round.
class PuzzleShape {
  const PuzzleShape(this.columns, this.rows);

  final int columns;
  final int rows;

  int get count => columns * rows;
}

/// A picture cut into slots. Piece id `i` belongs in slot `i`.
///
/// Loose pieces are not on the board. [place] drops one into an empty slot.
/// [swap] exchanges two pieces that are already on the board. [move] slides
/// a placed piece into an empty slot.
class PuzzleBoard {
  PuzzleBoard({
    required this.columns,
    required this.rows,
    required List<int?> slots,
    required List<int> loose,
  }) : slots = List<int?>.unmodifiable(slots),
       loose = List<int>.unmodifiable(loose);

  final int columns;
  final int rows;
  final List<int?> slots;
  final List<int> loose;

  int get pieceCount => columns * rows;

  bool get solved {
    if (loose.isNotEmpty || slots.length != pieceCount) return false;
    for (var i = 0; i < pieceCount; i++) {
      if (slots[i] != i) return false;
    }
    return true;
  }

  int? pieceAt(int slot) {
    if (slot < 0 || slot >= slots.length) return null;
    return slots[slot];
  }

  /// Drops a loose [piece] into an empty [slot].
  PuzzleBoard place(int piece, int slot) {
    if (slot < 0 || slot >= slots.length || slots[slot] != null) return this;
    final index = loose.indexOf(piece);
    if (index < 0) return this;
    final nextSlots = [...slots];
    nextSlots[slot] = piece;
    final nextLoose = [...loose]..removeAt(index);
    return PuzzleBoard(
      columns: columns,
      rows: rows,
      slots: nextSlots,
      loose: nextLoose,
    );
  }

  /// Exchanges the pieces in two filled slots.
  PuzzleBoard swap(int slotA, int slotB) {
    if (slotA == slotB) return this;
    if (!_onBoard(slotA) || !_onBoard(slotB)) return this;
    final a = slots[slotA];
    final b = slots[slotB];
    if (a == null || b == null) return this;
    final nextSlots = [...slots];
    nextSlots[slotA] = b;
    nextSlots[slotB] = a;
    return PuzzleBoard(
      columns: columns,
      rows: rows,
      slots: nextSlots,
      loose: loose,
    );
  }

  /// Slides a placed piece from [fromSlot] into an empty [toSlot].
  PuzzleBoard move(int fromSlot, int toSlot) {
    if (fromSlot == toSlot) return this;
    if (!_onBoard(fromSlot) || !_onBoard(toSlot)) return this;
    final piece = slots[fromSlot];
    if (piece == null || slots[toSlot] != null) return this;
    final nextSlots = [...slots];
    nextSlots[fromSlot] = null;
    nextSlots[toSlot] = piece;
    return PuzzleBoard(
      columns: columns,
      rows: rows,
      slots: nextSlots,
      loose: loose,
    );
  }

  bool _onBoard(int slot) => slot >= 0 && slot < slots.length;

  /// Every piece starts off the board, so the first tap is a place.
  factory PuzzleBoard.shuffled({
    required int columns,
    required int rows,
    Random? random,
  }) {
    final cols = columns < 1 ? 1 : columns;
    final line = rows < 1 ? 1 : rows;
    final count = cols * line;
    final loose = [for (var i = 0; i < count; i++) i]
      ..shuffle(random ?? Random());
    return PuzzleBoard(
      columns: cols,
      rows: line,
      slots: List<int?>.filled(count, null),
      loose: loose,
    );
  }
}
