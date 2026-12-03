import '../../../core/dates.dart';

class Meal {
  const Meal({
    required this.id,
    required this.name,
    this.ingredients = const [],
    this.note = '',
    this.emoji = '',
    this.steps = const [],
  });

  final String id;
  final String name;
  final List<String> ingredients;
  final String note;
  final String emoji;

  /// Cooking steps, saved after the first time the chef writes them.
  final List<String> steps;

  Meal copyWith({List<String>? steps}) => Meal(
    id: id,
    name: name,
    ingredients: ingredients,
    note: note,
    emoji: emoji,
    steps: steps ?? this.steps,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'ingredients': ingredients,
    'note': note,
    'emoji': emoji,
    'steps': steps,
  };

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
    id: j['id'] as String,
    name: j['name'] as String,
    ingredients: List<String>.from(j['ingredients'] as List? ?? const []),
    note: j['note'] as String? ?? '',
    emoji: j['emoji'] as String? ?? '',
    steps: List<String>.from(j['steps'] as List? ?? const []),
  );
}

/// Meals of one week, keyed by [DateTime.weekday].
typedef WeekPlan = Map<int, String>;

/// All saved plans, keyed by the week's Saturday date key.
typedef WeekPlans = Map<String, WeekPlan>;

class ShoppingState {
  const ShoppingState({
    this.checked = const {},
    this.extras = const [],
    this.prices = const {},
    this.consumed = const {},
    this.hidden = const {},
  });

  final Set<String> checked;
  final List<String> extras;

  /// Allocated budget for each section/item, in pounds.
  final Map<String, double> prices;

  /// How much was spent from each section's budget, in pounds.
  final Map<String, double> consumed;

  /// Meal ingredients dismissed from this week's list.
  final Set<String> hidden;

  /// Actual money spent (sum of consumed amounts).
  double get spent => consumed.values.fold(0, (a, b) => a + b);

  ShoppingState copyWith({
    Set<String>? checked,
    List<String>? extras,
    Map<String, double>? prices,
    Map<String, double>? consumed,
    Set<String>? hidden,
  }) => ShoppingState(
    checked: checked ?? this.checked,
    extras: extras ?? this.extras,
    prices: prices ?? this.prices,
    consumed: consumed ?? this.consumed,
    hidden: hidden ?? this.hidden,
  );

  Map<String, dynamic> toJson() => {
    'checked': checked.toList(),
    'extras': extras,
    'prices': prices,
    'consumed': consumed,
    'hidden': hidden.toList(),
  };

  factory ShoppingState.fromJson(Map<String, dynamic> j) {
    final prices = {
      for (final e in (j['prices'] as Map? ?? const {}).entries)
        e.key as String: (e.value as num).toDouble(),
    };
    // Legacy rows stored only `prices` as "what you paid" — treat as fully consumed.
    final consumed = j.containsKey('consumed')
        ? {
            for (final e in (j['consumed'] as Map? ?? const {}).entries)
              e.key as String: (e.value as num).toDouble(),
          }
        : Map<String, double>.of(prices);
    return ShoppingState(
      checked: Set<String>.from(j['checked'] as List? ?? const []),
      extras: List<String>.from(j['extras'] as List? ?? const []),
      prices: prices,
      consumed: consumed,
      hidden: Set<String>.from(j['hidden'] as List? ?? const []),
    );
  }
}

/// Sums section spend for weeks that overlap [month] (Sat–Fri).
///
/// Weeks that start in the previous month but still cover days of [month]
/// are included, so early-month shopping still counts.
double shoppingSpentInMonth(
  Map<String, ShoppingState> shopping,
  DateTime month,
) {
  final year = month.year;
  final monthNumber = month.month;
  var total = 0.0;
  for (final e in shopping.entries) {
    final DateTime start;
    try {
      start = parseDateKey(e.key);
    } catch (_) {
      continue;
    }
    // A shopping week is Sat..Fri. Count it when any day falls in [month].
    var touchesMonth = false;
    for (var day = 0; day <= 6; day++) {
      final date = start.add(Duration(days: day));
      if (date.year == year && date.month == monthNumber) {
        touchesMonth = true;
        break;
      }
    }
    if (touchesMonth) total += e.value.spent;
  }
  return total;
}
