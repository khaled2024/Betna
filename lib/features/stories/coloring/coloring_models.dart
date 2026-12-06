import 'dart:ui' show Color, Offset;

/// One free-hand stroke drawn on top of the tap-to-fill coloring.
class ColoringStroke {
  const ColoringStroke({required this.color, required this.width, required this.points});

  final int color; // ARGB
  final double width; // in plate pixels
  final List<Offset> points;

  Map<String, dynamic> toJson() => {
        'color': color,
        'width': width,
        'points': [
          for (final p in points) [p.dx, p.dy],
        ],
      };

  factory ColoringStroke.fromJson(Map<String, dynamic> j) => ColoringStroke(
        color: (j['color'] as num?)?.toInt() ?? 0xFF000000,
        width: (j['width'] as num?)?.toDouble() ?? 4,
        points: [
          for (final p in (j['points'] as List? ?? const []))
            Offset(((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()),
        ],
      );
}

/// Serializable snapshot of a coloring canvas.
class ColoringArt {
  const ColoringArt({
    required this.width,
    required this.height,
    required this.paint,
    this.strokes = const [],
  });

  final int width;
  final int height;

  /// ARGB per pixel for the tap-to-fill layer; 0 = transparent. Length width*height.
  final List<int> paint;

  /// Free-hand strokes drawn on top.
  final List<ColoringStroke> strokes;

  bool get isEmpty =>
      !paint.any((v) => v != 0) && strokes.every((s) => s.points.isEmpty);

  ColoringArt copyWith({List<int>? paint, List<ColoringStroke>? strokes}) =>
      ColoringArt(
        width: width,
        height: height,
        paint: paint ?? this.paint,
        strokes: strokes ?? this.strokes,
      );

  Map<String, dynamic> toJson() => {
        'w': width,
        'h': height,
        'p': paint,
        'strokes': [for (final s in strokes) s.toJson()],
      };

  factory ColoringArt.fromJson(Map<String, dynamic> j) => ColoringArt(
        width: (j['w'] as num?)?.toInt() ?? 0,
        height: (j['h'] as num?)?.toInt() ?? 0,
        paint: [for (final v in (j['p'] as List? ?? const [])) (v as num).toInt()],
        strokes: [
          for (final s in (j['strokes'] as List? ?? const []))
            ColoringStroke.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
      );
}

/// A named saved version of a coloring ("not just last edit").
class ColoringVersion {
  const ColoringVersion({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.art,
  });

  final String id;
  final String name;
  final int createdAt; // epoch ms
  final ColoringArt art;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt,
        'art': art.toJson(),
      };

  factory ColoringVersion.fromJson(Map<String, dynamic> j) => ColoringVersion(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '',
        createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
        art: ColoringArt.fromJson(Map<String, dynamic>.from(j['art'] as Map? ?? const {})),
      );
}

/// A coloring entry in the gallery: last edit + saved versions.
class ColoringEntry {
  const ColoringEntry({
    required this.key,
    required this.title,
    this.storyId,
    this.updatedAt = 0,
    this.lastEdit,
    this.versions = const [],
  });

  final String key;
  final String title;
  final String? storyId;
  final int updatedAt; // epoch ms
  final ColoringArt? lastEdit;
  final List<ColoringVersion> versions;

  Map<String, dynamic> toJson() => {
        'key': key,
        'title': title,
        'storyId': storyId,
        'updatedAt': updatedAt,
        'lastEdit': lastEdit?.toJson(),
        'versions': [for (final v in versions) v.toJson()],
      };

  factory ColoringEntry.fromJson(Map<String, dynamic> j) => ColoringEntry(
        key: j['key'] as String? ?? '',
        title: j['title'] as String? ?? '',
        storyId: j['storyId'] as String?,
        updatedAt: (j['updatedAt'] as num?)?.toInt() ?? 0,
        lastEdit: j['lastEdit'] == null
            ? null
            : ColoringArt.fromJson(Map<String, dynamic>.from(j['lastEdit'] as Map)),
        versions: [
          for (final v in (j['versions'] as List? ?? const []))
            ColoringVersion.fromJson(Map<String, dynamic>.from(v as Map)),
        ],
      );
}

/// A named set of colors.
class ColorPalette {
  const ColorPalette({required this.id, required this.name, required this.colors, this.colorBlindSafe = false});

  final String id;
  final String name;
  final List<Color> colors;
  final bool colorBlindSafe;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colors': [for (final c in colors) c.toARGB32()],
        'colorBlindSafe': colorBlindSafe,
      };

  factory ColorPalette.fromJson(Map<String, dynamic> j) => ColorPalette(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '',
        colors: [for (final v in (j['colors'] as List? ?? const [])) Color((v as num).toInt())],
        colorBlindSafe: j['colorBlindSafe'] as bool? ?? false,
      );
}
