import 'dart:math';

import '../../../core/utils/dates.dart';
import '../data/meal.dart';

const recentDays = 14;

/// Meals cooked in the [recentDays] days before [weekStart].
Set<String> recentMealIds(DateTime weekStart, WeekPlans plans) {
  final from = addDays(weekStart, -recentDays);
  final result = <String>{};
  for (final entry in plans.entries) {
    final planWeek = parseDateKey(entry.key);
    if (planWeek == weekStart) continue;
    for (final day in entry.value.entries) {
      final date = dateForWeekday(planWeek, day.key);
      if (!date.isBefore(from) && date.isBefore(weekStart)) result.add(day.value);
    }
  }
  return result;
}

/// Picks a meal not in [exclude] and, when possible, not cooked recently.
String? pickMeal({
  required List<Meal> meals,
  required Set<String> exclude,
  required Set<String> recent,
  required Random rng,
}) {
  final ids = meals.map((m) => m.id).toList();
  for (final pool in [
    ids.where((id) => !exclude.contains(id) && !recent.contains(id)).toList(),
    ids.where((id) => !exclude.contains(id)).toList(),
    ids,
  ]) {
    if (pool.isNotEmpty) return pool[rng.nextInt(pool.length)];
  }
  return null;
}

WeekPlan generatePlan({
  required List<Meal> meals,
  required List<int> days,
  required DateTime weekStart,
  required WeekPlans plans,
  Random? rng,
}) {
  final random = rng ?? Random();
  final recent = recentMealIds(weekStart, plans);
  final plan = <int, String>{};
  for (final day in days) {
    final id = pickMeal(meals: meals, exclude: plan.values.toSet(), recent: recent, rng: random);
    if (id != null) plan[day] = id;
  }
  return plan;
}

/// Replaces the meal of [day] with a different one, keeping the other days.
WeekPlan swapDay({
  required List<Meal> meals,
  required WeekPlan current,
  required int day,
  required DateTime weekStart,
  required WeekPlans plans,
  Random? rng,
}) {
  final id = pickMeal(
    meals: meals,
    exclude: current.values.toSet(),
    recent: recentMealIds(weekStart, plans),
    rng: rng ?? Random(),
  );
  return {...current, day: ?id};
}

/// Unique ingredients of the planned meals, in first-seen order.
List<String> shoppingItems(WeekPlan plan, List<Meal> meals) {
  final byId = {for (final m in meals) m.id: m};
  final seen = <String>{};
  final result = <String>[];
  for (final day in weekdayOrder) {
    final meal = byId[plan[day]];
    if (meal == null) continue;
    for (final raw in meal.ingredients) {
      final item = raw.trim();
      if (item.isNotEmpty && seen.add(item)) result.add(item);
    }
  }
  return result;
}

List<String> splitIngredients(String text) =>
    text.split(RegExp(r'[,،\n]')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
