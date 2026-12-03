import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/storage.dart';
import 'bundled_api_keys.dart';

/// Resolution order: Settings text → `--dart-define` → [BundledApiKeys].
class ApiKeys {
  const ApiKeys({
    this.youtube = '',
    this.groq = '',
    this.gemini = '',
    this.cloudflareAccountId = '',
    this.cloudflareToken = '',
  });

  static const _youtubeDefine = String.fromEnvironment('YOUTUBE_API_KEY');
  static const _groqDefine = String.fromEnvironment('GROQ_API_KEY');
  static const _geminiDefine = String.fromEnvironment('GEMINI_API_KEY');
  static const _cfAccountDefine = String.fromEnvironment(
    'CLOUDFLARE_ACCOUNT_ID',
  );
  static const _cfTokenDefine = String.fromEnvironment('CLOUDFLARE_API_TOKEN');

  final String youtube;
  final String groq;
  final String gemini;
  final String cloudflareAccountId;
  final String cloudflareToken;

  static String _pick(String typed, String define, String bundled) {
    if (typed.isNotEmpty) return typed;
    if (define.isNotEmpty) return define;
    return bundled;
  }

  String get youtubeKey =>
      _pick(youtube, _youtubeDefine, BundledApiKeys.youtube);
  String get groqKey => _pick(groq, _groqDefine, BundledApiKeys.groq);
  String get geminiKey => _pick(gemini, _geminiDefine, BundledApiKeys.gemini);
  String get cloudflareAccountKey => _pick(
    cloudflareAccountId,
    _cfAccountDefine,
    BundledApiKeys.cloudflareAccountId,
  );
  String get cloudflareTokenKey =>
      _pick(cloudflareToken, _cfTokenDefine, BundledApiKeys.cloudflareToken);

  bool get hasYoutube => youtubeKey.isNotEmpty;
  bool get hasGroq => groqKey.isNotEmpty;
  bool get hasGemini => geminiKey.isNotEmpty;
  bool get hasCloudflare =>
      cloudflareAccountKey.isNotEmpty && cloudflareTokenKey.isNotEmpty;

  /// Magazine cartoons use Cloudflare Flux, then Pollinations if that day is full.
  bool get hasMagazineArt => hasCloudflare;

  /// Egyptian realistic bedtime voice needs Gemini.
  bool get hasEgyptianVoice => hasGemini;

  Map<String, dynamic> toJson() => {
    'youtube': youtube,
    'groq': groq,
    'gemini': gemini,
    'cloudflareAccountId': cloudflareAccountId,
    'cloudflareToken': cloudflareToken,
  };

  factory ApiKeys.fromJson(Map<String, dynamic> j) => ApiKeys(
    youtube: j['youtube'] as String? ?? '',
    groq: j['groq'] as String? ?? '',
    gemini: j['gemini'] as String? ?? '',
    cloudflareAccountId: j['cloudflareAccountId'] as String? ?? '',
    cloudflareToken: j['cloudflareToken'] as String? ?? '',
  );
}

final apiKeysProvider = NotifierProvider<ApiKeysNotifier, ApiKeys>(
  ApiKeysNotifier.new,
);

class ApiKeysNotifier extends Notifier<ApiKeys> {
  @override
  ApiKeys build() {
    final raw = Storage.read(StorageKeys.apiKeys) as Map?;
    return raw == null
        ? const ApiKeys()
        : ApiKeys.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> save({
    required String youtube,
    required String groq,
    required String gemini,
    required String cloudflareAccountId,
    required String cloudflareToken,
  }) {
    state = ApiKeys(
      youtube: youtube.trim(),
      groq: groq.trim(),
      gemini: gemini.trim(),
      cloudflareAccountId: cloudflareAccountId.trim(),
      cloudflareToken: cloudflareToken.trim(),
    );
    return Storage.write(StorageKeys.apiKeys, state.toJson());
  }
}

/// Error shown to the user as-is, already in Arabic.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.missingKey = false,
    this.rateLimited = false,
  });

  final String message;
  final bool missingKey;
  final bool rateLimited;

  @override
  String toString() => message;
}
