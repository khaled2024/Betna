import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../storage/storage.dart';

const _freshFor = Duration(days: 30);

/// YouTube's own cache header is only two hours, and a missing portrait thumb
/// is a tiny file. Anything under this is that placeholder, not a real picture.
const _minRealThumbBytes = 2000;

/// Thumbnails stay on disk for a month so the reels and lists open instantly
/// and still show pictures without internet.
final thumbCache = CacheManager(
  Config('thumbs', stalePeriod: _freshFor, maxNrOfCacheObjects: 600, fileService: _LongLivedFileService(_freshFor)),
);

ImageProvider cachedImageProvider(String url) => CachedNetworkImageProvider(url, cacheManager: thumbCache);

/// Wide thumbnail. YouTube always has this one.
String wideThumbUrl(String youtubeId) => 'https://i.ytimg.com/vi/$youtubeId/hqdefault.jpg';

/// Portrait thumbnail used by Shorts. Often missing; [ThumbMisses] remembers that.
String portraitThumbUrl(String youtubeId) => 'https://i.ytimg.com/vi/$youtubeId/oardefault.jpg';

/// Downloads [urls] that are not already fresh on disk. Safe to call often.
void warmThumbs(Iterable<String> urls) {
  for (final url in urls) {
    if (url.isEmpty || ThumbMisses.has(url)) continue;
    unawaited(_warmOne(url));
  }
}

final _inflight = <String, Future<void>>{};

Future<void> _warmOne(String url) {
  return _inflight[url] ??= _warmBody(url).whenComplete(() => _inflight.remove(url));
}

Future<void> _warmBody(String url) async {
  if (ThumbMisses.has(url)) return;
  final portrait = url.endsWith('/oardefault.jpg');
  try {
    final cached = await thumbCache.getFileFromCache(url);
    if (cached != null && cached.validTill.isAfter(DateTime.now())) {
      if (portrait && await cached.file.length() < _minRealThumbBytes) {
        await thumbCache.removeFile(url);
        await ThumbMisses.add(url);
      }
      return;
    }
    final info = await thumbCache.downloadFile(url);
    if (portrait && await info.file.length() < _minRealThumbBytes) {
      await thumbCache.removeFile(url);
      await ThumbMisses.add(url);
    }
  } on HttpException catch (e) {
    // A 404 is permanent for these URLs. A network error is not, so keep retrying it.
    if (e.message.contains('404')) await ThumbMisses.add(url);
  } catch (_) {}
}

/// Portrait URL when a real picture is on disk, otherwise null.
/// Shows the wide thumbnail immediately and never waits on a failing request.
Future<String?> cachedPortraitUrl(String youtubeId) async {
  final url = portraitThumbUrl(youtubeId);
  if (ThumbMisses.has(url)) return null;
  await _warmOne(url);
  if (ThumbMisses.has(url)) return null;
  final cached = await thumbCache.getFileFromCache(url);
  if (cached == null) return null;
  return url;
}

/// URLs that 404, so the next swipe does not ask YouTube again.
abstract final class ThumbMisses {
  static final _urls = <String>{};
  static var _loaded = false;
  static Timer? _save;

  static bool has(String url) {
    _load();
    return _urls.contains(url);
  }

  static Future<void> add(String url) async {
    _load();
    if (!_urls.add(url)) return;
    while (_urls.length > 400) {
      _urls.remove(_urls.first);
    }
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 400), () {
      unawaited(
        Future<void>(() async {
          try {
            await Storage.write(StorageKeys.thumbMisses, _urls.toList());
          } catch (_) {}
        }),
      );
    });
  }

  static void _load() {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = Storage.read(StorageKeys.thumbMisses);
      if (raw is List) _urls.addAll(raw.whereType<String>());
    } catch (_) {}
  }
}

/// YouTube sends `max-age=7200`, which makes the cache manager re-download
/// every two hours and the picture blink. Keep our own longer freshness.
class _LongLivedFileService extends HttpFileService {
  _LongLivedFileService(this.freshFor);

  final Duration freshFor;

  @override
  Future<FileServiceResponse> get(String url, {Map<String, String>? headers}) async {
    final response = await super.get(url, headers: headers);
    return _LongLivedResponse(response, freshFor);
  }
}

class _LongLivedResponse implements FileServiceResponse {
  _LongLivedResponse(this._inner, this.freshFor);

  final FileServiceResponse _inner;
  final Duration freshFor;

  @override
  DateTime get validTill {
    final floor = DateTime.now().add(freshFor);
    final till = _inner.validTill;
    return till.isAfter(floor) ? till : floor;
  }

  @override
  Stream<List<int>> get content => _inner.content;

  @override
  int? get contentLength => _inner.contentLength;

  @override
  int get statusCode => _inner.statusCode;

  @override
  String? get eTag => _inner.eTag;

  @override
  String get fileExtension => _inner.fileExtension;
}
