import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/storage/storage.dart';
import '../../../../core/utils/dates.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../duas/data/dua_models.dart';
import '../../logic/stars_provider.dart';
import '../../pet/logic/pet_provider.dart';

/// Tracks how many times the active child completed the interactive Wudu guide
/// today (stored per child). First completion each day rewards a star + pet treats.
final wuduProgressProvider =
    NotifierProvider<WuduProgressNotifier, int>(WuduProgressNotifier.new);

class WuduProgressNotifier extends Notifier<int> {
  int _child = 0;

  String get _storageKey => storageKeyForChild(StorageKeys.wuduProgress, _child);

  @override
  int build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw = Storage.read(_storageKey);
    if (raw is! Map) return 0;
    if (raw['date'] != dateKey(DateTime.now())) return 0;
    return (raw['count'] as num?)?.toInt() ?? 0;
  }

  /// Marks a full Wudu completed. Returns `true` if this was the first time
  /// today (which awards a star + pet treat).
  Future<bool> completeWudu({required bool arabic}) async {
    final firstToday = state == 0;
    final next = state + 1;
    state = next;
    await Storage.write(_storageKey, {
      'date': dateKey(DateTime.now()),
      'count': next,
    });
    if (firstToday) {
      await ref.read(starsProvider.notifier).give(
        arabic ? 'تعلّمت الوضوء 💧' : 'Learned Wudu 💧',
      );
    } else {
      await ref.read(petProvider.notifier).reward(
        treats: 1,
        xp: 10,
        reason: arabic ? 'وضوء جميل 💧' : 'Great Wudu 💧',
      );
    }
    return firstToday;
  }
}

/// Offline parent-recorded voice clips per Wudu step ID (real Mom/Dad Egyptian
/// voice, stored permanently on device).
final wuduVoicesProvider =
    NotifierProvider<WuduVoicesNotifier, Map<String, DuaVoiceRecording>>(
      WuduVoicesNotifier.new,
    );

class WuduVoicesNotifier extends Notifier<Map<String, DuaVoiceRecording>> {
  @override
  Map<String, DuaVoiceRecording> build() {
    final raw = Storage.read(StorageKeys.wuduVoices) as Map? ?? const {};
    final out = <String, DuaVoiceRecording>{};
    for (final entry in raw.entries) {
      if (entry.value is! Map) continue;
      final rec = DuaVoiceRecording.fromJson(
        Map<String, dynamic>.from(entry.value as Map),
      );
      if (rec.duaId.isNotEmpty && rec.filePath.isNotEmpty) {
        out[rec.duaId] = rec;
      }
    }
    return out;
  }

  Future<void> _save() => Storage.write(StorageKeys.wuduVoices, {
    for (final e in state.entries) e.key: e.value.toJson(),
  });

  Future<String> pathForStep(String stepId) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/wudu_voices');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final safe = stepId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return '${folder.path}/${safe}_${DateTime.now().millisecondsSinceEpoch}.m4a';
  }

  Future<void> saveRecording(DuaVoiceRecording rec) async {
    final old = state[rec.duaId];
    state = {...state, rec.duaId: rec};
    await _save();
    if (old != null && old.filePath != rec.filePath) {
      try {
        final f = File(old.filePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  Future<void> deleteRecording(String stepId) async {
    final old = state[stepId];
    if (old == null) return;
    final next = Map<String, DuaVoiceRecording>.of(state)..remove(stepId);
    state = next;
    await _save();
    try {
      final f = File(old.filePath);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
