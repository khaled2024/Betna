import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/storage.dart';

/// Who recorded the bedtime story.
enum ParentVoiceRole { mom, dad }

/// Metadata for an offline parent-recorded audio track attached to a story.
class ParentVoiceRecording {
  const ParentVoiceRecording({
    required this.storyId,
    required this.filePath,
    required this.role,
    required this.durationSeconds,
    required this.recordedAt,
  });

  final String storyId;
  final String filePath;
  final ParentVoiceRole role;
  final int durationSeconds;
  final DateTime recordedAt;

  String label({required bool arabic}) {
    if (arabic) {
      return role == ParentVoiceRole.mom ? 'بصوت ماما' : 'بصوت بابا';
    }
    return role == ParentVoiceRole.mom ? 'Mom’s voice' : 'Dad’s voice';
  }

  String get emoji => role == ParentVoiceRole.mom ? '💛' : '💙';

  String get formattedDuration {
    final m = durationSeconds ~/ 60;
    final s = durationSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
    'storyId': storyId,
    'filePath': filePath,
    'role': role.name,
    'durationSeconds': durationSeconds,
    'recordedAt': recordedAt.toIso8601String(),
  };

  factory ParentVoiceRecording.fromJson(Map<String, dynamic> j) {
    final roleName = j['role'] as String? ?? ParentVoiceRole.mom.name;
    final role = ParentVoiceRole.values.asNameMap()[roleName] ??
        ParentVoiceRole.mom;
    return ParentVoiceRecording(
      storyId: j['storyId'] as String? ?? '',
      filePath: j['filePath'] as String? ?? '',
      role: role,
      durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
      recordedAt:
          DateTime.tryParse(j['recordedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

/// Maps storyId -> [ParentVoiceRecording] for offline playback.
final parentVoiceProvider =
    NotifierProvider<ParentVoiceNotifier, Map<String, ParentVoiceRecording>>(
      ParentVoiceNotifier.new,
    );

class ParentVoiceNotifier extends Notifier<Map<String, ParentVoiceRecording>> {
  @override
  Map<String, ParentVoiceRecording> build() {
    final raw = Storage.read(StorageKeys.parentStoryVoices) as Map? ?? const {};
    final out = <String, ParentVoiceRecording>{};
    for (final entry in raw.entries) {
      if (entry.value is! Map) continue;
      final rec = ParentVoiceRecording.fromJson(
        Map<String, dynamic>.from(entry.value as Map),
      );
      if (rec.storyId.isNotEmpty && rec.filePath.isNotEmpty) {
        out[rec.storyId] = rec;
      }
    }
    return out;
  }

  Future<void> _save() => Storage.write(StorageKeys.parentStoryVoices, {
    for (final e in state.entries) e.key: e.value.toJson(),
  });

  /// Returns a fresh local file path for recording [storyId].
  Future<String> pathForStory(String storyId) async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/parent_story_voices');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final safe = storyId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return '${folder.path}/${safe}_${DateTime.now().millisecondsSinceEpoch}.m4a';
  }

  Future<void> saveRecording(ParentVoiceRecording rec) async {
    final old = state[rec.storyId];
    state = {...state, rec.storyId: rec};
    await _save();
    if (old != null && old.filePath != rec.filePath) {
      final f = File(old.filePath);
      if (await f.exists()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
  }

  Future<void> deleteRecording(String storyId) async {
    final old = state[storyId];
    if (old == null) return;
    final next = Map<String, ParentVoiceRecording>.of(state)..remove(storyId);
    state = next;
    await _save();
    final f = File(old.filePath);
    if (await f.exists()) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }
}
