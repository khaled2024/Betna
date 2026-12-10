import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/storage.dart';
import '../data/profile.dart';

const kidProfileCount = 2;
const maxKidProfiles = 6;

/// Slot 0 keeps [base] so stars, games, and watch time already on disk stay
/// with the first child. Later children use a suffixed key.
String storageKeyForChild(String base, int childIndex) =>
    childIndex <= 0 ? base : '$base.$childIndex';

/// [ProfileId.kid] is the active child, so the rest of the app can keep
/// reading `profilesProvider[ProfileId.kid]`.
final profilesProvider =
    NotifierProvider<ProfilesNotifier, Map<ProfileId, Profile>>(
      ProfilesNotifier.new,
    );

/// Which child is exposed as [ProfileId.kid]. 0 is the original child.
final activeChildIndexProvider = Provider<int>((ref) {
  ref.watch(profilesProvider);
  return ref.read(profilesProvider.notifier).activeChildIndex;
});

/// Both children, in slot order. Slot 0 is the original child.
final kidProfilesProvider = Provider<List<Profile>>((ref) {
  ref.watch(profilesProvider);
  return ref.read(profilesProvider.notifier).children;
});

/// Live accent of the active child (gender default or custom pick).
final kidAccentProvider = Provider<Color>(
  (ref) => ref.watch(profilesProvider)[ProfileId.kid]!.accent,
);

class ProfilesNotifier extends Notifier<Map<ProfileId, Profile>> {
  List<Profile> _kids = [Profile.defaults[ProfileId.kid]!, Profile.secondChild];
  Profile _mom = Profile.defaults[ProfileId.mom]!;
  int _active = 0;

  int get activeChildIndex => _active;

  List<Profile> get children => List.unmodifiable(List<Profile>.of(_kids));

  Profile childAt(int slot) => _kids[_slotOrActive(slot)];

  @override
  Map<ProfileId, Profile> build() {
    _load();
    return _view();
  }

  Future<void> update(Profile profile, {int? childSlot}) async {
    if (profile.id == ProfileId.mom) {
      _mom = profile;
    } else {
      _kids[_slotOrActive(childSlot)] = profile;
    }
    state = _view();
    await _persist();
  }

  Future<void> setActiveChild(int slot) async {
    final next = _slotOrActive(slot);
    if (next == _active) return;
    _active = next;
    state = _view();
    await _persist();
  }

  /// Adds a new child profile (up to [maxKidProfiles]) and copies the family PIN
  /// from slot 0 so the parent PIN works for the new child immediately.
  Future<int> addChild(Profile profile) async {
    if (_kids.length >= maxKidProfiles) return _kids.length - 1;
    final slot = _kids.length;
    final kidProfile = Profile(
      id: ProfileId.kid,
      name: profile.name,
      emoji: profile.emoji,
      imagePath: profile.imagePath,
      preset: profile.preset,
      kidGender: profile.kidGender,
      accentArgb: profile.accentArgb,
    );
    _kids = [..._kids, kidProfile];
    state = _view();
    await _persist();

    final baseSettings = Storage.read(StorageKeys.kidSettings);
    if (baseSettings is Map) {
      final pinHash = baseSettings['pinHash'] as String? ?? '';
      if (pinHash.isNotEmpty) {
        final newKey = storageKeyForChild(StorageKeys.kidSettings, slot);
        final existing = Storage.read(newKey);
        final map = existing is Map
            ? Map<String, dynamic>.from(existing)
            : <String, dynamic>{};
        map['pinHash'] = pinHash;
        await Storage.write(newKey, map);
      }
    }
    return slot;
  }

  /// Removes a child at [slot] as long as at least one child remains.
  Future<void> removeChild(int slot) async {
    if (_kids.length <= 1 || slot < 0 || slot >= _kids.length) return;
    final next = List<Profile>.of(_kids)..removeAt(slot);
    _kids = next;
    if (_active >= _kids.length) {
      _active = _kids.length - 1;
    } else if (_active > slot) {
      _active--;
    }
    state = _view();
    await _persist();
  }

  Future<void> setEmoji(ProfileId id, String emoji) => update(
    state[id]!.copyWith(emoji: emoji, clearImage: true, clearPreset: true),
  );

  Future<void> setPreset(ProfileId id, String asset) =>
      update(state[id]!.copyWith(preset: asset, clearImage: true));

  Future<void> setName(ProfileId id, String name) =>
      update(state[id]!.copyWith(name: name));

  /// Copies the picked image into app storage so it survives gallery changes.
  Future<void> setImage(
    ProfileId id,
    String sourcePath, {
    int? childSlot,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
    final slot = id == ProfileId.kid ? _slotOrActive(childSlot) : null;
    final fileId = slot == null ? id.name : 'kid$slot';
    final target =
        '${dir.path}/avatar_${fileId}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(sourcePath).copy(target);

    final current = slot == null ? _mom : _kids[slot];
    final old = current.imagePath;
    await update(current.copyWith(imagePath: target), childSlot: slot);
    if (old != null) {
      final oldFile = File(old);
      if (await oldFile.exists()) await oldFile.delete();
    }
  }

  Map<ProfileId, Profile> _view() => {
    ProfileId.kid: _kids[_active],
    ProfileId.mom: _mom,
  };

  int _slotOrActive(int? childSlot) {
    final slot = childSlot ?? _active;
    if (slot < 0 || slot >= _kids.length) return _active.clamp(0, _kids.length - 1);
    return slot;
  }

  void _load() {
    var mom = Profile.defaults[ProfileId.mom]!;
    var active = 0;
    var sawActive = false;
    final loadedBySlot = <int, Profile>{};

    final raw = Storage.read(StorageKeys.profiles) as List?;
    for (final item in raw ?? const []) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final idName = map['id'];
      if (idName == ProfileId.mom.name) {
        mom = _fixedName(Profile.fromJson(map));
        continue;
      }
      if (idName != ProfileId.kid.name) continue;
      final slot = _readSlot(map, loadedBySlot.keys.toSet());
      if (slot == null || loadedBySlot.containsKey(slot)) continue;
      loadedBySlot[slot] = _fixedName(Profile.fromJson(map));
      if (map['active'] == true) {
        active = slot;
        sawActive = true;
      }
    }

    final kids = <Profile>[];
    if (loadedBySlot.isEmpty) {
      kids.addAll([Profile.defaults[ProfileId.kid]!, Profile.secondChild]);
    } else {
      final sortedSlots = loadedBySlot.keys.toList()..sort();
      for (final s in sortedSlots) {
        kids.add(loadedBySlot[s]!);
      }
      // Preserve default 2nd child only if a legacy 1-child store had no slot 1
      // and no explicit removal; keep exact saved list when 2+ exist.
      if (kids.length == 1 && !loadedBySlot.containsKey(1) && (raw?.length ?? 0) <= 2) {
        // Respect single child if user explicitly removed others.
      }
    }

    _kids = kids;
    _mom = mom;
    _active = sawActive ? active.clamp(0, _kids.length - 1) : 0;
  }

  int? _readSlot(Map<String, dynamic> map, Set<int> seen) {
    final raw = map['childSlot'];
    if (raw is num) {
      final slot = raw.toInt();
      if (slot >= 0 && slot < maxKidProfiles) return slot;
    }
    for (var i = 0; i < maxKidProfiles; i++) {
      if (!seen.contains(i)) return i;
    }
    return null;
  }

  Profile _fixedName(Profile profile) =>
      profile.name == 'لاوله' ? profile.copyWith(name: 'ليلوله') : profile;

  Future<void> _persist() => Storage.write(StorageKeys.profiles, [
    for (var i = 0; i < _kids.length; i++)
      {..._kids[i].toJson(), 'childSlot': i, 'active': i == _active},
    _mom.toJson(),
  ]);
}
