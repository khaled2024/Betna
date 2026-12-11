import '../../../core/storage/storage.dart';
import '../data/coloring_models.dart';

/// Persistent, versioned store for coloring artwork, backed by [Storage].
///
/// Everything is stored locally (offline). Layout:
///   coloring_<key>            -> ColoringEntry JSON (last edit + versions)
///   coloring_index            -> list of keys for the gallery
///   coloring_palettes_custom  -> user-saved custom palettes
abstract final class ColoringStore {
  static const _indexKey = 'coloring_index';
  static const _customPalettesKey = 'coloring_palettes_custom';
  static const _entryPrefix = 'coloring_';

  static String _entryKey(String key) => '$_entryPrefix$key';

  /// Normalize a user/title id into a safe key.
  static String keyFor(String raw) {
    final cleaned = raw.trim().isEmpty ? 'untitled' : raw.trim();
    return cleaned.replaceAll(RegExp(r'\s+'), '_');
  }

  // ---------------------------------------------------------------- entries

  static ColoringEntry? readEntry(String key) {
    try {
      final raw = Storage.read(_entryKey(key));
      if (raw is! Map) return null;
      return ColoringEntry.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeEntry(ColoringEntry entry) async {
    await Storage.write(_entryKey(entry.key), entry.toJson());
    await _touchIndex(entry.key);
  }

  /// Save the current canvas as the "last edit" for [key].
  static Future<void> saveLastEdit(
    String key, {
    required String title,
    String? storyId,
    required ColoringArt art,
  }) async {
    final existing = readEntry(key) ??
        ColoringEntry(key: key, title: title, storyId: storyId);
    await _writeEntry(
      ColoringEntry(
        key: key,
        title: title.isEmpty ? existing.title : title,
        storyId: storyId ?? existing.storyId,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
        lastEdit: art,
        versions: existing.versions,
      ),
    );
  }

  /// Restore the last edit for [key], if it still matches [width]x[height].
  static ColoringArt? restoreLastEdit(String key, int width, int height) {
    final art = readEntry(key)?.lastEdit;
    if (art == null) return null;
    if (art.width != width || art.height != height) return null;
    if (art.paint.length != width * height) return null;
    return art;
  }

  // --------------------------------------------------------------- versions

  /// Add a named version snapshot without overwriting others. Returns its id.
  static Future<String> addVersion(
    String key, {
    required String title,
    String? storyId,
    required String name,
    required ColoringArt art,
  }) async {
    final existing = readEntry(key) ??
        ColoringEntry(key: key, title: title, storyId: storyId);
    final id = 'v${DateTime.now().millisecondsSinceEpoch}';
    final version = ColoringVersion(
      id: id,
      name: name.isEmpty ? 'نسخة ${existing.versions.length + 1}' : name,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      art: art,
    );
    await _writeEntry(
      ColoringEntry(
        key: key,
        title: title.isEmpty ? existing.title : title,
        storyId: storyId ?? existing.storyId,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
        lastEdit: existing.lastEdit,
        versions: [...existing.versions, version],
      ),
    );
    return id;
  }

  static Future<void> deleteVersion(String key, String versionId) async {
    final existing = readEntry(key);
    if (existing == null) return;
    await _writeEntry(
      ColoringEntry(
        key: key,
        title: existing.title,
        storyId: existing.storyId,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
        lastEdit: existing.lastEdit,
        versions: [for (final v in existing.versions) if (v.id != versionId) v],
      ),
    );
  }

  static ColoringVersion? readVersion(String key, String versionId) {
    final existing = readEntry(key);
    if (existing == null) return null;
    for (final v in existing.versions) {
      if (v.id == versionId) return v;
    }
    return null;
  }

  // --------------------------------------------------------------- gallery

  static Future<void> _touchIndex(String key) async {
    final keys = _readIndex();
    if (keys.contains(key)) return;
    keys.add(key);
    await Storage.write(_indexKey, keys);
  }

  static List<String> _readIndex() {
    try {
      final raw = Storage.read(_indexKey);
      if (raw is! List) return [];
      return [for (final k in raw) k.toString()];
    } catch (_) {
      return [];
    }
  }

  /// All saved colorings, newest first. Skips empty/corrupt entries.
  static List<ColoringEntry> listEntries() {
    final keys = _readIndex();
    final entries = <ColoringEntry>[];
    for (final k in keys) {
      final e = readEntry(k);
      if (e == null) continue;
      if ((e.lastEdit?.isEmpty ?? true) && e.versions.isEmpty) continue;
      entries.add(e);
    }
    entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return entries;
  }

  static Future<void> deleteEntry(String key) async {
    try {
      await Storage.write(_entryKey(key), null);
    } catch (_) {}
    final keys = _readIndex()..remove(key);
    await Storage.write(_indexKey, keys);
  }

  // -------------------------------------------------------------- palettes

  static List<ColorPalette> customPalettes() {
    try {
      final raw = Storage.read(_customPalettesKey);
      if (raw is! List) return [];
      return [
        for (final p in raw) ColorPalette.fromJson(Map<String, dynamic>.from(p as Map)),
      ];
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveCustomPalette(ColorPalette palette) async {
    final all = customPalettes();
    final without = [for (final p in all) if (p.id != palette.id) p];
    await Storage.write(_customPalettesKey, [for (final p in [...without, palette]) p.toJson()]);
  }

  static Future<void> deleteCustomPalette(String id) async {
    final all = customPalettes();
    await Storage.write(_customPalettesKey, [for (final p in all) if (p.id != id) p.toJson()]);
  }
}
