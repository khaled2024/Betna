import 'dart:convert';

import 'package:http/http.dart' as http;

import '../api/api_keys.dart';
import '../storage/storage.dart';

class YoutubeResult {
  const YoutubeResult({
    required this.youtubeId,
    required this.title,
    required this.channel,
    required this.thumbnailUrl,
  });

  final String youtubeId;
  final String title;
  final String channel;
  final String thumbnailUrl;
}

class YoutubePage {
  const YoutubePage(this.results, this.nextPageToken, {this.cached = false});

  final List<YoutubeResult> results;
  final String? nextPageToken;
  final bool cached;

  Map<String, dynamic> toJson() => {
    'next': nextPageToken,
    'results': [
      for (final r in results) {'id': r.youtubeId, 'title': r.title, 'channel': r.channel, 'thumb': r.thumbnailUrl},
    ],
  };

  factory YoutubePage.fromJson(Map<String, dynamic> json) {
    final results = <YoutubeResult>[];
    final raw = json['results'];
    if (raw is List) {
      for (final item in raw) {
        if (item is! Map) continue;
        final r = Map<String, dynamic>.from(item);
        final id = r['id'];
        if (id is! String || id.isEmpty) continue;
        results.add(
          YoutubeResult(
            youtubeId: id,
            title: r['title'] as String? ?? '',
            channel: r['channel'] as String? ?? '',
            thumbnailUrl: r['thumb'] as String? ?? '',
          ),
        );
      }
    }
    return YoutubePage(results, json['next'] as String?, cached: true);
  }
}

const _searchFresh = Duration(hours: 24);
const _searchMaxEntries = 60;

/// [searchYoutube] with a local cache: the same search within a day costs no
/// quota, and old results are used when offline or out of quota.
Future<YoutubePage> cachedSearchYoutube({
  required String apiKey,
  required String query,
  bool shorts = false,
  String? pageToken,
}) async {
  final key = '${shorts ? 's' : 'v'}|${query.trim().toLowerCase()}|${pageToken ?? ''}';
  final cache = Map<String, dynamic>.from(Storage.read(StorageKeys.youtubeSearchCache) as Map? ?? const {});
  final rawHit = cache[key];
  final hit = rawHit is Map ? Map<String, dynamic>.from(rawHit) : null;
  final at = DateTime.tryParse(hit?['at'] as String? ?? '');
  if (hit != null && at != null && DateTime.now().difference(at) < _searchFresh) {
    return YoutubePage.fromJson(hit);
  }

  try {
    final page = await searchYoutube(apiKey: apiKey, query: query, shorts: shorts, pageToken: pageToken);
    cache[key] = {...page.toJson(), 'at': DateTime.now().toIso8601String()};
    if (cache.length > _searchMaxEntries) {
      String savedAt(MapEntry<String, dynamic> e) {
        final v = e.value;
        return v is Map && v['at'] is String ? v['at'] as String : '';
      }

      final oldest = cache.entries.toList()..sort((a, b) => savedAt(a).compareTo(savedAt(b)));
      for (final e in oldest.take(cache.length - _searchMaxEntries)) {
        cache.remove(e.key);
      }
    }
    await Storage.write(StorageKeys.youtubeSearchCache, cache);
    return page;
  } catch (e) {
    // A bad key must be fixed; anything else (quota, offline) can show yesterday's page.
    if (hit != null && e is! ApiException) return YoutubePage.fromJson(hit);
    if (hit != null && e is ApiException && !e.missingKey) return YoutubePage.fromJson(hit);
    rethrow;
  }
}

/// YouTube Data API v3 search, restricted to safe, embeddable videos.
Future<YoutubePage> searchYoutube({
  required String apiKey,
  required String query,
  bool shorts = false,
  String? pageToken,
  http.Client? client,
}) async {
  if (apiKey.isEmpty) {
    throw const ApiException('محتاجة تحطي مفتاح يوتيوب في الإعدادات الأول', missingKey: true);
  }
  final uri = Uri.https('www.googleapis.com', '/youtube/v3/search', {
    'part': 'snippet',
    'type': 'video',
    'maxResults': '20',
    'safeSearch': 'strict',
    'videoEmbeddable': 'true',
    'regionCode': 'EG',
    'relevanceLanguage': 'ar',
    'q': shorts ? '$query #shorts' : query,
    'videoDuration': ?(shorts ? 'short' : null),
    'pageToken': ?pageToken,
    'key': apiKey,
  });

  final http.Response res;
  try {
    res = await (client ?? http.Client()).get(uri).timeout(const Duration(seconds: 15));
  } catch (_) {
    throw const ApiException('مفيش نت أو النت ضعيف، جربي تاني');
  }

  final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  if (res.statusCode != 200) throw _errorFrom(body);

  return YoutubePage([
    for (final item in (body['items'] as List? ?? const []).cast<Map<String, dynamic>>())
      if ((item['id'] as Map?)?['videoId'] case final String id)
        YoutubeResult(
          youtubeId: id,
          title: _unescape(item['snippet']?['title'] as String? ?? ''),
          channel: _unescape(item['snippet']?['channelTitle'] as String? ?? ''),
          thumbnailUrl:
              item['snippet']?['thumbnails']?['high']?['url'] as String? ?? 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
        ),
  ], body['nextPageToken'] as String?);
}

ApiException _errorFrom(Map<String, dynamic> body) {
  final error = body['error'] as Map<String, dynamic>? ?? const {};
  final reasons = [for (final e in (error['errors'] as List? ?? const []).cast<Map<String, dynamic>>()) e['reason']];
  if (reasons.contains('quotaExceeded') || reasons.contains('dailyLimitExceeded')) {
    return const ApiException('خلصتي البحث المسموح النهارده، جربي بكرة');
  }
  if (reasons.contains('keyInvalid') || error['status'] == 'INVALID_ARGUMENT' || error['code'] == 400) {
    return const ApiException('مفتاح يوتيوب مش صحيح، راجعيه في الإعدادات', missingKey: true);
  }
  if (error['code'] == 403) {
    return const ApiException('المفتاح مش مفعّل عليه YouTube Data API', missingKey: true);
  }
  return ApiException('حصلت مشكلة في يوتيوب (${error['code'] ?? '?'})');
}

String _unescape(String s) => s
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');
