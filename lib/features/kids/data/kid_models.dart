import 'package:flutter/material.dart';

/// Clear kid-friendly video categories.
enum VideoCategory { cartoon, islamic, learning, songs }

extension VideoCategoryInfo on VideoCategory {
  String get emoji => switch (this) {
    VideoCategory.cartoon => '🎬',
    VideoCategory.islamic => '🕌',
    VideoCategory.learning => '🎓',
    VideoCategory.songs => '🎵',
  };

  String label({required bool arabic}) => switch (this) {
    VideoCategory.cartoon => arabic ? 'كرتون' : 'Cartoon',
    VideoCategory.islamic => arabic ? 'قرآن وأدعية' : 'Quran & Duas',
    VideoCategory.learning => arabic ? 'تعليمي' : 'Learning',
    VideoCategory.songs => arabic ? 'أغاني' : 'Songs',
  };

  Color get color => switch (this) {
    VideoCategory.cartoon => const Color(0xFFFF6F9C),
    VideoCategory.islamic => const Color(0xFF1F8750),
    VideoCategory.learning => const Color(0xFF3B82F6),
    VideoCategory.songs => const Color(0xFFF59E0B),
  };

  /// Finishing an Islamic or Educational video rewards the child's virtual pet.
  bool get givesPetTreat =>
      this == VideoCategory.islamic || this == VideoCategory.learning;

  /// Guesses a sensible category from a video title or search query.
  static VideoCategory guess(String text) {
    final lower = text.toLowerCase();
    const islamicKeys = [
      'قرآن', 'قران', 'سورة', 'أنبياء', 'انبياء', 'دعاء', 'أدعية', 'ادعية',
      'أذكار', 'اذكار', 'صلاة', 'وضوء', 'سيرة', 'النبي', 'رمضان', 'مسلم',
      'إسلام', 'اسلام', 'نوح', 'آدم', 'يوسف', 'إبراهيم', 'موسى', 'يونس',
      'quran', 'dua', 'prophet', 'islamic', 'nasheed', 'salah', 'wudu',
    ];
    for (final k in islamicKeys) {
      if (lower.contains(k)) return VideoCategory.islamic;
    }
    const learningKeys = [
      'تعليم', 'حروف', 'أرقام', 'ارقام', 'عد', 'ألوان', 'الوان', 'أشكال',
      'اشكال', 'حيوانات', 'إنجليزي', 'انجليزي', 'علوم', 'تجارب', 'رسم',
      'صلصال', 'أشغال', 'اشغال', 'قراءة', 'كتابة', 'حساب',
      'abc', 'phonics', 'number', 'count', 'color', 'shape', 'learn',
      'science', 'draw', 'craft', 'alphabet', 'animal',
    ];
    for (final k in learningKeys) {
      if (lower.contains(k)) return VideoCategory.learning;
    }
    const songKeys = [
      'أغني', 'اغني', 'أغاني', 'اغاني', 'أنشود', 'انشود', 'أناشيد', 'اناشيد',
      'نشيد', 'baby shark', 'song', 'lullaby', 'cocomelon', 'music', 'nursery',
    ];
    for (final k in songKeys) {
      if (lower.contains(k)) return VideoCategory.songs;
    }
    return VideoCategory.cartoon;
  }
}

/// Where a kid video comes from.
enum VideoSource { youtube, tiktok, local }

extension VideoSourceInfo on VideoSource {
  String get emoji => switch (this) {
    VideoSource.youtube => '▶️',
    VideoSource.tiktok => '🎵',
    VideoSource.local => '📱',
  };

  String label({required bool arabic}) => switch (this) {
    VideoSource.youtube => arabic ? 'يوتيوب' : 'YouTube',
    VideoSource.tiktok => arabic ? 'تيك توك' : 'TikTok',
    VideoSource.local => arabic ? 'من الجهاز' : 'On Device',
  };

  Color get color => switch (this) {
    VideoSource.youtube => const Color(0xFFFF0033),
    VideoSource.tiktok => const Color(0xFF111827),
    VideoSource.local => const Color(0xFF0D9488),
  };
}

class KidVideo {
  const KidVideo({
    required this.id,
    required this.youtubeId,
    required this.title,
    required this.isShort,
    this.category = VideoCategory.cartoon,
    this.source = VideoSource.youtube,
    this.customThumbnailUrl,
    this.localPath,
  });

  final String id;

  /// Canonical unique media key:
  /// - YouTube: 11-char video ID
  /// - TikTok: `tt_<videoId>`
  /// - Local gallery import: `local_<id>`
  final String youtubeId;
  final String title;
  final bool isShort;
  final VideoCategory category;
  final VideoSource source;
  final String? customThumbnailUrl;
  final String? localPath;

  bool get isYoutube => source == VideoSource.youtube;
  bool get isTiktok => source == VideoSource.tiktok;
  bool get isLocal => source == VideoSource.local;

  /// Numeric TikTok video ID when [source] is [VideoSource.tiktok].
  String? get tiktokVideoId =>
      isTiktok ? youtubeId.replaceFirst('tt_', '') : null;

  String get thumbnailUrl {
    if (customThumbnailUrl != null && customThumbnailUrl!.isNotEmpty) {
      return customThumbnailUrl!;
    }
    if (isYoutube) {
      return 'https://i.ytimg.com/vi/$youtubeId/hqdefault.jpg';
    }
    return '';
  }

  KidVideo copyWith({
    String? id,
    String? youtubeId,
    String? title,
    bool? isShort,
    VideoCategory? category,
    VideoSource? source,
    String? customThumbnailUrl,
    String? localPath,
  }) => KidVideo(
    id: id ?? this.id,
    youtubeId: youtubeId ?? this.youtubeId,
    title: title ?? this.title,
    isShort: isShort ?? this.isShort,
    category: category ?? this.category,
    source: source ?? this.source,
    customThumbnailUrl: customThumbnailUrl ?? this.customThumbnailUrl,
    localPath: localPath ?? this.localPath,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'youtubeId': youtubeId,
    'title': title,
    'isShort': isShort,
    'category': category.name,
    'source': source.name,
    if (customThumbnailUrl != null) 'customThumbnailUrl': customThumbnailUrl,
    if (localPath != null) 'localPath': localPath,
  };

  factory KidVideo.fromJson(Map<String, dynamic> j) {
    final title = j['title'] as String;
    final rawCat = j['category'] as String?;
    final cat = rawCat != null
        ? (VideoCategory.values.asNameMap()[rawCat] ??
            VideoCategoryInfo.guess(title))
        : VideoCategoryInfo.guess(title);
    final rawSrc = j['source'] as String?;
    final src = rawSrc != null
        ? (VideoSource.values.asNameMap()[rawSrc] ?? VideoSource.youtube)
        : VideoSource.youtube;
    return KidVideo(
      id: j['id'] as String,
      youtubeId: j['youtubeId'] as String,
      title: title,
      isShort: j['isShort'] as bool? ?? false,
      category: cat,
      source: src,
      customThumbnailUrl: j['customThumbnailUrl'] as String?,
      localPath: j['localPath'] as String?,
    );
  }
}

class KidSettings {
  const KidSettings({
    this.pinHash,
    this.dailyLimitMinutes = 30,
    this.shuffle = false,
    this.repeatVideo = false,
    this.breakEveryMinutes = 20,
    this.nightFromHour = 0,
    this.simpleControls = true,
    this.gamesEnabled = true,
  });

  final String? pinHash;

  /// 0 means no limit.
  final int dailyLimitMinutes;
  final bool shuffle;

  /// Replay the same video when it ends instead of moving to the next one.
  final bool repeatVideo;

  /// Minutes of watching before an eye-rest pause. 0 turns it off.
  final int breakEveryMinutes;

  /// Hour (0-23) when night mode starts; it lasts until 6 AM. 0 turns it off.
  final int nightFromHour;

  /// Hides seeking and speed buttons from the kid; the parent can unlock them with the PIN.
  final bool simpleControls;

  /// Offline games inside the kids corner. They spend the same daily limit.
  final bool gamesEnabled;

  bool get hasPin => pinHash != null;

  bool isNight(DateTime now) =>
      nightFromHour > 0 && (now.hour >= nightFromHour || now.hour < 6);

  KidSettings copyWith({
    String? pinHash,
    int? dailyLimitMinutes,
    bool? shuffle,
    bool? repeatVideo,
    int? breakEveryMinutes,
    int? nightFromHour,
    bool? simpleControls,
    bool? gamesEnabled,
  }) => KidSettings(
    pinHash: pinHash ?? this.pinHash,
    dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
    shuffle: shuffle ?? this.shuffle,
    repeatVideo: repeatVideo ?? this.repeatVideo,
    breakEveryMinutes: breakEveryMinutes ?? this.breakEveryMinutes,
    nightFromHour: nightFromHour ?? this.nightFromHour,
    simpleControls: simpleControls ?? this.simpleControls,
    gamesEnabled: gamesEnabled ?? this.gamesEnabled,
  );

  Map<String, dynamic> toJson() => {
    'pinHash': pinHash,
    'dailyLimitMinutes': dailyLimitMinutes,
    'shuffle': shuffle,
    'repeatVideo': repeatVideo,
    'breakEveryMinutes': breakEveryMinutes,
    'nightFromHour': nightFromHour,
    'simpleControls': simpleControls,
    'gamesEnabled': gamesEnabled,
  };

  factory KidSettings.fromJson(Map<String, dynamic> j) => KidSettings(
    pinHash: j['pinHash'] as String?,
    dailyLimitMinutes: j['dailyLimitMinutes'] as int? ?? 30,
    shuffle: j['shuffle'] as bool? ?? false,
    repeatVideo: j['repeatVideo'] as bool? ?? false,
    breakEveryMinutes: j['breakEveryMinutes'] as int? ?? 20,
    nightFromHour: j['nightFromHour'] as int? ?? 0,
    simpleControls: j['simpleControls'] as bool? ?? true,
    gamesEnabled: j['gamesEnabled'] as bool? ?? true,
  );
}

class WatchUsage {
  const WatchUsage({required this.date, this.secondsWatched = 0});

  final String date;
  final int secondsWatched;

  Map<String, dynamic> toJson() => {
    'date': date,
    'secondsWatched': secondsWatched,
  };

  factory WatchUsage.fromJson(Map<String, dynamic> j) => WatchUsage(
    date: j['date'] as String,
    secondsWatched: j['secondsWatched'] as int? ?? 0,
  );
}

/// Favourites, watch time per video and per day, and where each video was left
/// off. Video maps are keyed by YouTube id, [dailySeconds] by [dateKey].
class KidStats {
  const KidStats({
    this.favorites = const {},
    this.watchedSeconds = const {},
    this.dailySeconds = const {},
    this.resumeAt = const {},
    this.lastVideo,
    this.history = const {},
  });

  final Set<String> favorites;
  final Map<String, int> watchedSeconds;

  /// Real watching per day; unlike [WatchUsage] it ignores time given back by the parent.
  final Map<String, int> dailySeconds;
  final Map<String, double> resumeAt;
  final String? lastVideo;

  /// Seconds per video for each day, in the order they were first watched.
  final Map<String, Map<String, int>> history;

  KidStats copyWith({
    Set<String>? favorites,
    Map<String, int>? watchedSeconds,
    Map<String, int>? dailySeconds,
    Map<String, double>? resumeAt,
    String? lastVideo,
    Map<String, Map<String, int>>? history,
  }) => KidStats(
    favorites: favorites ?? this.favorites,
    watchedSeconds: watchedSeconds ?? this.watchedSeconds,
    dailySeconds: dailySeconds ?? this.dailySeconds,
    resumeAt: resumeAt ?? this.resumeAt,
    lastVideo: lastVideo ?? this.lastVideo,
    history: history ?? this.history,
  );

  Map<String, dynamic> toJson() => {
    'favorites': favorites.toList(),
    'watchedSeconds': watchedSeconds,
    'dailySeconds': dailySeconds,
    'resumeAt': resumeAt,
    'lastVideo': lastVideo,
    'history': history,
  };

  static Map<String, T> _map<T extends num>(
    Object? raw,
    T Function(num) cast,
  ) => {
    for (final e in (raw as Map? ?? const {}).entries)
      e.key as String: cast(e.value as num),
  };

  factory KidStats.fromJson(Map<String, dynamic> j) => KidStats(
    favorites: {
      for (final f in j['favorites'] as List? ?? const []) f as String,
    },
    watchedSeconds: _map(j['watchedSeconds'], (n) => n.toInt()),
    dailySeconds: _map(j['dailySeconds'], (n) => n.toInt()),
    resumeAt: _map(j['resumeAt'], (n) => n.toDouble()),
    lastVideo: j['lastVideo'] as String?,
    history: {
      for (final e in (j['history'] as Map? ?? const {}).entries)
        e.key as String: _map(e.value, (n) => n.toInt()),
    },
  );
}
