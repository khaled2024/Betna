import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Metadata resolved from a TikTok video or short share link.
class TikTokVideoInfo {
  const TikTokVideoInfo({
    required this.videoId,
    required this.title,
    this.thumbnailUrl,
    this.authorName,
  });

  final String videoId;
  final String title;
  final String? thumbnailUrl;
  final String? authorName;

  /// Canonical storage key stored in [KidVideo.youtubeId].
  String get mediaKey => 'tt_$videoId';
}

final _tiktokUrlRe = RegExp(
  r'https?://(?:www\.|m\.|vm\.|vt\.)?tiktok\.com/\S+',
  caseSensitive: false,
);

final _videoIdRe = RegExp(r'/(?:video|photo|v)/(\d{8,25})');

/// Extracts the first TikTok URL from [raw] text (handles share messages that
/// include extra caption text before/after the link).
String? extractTikTokUrl(String raw) {
  final match = _tiktokUrlRe.firstMatch(raw.trim());
  if (match == null) return null;
  var url = match.group(0)!;
  // Strip trailing punctuation often included when copying from chats.
  while (url.isNotEmpty && '.,!?;:)\'"'.contains(url[url.length - 1])) {
    url = url.substring(0, url.length - 1);
  }
  return url;
}

/// Fast synchronous check for whether [raw] contains a TikTok link.
bool isTikTokLink(String raw) => extractTikTokUrl(raw) != null;

/// Extracts the numeric TikTok video ID directly from a canonical URL, if present.
String? parseTikTokVideoId(String url) => _videoIdRe.firstMatch(url)?.group(1);

/// Resolves a TikTok URL (including short `vm.tiktok.com` / `vt.tiktok.com`
/// share links) using redirects and TikTok's free official oEmbed endpoint.
Future<TikTokVideoInfo?> resolveTikTokLink(
  String raw, {
  String fallbackTitle = 'TikTok Reel',
}) async {
  final extracted = extractTikTokUrl(raw);
  if (extracted == null) return null;

  var resolvedUrl = extracted;
  var videoId = parseTikTokVideoId(resolvedUrl);

  // Follow redirects for short links (vm.tiktok.com, vt.tiktok.com, /t/...).
  if (videoId == null) {
    final followed = await _followRedirect(extracted);
    if (followed != null) {
      resolvedUrl = followed;
      videoId = parseTikTokVideoId(resolvedUrl);
    }
  }

  String? title;
  String? thumb;
  String? author;

  // Query TikTok's official free oEmbed endpoint for title, thumbnail & ID.
  try {
    final oembedUri = Uri.https('www.tiktok.com', '/oembed', {
      'url': resolvedUrl,
    });
    final res = await http
        .get(
          oembedUri,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
                'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final rawTitle = (data['title'] as String?)?.trim();
      if (rawTitle != null && rawTitle.isNotEmpty) {
        title = rawTitle;
      }
      final rawThumb = (data['thumbnail_url'] as String?)?.trim();
      if (rawThumb != null && rawThumb.isNotEmpty) {
        thumb = rawThumb;
      }
      final rawAuthor = (data['author_name'] as String?)?.trim();
      if (rawAuthor != null && rawAuthor.isNotEmpty) {
        author = rawAuthor;
      }
      videoId ??= (data['embed_product_id'] as String?)?.trim();
    }
  } catch (_) {
    // Graceful fallback: still works if we already extracted the video ID.
  }

  if (videoId == null || videoId.isEmpty) return null;

  final cleanTitle = (title != null && title.isNotEmpty)
      ? title
      : (author != null && author.isNotEmpty ? '$author • TikTok' : fallbackTitle);

  return TikTokVideoInfo(
    videoId: videoId,
    title: cleanTitle,
    thumbnailUrl: thumb,
    authorName: author,
  );
}

Future<String?> _followRedirect(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    var current = Uri.parse(url);
    for (var hop = 0; hop < 6; hop++) {
      final req = await client.getUrl(current);
      req.followRedirects = false;
      req.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
        'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
      );
      final res = await req.close().timeout(const Duration(seconds: 8));
      await res.drain<void>();
      final location = res.headers.value(HttpHeaders.locationHeader);
      if (res.isRedirect && location != null && location.isNotEmpty) {
        current = current.resolve(location);
        if (parseTikTokVideoId(current.toString()) != null) {
          return current.toString();
        }
        continue;
      }
      return current.toString();
    }
    return current.toString();
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// Builds the official TikTok Embed Player v1 URL, stripped of related videos
/// and extra chrome so kids stay inside the video.
String tiktokEmbedPlayerUrl(String videoId) =>
    'https://www.tiktok.com/player/v1/$videoId'
    '?autoplay=1&rel=0&music_info=0&description=0&controls=0'
    '&native_context_menu=0&closed_caption=0&play_button=0&volume_control=0'
    '&fullscreen_button=0&timestamp=0&progress_bar=0';

/// Hosts the official TikTok Player v1 inside an iframe with autoplay
/// permissions and a postMessage bridge (`TikTokBridge`) back to Flutter.
String tiktokEmbedHtml(String videoId, {required bool muted}) {
  final src = tiktokEmbedPlayerUrl(videoId);
  final muteJs = muted ? "send('mute');" : "send('unMute');";
  return '''<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>
  html,body{margin:0;padding:0;width:100%;height:100%;background:#000;overflow:hidden;}
  iframe{border:0;width:100%;height:100%;display:block;}
</style>
</head>
<body>
<iframe id="tt" src="$src" allow="autoplay; encrypted-media; fullscreen; picture-in-picture" allowfullscreen></iframe>
<script>
  var frame = document.getElementById('tt');
  function send(type) {
    if (frame && frame.contentWindow) {
      frame.contentWindow.postMessage({ type: type, 'x-tiktok-player': true }, '*');
    }
  }
  window.addEventListener('message', function(e) {
    var d = e.data;
    if (!d || !d['x-tiktok-player']) return;
    if (d.type === 'onPlayerReady') {
      $muteJs
      send('play');
      if (window.TikTokBridge) TikTokBridge.postMessage('ready');
    } else if (d.type === 'onStateChange') {
      if (window.TikTokBridge) TikTokBridge.postMessage('state:' + d.value);
    }
  });
</script>
</body>
</html>''';
}
