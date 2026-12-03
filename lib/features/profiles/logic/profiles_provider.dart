import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/storage.dart';
import '../data/profile.dart';

final profilesProvider = NotifierProvider<ProfilesNotifier, Map<ProfileId, Profile>>(ProfilesNotifier.new);

/// Live kid accent (gender default or custom pick).
final kidAccentProvider = Provider<Color>((ref) => ref.watch(profilesProvider)[ProfileId.kid]!.accent);

class ProfilesNotifier extends Notifier<Map<ProfileId, Profile>> {
  @override
  Map<ProfileId, Profile> build() {
    final raw = Storage.read(StorageKeys.profiles) as List?;
    final result = Map.of(Profile.defaults);
    for (final p in raw ?? const []) {
      final profile = Profile.fromJson(Map<String, dynamic>.from(p as Map));
      result[profile.id] = profile.name == 'لاوله' ? profile.copyWith(name: 'ليلوله') : profile;
    }
    return result;
  }

  Future<void> update(Profile profile) async {
    state = {...state, profile.id: profile};
    await Storage.write(StorageKeys.profiles, state.values.map((p) => p.toJson()).toList());
  }

  Future<void> setEmoji(ProfileId id, String emoji) =>
      update(state[id]!.copyWith(emoji: emoji, clearImage: true, clearPreset: true));

  Future<void> setPreset(ProfileId id, String asset) => update(state[id]!.copyWith(preset: asset, clearImage: true));

  Future<void> setName(ProfileId id, String name) => update(state[id]!.copyWith(name: name));

  /// Copies the picked image into app storage so it survives gallery changes.
  Future<void> setImage(ProfileId id, String sourcePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
    final target = '${dir.path}/avatar_${id.name}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(sourcePath).copy(target);

    final old = state[id]!.imagePath;
    await update(state[id]!.copyWith(imagePath: target));
    if (old != null) {
      final oldFile = File(old);
      if (await oldFile.exists()) await oldFile.delete();
    }
  }
}
