import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/api/gemini_tts.dart';
import '../../../core/api/groq_tts.dart';
import '../../../core/storage/storage.dart';
import '../../settings/logic/app_copy.dart';

/// Which realistic dialect to use for bedtime stories.
enum StoryVoiceDialect { egyptian, saudi }

/// Durable story narrations. First read spends tokens; later reads play offline.
class StoryAudioCache {
  StoryAudioCache._();

  static Future<Directory> _root() async {
    final dir = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/story_audio',
    );
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  static String fingerprint({
    required String text,
    required StoryVoiceDialect dialect,
    required String voice,
  }) {
    final payload =
        '${dialect.name}|$voice|${text.replaceAll(RegExp(r'\s+'), ' ').trim()}';
    return sha1.convert(utf8.encode(payload)).toString().substring(0, 16);
  }

  static String _indexId(String storyId, StoryVoiceDialect dialect) =>
      '${storyId}_${dialect.name}';

  static Map<String, dynamic> _index() {
    final raw = Storage.read(StorageKeys.storyAudioIndex) as Map? ?? const {};
    return Map<String, dynamic>.from(raw);
  }

  static Future<void> _writeIndex(Map<String, dynamic> index) =>
      Storage.write(StorageKeys.storyAudioIndex, index);

  static String voiceFor(StoryVoiceDialect dialect) =>
      dialect == StoryVoiceDialect.egyptian ? egyptianStoryVoice : 'noura';

  /// Fast in-memory check used by the stories list.
  static bool isReady(String storyId, StoryVoiceDialect dialect) {
    final entry = _index()[_indexId(storyId, dialect)];
    return entry is Map && entry['ready'] == true;
  }

  static Future<void> markReady({
    required String storyId,
    required StoryVoiceDialect dialect,
    required String fingerprint,
    required int files,
  }) async {
    final index = _index();
    index[_indexId(storyId, dialect)] = {
      'ready': true,
      'fingerprint': fingerprint,
      'files': files,
      'at': DateTime.now().toIso8601String(),
    };
    await _writeIndex(index);
  }

  static Future<void> clearStory(String storyId) async {
    final root = await _root();
    final dir = Directory('${root.path}/$storyId');
    if (dir.existsSync()) await dir.delete(recursive: true);
    final index = _index();
    index.removeWhere((key, _) => key.startsWith('${storyId}_'));
    await _writeIndex(index);
    await clearSpeechCache(storyId);
  }

  static Future<Directory> _dir({
    required String storyId,
    required StoryVoiceDialect dialect,
    required String voice,
    required String fp,
  }) async {
    final root = await _root();
    final dir = Directory('${root.path}/$storyId/${dialect.name}/$voice/$fp');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  /// Returns cached WAV files when complete, otherwise null.
  static Future<List<File>?> cachedFiles({
    required String storyId,
    required String text,
    required StoryVoiceDialect dialect,
  }) async {
    final voice = voiceFor(dialect);
    final fp = fingerprint(text: text, dialect: dialect, voice: voice);
    final dir = await _dir(
      storyId: storyId,
      dialect: dialect,
      voice: voice,
      fp: fp,
    );
    final marker = File('${dir.path}/ready.json');
    if (!marker.existsSync()) return null;
    try {
      final meta =
          jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
      if (meta['fingerprint'] != fp) return null;
      final count = meta['files'] as int? ?? 0;
      if (count <= 0) return null;
      final files = <File>[];
      for (var i = 0; i < count; i++) {
        final file = File('${dir.path}/${i.toString().padLeft(3, '0')}.wav');
        if (!file.existsSync() || file.lengthSync() < 500) return null;
        files.add(file);
      }
      // Refresh the quick index in case it was cleared.
      await markReady(
        storyId: storyId,
        dialect: dialect,
        fingerprint: fp,
        files: files.length,
      );
      return files;
    } catch (_) {
      return null;
    }
  }

  /// Builds missing audio once, then reuses it forever for this text + dialect.
  static Future<List<File>> loadOrBuild({
    required String storyId,
    required String text,
    required StoryVoiceDialect dialect,
    required String apiKey,
    void Function(String status)? onStatus,
    void Function(int done, int total)? onProgress,
  }) async {
    final cached = await cachedFiles(
      storyId: storyId,
      text: text,
      dialect: dialect,
    );
    final copy = currentAppCopy();
    if (cached != null) {
      onStatus?.call(copy.readingFromCache);
      return cached;
    }

    final voice = voiceFor(dialect);
    final fp = fingerprint(text: text, dialect: dialect, voice: voice);
    onStatus?.call(
      dialect == StoryVoiceDialect.egyptian
          ? copy.preparingEgyptianVoice
          : copy.preparingSaudiVoice,
    );

    // Temporary build folder used only while downloading.
    final buildKey = 'build_${storyId}_${dialect.name}';
    final built = dialect == StoryVoiceDialect.egyptian
        ? await synthesizeEgyptianSpeech(
            apiKey: apiKey,
            text: text,
            cacheKey: buildKey,
            voice: voice,
            onProgress: onProgress,
          )
        : await synthesizeArabicSpeech(
            apiKey: apiKey,
            text: text,
            cacheKey: buildKey,
            voice: voice,
            onProgress: onProgress,
          );

    final dir = await _dir(
      storyId: storyId,
      dialect: dialect,
      voice: voice,
      fp: fp,
    );
    final saved = <File>[];
    for (var i = 0; i < built.length; i++) {
      final target = File('${dir.path}/${i.toString().padLeft(3, '0')}.wav');
      await target.writeAsBytes(
        ensureWav(await built[i].readAsBytes()),
        flush: true,
      );
      saved.add(target);
    }
    await File('${dir.path}/ready.json').writeAsString(
      jsonEncode({
        'fingerprint': fp,
        'files': saved.length,
        'dialect': dialect.name,
        'voice': voice,
        'chars': text.length,
        'at': DateTime.now().toIso8601String(),
      }),
    );
    await markReady(
      storyId: storyId,
      dialect: dialect,
      fingerprint: fp,
      files: saved.length,
    );
    await clearSpeechCache(buildKey);
    onStatus?.call('الصوت اتخزن، المرة الجاية من غير توكنات');
    return saved;
  }
}
