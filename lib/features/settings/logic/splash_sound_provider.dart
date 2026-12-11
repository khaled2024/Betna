import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';

/// Whether the morning/evening Betna sonic logo plays on the splash screen.
final splashSoundEnabledProvider =
    NotifierProvider<SplashSoundNotifier, bool>(SplashSoundNotifier.new);

class SplashSoundNotifier extends Notifier<bool> {
  @override
  bool build() {
    if (!Storage.isReady) return true;
    return Storage.read(StorageKeys.splashSoundEnabled) != false;
  }

  Future<void> setEnabled(bool enabled) async {
    if (state == enabled) return;
    state = enabled;
    if (Storage.isReady) {
      await Storage.write(StorageKeys.splashSoundEnabled, enabled);
    }
  }
}
