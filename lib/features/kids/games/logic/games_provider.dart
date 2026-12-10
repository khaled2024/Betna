import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/storage.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../data/game_progress.dart';

final gameProgressProvider =
    NotifierProvider<GameProgressNotifier, GameProgress>(
      GameProgressNotifier.new,
    );

class GameProgressNotifier extends Notifier<GameProgress> {
  int _child = 0;

  @override
  GameProgress build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw =
        Storage.read(storageKeyForChild(StorageKeys.kidGames, _child)) as Map?;
    return raw == null
        ? const GameProgress()
        : GameProgress.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> _save(GameProgress next) {
    state = next;
    return Storage.write(
      storageKeyForChild(StorageKeys.kidGames, _child),
      next.toJson(),
    );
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

  Future<void> clearOddLevel(int level) => _mark(
    level,
    state.oddCleared,
    (cleared) => state.copyWith(oddCleared: cleared),
  );

  Future<void> clearMoreLevel(int level) => _mark(
    level,
    state.moreCleared,
    (cleared) => state.copyWith(moreCleared: cleared),
  );

  Future<void> clearColorLevel(int level) => _mark(
    level,
    state.colorCleared,
    (cleared) => state.copyWith(colorCleared: cleared),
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
