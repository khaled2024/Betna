import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class PlaylistVideoItem {
  const PlaylistVideoItem({
    required this.youtubeId,
    required this.title,
    required this.author,
    this.duration,
  });

  final String youtubeId;
  final String title;
  final String author;
  final Duration? duration;

  String get thumbnailUrl => 'https://i.ytimg.com/vi/$youtubeId/hqdefault.jpg';

  bool get isLikelyShort =>
      duration != null && duration!.inSeconds > 0 && duration!.inSeconds <= 60;
}

class YoutubePlaylistData {
  const YoutubePlaylistData({
    required this.id,
    required this.title,
    required this.videos,
  });

  final String id;
  final String title;
  final List<PlaylistVideoItem> videos;
}

/// Fetches a YouTube playlist's title and up to [maxItems] videos without
/// requiring a YouTube Data API key.
Future<YoutubePlaylistData> fetchYoutubePlaylist(
  String playlistId, {
  int maxItems = 50,
}) async {
  final yt = YoutubeExplode();
  try {
    final playlist = await yt.playlists.get(playlistId);
    final items = <PlaylistVideoItem>[];
    await for (final v in yt.playlists.getVideos(playlistId)) {
      items.add(
        PlaylistVideoItem(
          youtubeId: v.id.value,
          title: v.title,
          author: v.author,
          duration: v.duration,
        ),
      );
      if (items.length >= maxItems) break;
    }
    return YoutubePlaylistData(
      id: playlistId,
      title: playlist.title,
      videos: items,
    );
  } finally {
    yt.close();
  }
}
