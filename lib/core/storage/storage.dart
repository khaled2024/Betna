import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Every value is stored as a JSON string, so no Hive type adapters are needed.
class Storage {
  Storage._();

  static Box<String>? _box;

  static bool get isReady => _box != null;

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<String>('home');
  }

  static Future<void> initForTest(String path) async {
    Hive.init(path);
    _box = await Hive.openBox<String>('home_test');
  }

  static dynamic read(String key) {
    final raw = _box?.get(key);
    return raw == null ? null : jsonDecode(raw);
  }

  static Future<void> write(String key, Object? value) async {
    final box = _box;
    if (box == null) {
      throw StateError('Storage.init() must run before write');
    }
    await box.put(key, jsonEncode(value));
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
  static const duaProgress = 'dua_progress';
  static const duaVoices = 'dua_voices';
  static const biometricUnlock = 'biometric_unlock';
}
