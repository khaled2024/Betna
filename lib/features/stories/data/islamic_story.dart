import 'dart:convert';

import 'package:flutter/services.dart';

import 'story.dart';

/// Bundled prophet / companion tales that ship inside the app.
class IslamicStory {
  const IslamicStory({
    required this.id,
    required this.kind,
    required this.title,
    required this.emoji,
    required this.paragraphs,
    required this.visuals,
    required this.cast,
    required this.coverVisual,
    required this.closingVisual,
    required this.moral,
    this.source = '',
  });

  final String id;
  final String kind; // prophet | companion
  final String title;
  final String emoji;
  final List<String> paragraphs;
  final List<String> visuals;
  final String cast;
  final String coverVisual;
  final String closingVisual;
  final String moral;
  final String source;

  bool get isProphet => kind == 'prophet';
  bool get isCompanion => kind == 'companion';

  /// Asset folder for pre-drawn magazine pages, if present.
  String get magazineAssetDir => 'assets/islamic_stories/magazines/$id';

  BedtimeStory toBedtimeStory() => BedtimeStory(
    id: id,
    title: title,
    emoji: emoji,
    paragraphs: paragraphs,
    visuals: visuals,
    cast: cast,
    coverVisual: coverVisual,
    closingVisual: closingVisual,
    moral: moral,
    createdAt: DateTime.utc(2026, 1, 1),
  );

  factory IslamicStory.fromJson(Map<String, dynamic> j) => IslamicStory(
    id: j['id'] as String? ?? '',
    kind: j['kind'] as String? ?? 'prophet',
    title: j['title'] as String? ?? '',
    emoji: j['emoji'] as String? ?? '📖',
    paragraphs: [
      for (final p in j['paragraphs'] as List? ?? const [])
        if (p.toString().trim().isNotEmpty) p.toString().trim(),
    ],
    visuals: [
      for (final v in j['visuals'] as List? ?? const [])
        if (v.toString().trim().isNotEmpty) v.toString().trim(),
    ],
    cast: j['cast'] as String? ?? '',
    coverVisual: j['coverVisual'] as String? ?? '',
    closingVisual: j['closingVisual'] as String? ?? '',
    moral: j['moral'] as String? ?? '',
    source: j['source'] as String? ?? '',
  );
}

class IslamicStoriesCatalog {
  IslamicStoriesCatalog._(this.attribution, this.stories);

  final String attribution;
  final List<IslamicStory> stories;

  List<IslamicStory> get prophets => [
    for (final s in stories)
      if (s.isProphet) s,
  ];

  List<IslamicStory> get companions => [
    for (final s in stories)
      if (s.isCompanion) s,
  ];

  static IslamicStoriesCatalog? _cached;

  static Future<IslamicStoriesCatalog> load() async {
    final hit = _cached;
    if (hit != null) return hit;
    final raw = await rootBundle.loadString(
      'assets/islamic_stories/catalog.json',
    );
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final stories = [
      for (final item in map['stories'] as List? ?? const [])
        IslamicStory.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    return _cached = IslamicStoriesCatalog._(
      map['attribution'] as String? ?? '',
      stories,
    );
  }
}
