import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';

final lunchFavoritesProvider =
    NotifierProvider<LunchFavoritesNotifier, Set<String>>(
      LunchFavoritesNotifier.new,
    );

class LunchFavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final raw = Storage.read(StorageKeys.lunchFavorites) as List?;
    return {for (final id in raw ?? const []) id as String};
  }

  Future<void> toggle(String id) {
    final next = {...state};
    if (!next.add(id)) next.remove(id);
    state = next;
    return Storage.write(StorageKeys.lunchFavorites, next.toList());
  }
}
