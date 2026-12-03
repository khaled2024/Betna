import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../data/meal.dart';

final pantryProvider = NotifierProvider<PantryNotifier, List<String>>(PantryNotifier.new);

/// What is in the fridge and cupboard right now, typed or spoken by the mom.
class PantryNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => List<String>.from(Storage.read(StorageKeys.pantry) as List? ?? const []);

  Future<void> _save() => Storage.write(StorageKeys.pantry, state);

  Future<void> add(String item) {
    final clean = item.trim();
    if (clean.isEmpty || state.any((i) => _same(i, clean))) return Future.value();
    state = [...state, clean];
    return _save();
  }

  Future<void> remove(String item) {
    state = state.where((i) => i != item).toList();
    return _save();
  }

  Future<void> clear() {
    state = const [];
    return _save();
  }
}

/// Loose Arabic match: ignores "ال", spaces and the common ة/ه, أ/ا spellings.
String _norm(String s) => s
    .trim()
    .replaceAll(RegExp(r'^ال'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(' ', '');

bool _same(String a, String b) {
  final x = _norm(a), y = _norm(b);
  return x == y || (x.length > 2 && y.contains(x)) || (y.length > 2 && x.contains(y));
}

class PantryMatch {
  const PantryMatch(this.meal, this.have, this.missing);

  final Meal meal;
  final List<String> have;
  final List<String> missing;
}

/// Library meals that can be cooked with what is at home, fewest missing first.
List<PantryMatch> matchPantry(List<Meal> meals, List<String> pantry) {
  if (pantry.isEmpty) return const [];
  final result = <PantryMatch>[];
  for (final m in meals) {
    if (m.ingredients.isEmpty) continue;
    final have = [
      for (final i in m.ingredients)
        if (pantry.any((p) => _same(p, i))) i,
    ];
    if (have.isEmpty) continue;
    result.add(
      PantryMatch(m, have, [
        for (final i in m.ingredients)
          if (!have.contains(i)) i,
      ]),
    );
  }
  result.sort((a, b) {
    final byMissing = a.missing.length.compareTo(b.missing.length);
    return byMissing != 0 ? byMissing : b.have.length.compareTo(a.have.length);
  });
  return result;
}
