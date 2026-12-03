import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../data/app_theme_mode.dart';

final appThemeModeProvider =
    NotifierProvider<AppThemeModeNotifier, AppThemeMode>(AppThemeModeNotifier.new);

class AppThemeModeNotifier extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() {
    return AppThemeMode.fromStorage(Storage.read(StorageKeys.appThemeMode));
  }

  Future<void> setMode(AppThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await Storage.write(StorageKeys.appThemeMode, mode.storageKey);
  }
}
