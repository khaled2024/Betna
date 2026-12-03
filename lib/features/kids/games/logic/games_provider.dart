import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/storage.dart';
import '../data/game_progress.dart';

final gameProgressProvider =
    NotifierProvider<GameProgressNotifier, GameProgress>(
      GameProgressNotifier.new,
    );

class GameProgressNotifier extends Notifier<GameProgress> {
  @override
  GameProgress build() {
    final raw = Storage.read(StorageKeys.kidGames) as Map?;
    return raw == null
        ? const GameProgress()
        : GameProgress.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> _save(GameProgress next) {
    state = next;
    return Storage.write(StorageKeys.kidGames, next.toJson());
  }

  /// Records a cleared level. Replaying an earlier level keeps the best.
  Future<void> clearMemoryLevel(int level) => _mark(
    level,
    state.memoryCleared,
    (cleared) => state.copyWith(memoryCleared: cleared),
  );

  Future<void> clearCountLevel(int level) => _mark(
    level,
    state.countCleared,
    (cleared) => state.copyWith(countCleared: cleared),
  );

  Future<void> clearFindLevel(int level) => _mark(
    level,
    state.findCleared,
    (cleared) => state.copyWith(findCleared: cleared),
  );

  Future<void> clearMoleLevel(int level) => _mark(
    level,
    state.moleCleared,
    (cleared) => state.copyWith(moleCleared: cleared),
  );

  Future<void> addSnakesWin() =>
      _save(state.copyWith(snakesWins: state.snakesWins + 1));

  Future<void> addTttWin() => _save(state.copyWith(tttWins: state.tttWins + 1));

  Future<void> _mark(
    int level,
    int current,
    GameProgress Function(int cleared) update,
  ) {
    final cleared = level + 1;
    if (cleared <= current) return Future.value();
    return _save(update(cleared));
  }
}
