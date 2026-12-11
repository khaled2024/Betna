import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/media/local_video_import.dart';
import '../../../core/utils/dates.dart';
import '../../../core/storage/storage.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../data/kid_models.dart';
import 'stars_provider.dart';

final kidVideosProvider = NotifierProvider<KidVideosNotifier, List<KidVideo>>(
  KidVideosNotifier.new,
);

class KidVideosNotifier extends Notifier<List<KidVideo>> {
  int _child = 0;

  String get _key => storageKeyForChild(StorageKeys.kidVideos, _child);

  @override
  List<KidVideo> build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw = Storage.read(_key) as List?;
    return [
      for (final v in raw ?? const [])
        KidVideo.fromJson(Map<String, dynamic>.from(v as Map)),
    ];
  }

  Future<void> _save() => Storage.write(
    _key,
    state.map((v) => v.toJson()).toList(),
  );

  /// Returns false if the video is already in the list.
  Future<bool> add(KidVideo video) async {
    if (state.any((v) => v.youtubeId == video.youtubeId)) return false;
    state = [...state, video];
    await _save();
    return true;
  }

  /// Adds multiple videos at once (e.g., from a YouTube playlist), skipping
  /// duplicates. Returns how many new videos were added.
  Future<int> addMany(Iterable<KidVideo> videos) async {
    final seen = {for (final v in state) v.youtubeId};
    final fresh = <KidVideo>[];
    for (final v in videos) {
      if (seen.add(v.youtubeId)) fresh.add(v);
    }
    if (fresh.isEmpty) return 0;
    state = [...state, ...fresh];
    await _save();
    return fresh.length;
  }

  Future<void> updateCategory(String id, VideoCategory category) {
    state = [
      for (final v in state)
        if (v.id == id) v.copyWith(category: category) else v,
    ];
    return _save();
  }

  /// Copies [videos] into another child's video list, skipping duplicates.
  /// Returns how many new videos were copied.
  Future<int> copyToChild(int targetChildSlot, List<KidVideo> videos) async {
    if (targetChildSlot == _child || videos.isEmpty) return 0;
    final key = storageKeyForChild(StorageKeys.kidVideos, targetChildSlot);
    final raw = Storage.read(key) as List? ?? const [];
    final existing = [
      for (final v in raw)
        KidVideo.fromJson(Map<String, dynamic>.from(v as Map)),
    ];
    final seen = {for (final v in existing) v.youtubeId};
    final added = <KidVideo>[];
    var seq = DateTime.now().microsecondsSinceEpoch;
    for (final v in videos) {
      if (seen.add(v.youtubeId)) {
        added.add(v.copyWith(id: '${seq++}'));
      }
    }
    if (added.isEmpty) return 0;
    final next = [...existing, ...added];
    await Storage.write(key, next.map((v) => v.toJson()).toList());
    return added.length;
  }

  Future<void> remove(String id) async {
    final removed = state.where((v) => v.id == id).firstOrNull;
    state = state.where((v) => v.id != id).toList();
    await _save();
    if (removed != null && removed.isLocal) {
      await _cleanupLocalIfUnused(removed.localPath);
    }
  }

  Future<void> removeMany(Set<String> ids) async {
    if (ids.isEmpty) return;
    final removedLocals = [
      for (final v in state)
        if (ids.contains(v.id) && v.isLocal && v.localPath != null) v.localPath!,
    ];
    state = state.where((v) => !ids.contains(v.id)).toList();
    await _save();
    for (final path in removedLocals) {
      await _cleanupLocalIfUnused(path);
    }
  }

  Future<void> clearAll() async {
    final locals = [
      for (final v in state)
        if (v.isLocal && v.localPath != null) v.localPath!,
    ];
    state = const [];
    await _save();
    for (final path in locals) {
      await _cleanupLocalIfUnused(path);
    }
  }

  Future<void> _cleanupLocalIfUnused(String? path) async {
    if (path == null || path.isEmpty) return;
    final count = ref.read(kidProfilesProvider).length;
    for (var i = 0; i < count; i++) {
      final key = storageKeyForChild(StorageKeys.kidVideos, i);
      final raw = Storage.read(key) as List? ?? const [];
      for (final item in raw) {
        final m = Map<String, dynamic>.from(item as Map);
        if (m['localPath'] == path) return;
      }
    }
    await deleteLocalVideoFile(path);
  }

  Future<void> reorder(int oldIndex, int newIndex) {
    final list = [...state];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    state = list;
    return _save();
  }
}

String hashPin(String pin) =>
    sha256.convert(utf8.encode('home-helper:$pin')).toString();

final kidSettingsProvider = NotifierProvider<KidSettingsNotifier, KidSettings>(
  KidSettingsNotifier.new,
);

class KidSettingsNotifier extends Notifier<KidSettings> {
  int _child = 0;

  String get _key => storageKeyForChild(StorageKeys.kidSettings, _child);

  @override
  KidSettings build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw = Storage.read(_key) as Map?;
    if (raw != null) {
      return KidSettings.fromJson(Map<String, dynamic>.from(raw));
    }
    // First time for a later child: copy family settings (PIN/limits) from slot 0.
    if (_child > 0) {
      final seed = Storage.read(StorageKeys.kidSettings) as Map?;
      if (seed != null) {
        final copied = KidSettings.fromJson(Map<String, dynamic>.from(seed));
        Storage.write(_key, copied.toJson());
        return copied;
      }
    }
    return const KidSettings();
  }

  Future<void> _set(KidSettings s) {
    state = s;
    return Storage.write(_key, s.toJson());
  }

  /// Family PIN: write the same hash to every child slot.
  Future<void> _writePinToAll(String pinHash) async {
    final next = state.copyWith(pinHash: pinHash);
    state = next;
    final count = ref.read(kidProfilesProvider).length;
    for (var i = 0; i < count; i++) {
      final key = storageKeyForChild(StorageKeys.kidSettings, i);
      final raw = Storage.read(key) as Map?;
      final current = raw == null
          ? (i == _child ? next : const KidSettings())
          : KidSettings.fromJson(Map<String, dynamic>.from(raw));
      final updated = i == _child
          ? next
          : current.copyWith(pinHash: pinHash);
      await Storage.write(key, updated.toJson());
    }
  }

  bool checkPin(String pin) => state.pinHash == hashPin(pin);

  Future<void> setPin(String pin) => _writePinToAll(hashPin(pin));

  Future<void> setDailyLimit(int minutes) =>
      _set(state.copyWith(dailyLimitMinutes: minutes));

  Future<void> setShuffle(bool value) => _set(state.copyWith(shuffle: value));

  Future<void> setRepeatVideo(bool value) =>
      _set(state.copyWith(repeatVideo: value));

  Future<void> setBreakEvery(int minutes) =>
      _set(state.copyWith(breakEveryMinutes: minutes));

  Future<void> setNightFrom(int hour) =>
      _set(state.copyWith(nightFromHour: hour));

  Future<void> setSimpleControls(bool value) =>
      _set(state.copyWith(simpleControls: value));

  Future<void> setGamesEnabled(bool value) =>
      _set(state.copyWith(gamesEnabled: value));
}

final kidStatsProvider = NotifierProvider<KidStatsNotifier, KidStats>(
  KidStatsNotifier.new,
);

class KidStatsNotifier extends Notifier<KidStats> {
  int _child = 0;

  String get _key => storageKeyForChild(StorageKeys.kidStats, _child);

  @override
  KidStats build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw = Storage.read(_key) as Map?;
    return raw == null
        ? const KidStats()
        : KidStats.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> save() => Storage.write(_key, state.toJson());

  /// Returns true when the video is now a favourite.
  bool toggleFavorite(String youtubeId) {
    final favorites = {...state.favorites};
    final added = favorites.add(youtubeId);
    if (!added) favorites.remove(youtubeId);
    state = state.copyWith(favorites: favorites);
    save();
    return added;
  }

  /// Counts one watched second and remembers [position] so the video can resume there.
  void addSecond(String youtubeId, double position, {bool persist = false}) {
    final today = dateKey(DateTime.now());
    final cutoff = dateKey(DateTime.now().subtract(const Duration(days: 30)));
    final historyCutoff = dateKey(
      DateTime.now().subtract(const Duration(days: 14)),
    );
    state = state.copyWith(
      watchedSeconds: {
        ...state.watchedSeconds,
        youtubeId: (state.watchedSeconds[youtubeId] ?? 0) + 1,
      },
      dailySeconds: {
        for (final e in state.dailySeconds.entries)
          if (e.key.compareTo(cutoff) > 0) e.key: e.value,
        today: (state.dailySeconds[today] ?? 0) + 1,
      },
      resumeAt: {...state.resumeAt, youtubeId: position},
      lastVideo: youtubeId,
      history: {
        for (final e in state.history.entries)
          if (e.key.compareTo(historyCutoff) > 0 && e.key != today)
            e.key: e.value,
        today: {
          ...?state.history[today],
          youtubeId: (state.history[today]?[youtubeId] ?? 0) + 1,
        },
      },
    );
    if (persist) save();
  }

  void clearHistory() {
    state = state.copyWith(history: const {});
    save();
  }

  /// Forgets the resume point once a video has been watched to the end.
  void finished(String youtubeId) {
    if (!state.resumeAt.containsKey(youtubeId)) return;
    state = state.copyWith(resumeAt: {...state.resumeAt}..remove(youtubeId));
    save();
  }
}

final watchUsageProvider = NotifierProvider<WatchUsageNotifier, WatchUsage>(
  WatchUsageNotifier.new,
);

class WatchUsageNotifier extends Notifier<WatchUsage> {
  static String get _today => dateKey(DateTime.now());

  int _child = 0;

  @override
  WatchUsage build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw = Storage.read(
      storageKeyForChild(StorageKeys.watchUsage, _child),
    ) as Map?;
    final usage = raw == null
        ? null
        : WatchUsage.fromJson(Map<String, dynamic>.from(raw));
    return usage != null && usage.date == _today
        ? usage
        : WatchUsage(date: _today);
  }

  /// Seconds watched today, resetting automatically when the day changes.
  int get todaySeconds => state.date == _today ? state.secondsWatched : 0;

  void addSecond({bool persist = false}) {
    state = WatchUsage(date: _today, secondsWatched: todaySeconds + 1);
    if (persist) save();
  }

  Future<void> save() => Storage.write(
    storageKeyForChild(StorageKeys.watchUsage, _child),
    state.toJson(),
  );

  Future<void> giveBack(int seconds) {
    final left = todaySeconds - seconds;
    state = WatchUsage(date: _today, secondsWatched: left < 0 ? 0 : left);
    return save();
  }

  Future<void> reset() => giveBack(todaySeconds);
}

/// True when today's limit is set and used up.
/// [bonusMinutes] are earned from stars and extend the limit for today only.
bool isTimeUp(
  KidSettings settings,
  int secondsWatched, {
  int bonusMinutes = 0,
}) =>
    settings.dailyLimitMinutes > 0 &&
    secondsWatched >= (settings.dailyLimitMinutes + bonusMinutes) * 60;

/// Disk snapshot for a child slot (mom home cards for both kids).
int videoCountForChild(int childIndex) {
  final raw =
      Storage.read(storageKeyForChild(StorageKeys.kidVideos, childIndex))
          as List?;
  return raw?.length ?? 0;
}

int watchMinutesTodayForChild(int childIndex) {
  final today = dateKey(DateTime.now());
  final raw =
      Storage.read(storageKeyForChild(StorageKeys.watchUsage, childIndex))
          as Map?;
  if (raw == null) return 0;
  final usage = WatchUsage.fromJson(Map<String, dynamic>.from(raw));
  if (usage.date != today) return 0;
  return usage.secondsWatched ~/ 60;
}

int todayStarsCountForChild(int childIndex) {
  final raw =
      Storage.read(storageKeyForChild(StorageKeys.stars, childIndex)) as Map?;
  if (raw == null) return 0;
  return StarState.fromJson(Map<String, dynamic>.from(raw)).todayStars.length;
}
