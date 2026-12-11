import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/tiktok/tiktok_link.dart';
import 'package:home_helper/features/kids/data/kid_models.dart';

void main() {
  group('TikTok link helpers', () {
    test('extracts full and short TikTok URLs from pasted text', () {
      expect(
        extractTikTokUrl(
          'Check this out https://www.tiktok.com/@kidsfun/video/7341234567890123456!',
        ),
        'https://www.tiktok.com/@kidsfun/video/7341234567890123456',
      );
      expect(
        extractTikTokUrl('https://vm.tiktok.com/ZM6abc123/'),
        'https://vm.tiktok.com/ZM6abc123/',
      );
      expect(
        extractTikTokUrl('https://vt.tiktok.com/ZS9xyz789/'),
        'https://vt.tiktok.com/ZS9xyz789/',
      );
      expect(isTikTokLink('https://youtu.be/dQw4w9WgXcQ'), isFalse);
    });

    test('parses numeric video ID and builds safe embed URL', () {
      const id = '7341234567890123456';
      expect(
        parseTikTokVideoId('https://www.tiktok.com/@user/video/$id?is_from_webapp=1'),
        id,
      );
      final embed = tiktokEmbedPlayerUrl(id);
      expect(embed, contains('https://www.tiktok.com/player/v1/$id'));
      expect(embed, contains('rel=0'));
      expect(embed, contains('controls=0'));
    });
  });

  group('KidVideo multi-source JSON', () {
    test('backwards compatible with legacy YouTube JSON', () {
      final v = KidVideo.fromJson({
        'id': '1',
        'youtubeId': 'abc12345678',
        'title': 'Bluey',
        'isShort': false,
      });
      expect(v.source, VideoSource.youtube);
      expect(v.isYoutube, isTrue);
      expect(v.thumbnailUrl, 'https://i.ytimg.com/vi/abc12345678/hqdefault.jpg');
    });

    test('round-trips TikTok and Local videos', () {
      const tt = KidVideo(
        id: '2',
        youtubeId: 'tt_7341234567890123456',
        title: 'Fun Reel',
        isShort: true,
        category: VideoCategory.learning,
        source: VideoSource.tiktok,
        customThumbnailUrl: 'https://p16-sign.tiktokcdn.com/thumb.jpg',
      );
      final decodedTt = KidVideo.fromJson(tt.toJson());
      expect(decodedTt.isTiktok, isTrue);
      expect(decodedTt.tiktokVideoId, '7341234567890123456');
      expect(decodedTt.thumbnailUrl, 'https://p16-sign.tiktokcdn.com/thumb.jpg');

      const local = KidVideo(
        id: '3',
        youtubeId: 'local_12345',
        title: 'Family Clip',
        isShort: true,
        category: VideoCategory.cartoon,
        source: VideoSource.local,
        localPath: '/tmp/local_12345.mp4',
      );
      final decodedLocal = KidVideo.fromJson(local.toJson());
      expect(decodedLocal.isLocal, isTrue);
      expect(decodedLocal.localPath, '/tmp/local_12345.mp4');
      expect(decodedLocal.thumbnailUrl, isEmpty);
    });
  });
}
