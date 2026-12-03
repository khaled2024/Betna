import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/api/cloudflare_image.dart';
import '../../../core/storage/storage.dart';
import '../data/story.dart';
import 'story_magazine_art.dart';

/// Durable cartoon magazine pages. First open spends tokens; later opens are offline.
/// Partial pages are kept so a rate-limit retry continues instead of redrawing from zero.
class StoryMagazineCache {
  StoryMagazineCache._();

  static Future<Directory> _root() async {
    final dir = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/story_magazine',
    );
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  static String fingerprint(BedtimeStory story) {
    final payload = [
      story.title,
      story.cast,
      story.coverVisual,
      story.closingVisual,
      ...story.paragraphs,
      ...story.visuals,
      story.moral,
      'v3-en-only',
    ].join('|');
    return sha1.convert(utf8.encode(payload)).toString().substring(0, 16);
  }

  static Map<String, dynamic> _index() {
    final raw =
        Storage.read(StorageKeys.storyMagazineIndex) as Map? ?? const {};
    return Map<String, dynamic>.from(raw);
  }

  static Future<void> _writeIndex(Map<String, dynamic> index) =>
      Storage.write(StorageKeys.storyMagazineIndex, index);

  static bool isReady(String storyId) {
    final entry = _index()[storyId];
    return entry is Map && entry['ready'] == true;
  }

  static String bundledPageAsset(String storyId, int index) =>
      'assets/islamic_stories/magazines/$storyId/${index.toString().padLeft(3, '0')}.jpg';

  /// True when magazine JPEGs ship inside the APK under assets.
  static Future<bool> hasBundledAssets(String storyId) async {
    try {
      final data = await rootBundle.load(bundledPageAsset(storyId, 0));
      return data.lengthInBytes >= 800;
    } catch (_) {
      return false;
    }
  }

  /// Shipped pages in order. Stops at the first missing page and never draws new ones.
  static Future<List<String>> bundledAssetPaths(BedtimeStory story) async {
    final paths = <String>[];
    for (var i = 0; i < pageCount(story); i++) {
      final asset = bundledPageAsset(story.id, i);
      try {
        final data = await rootBundle.load(asset);
        if (data.lengthInBytes < 800) break;
        paths.add(asset);
      } catch (_) {
        break;
      }
    }
    return paths;
  }

  /// Copies bundled magazine pages into the durable cache folder.
  static Future<List<File>?> seedFromBundledAssets(BedtimeStory story) async {
    final total = pageCount(story);
    final fp = fingerprint(story);
    final dir = await _dir(story.id, fp);
    final files = <File>[];
    for (var i = 0; i < total; i++) {
      final asset =
          'assets/islamic_stories/magazines/${story.id}/${i.toString().padLeft(3, '0')}.jpg';
      try {
        final data = await rootBundle.load(asset);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        if (bytes.length < 800) return null;
        final file = _pageFile(dir, i);
        await file.writeAsBytes(bytes, flush: true);
        files.add(file);
      } catch (_) {
        return null;
      }
    }
    await File('${dir.path}/ready.json').writeAsString(
      jsonEncode({
        'fingerprint': fp,
        'files': files.length,
        'bundled': true,
        'at': DateTime.now().toIso8601String(),
      }),
    );
    final index = _index();
    index[story.id] = {
      'ready': true,
      'fingerprint': fp,
      'files': files.length,
      'bundled': true,
    };
    await _writeIndex(index);
    return files;
  }

  /// Cover image for list previews when the magazine is cached.
  static Future<File?> coverFile(String storyId) async {
    final entry = _index()[storyId];
    if (entry is! Map || entry['ready'] != true) return null;
    final fp = entry['fingerprint'] as String?;
    if (fp == null || fp.isEmpty) return null;
    final file = File('${(await _root()).path}/$storyId/$fp/000.jpg');
    if (!file.existsSync() || file.lengthSync() < 800) return null;
    return file;
  }

  static Future<void> clearStory(String storyId) async {
    final root = await _root();
    final dir = Directory('${root.path}/$storyId');
    if (dir.existsSync()) await dir.delete(recursive: true);
    final index = _index()..remove(storyId);
    await _writeIndex(index);
  }

  static Future<Directory> _dir(String storyId, String fp) async {
    final root = await _root();
    final dir = Directory('${root.path}/$storyId/$fp');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  static File _pageFile(Directory dir, int index) =>
      File('${dir.path}/${index.toString().padLeft(3, '0')}.jpg');

  /// Cover + one page per paragraph (+ moral page when present).
  static int pageCount(BedtimeStory story) =>
      1 + story.paragraphs.length + (story.moral.trim().isEmpty ? 0 : 1);

  static Future<List<File>?> cachedPages(BedtimeStory story) async {
    final fp = fingerprint(story);
    final dir = await _dir(story.id, fp);
    final marker = File('${dir.path}/ready.json');
    if (!marker.existsSync()) return null;
    try {
      final meta =
          jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
      if (meta['fingerprint'] != fp) return null;
      final count = meta['files'] as int? ?? 0;
      if (count != pageCount(story)) return null;
      final files = <File>[];
      for (var i = 0; i < count; i++) {
        final file = _pageFile(dir, i);
        if (!file.existsSync() || file.lengthSync() < 800) return null;
        files.add(file);
      }
      final index = _index();
      index[story.id] = {
        'ready': true,
        'fingerprint': fp,
        'files': files.length,
      };
      await _writeIndex(index);
      return files;
    } catch (_) {
      return null;
    }
  }

  /// How many page files already exist for a resume.
  static Future<int> savedCount(BedtimeStory story) async {
    final fp = fingerprint(story);
    final dir = await _dir(story.id, fp);
    var n = 0;
    for (var i = 0; i < pageCount(story); i++) {
      final file = _pageFile(dir, i);
      if (file.existsSync() && file.lengthSync() >= 800) {
        n++;
      } else {
        break;
      }
    }
    return n;
  }

  static bool _hasReadyArtBrief(BedtimeStory story) =>
      story.cast.trim().isNotEmpty &&
      story.coverVisual.trim().isNotEmpty &&
      story.visuals.length == story.paragraphs.length;

  static Future<List<File>> loadOrBuild({
    required BedtimeStory story,
    required String cloudflareAccountId,
    required String cloudflareToken,
    required String groqKey,
    void Function(String status)? onStatus,
    void Function(int done, int total)? onProgress,
  }) async {
    final cached = await cachedPages(story);
    if (cached != null) {
      onStatus?.call('المجلة جاهزة من الكاش');
      return cached;
    }

    final bundled = await seedFromBundledAssets(story);
    if (bundled != null) {
      onStatus?.call('المجلة جاهزة من التطبيق');
      return bundled;
    }

    final total = pageCount(story);
    final fp = fingerprint(story);
    final dir = await _dir(story.id, fp);
    final files = <File>[];

    late final MagazineArtBrief brief;
    if (_hasReadyArtBrief(story)) {
      onStatus?.call('بجهّز المشاهد الجاهزة...');
      brief = MagazineArtBrief(
        cast: story.cast,
        cover: story.coverVisual,
        pages: story.visuals,
        closing: story.closingVisual.trim().isEmpty
            ? 'Same story characters resting peacefully, soft hopeful ending, no faces, no text.'
            : story.closingVisual,
      );
    } else {
      onStatus?.call('بجهّز وصف المشاهد من الحدوتة...');
      brief = await loadOrBuildMagazineArtBrief(
        story: story,
        fingerprint: fp,
        groqKey: groqKey,
      );
    }

    // Resume: keep consecutive pages already drawn.
    for (var i = 0; i < total; i++) {
      final file = _pageFile(dir, i);
      if (file.existsSync() && file.lengthSync() >= 800) {
        files.add(file);
      } else {
        if (file.existsSync()) await file.delete();
        break;
      }
    }

    if (files.isNotEmpty) {
      onStatus?.call('كمّلت ${files.length} من $total، بكمّل الباقي...');
    }

    for (var index = files.length; index < total; index++) {
      onStatus?.call('برسم صفحة ${index + 1} من $total...');
      onProgress?.call(index, total);
      final bytes = await generateCartoonImage(
        scene: brief.sceneFor(index, total),
        cloudflareAccountId: cloudflareAccountId,
        cloudflareToken: cloudflareToken,
      );
      final file = _pageFile(dir, index);
      await file.writeAsBytes(bytes, flush: true);
      files.add(file);
      onProgress?.call(index + 1, total);
      if (index < total - 1) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }

    await File('${dir.path}/ready.json').writeAsString(
      jsonEncode({
        'fingerprint': fp,
        'files': files.length,
        'at': DateTime.now().toIso8601String(),
      }),
    );
    final index = _index();
    index[story.id] = {'ready': true, 'fingerprint': fp, 'files': files.length};
    await _writeIndex(index);
    onStatus?.call('المجلة اتخزنت، المرة الجاية من غير توكنات');
    return files;
  }
}
