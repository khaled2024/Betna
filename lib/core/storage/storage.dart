import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Every value is stored as a JSON string, so no Hive type adapters are needed.
class Storage {
  Storage._();

  static Box<String>? _box;
  static final Map<String, Object?> _decodedCache = {};

  static bool get isReady => _box != null;

  static Future<void> init() async {
    await Hive.initFlutter();
    _decodedCache.clear();
    _box = await Hive.openBox<String>('home');
  }

  static Future<void> initForTest(String path) async {
    Hive.init(path);
    _decodedCache.clear();
    _box = await Hive.openBox<String>('home_test');
  }

  static dynamic read(String key) {
    if (_decodedCache.containsKey(key)) return _decodedCache[key];
    final raw = _box?.get(key);
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    _decodedCache[key] = decoded;
    return decoded;
  }

  static Future<void> write(String key, Object? value) async {
    final box = _box;
    if (box == null) {
      throw StateError('Storage.init() must run before write');
    }
    final encoded = jsonEncode(value);
    _decodedCache.remove(key);
    await box.put(key, encoded);
  }
}

abstract final class StorageKeys {
  static const profiles = 'profiles';
  static const meals = 'meals';
  static const mealDays = 'meal_days';
  static const weekPlans = 'week_plans';
  static const shopping = 'shopping';
  static const kidVideos = 'kid_videos';
  static const kidSettings = 'kid_settings';
  static const watchUsage = 'watch_usage';
  static const kidStats = 'kid_stats';
  static const kidGames = 'kid_games';
  static const apiKeys = 'api_keys';
  static const appPersona = 'app_persona';
  static const appLanguage = 'app_language';
  static const appThemeMode = 'app_theme_mode';
  static const splashSoundEnabled = 'splash_sound_enabled';
  static const gameSfxEnabled = 'game_sfx_enabled';
  static const stars = 'stars';
  static const budget = 'budget';
  static const notes = 'notes';
  static const health = 'health';
  static const youtubeSearchCache = 'youtube_search_cache';
  static const pantry = 'pantry';
  static const downloads = 'downloads';
  static const stories = 'stories';
  static const storyVoice = 'story_voice';
  static const storyLength = 'story_length';
  static const storyAudioIndex = 'story_audio_index';
  static const storyMagazineIndex = 'story_magazine_index';
  static const assistantChat = 'assistant_chat';
  static const thumbMisses = 'thumb_misses';
  static const prophetStoryStars = 'prophetStoryStars';
  static const lunchFavorites = 'lunch_favorites';
  static const lunchDays = 'lunch_days';
  static const parentStoryVoices = 'parent_story_voices';
  static const kidPet = 'kid_pet';
  static const scavengerScore = 'scavenger_score';
  static const kidArt = 'kid_art';
  static const jigsawStars = 'jigsaw_stars';
  static const duaProgress = 'dua_progress';
  static const duaVoices = 'dua_voices';
  static const biometricUnlock = 'biometric_unlock';
  static const wuduProgress = 'wudu_progress';
  static const wuduVoices = 'wudu_voices';
  static const onboardingDone = 'onboarding_done';
  static const spotlightProfilesDone = 'spotlight_profiles_done';
  static const spotlightMomDone = 'spotlight_mom_done';
  static const momTasks = 'mom_tasks';
}
