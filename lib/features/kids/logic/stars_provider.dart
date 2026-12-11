import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/dates.dart';
import '../../../core/storage/storage.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../pet/logic/pet_provider.dart';

class StarBehavior {
  const StarBehavior(this.emoji, this.label);

  final String emoji;
  final String label;

  Map<String, dynamic> toJson() => {'emoji': emoji, 'label': label};

  factory StarBehavior.fromJson(Map<String, dynamic> j) =>
      StarBehavior(j['emoji'] as String? ?? '⭐', j['label'] as String? ?? '');
}

const defaultBehaviors = [
  StarBehavior('🍽️', 'خلصت أكلها'),
  StarBehavior('😴', 'نامت بدري'),
  StarBehavior('🧸', 'رتبت لعبها'),
  StarBehavior('🪥', 'غسلت سنانها'),
  StarBehavior('💖', 'سمعت الكلام'),
  StarBehavior('📚', 'ذاكرت'),
];

class StarState {
  const StarState({
    this.minutesPerStar = 5,
    this.behaviors = defaultBehaviors,
    this.date = '',
    this.today = const [],
    this.total = 0,
  });

  final int minutesPerStar;
  final List<StarBehavior> behaviors;

  /// Day the [today] list belongs to.
  final String date;

  /// Labels of the behaviors that earned a star today, in order.
  final List<String> today;
  final int total;

  List<String> get todayStars =>
      date == dateKey(DateTime.now()) ? today : const [];

  int get bonusMinutes => todayStars.length * minutesPerStar;

  StarState copyWith({
    int? minutesPerStar,
    List<StarBehavior>? behaviors,
    String? date,
    List<String>? today,
    int? total,
  }) => StarState(
    minutesPerStar: minutesPerStar ?? this.minutesPerStar,
    behaviors: behaviors ?? this.behaviors,
    date: date ?? this.date,
    today: today ?? this.today,
    total: total ?? this.total,
  );

  Map<String, dynamic> toJson() => {
    'minutesPerStar': minutesPerStar,
    'behaviors': behaviors.map((b) => b.toJson()).toList(),
    'date': date,
    'today': today,
    'total': total,
  };

  factory StarState.fromJson(Map<String, dynamic> j) => StarState(
    minutesPerStar: j['minutesPerStar'] as int? ?? 5,
    behaviors: [
      for (final b in j['behaviors'] as List? ?? const [])
        StarBehavior.fromJson(Map<String, dynamic>.from(b as Map)),
    ],
    date: j['date'] as String? ?? '',
    today: List<String>.from(j['today'] as List? ?? const []),
    total: j['total'] as int? ?? 0,
  );
}

final starsProvider = NotifierProvider<StarsNotifier, StarState>(
  StarsNotifier.new,
);

class StarsNotifier extends Notifier<StarState> {
  int _child = 0;

  @override
  StarState build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw =
        Storage.read(storageKeyForChild(StorageKeys.stars, _child)) as Map?;
    return raw == null
        ? const StarState()
        : StarState.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> _set(StarState s) {
    state = s;
    return Storage.write(
      storageKeyForChild(StorageKeys.stars, _child),
      s.toJson(),
    );
  }

  Future<void> give(String label) async {
    await _set(
      state.copyWith(
        date: dateKey(DateTime.now()),
        today: [...state.todayStars, label],
        total: state.total + 1,
      ),
    );
    await ref.read(petProvider.notifier).reward(
      treats: 1,
      xp: 12,
      reason: label,
    );
  }

  Future<void> undo() {
    final today = state.todayStars;
    if (today.isEmpty) return Future.value();
    return _set(
      state.copyWith(
        today: today.sublist(0, today.length - 1),
        total: state.total - 1,
      ),
    );
  }

  Future<void> setMinutesPerStar(int minutes) =>
      _set(state.copyWith(minutesPerStar: minutes));

  Future<void> addBehavior(StarBehavior b) =>
      _set(state.copyWith(behaviors: [...state.behaviors, b]));

  Future<void> removeBehavior(StarBehavior b) => _set(
    state.copyWith(
      behaviors: state.behaviors.where((x) => x.label != b.label).toList(),
    ),
  );
}
