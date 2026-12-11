import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../../kids/pet/logic/pet_provider.dart';

final prophetProgressProvider =
    NotifierProvider<ProphetProgressNotifier, List<String>>(
      ProphetProgressNotifier.new,
    );

/// Finished prophet-story ids.
///
/// Stored as a JSON list under [StorageKeys.prophetStoryStars]. This is
/// separate from the behavior-star jar in the kids feature.
class ProphetProgressNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => _idsFrom(Storage.read(StorageKeys.prophetStoryStars));

  bool isDone(String id) => state.contains(id.trim());

  /// Records [id] once. A second call for the same story does nothing.
  Future<void> markDone(String id) async {
    final clean = id.trim();
    if (clean.isEmpty || state.contains(clean)) return;
    state = [...state, clean];
    await Storage.write(StorageKeys.prophetStoryStars, state);
    await ref.read(petProvider.notifier).reward(
      treats: 2,
      xp: 20,
      reason: 'قصة أنبياء 🕌',
    );
  }
}

List<String> _idsFrom(Object? raw) {
  if (raw is! List) return const [];
  final seen = <String>{};
  final ids = <String>[];
  for (final item in raw) {
    if (item is! String) continue;
    final id = item.trim();
    if (id.isEmpty || !seen.add(id)) continue;
    ids.add(id);
  }
  return ids;
}
