import 'dart:math';

/// How long the mole stays up, in milliseconds.
/// The length is the number of levels. The live timing is in [moleStayFor]
/// so a reload picks up a slower pace.
const moleStayMs = [3400, 2800, 2300];

int moleHitsFor(int level) {
  switch (_moleIndex(level)) {
    case 0:
      return 5;
    case 1:
      return 6;
    default:
      return 8;
  }
}

int moleStayFor(int level) {
  switch (_moleIndex(level)) {
    case 0:
      return 3400;
    case 1:
      return 2800;
    default:
      return 2300;
  }
}

int moleGapFor(int level) {
  switch (_moleIndex(level)) {
    case 0:
      return 900;
    case 1:
      return 750;
    default:
      return 600;
  }
}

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

  factory MoleRound.spawn({
    required int holes,
    int avoid = -1,
    Random? random,
  }) {
    final rng = random ?? Random();
    final count = holes < 1 ? 1 : holes;
    if (count == 1 || avoid < 0 || avoid >= count) {
      return MoleRound(active: rng.nextInt(count));
    }
    final pick = rng.nextInt(count - 1);
    return MoleRound(active: pick >= avoid ? pick + 1 : pick);
  }
}

int moleHolesForWidth(double width) => width >= 600 ? 9 : 9;
