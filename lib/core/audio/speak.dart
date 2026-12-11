import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import '../api/api_keys.dart';
import '../../features/settings/logic/app_copy.dart';
import '../../features/stories/logic/story_audio_cache.dart';

export '../../features/stories/logic/story_audio_cache.dart'
    show StoryVoiceDialect;

enum SpeakMode { egyptian, saudi, system }

/// Prefers the chosen dialect, then optionally falls back, then the phone voice.
class ArabicSpeaker {
  ArabicSpeaker();

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
  Completer<void>? _clipDone;
  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<Duration>? _positionSub;
  bool _systemReady = false;
  bool speaking = false;
  SpeakMode lastMode = SpeakMode.system;
  Object? lastError;
  var _token = 0;

  Future<void> _prepareSystem() async {
    if (_systemReady) return;
    if (Platform.isIOS) {
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        IosTextToSpeechAudioCategoryOptions.allowBluetooth,
      ]);
    }
    await _tts.awaitSpeakCompletion(true);
    for (final lang in const ['ar-EG', 'ar-SA', 'ar']) {
      final ok = await _tts.isLanguageAvailable(lang);
      if (ok == true) {
        await _tts.setLanguage(lang);
        _systemReady = true;
        break;
      }
    }
    if (!_systemReady) {
      final voices = await _tts.getVoices;
      if (voices is List) {
        for (final voice in voices) {
          if (voice is! Map) continue;
          final locale = '${voice['locale'] ?? ''}'.toLowerCase();
          if (locale.startsWith('ar')) {
            await _tts.setVoice({
              'name': '${voice['name']}',
              'locale': '${voice['locale']}',
            });
            _systemReady = true;
            break;
          }
        }
      }
    }
    await _tts.setSpeechRate(Platform.isIOS ? 0.46 : 0.42);
    await _tts.setVolume(1);
    await _tts.setPitch(1.0);
  }

  /// Speaks [text] directly using the device's built-in offline Egyptian Arabic
  /// (`ar-EG` -> `ar` -> `ar-SA`) voice — never calls any AI API.
  Future<bool> speakOfflineFusha(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    final token = ++_token;
    lastError = null;
    await stop(advanceToken: false);
    if (token != _token) return false;

    if (Platform.isIOS) {
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        IosTextToSpeechAudioCategoryOptions.allowBluetooth,
      ]);
    }
    await _tts.awaitSpeakCompletion(true);
    var ready = false;
    for (final lang in const ['ar-EG', 'ar', 'ar-SA']) {
      final ok = await _tts.isLanguageAvailable(lang);
      if (ok == true) {
        await _tts.setLanguage(lang);
        ready = true;
        break;
      }
    }
    if (!ready) {
      await _prepareSystem();
      ready = _systemReady;
    }
    if (!ready || token != _token) return false;
    await _tts.setSpeechRate(Platform.isIOS ? 0.46 : 0.43);
    await _tts.setVolume(1);
    await _tts.setPitch(1.04);
    speaking = true;
    lastMode = SpeakMode.system;
    await _tts.speak(trimmed);
    speaking = false;
    return token == _token;
  }

  Future<bool> speak(
    String text, {
    String? geminiKey,
    String? groqKey,
    String? cacheKey,
    StoryVoiceDialect dialect = StoryVoiceDialect.egyptian,
    bool allowSystemFallback = false,
    void Function(String status)? onPreparing,
    void Function(int clipIndex, int clipCount)? onClip,

    /// 0.0 → 1.0 through the whole narration (clip + position inside clip).
    void Function(double progress)? onProgress,

    /// Absolute start in the narration (0.0 → 1.0). Reuses cache; seeks only.
    double Function()? startProgressOf,
    int Function(int clipCount)? startClipOf,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    final token = ++_token;
    lastError = null;
    await stop(advanceToken: false);
    if (token != _token) return false;

    final gemini = geminiKey?.trim() ?? '';
    final groq = groqKey?.trim() ?? '';
    final id = cacheKey ?? '';

    Future<bool> playDialect(StoryVoiceDialect chosen) async {
      if (id.isEmpty) {
        lastError = const ApiException('مفيش حدوتة تتقرأ');
        return false;
      }
      final apiKey = chosen == StoryVoiceDialect.egyptian ? gemini : groq;
      final cached = await StoryAudioCache.cachedFiles(
        storyId: id,
        text: trimmed,
        dialect: chosen,
      );
      if (cached == null && apiKey.isEmpty) {
        final copy = currentAppCopy();
        lastError = ApiException(
          chosen == StoryVoiceDialect.egyptian
              ? copy.needGeminiKeySpeak
              : copy.needGroqKeySpeak,
          missingKey: true,
        );
        return false;
      }
      final copy = currentAppCopy();
      return _playFiles(
        token: token,
        mode: chosen == StoryVoiceDialect.egyptian
            ? SpeakMode.egyptian
            : SpeakMode.saudi,
        preparing: cached != null
            ? copy.readingFromCache
            : chosen == StoryVoiceDialect.egyptian
            ? copy.preparingEgyptianVoice
            : copy.preparingSaudiVoice,
        onPreparing: onPreparing,
        onClip: onClip,
        onProgress: onProgress,
        startProgressOf: startProgressOf,
        startClipOf: startClipOf,
        load: () => StoryAudioCache.loadOrBuild(
          storyId: id,
          text: trimmed,
          dialect: chosen,
          apiKey: apiKey,
          onStatus: onPreparing,
          onProgress: (done, total) {
            onPreparing?.call(
              done >= total
                  ? 'الصوت جاهز...'
                  : 'بتحمل الصوت ${done + 1} من $total...',
            );
          },
        ),
      );
    }

    if (await playDialect(dialect)) return true;
    if (!allowSystemFallback) {
      onPreparing?.call('');
      return false;
    }
    onPreparing?.call(currentAppCopy().willReadPhoneVoice);

    await _prepareSystem();
    if (!_systemReady) {
      lastError ??= const ApiException('مفيش صوت عربي على الموبايل');
      return false;
    }
    if (token != _token) return false;
    speaking = true;
    lastMode = SpeakMode.system;
    await _tts.speak(trimmed);
    speaking = false;
    return token == _token;
  }

  Future<bool> _playFiles({
    required int token,
    required SpeakMode mode,
    required String preparing,
    required void Function(String status)? onPreparing,
    void Function(int clipIndex, int clipCount)? onClip,
    void Function(double progress)? onProgress,
    double Function()? startProgressOf,
    int Function(int clipCount)? startClipOf,
    required Future<List<File>> Function() load,
  }) async {
    try {
      speaking = true;
      lastMode = mode;
      onPreparing?.call(preparing);
      final files = await load();
      if (token != _token) return false;
      if (files.isEmpty) throw const ApiException('مفيش نص يتقري');

      await _playerSub?.cancel();
      await _positionSub?.cancel();
      _playerSub = _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          final done = _clipDone;
          if (done != null && !done.isCompleted) done.complete();
        }
      });

      final count = files.length;
      var startProgress = (startProgressOf?.call() ?? 0.0).clamp(0.0, 0.999);
      if (startProgressOf == null && startClipOf != null) {
        startProgress = (startClipOf(count) / count).clamp(0.0, 0.999);
      }
      final start = (startProgress * count).floor().clamp(0, count - 1);
      final seekInFirst = ((startProgress * count) - start).clamp(0.0, 0.999);

      for (var i = start; i < count; i++) {
        if (token != _token) return false;
        onClip?.call(i, count);
        onPreparing?.call(currentAppCopy().readingClip(i + 1, count));
        _clipDone = Completer<void>();
        await _player.setFilePath(files[i].path);
        await _player.setVolume(1);

        final duration = _player.duration;
        if (i == start &&
            seekInFirst > 0 &&
            duration != null &&
            duration > Duration.zero) {
          await _player.seek(
            Duration(
              milliseconds: (duration.inMilliseconds * seekInFirst).round(),
            ),
          );
        }

        await _positionSub?.cancel();
        _positionSub = _player.positionStream.listen((pos) {
          final dur = _player.duration;
          if (dur == null || dur.inMilliseconds <= 0) {
            onProgress?.call(i / count);
            return;
          }
          final clipFrac = (pos.inMilliseconds / dur.inMilliseconds).clamp(
            0.0,
            1.0,
          );
          onProgress?.call(((i + clipFrac) / count).clamp(0.0, 1.0));
        });

        onProgress?.call((i / count).clamp(0.0, 1.0));
        final gate = _clipDone;
        await _player.play();
        if (gate != null) await gate.future;
        onProgress?.call(((i + 1) / count).clamp(0.0, 1.0));
      }
      await _positionSub?.cancel();
      _positionSub = null;
      speaking = false;
      onPreparing?.call('');
      return token == _token;
    } catch (e, st) {
      debugPrint('Speak $mode failed: $e\n$st');
      final raw = '$e';
      lastError =
          raw.contains('Null check') ||
              raw.contains('null value') ||
              raw.contains('Unexpected null')
          ? null
          : e;
      speaking = false;
      await _positionSub?.cancel();
      _positionSub = null;
      return false;
    }
  }

  Future<void> stop({bool advanceToken = true}) async {
    if (advanceToken) _token++;
    speaking = false;
    final done = _clipDone;
    _clipDone = null;
    if (done != null && !done.isCompleted) done.complete();
    await _positionSub?.cancel();
    _positionSub = null;
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
    await _playerSub?.cancel();
    await _positionSub?.cancel();
    await _player.dispose();
  }
}
