import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../data/app_language.dart';
import 'app_copy.dart';
import 'app_persona_provider.dart';

export 'app_copy.dart';

final appLanguageProvider =
    NotifierProvider<AppLanguageNotifier, AppLanguage>(AppLanguageNotifier.new);

class AppLanguageNotifier extends Notifier<AppLanguage> {
  @override
  AppLanguage build() {
    return AppLanguage.fromStorage(Storage.read(StorageKeys.appLanguage));
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (state == language) return;
    state = language;
    await Storage.write(StorageKeys.appLanguage, language.storageKey);
  }
}

/// Live gendered + localized copy for widgets.
final appCopyProvider = Provider<AppCopy>((ref) {
  return AppCopy(
    persona: ref.watch(appPersonaProvider),
    language: ref.watch(appLanguageProvider),
  );
});
