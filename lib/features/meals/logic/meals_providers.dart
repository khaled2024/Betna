import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dates.dart';
import '../../../core/storage/storage.dart';
import '../../../core/widgets/home_screen_widget.dart';
import '../data/meal.dart';
import 'meal_planner.dart';

final mealsProvider = NotifierProvider<MealsNotifier, List<Meal>>(
  MealsNotifier.new,
);

class MealsNotifier extends Notifier<List<Meal>> {
  @override
  List<Meal> build() {
    final raw = Storage.read(StorageKeys.meals) as List?;
    return [
      for (final m in raw ?? const [])
        Meal.fromJson(Map<String, dynamic>.from(m as Map)),
    ];
  }

  Future<void> _save() =>
      Storage.write(StorageKeys.meals, state.map((m) => m.toJson()).toList());

  Future<void> upsert(Meal meal) {
    final index = state.indexWhere((m) => m.id == meal.id);
    state = index == -1
        ? [...state, meal]
        : [for (final m in state) m.id == meal.id ? meal : m];
    return _save();
  }

  Future<void> remove(String id) {
    state = state.where((m) => m.id != id).toList();
    return _save();
  }
}

const defaultMealDays = [
  DateTime.saturday,
  DateTime.monday,
  DateTime.wednesday,
];
const maxMealDays = 7;

final mealDaysProvider = NotifierProvider<MealDaysNotifier, List<int>>(
  MealDaysNotifier.new,
);

class MealDaysNotifier extends Notifier<List<int>> {
  @override
  List<int> build() {
    final raw = Storage.read(StorageKeys.mealDays) as List?;
    return raw == null ? defaultMealDays : List<int>.from(raw);
  }

  /// Returns false when the day can't be added because the limit is reached.
  bool toggle(int day) {
    if (state.contains(day)) {
      state = state.where((d) => d != day).toList();
    } else {
      if (state.length >= maxMealDays) return false;
      state = weekdayOrder.where((d) => d == day || state.contains(d)).toList();
    }
    Storage.write(StorageKeys.mealDays, state);
    return true;
  }
}

final weekPlansProvider = NotifierProvider<WeekPlansNotifier, WeekPlans>(
  WeekPlansNotifier.new,
);

class WeekPlansNotifier extends Notifier<WeekPlans> {
  @override
  WeekPlans build() {
    final raw = Storage.read(StorageKeys.weekPlans) as Map?;
    return {
      for (final e in (raw ?? const {}).entries)
        e.key as String: {
          for (final d in (e.value as Map).entries)
            int.parse(d.key as String): d.value as String,
        },
    };
  }

  Future<void> _save() => Storage.write(StorageKeys.weekPlans, {
    for (final e in state.entries)
      e.key: {for (final d in e.value.entries) d.key.toString(): d.value},
  });

  WeekPlan planFor(DateTime weekStart) => state[dateKey(weekStart)] ?? const {};

  Future<void> setPlan(DateTime weekStart, WeekPlan plan) {
    state = {...state, dateKey(weekStart): plan};
    return _save();
  }

  Future<void> generate(DateTime weekStart) {
    final plan = generatePlan(
      meals: ref.read(mealsProvider),
      days: ref.read(mealDaysProvider),
      weekStart: weekStart,
      plans: state,
    );
    return setPlan(weekStart, plan);
  }

  Future<void> swap(DateTime weekStart, int day) => setPlan(
    weekStart,
    swapDay(
      meals: ref.read(mealsProvider),
      current: planFor(weekStart),
      day: day,
      weekStart: weekStart,
      plans: state,
    ),
  );

  Future<void> setDay(DateTime weekStart, int day, String? mealId) {
    final plan = Map.of(planFor(weekStart));
    mealId == null ? plan.remove(day) : plan[day] = mealId;
    return setPlan(weekStart, plan);
  }
}

final shoppingProvider =
    NotifierProvider<ShoppingNotifier, Map<String, ShoppingState>>(
      ShoppingNotifier.new,
    );

class ShoppingNotifier extends Notifier<Map<String, ShoppingState>> {
  @override
  Map<String, ShoppingState> build() {
    final raw = Storage.read(StorageKeys.shopping) as Map?;
    return {
      for (final e in (raw ?? const {}).entries)
        e.key as String: ShoppingState.fromJson(
          Map<String, dynamic>.from(e.value as Map),
        ),
    };
  }

  ShoppingState of(DateTime weekStart) =>
      state[dateKey(weekStart)] ?? const ShoppingState();

  Future<void> _set(DateTime weekStart, ShoppingState s) async {
    state = {...state, dateKey(weekStart): s};
    await Storage.write(StorageKeys.shopping, {
      for (final e in state.entries) e.key: e.value.toJson(),
    });
    await HomeScreenWidget.sync();
  }

  Future<void> toggle(DateTime weekStart, String item) {
    final s = of(weekStart);
    final checked = Set.of(s.checked);
    checked.contains(item) ? checked.remove(item) : checked.add(item);
    return _set(weekStart, s.copyWith(checked: checked));
  }

  Future<void> addExtra(DateTime weekStart, String item) {
    final s = of(weekStart);
    if (s.extras.contains(item) && !s.hidden.contains(item)) {
      return Future.value();
    }
    return _set(
      weekStart,
      s.copyWith(
        extras: s.extras.contains(item) ? s.extras : [...s.extras, item],
        hidden: s.hidden.difference({item}),
      ),
    );
  }  

  Future<void> removeExtra(DateTime weekStart, String item) =>
      removeItem(weekStart, item);

  /// Removes an extra or hides a meal-derived ingredient from this week's list.
  Future<void> removeItem(DateTime weekStart, String item) {
    final s = of(weekStart);
    final isExtra = s.extras.contains(item);
    return _set(
      weekStart,
      s.copyWith(
        checked: s.checked.difference({item}),
        extras: isExtra ? s.extras.where((e) => e != item).toList() : s.extras,
        hidden: isExtra ? s.hidden : {...s.hidden, item},
        prices: Map.of(s.prices)..remove(item),
        consumed: Map.of(s.consumed)..remove(item),
      ),
    );
  }

  Future<void> clearChecks(DateTime weekStart) =>
      _set(weekStart, of(weekStart).copyWith(checked: const {}));

  /// Sets section budget + consumed. Null/zero budget clears both.
  Future<void> setSection(
    DateTime weekStart,
    String item, {
    double? budget,
    double? consumed,
  }) {
    final s = of(weekStart);
    final prices = Map.of(s.prices);
    final used = Map.of(s.consumed);
    if (budget == null || budget <= 0) {
      prices.remove(item);
      used.remove(item);
      return _set(weekStart, s.copyWith(prices: prices, consumed: used));
    }
    prices[item] = budget;
    final spent = (consumed == null || consumed < 0) ? 0.0 : consumed;
    if (spent <= 0) {
      used.remove(item);
    } else {
      used[item] = spent;
    }
    final checked = Set.of(s.checked);
    if (spent > 0) {
      checked.add(item);
    }
    return _set(
      weekStart,
      s.copyWith(prices: prices, consumed: used, checked: checked),
    );
  }

  /// A null or zero [price] removes budget + consumed. Kept for older call sites.
  Future<void> setPrice(DateTime weekStart, String item, double? price) =>
      setSection(weekStart, item, budget: price, consumed: price);

  /// Total paid in weeks that overlap [month] (including a week that started
  /// late last month but still covers days of this month).
  double spentInMonth(DateTime month) => shoppingSpentInMonth(state, month);
}

/// Monthly shopping budget in pounds; 0 means not set.
final budgetProvider = NotifierProvider<BudgetNotifier, double>(
  BudgetNotifier.new,
);

class BudgetNotifier extends Notifier<double> {
  @override
  double build() => (Storage.read(StorageKeys.budget) as num?)?.toDouble() ?? 0;

  Future<void> set(double value) async {
    state = value;
    await Storage.write(StorageKeys.budget, value);
    await HomeScreenWidget.sync();
  }
}
