/// How far the child has got in offline games.
class GameProgress {
  const GameProgress({
    this.memoryCleared = 0,
    this.countCleared = 0,
    this.findCleared = 0,
    this.moleCleared = 0,
    this.oddCleared = 0,
    this.moreCleared = 0,
    this.colorCleared = 0,
    this.snakesWins = 0,
    this.tttWins = 0,
  });

  /// Levels cleared. 0 means none, 1 means the first level, up to 3.
  final int memoryCleared;
  final int countCleared;
  final int findCleared;
  final int moleCleared;
  final int oddCleared;
  final int moreCleared;
  final int colorCleared;
  final int snakesWins;
  final int tttWins;

  GameProgress copyWith({
    int? memoryCleared,
    int? countCleared,
    int? findCleared,
    int? moleCleared,
    int? oddCleared,
    int? moreCleared,
    int? colorCleared,
    int? snakesWins,
    int? tttWins,
  }) => GameProgress(
    memoryCleared: memoryCleared ?? this.memoryCleared,
    countCleared: countCleared ?? this.countCleared,
    findCleared: findCleared ?? this.findCleared,
    moleCleared: moleCleared ?? this.moleCleared,
    oddCleared: oddCleared ?? this.oddCleared,
    moreCleared: moreCleared ?? this.moreCleared,
    colorCleared: colorCleared ?? this.colorCleared,
    snakesWins: snakesWins ?? this.snakesWins,
    tttWins: tttWins ?? this.tttWins,
  );

  Map<String, dynamic> toJson() => {
    'memoryCleared': memoryCleared,
    'countCleared': countCleared,
    'findCleared': findCleared,
    'moleCleared': moleCleared,
    'oddCleared': oddCleared,
    'moreCleared': moreCleared,
    'colorCleared': colorCleared,
    'snakesWins': snakesWins,
    'tttWins': tttWins,
  };

  factory GameProgress.fromJson(Map<String, dynamic> j) => GameProgress(
    memoryCleared: j['memoryCleared'] as int? ?? 0,
    countCleared: j['countCleared'] as int? ?? 0,
    findCleared: j['findCleared'] as int? ?? 0,
    moleCleared: j['moleCleared'] as int? ?? 0,
    oddCleared: j['oddCleared'] as int? ?? 0,
    moreCleared: j['moreCleared'] as int? ?? 0,
    colorCleared: j['colorCleared'] as int? ?? 0,
    snakesWins: j['snakesWins'] as int? ?? 0,
    tttWins: j['tttWins'] as int? ?? 0,
  );
}

/// The level to open next. After the last one is cleared, replay that one.
int nextGameLevel(int cleared, int levelCount) {
  if (levelCount <= 0) return 0;
  if (cleared >= levelCount) return levelCount - 1;
  if (cleared < 0) return 0;
  return cleared;
}
