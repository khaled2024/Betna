import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/features/stories/data/islamic_story.dart';
import 'package:home_helper/features/stories/logic/story_magazine_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('shipped magazine pages open without drawing a new one', () async {
    final catalog = await IslamicStoriesCatalog.load();
    final adam = catalog.stories.firstWhere(
      (story) => story.id == 'islamic_adam',
    );
    final pages = await StoryMagazineCache.bundledAssetPaths(
      adam.toBedtimeStory(),
    );

    expect(pages, [
      'assets/islamic_stories/magazines/islamic_adam/000.jpg',
      'assets/islamic_stories/magazines/islamic_adam/001.jpg',
      'assets/islamic_stories/magazines/islamic_adam/002.jpg',
      'assets/islamic_stories/magazines/islamic_adam/003.jpg',
      'assets/islamic_stories/magazines/islamic_adam/004.jpg',
    ]);
    expect(
      await StoryMagazineCache.hasBundledAssets('islamic_muhammad'),
      isTrue,
    );
    expect(
      await StoryMagazineCache.hasBundledAssets('islamic_abu_bakr'),
      isFalse,
    );
  });
}
