final _idPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');

class ParsedYoutubeLink {
  const ParsedYoutubeLink(this.id, {required this.isShort});

  final String id;
  final bool isShort;
}

/// Accepts watch, youtu.be, shorts, embed and live links, or a bare video id.
ParsedYoutubeLink? parseYoutubeLink(String input) {
  final text = input.trim();
  if (_idPattern.hasMatch(text)) return ParsedYoutubeLink(text, isShort: false);

  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null) return null;

  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^(www|m|music)\.'), '');
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  String? id;
  var isShort = false;

  if (host == 'youtu.be') {
    id = segments.isEmpty ? null : segments.first;
  } else if (host == 'youtube.com' || host == 'youtube-nocookie.com') {
    if (uri.queryParameters['v'] != null) {
      id = uri.queryParameters['v'];
    } else if (segments.length >= 2 && const {'shorts', 'embed', 'live', 'v'}.contains(segments.first)) {
      id = segments[1];
      isShort = segments.first == 'shorts';
    }
  }

  if (id == null || !_idPattern.hasMatch(id)) return null;
  return ParsedYoutubeLink(id, isShort: isShort);
}
