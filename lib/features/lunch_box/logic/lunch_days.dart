import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/dates.dart';
import '../../../core/storage/storage.dart';
import '../ui/lunch_pack_art.dart';

/// Saturday of the week that contains [day].
DateTime lunchWeekStart(DateTime day) {
  final date = dateOnly(day);
  return addDays(date, -((date.weekday + 1) % 7));
}

/// The calendar date of [weekday] inside the week that starts on [weekStart].
DateTime lunchDateForWeekday(DateTime weekStart, int weekday) =>
    addDays(dateOnly(weekStart), (weekday + 1) % 7);

final lunchDaysProvider =
    NotifierProvider<LunchDaysNotifier, Map<String, List<String>>>(
      LunchDaysNotifier.new,
    );

class LunchDaysNotifier extends Notifier<Map<String, List<String>>> {
  @override
  Map<String, List<String>> build() {
    final raw = Storage.read(StorageKeys.lunchDays);
    if (raw is! Map) return {};
    final week = lunchWeekStart(DateTime.now());
    final dated = <String, List<String>>{};
    final legacy = <int, List<String>>{};
    for (final entry in raw.entries) {
      if (entry.value is! List) continue;
      final names = [for (final name in entry.value as List) '$name'];
      final key = '${entry.key}';
      if (key.contains('-')) {
        dated[key] = names;
        continue;
      }
      final weekday = int.tryParse(key);
      if (weekday != null && weekday >= DateTime.monday && weekday <= DateTime.sunday) {
        legacy[weekday] = names;
      }
    }
    for (final entry in legacy.entries) {
        dated.putIfAbsent(
          dateKey(lunchDateForWeekday(week, entry.key)),
          () => entry.value,
        );
    }
    return dated;
  }

  List<String> on(DateTime day) => state[dateKey(dateOnly(day))] ?? const [];

  Future<void> save(DateTime day, List<PackFood> foods) {
    final next = {
      ...state,
      dateKey(dateOnly(day)): [for (final food in foods) food.name],
    };
    state = next;
    return Storage.write(StorageKeys.lunchDays, next);
  }
}

List<PackFood> lunchFoods(List<String> names) {
  final byName = {for (final food in PackFood.values) food.name: food};
  return [
    for (final name in names)
      if (byName[name] != null) byName[name]!,
  ];
}
