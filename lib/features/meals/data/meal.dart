import '../../../core/utils/dates.dart';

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

/// One thing bought inside a budget section, with what it cost.
class SectionPurchase {
  const SectionPurchase({
    required this.id,
    required this.name,
    required this.amount,
  });

  final String id;
  final String name;
  final double amount;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'amount': amount};

  factory SectionPurchase.fromJson(
    Map<String, dynamic> j, {
    String fallbackId = '',
  }) {
    final id = (j['id'] as String?)?.trim() ?? '';
    return SectionPurchase(
      id: id.isEmpty ? fallbackId : id,
      name: (j['name'] as String?)?.trim() ?? '',
      amount: (j['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

double sectionPurchaseTotal(List<SectionPurchase> lines) =>
    lines.fold<double>(0.0, (sum, line) => sum + line.amount);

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
    this.purchases = const {},
    this.hidden = const {},
  });

  final Set<String> checked;
  final List<String> extras;

  /// Allocated budget for each section/item, in pounds.
  final Map<String, double> prices;

  /// How much was spent from each section's budget, in pounds.
  ///
  /// When [purchases] exist for a section, those lines are the source of truth
  /// and this map is kept in sync with their sum.
  final Map<String, double> consumed;

  /// What was bought inside each section: name + price.
  final Map<String, List<SectionPurchase>> purchases;

  /// Meal ingredients dismissed from this week's list.
  final Set<String> hidden;

  /// Spent on one section. Purchase lines win over a typed lump sum.
  double spentFor(String item) {
    final lines = purchases[item];
    if (lines != null && lines.isNotEmpty) return sectionPurchaseTotal(lines);
    return consumed[item] ?? 0;
  }

  /// Actual money spent (sum of section totals).
  double get spent {
    final names = <String>{...consumed.keys, ...purchases.keys};
    var total = 0.0;
    for (final name in names) {
      total += spentFor(name);
    }
    return total;
  }

  ShoppingState copyWith({
    Set<String>? checked,
    List<String>? extras,
    Map<String, double>? prices,
    Map<String, double>? consumed,
    Map<String, List<SectionPurchase>>? purchases,
    Set<String>? hidden,
  }) => ShoppingState(
    checked: checked ?? this.checked,
    extras: extras ?? this.extras,
    prices: prices ?? this.prices,
    consumed: consumed ?? this.consumed,
    purchases: purchases ?? this.purchases,
    hidden: hidden ?? this.hidden,
  );

  Map<String, dynamic> toJson() => {
    'checked': checked.toList(),
    'extras': extras,
    'prices': prices,
    'consumed': consumed,
    'purchases': {
      for (final e in purchases.entries)
        e.key: [for (final line in e.value) line.toJson()],
    },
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
      purchases: _readPurchases(j['purchases']),
      hidden: Set<String>.from(j['hidden'] as List? ?? const []),
    );
  }
}

Map<String, List<SectionPurchase>> _readPurchases(Object? raw) {
  if (raw is! Map) return const {};
  final out = <String, List<SectionPurchase>>{};
  for (final entry in raw.entries) {
    final rows = entry.value;
    if (rows is! List) continue;
    final lines = <SectionPurchase>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row is! Map) continue;
      final line = SectionPurchase.fromJson(
        Map<String, dynamic>.from(row),
        fallbackId: '${entry.key}-$i',
      );
      if (line.amount <= 0) continue;
      lines.add(line);
    }
    if (lines.isNotEmpty) out[entry.key.toString()] = lines;
  }
  return out;
}

/// Money spoken for by [items]: each section counts as the larger of its
/// budget and what was already bought inside it.
double shoppingPlanned(ShoppingState state, Iterable<String> items) {
  var total = 0.0;
  for (final item in items) {
    final allocated = state.prices[item] ?? 0;
    final used = state.spentFor(item);
    total += allocated > used ? allocated : used;
  }
  return total;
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
