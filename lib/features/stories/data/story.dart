/// How much spoken text a new bedtime story should have.
enum StoryLength { small, big }

class BedtimeStory {
  const BedtimeStory({
    required this.id,
    required this.title,
    required this.emoji,
    required this.paragraphs,
    this.visuals = const [],
    this.cast = '',
    this.coverVisual = '',
    this.closingVisual = '',
    this.moral = '',
    this.heroLabel = '',
    required this.createdAt,
  });

  final String id;
  final String title;
  final String emoji;
  final List<String> paragraphs;

  /// Detailed English scene cues for cartoon magazine art (one per paragraph).
  final List<String> visuals;

  /// Shared character/setting lock so every page looks like the same story.
  final String cast;

  /// Cover illustration cue in English.
  final String coverVisual;

  /// Closing/moral page cue in English.
  final String closingVisual;
  final String moral;

  /// Optional display label of the hero child(ren) starring in this story.
  final String heroLabel;
  final DateTime createdAt;

  String get fullText => [
    for (final p in paragraphs) p,
    if (moral.trim().isNotEmpty) 'العبرة: $moral',
  ].join('\n\n');

  String visualFor(int index) {
    if (index < 0 || paragraphs.isEmpty) return '';
    if (index < visuals.length && visuals[index].trim().isNotEmpty) {
      return visuals[index].trim();
    }
    return paragraphs[index.clamp(0, paragraphs.length - 1)];
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'emoji': emoji,
    'paragraphs': paragraphs,
    'visuals': visuals,
    'cast': cast,
    'coverVisual': coverVisual,
    'closingVisual': closingVisual,
    'moral': moral,
    if (heroLabel.isNotEmpty) 'heroLabel': heroLabel,
    'createdAt': createdAt.toIso8601String(),
  };

  factory BedtimeStory.fromJson(Map<String, dynamic> j) => BedtimeStory(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    emoji: j['emoji'] as String? ?? '🌙',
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
    heroLabel: j['heroLabel'] as String? ?? '',
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}
