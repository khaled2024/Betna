import 'dart:math';

/// Hits needed to clear each level. Same board, more taps.
const moleHits = [6, 8, 10];

/// How long the mole stays up, in milliseconds. Faster each level.
const moleStayMs = [1500, 900, 480];

/// Pause before the next mole pops, in milliseconds.
const moleGapMs = [480, 260, 120];

int moleHitsFor(int level) => moleHits[_moleIndex(level)];

int moleStayFor(int level) => moleStayMs[_moleIndex(level)];

int moleGapFor(int level) => moleGapMs[_moleIndex(level)];

int _moleIndex(int level) {
  if (level < 0) return 0;
  if (level >= moleStayMs.length) return moleStayMs.length - 1;
  return level;
}

/// Empty hole, then one random hole gets a mole.
class MoleRound {
  const MoleRound({required this.active});

  /// -1 means every hole is empty.
  final int active;

  bool get hasMole => active >= 0;

  factory MoleRound.empty() => const MoleRound(active: -1);

  factory MoleRound.spawn({required int holes, Random? random}) {
    final count = holes < 1 ? 1 : holes;
    return MoleRound(active: (random ?? Random()).nextInt(count));
  }
}

int moleHolesForWidth(double width) => width >= 600 ? 9 : 9;
