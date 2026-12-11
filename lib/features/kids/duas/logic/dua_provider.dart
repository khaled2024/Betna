import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/utils/dates.dart';
import '../../../../core/storage/storage.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../pet/logic/pet_provider.dart';
import '../data/dua_models.dart';

/// Today's completed dua IDs for the active child. Resets automatically each day.
final duaProgressProvider =
    NotifierProvider<DuaProgressNotifier, Set<String>>(DuaProgressNotifier.new);

class DuaProgressNotifier extends Notifier<Set<String>> {
  int _child = 0;

  String get _storageKey => storageKeyForChild(StorageKeys.duaProgress, _child);

  @override
  Set<String> build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw = Storage.read(_storageKey);
    if (raw is! Map) return const {};
    final today = dateKey(DateTime.now());
    if (raw['date'] != today) return const {};
    final ids = raw['ids'];
    if (ids is! List) return const {};
    return {for (final id in ids) id.toString()};
  }

  /// Marks [dua] as said today and rewards the child's virtual pet once per day.
  /// Returns `true` if this was newly completed today.
  Future<bool> markSaid(DailyDua dua, {required bool arabic}) async {
    if (state.contains(dua.id)) return false;
    final next = {...state, dua.id};
    state = next;
    await Storage.write(_storageKey, {
      'date': dateKey(DateTime.now()),
      'ids': next.toList(),
    });
    await ref.read(petProvider.notifier).reward(
      treats: 1,
      xp: 10,
      reason: arabic ? '${dua.titleAr} ${dua.emoji}' : '${dua.titleEn} ${dua.emoji}',
    );
    return true;
  }
}

/// Parent-recorded audio per duaId (shared across children in the family).
final duaVoicesProvider =
    NotifierProvider<DuaVoicesNotifier, Map<String, DuaVoiceRecording>>(
      DuaVoicesNotifier.new,
    );

class DuaVoicesNotifier extends Notifier<Map<String, DuaVoiceRecording>> {
  @override
  Map<String, DuaVoiceRecording> build() {
    final raw = Storage.read(StorageKeys.duaVoices) as Map? ?? const {};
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

  Future<void> _save() => Storage.write(StorageKeys.duaVoices, {
    for (final e in state.entries) e.key: e.value.toJson(),
  });

  Future<String> pathForDua(String duaId) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/dua_voices');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final safe = duaId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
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

  Future<void> deleteRecording(String duaId) async {
    final old = state[duaId];
    if (old == null) return;
    final next = Map<String, DuaVoiceRecording>.of(state)..remove(duaId);
    state = next;
    await _save();
    try {
      final f = File(old.filePath);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
