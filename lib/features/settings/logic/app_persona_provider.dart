import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../data/app_persona.dart';

final appPersonaProvider = NotifierProvider<AppPersonaNotifier, AppPersona>(AppPersonaNotifier.new);

class AppPersonaNotifier extends Notifier<AppPersona> {
  @override
  AppPersona build() {
    return AppPersona.fromStorage(Storage.read(StorageKeys.appPersona));
  }

  Future<void> setPersona(AppPersona persona) async {
    if (state == persona) return;
    state = persona;
    await Storage.write(StorageKeys.appPersona, persona.storageKey);
  }
}
