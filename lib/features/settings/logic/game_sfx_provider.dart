import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';

/// Whether playful sound effects (pops, snaps, piano notes, win chimes) play in kids games.
final gameSfxEnabledProvider =
    NotifierProvider<GameSfxNotifier, bool>(GameSfxNotifier.new);

class GameSfxNotifier extends Notifier<bool> {
  @override
  bool build() {
    if (!Storage.isReady) return true;
    return Storage.read(StorageKeys.gameSfxEnabled) != false;
  }

  Future<void> setEnabled(bool enabled) async {
    if (state == enabled) return;
    state = enabled;
    if (Storage.isReady) {
      await Storage.write(StorageKeys.gameSfxEnabled, enabled);
    }
  }
}
