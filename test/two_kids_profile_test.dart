import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/utils/dates.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/data/kid_models.dart';
import 'package:home_helper/features/kids/games/logic/games_provider.dart';
import 'package:home_helper/features/kids/logic/kids_providers.dart';
import 'package:home_helper/features/kids/logic/stars_provider.dart';
import 'package:home_helper/features/profiles/data/profile.dart';
import 'package:home_helper/features/profiles/logic/profiles_provider.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('two_kids');
    await Storage.initForTest(dir.path);
  });

  setUp(() async {
    await Storage.write(StorageKeys.profiles, [
      {
        'id': 'kid',
        'name': 'ليلى',
        'emoji': '👧',
        'imagePath': null,
        'preset': 'assets/avatars/kid_1.svg',
        'kidGender': 'girl',
        'accentArgb': null,
      },
      {
        'id': 'mom',
        'name': 'مراميرو',
        'emoji': '👩',
        'imagePath': null,
        'preset': 'assets/avatars/mom_1.svg',
        'kidGender': 'girl',
        'accentArgb': null,
      },
    ]);
    await Storage.write(StorageKeys.stars, {
      'minutesPerStar': 5,
      'date': dateKey(DateTime.now()),
      'today': ['خلصت أكلها'],
      'total': 7,
    });
    await Storage.write(StorageKeys.kidGames, {
      'memoryCleared': 2,
      'snakesWins': 4,
      'tttWins': 1,
    });
    await Storage.write(StorageKeys.watchUsage, {
      'date': dateKey(DateTime.now()),
      'secondsWatched': 90,
    });
    await Storage.write(storageKeyForChild(StorageKeys.stars, 1), null);
    await Storage.write(storageKeyForChild(StorageKeys.kidGames, 1), null);
    await Storage.write(storageKeyForChild(StorageKeys.watchUsage, 1), null);
    await Storage.write(StorageKeys.kidVideos, null);
    await Storage.write(storageKeyForChild(StorageKeys.kidVideos, 1), null);
    await Storage.write(StorageKeys.kidSettings, {
      'pinHash': hashPin('1234'),
      'dailyLimitMinutes': 45,
      'shuffle': false,
      'repeatVideo': false,
      'breakEveryMinutes': 20,
      'nightFromHour': 0,
      'simpleControls': true,
      'gamesEnabled': true,
    });
    await Storage.write(storageKeyForChild(StorageKeys.kidSettings, 1), null);
    await Storage.write(StorageKeys.kidStats, null);
    await Storage.write(storageKeyForChild(StorageKeys.kidStats, 1), null);
  });

  test('old saved data stays with the first child', () {
    final profilesBefore = Storage.read(StorageKeys.profiles);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(activeChildIndexProvider), 0);
    expect(container.read(profilesProvider)[ProfileId.kid]!.name, 'ليلى');
    expect(container.read(profilesProvider)[ProfileId.mom]!.name, 'مراميرو');
    expect(
      container.read(profilesProvider.notifier).childAt(1).name,
      Profile.secondChild.name,
    );
    expect(container.read(starsProvider).total, 7);
    expect(container.read(starsProvider).today, ['خلصت أكلها']);
    expect(container.read(gameProgressProvider).memoryCleared, 2);
    expect(container.read(gameProgressProvider).snakesWins, 4);
    expect(container.read(watchUsageProvider.notifier).todaySeconds, 90);
    expect(Storage.read(StorageKeys.profiles), profilesBefore);
    expect(storageKeyForChild(StorageKeys.stars, 0), StorageKeys.stars);
  });

  test('switching children does not mix stars, games, or watch time', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final profiles = container.read(profilesProvider.notifier);

    await container.read(starsProvider.notifier).give('ذاكرت');
    expect(container.read(starsProvider).total, 8);

    await profiles.setActiveChild(1);
    expect(container.read(activeChildIndexProvider), 1);
    expect(
      container.read(profilesProvider)[ProfileId.kid]!.name,
      Profile.secondChild.name,
    );
    expect(container.read(starsProvider).total, 0);
    expect(container.read(starsProvider).today, isEmpty);
    expect(container.read(gameProgressProvider).memoryCleared, 0);
    expect(container.read(gameProgressProvider).snakesWins, 0);
    expect(container.read(watchUsageProvider.notifier).todaySeconds, 0);

    await container.read(starsProvider.notifier).give('رتبت لعبها');
    await container.read(gameProgressProvider.notifier).addSnakesWin();
    container.read(watchUsageProvider.notifier).addSecond(persist: true);
    await container.read(watchUsageProvider.notifier).save();
    expect(container.read(starsProvider).total, 1);
    expect(container.read(gameProgressProvider).snakesWins, 1);
    expect(container.read(watchUsageProvider.notifier).todaySeconds, 1);

    await profiles.setActiveChild(0);
    expect(container.read(profilesProvider)[ProfileId.kid]!.name, 'ليلى');
    expect(container.read(starsProvider).total, 8);
    expect(container.read(starsProvider).today, ['خلصت أكلها', 'ذاكرت']);
    expect(container.read(gameProgressProvider).memoryCleared, 2);
    expect(container.read(gameProgressProvider).snakesWins, 4);
    expect(container.read(gameProgressProvider).tttWins, 1);
    expect(container.read(watchUsageProvider.notifier).todaySeconds, 90);

    await profiles.setActiveChild(1);
    expect(container.read(starsProvider).total, 1);
    expect(container.read(gameProgressProvider).snakesWins, 1);
    expect(container.read(watchUsageProvider.notifier).todaySeconds, 1);

    expect((Storage.read(StorageKeys.stars) as Map)['total'], 8);
    expect(
      (Storage.read(storageKeyForChild(StorageKeys.stars, 1)) as Map)['total'],
      1,
    );
    expect((Storage.read(StorageKeys.kidGames) as Map)['snakesWins'], 4);
    expect(
      (Storage.read(storageKeyForChild(StorageKeys.kidGames, 1))
          as Map)['snakesWins'],
      1,
    );
    expect((Storage.read(StorageKeys.watchUsage) as Map)['secondsWatched'], 90);
    expect(
      (Storage.read(storageKeyForChild(StorageKeys.watchUsage, 1))
          as Map)['secondsWatched'],
      1,
    );

    final saved = Storage.read(StorageKeys.profiles) as List;
    final first = saved.cast<Map>().firstWhere((row) => row['childSlot'] == 0);
    expect(first['name'], 'ليلى');
    expect(first['active'], false);
  });

  test('renaming the second child leaves the active child unchanged', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final profiles = container.read(profilesProvider.notifier);

    await profiles.update(
      profiles.childAt(1).copyWith(name: 'آدم'),
      childSlot: 1,
    );

    expect(container.read(profilesProvider)[ProfileId.kid]!.name, 'ليلى');
    expect(profiles.childAt(1).name, 'آدم');
    expect(container.read(starsProvider).total, 7);
  });

  test('videos and stats stay per child', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final profiles = container.read(profilesProvider.notifier);
    const video = KidVideo(
      id: 'v1',
      youtubeId: 'abc123',
      title: 'أغنية',
      isShort: false,
    );

    expect(
      await container.read(kidVideosProvider.notifier).add(video),
      isTrue,
    );
    expect(container.read(kidVideosProvider), hasLength(1));
    container.read(kidStatsProvider.notifier).toggleFavorite('abc123');
    expect(container.read(kidStatsProvider).favorites, contains('abc123'));

    await profiles.setActiveChild(1);
    expect(container.read(kidVideosProvider), isEmpty);
    expect(container.read(kidStatsProvider).favorites, isEmpty);

    expect(
      await container.read(kidVideosProvider.notifier).add(
        const KidVideo(
          id: 'v2',
          youtubeId: 'xyz999',
          title: 'قصة',
          isShort: true,
        ),
      ),
      isTrue,
    );
    expect(container.read(kidVideosProvider).single.youtubeId, 'xyz999');

    await profiles.setActiveChild(0);
    expect(container.read(kidVideosProvider).single.youtubeId, 'abc123');
    expect(container.read(kidStatsProvider).favorites, contains('abc123'));
    expect(videoCountForChild(0), 1);
    expect(videoCountForChild(1), 1);
  });

  test('second child seeds settings from the first, PIN stays family-wide', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final profiles = container.read(profilesProvider.notifier);

    expect(container.read(kidSettingsProvider).dailyLimitMinutes, 45);
    expect(container.read(kidSettingsProvider).hasPin, isTrue);

    await profiles.setActiveChild(1);
    expect(container.read(kidSettingsProvider).dailyLimitMinutes, 45);
    expect(container.read(kidSettingsProvider).hasPin, isTrue);
    expect(
      Storage.read(storageKeyForChild(StorageKeys.kidSettings, 1)),
      isNotNull,
    );

    await container.read(kidSettingsProvider.notifier).setDailyLimit(15);
    expect(container.read(kidSettingsProvider).dailyLimitMinutes, 15);

    await profiles.setActiveChild(0);
    expect(container.read(kidSettingsProvider).dailyLimitMinutes, 45);

    await container.read(kidSettingsProvider.notifier).setPin('9999');
    await profiles.setActiveChild(1);
    expect(container.read(kidSettingsProvider.notifier).checkPin('9999'), isTrue);
  });
}

