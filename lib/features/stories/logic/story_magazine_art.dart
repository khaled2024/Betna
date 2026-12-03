import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../../core/api/api_keys.dart';
import '../../../core/api/groq.dart';
import '../data/story.dart';

/// English-only illustration brief so Flux never sees Arabic (which becomes broken text).
class MagazineArtBrief {
  const MagazineArtBrief({
    required this.cast,
    required this.cover,
    required this.pages,
    required this.closing,
  });

  final String cast;
  final String cover;
  final List<String> pages;
  final String closing;

  String sceneFor(int index, int total) {
    final castLine = cast.trim().isEmpty
        ? 'Keep the same main characters and outfits on every page.'
        : 'Same characters every page: ${cast.trim()}.';
    if (index == 0) {
      return '$castLine Cover illustration. ${cover.trim()}';
    }
    final paraIndex = index - 1;
    if (paraIndex < pages.length) {
      return '$castLine Interior page ${paraIndex + 1}. ${pages[paraIndex].trim()}';
    }
    return '$castLine Final closing page. ${closing.trim()}';
  }

  Map<String, dynamic> toJson() => {
    'cast': cast,
    'cover': cover,
    'pages': pages,
    'closing': closing,
  };

  factory MagazineArtBrief.fromJson(Map<String, dynamic> j) => MagazineArtBrief(
    cast: j['cast'] as String? ?? '',
    cover: j['cover'] as String? ?? '',
    pages: [
      for (final p in j['pages'] as List? ?? const [])
        if (p.toString().trim().isNotEmpty) p.toString().trim(),
    ],
    closing: j['closing'] as String? ?? '',
  );
}

final _arabic = RegExp(r'[\u0600-\u06FF]');

bool _hasArabic(String s) => _arabic.hasMatch(s);

String _englishOnly(String s) {
  final cleaned = s
      .replaceAll(_arabic, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return cleaned;
}

/// Builds (or loads) a detailed English art brief that matches the story.
Future<MagazineArtBrief> loadOrBuildMagazineArtBrief({
  required BedtimeStory story,
  required String fingerprint,
  required String groqKey,
  http.Client? client,
}) async {
  final root = Directory(
    '${(await getApplicationDocumentsDirectory()).path}/story_magazine/${story.id}/$fingerprint',
  );
  if (!root.existsSync()) await root.create(recursive: true);
  final file = File('${root.path}/art_brief.json');
  if (file.existsSync()) {
    try {
      final brief = MagazineArtBrief.fromJson(
        Map<String, dynamic>.from(jsonDecode(await file.readAsString()) as Map),
      );
      if (brief.pages.length == story.paragraphs.length &&
          brief.cover.trim().isNotEmpty &&
          !_hasArabic(brief.cover) &&
          !_hasArabic(brief.cast) &&
          brief.pages.every((p) => p.isNotEmpty && !_hasArabic(p))) {
        return brief;
      }
    } catch (_) {}
  }

  if (groqKey.trim().isEmpty) throw missingGroqKey;

  // Prefer story-provided English fields when complete.
  final localPages = [
    for (var i = 0; i < story.paragraphs.length; i++) story.visualFor(i),
  ];
  final localOk =
      story.cast.trim().isNotEmpty &&
      !_hasArabic(story.cast) &&
      story.coverVisual.trim().isNotEmpty &&
      !_hasArabic(story.coverVisual) &&
      localPages.length == story.paragraphs.length &&
      localPages.every((p) => p.trim().isNotEmpty && !_hasArabic(p));
  if (localOk) {
    final brief = MagazineArtBrief(
      cast: story.cast.trim(),
      cover: story.coverVisual.trim(),
      pages: [for (final p in localPages) p.trim()],
      closing: story.closingVisual.trim().isNotEmpty
          ? story.closingVisual.trim()
          : 'The same characters hug happily at bedtime, peaceful soft ending, no text.',
    );
    await file.writeAsString(jsonEncode(brief.toJson()));
    return brief;
  }

  const system =
      'You create ENGLISH-ONLY illustration briefs for a children\'s bedtime magazine. '
      'Output JSON only. Never use Arabic script anywhere. '
      'Every page must clearly show the REAL subjects of the story (if the story is about a black duck, draw that black duck; do not invent unrelated boys/cats). '
      'cast = reusable character lock (names, species, colors, clothes). '
      'cover = one vivid cover scene with those characters. '
      'pages = one vivid scene per story paragraph, same cast, matching that paragraph\'s action. '
      'closing = warm ending with the same cast. '
      'No text, letters, signs, books, captions, or calligraphy in any scene description. '
      'JSON shape: {"cast":"...","cover":"...","pages":["..."],"closing":"..."}';

  final user = StringBuffer()
    ..writeln('Story title: ${story.title}')
    ..writeln('Emoji: ${story.emoji}')
    ..writeln('Paragraphs (translate meaning into English scenes, do not copy Arabic):');
  for (var i = 0; i < story.paragraphs.length; i++) {
    user.writeln('${i + 1}) ${story.paragraphs[i]}');
  }
  if (story.moral.trim().isNotEmpty) {
    user.writeln('Moral meaning (English scene mood only, no words on image): ${story.moral}');
  }
  user.writeln('Return exactly ${story.paragraphs.length} pages.');

  final decoded = await groqJson(
    apiKey: groqKey,
    system: system,
    user: user.toString(),
    temperature: 0.4,
    client: client,
  );

  try {
    final map = Map<String, dynamic>.from(decoded as Map);
    final pages = [
      for (final p in map['pages'] as List? ?? const [])
        if (_englishOnly(p.toString()).isNotEmpty) _englishOnly(p.toString()),
    ];
    if (pages.length != story.paragraphs.length) throw const FormatException();
    final brief = MagazineArtBrief(
      cast: _englishOnly(map['cast'] as String? ?? ''),
      cover: _englishOnly(map['cover'] as String? ?? ''),
      pages: pages,
      closing: _englishOnly(
        map['closing'] as String? ??
            'Same story characters resting happily together at bedtime, soft peaceful ending.',
      ),
    );
    if (brief.cast.isEmpty || brief.cover.isEmpty) throw const FormatException();
    await file.writeAsString(jsonEncode(brief.toJson()));
    return brief;
  } catch (_) {
    throw const ApiException('مقدرناش نجهّز وصف صور المجلة، جربي تاني');
  }
}
