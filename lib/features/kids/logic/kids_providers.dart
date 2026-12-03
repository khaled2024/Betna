import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dates.dart';
import '../../../core/storage/storage.dart';
import '../data/kid_models.dart';

final kidVideosProvider = NotifierProvider<KidVideosNotifier, List<KidVideo>>(
  KidVideosNotifier.new,
);

class KidVideosNotifier extends Notifier<List<KidVideo>> {
  @override
  List<KidVideo> build() {
    final raw = Storage.read(StorageKeys.kidVideos) as List?;
    return [
      for (final v in raw ?? const [])
        KidVideo.fromJson(Map<String, dynamic>.from(v as Map)),
    ];
  }

  Future<void> _save() => Storage.write(
    StorageKeys.kidVideos,
    state.map((v) => v.toJson()).toList(),
  );

  /// Returns false if the video is already in the list.
  Future<bool> add(KidVideo video) async {
    if (state.any((v) => v.youtubeId == video.youtubeId)) return false;
    state = [...state, video];
    await _save();
    return true;
  }

  Future<void> remove(String id) {
    state = state.where((v) => v.id != id).toList();
    return _save();
  }

  Future<void> clearAll() {
    state = const [];
    return _save();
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
  @override
  KidSettings build() {
    final raw = Storage.read(StorageKeys.kidSettings) as Map?;
    return raw == null
        ? const KidSettings()
        : KidSettings.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> _set(KidSettings s) {
    state = s;
    return Storage.write(StorageKeys.kidSettings, s.toJson());
  }

  bool checkPin(String pin) => state.pinHash == hashPin(pin);

  Future<void> setPin(String pin) =>
      _set(state.copyWith(pinHash: hashPin(pin)));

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
  @override
  KidStats build() {
    final raw = Storage.read(StorageKeys.kidStats) as Map?;
    return raw == null
        ? const KidStats()
        : KidStats.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> save() => Storage.write(StorageKeys.kidStats, state.toJson());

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

  @override
  WatchUsage build() {
    final raw = Storage.read(StorageKeys.watchUsage) as Map?;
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

  Future<void> save() => Storage.write(StorageKeys.watchUsage, state.toJson());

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
