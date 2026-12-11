import '../../../../core/utils/dates.dart';
import '../../../../core/storage/storage.dart';
import '../../../profiles/logic/profiles_provider.dart';

/// Hive key for today's morning checks. A new day starts a fresh list.
const morningRoutineKey = 'morningRoutine';

/// Jobs finished today, and the ones that already earned a parent star.
class MorningChecklist {
  const MorningChecklist({
    required this.date,
    this.done = const <String>{},
    this.starred = const <String>{},
    this.childIndex = 0,
  });

  final String date;
  final Set<String> done;
  final Set<String> starred;
  final int childIndex;

  bool isDone(String id) => done.contains(id);

  String get _key => storageKeyForChild(morningRoutineKey, childIndex);

  MorningChecklist copyWith({
    String? date,
    Set<String>? done,
    Set<String>? starred,
    int? childIndex,
  }) {
    return MorningChecklist(
      date: date ?? this.date,
      done: done ?? this.done,
      starred: starred ?? this.starred,
      childIndex: childIndex ?? this.childIndex,
    );
  }

  Map<String, Object> toJson() => {
    'date': date,
    'done': done.toList(),
    'starred': starred.toList(),
  };

  factory MorningChecklist.fromJson(
    Map<String, dynamic> json, {
    int childIndex = 0,
  }) {
    return MorningChecklist(
      date: json['date'] as String? ?? '',
      done: _ids(json['done']),
      starred: _ids(json['starred']),
      childIndex: childIndex,
    );
  }

  /// Today's list for [childIndex]. Yesterday's checks are ignored.
  static MorningChecklist forToday({DateTime? now, int childIndex = 0}) {
    final today = dateKey(now ?? DateTime.now());
    final raw = Storage.read(storageKeyForChild(morningRoutineKey, childIndex));
    if (raw is! Map) {
      return MorningChecklist(date: today, childIndex: childIndex);
    }
    final saved = MorningChecklist.fromJson(
      Map<String, dynamic>.from(raw),
      childIndex: childIndex,
    );
    if (saved.date != today) {
      return MorningChecklist(date: today, childIndex: childIndex);
    }
    return saved;
  }

  Future<void> save() => Storage.write(_key, toJson());

  static Set<String> _ids(Object? raw) {
    if (raw is! List) return const {};
    return {for (final item in raw) item.toString()};
  }
}

/// What a single tap should change. [giveStar] is true only the first time
/// this job is finished on [now]'s calendar day.
class MorningFinishResult {
  const MorningFinishResult({required this.checklist, required this.giveStar});

  final MorningChecklist checklist;
  final bool giveStar;
}

MorningFinishResult finishMorningJob(
  MorningChecklist current,
  String id,
  DateTime now,
) {
  final today = dateKey(now);
  final base = current.date == today
      ? current
      : MorningChecklist(date: today, childIndex: current.childIndex);
  if (base.done.contains(id)) {
    return MorningFinishResult(checklist: base, giveStar: false);
  }
  final giveStar = !base.starred.contains(id);
  return MorningFinishResult(
    checklist: base.copyWith(
      done: {...base.done, id},
      starred: giveStar ? {...base.starred, id} : base.starred,
    ),
    giveStar: giveStar,
  );
}
