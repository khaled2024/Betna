import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../ui/lunch_pack_art.dart';

final lunchDaysProvider =
    NotifierProvider<LunchDaysNotifier, Map<int, List<String>>>(
      LunchDaysNotifier.new,
    );

class LunchDaysNotifier extends Notifier<Map<int, List<String>>> {
  @override
  Map<int, List<String>> build() {
    final raw = Storage.read(StorageKeys.lunchDays);
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (int.tryParse('${entry.key}') != null && entry.value is List)
          int.parse('${entry.key}'): [
            for (final name in entry.value as List) '$name',
          ],
    };
  }

  Future<void> save(int weekday, List<PackFood> foods) {
    final next = {
      ...state,
      weekday: [for (final food in foods) food.name],
    };
    state = next;
    return Storage.write(StorageKeys.lunchDays, {
      for (final entry in next.entries) '${entry.key}': entry.value,
    });
  }
}

List<PackFood> lunchFoods(List<String> names) {
  final byName = {for (final food in PackFood.values) food.name: food};
  return [
    for (final name in names)
      if (byName[name] != null) byName[name]!,
  ];
}
