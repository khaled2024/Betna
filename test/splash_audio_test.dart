import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/app/splash_screen.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/settings/ui/app_settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('splash_audio_test');
    await Storage.initForTest(dir.path);
  });

  test('selects morning jingle (05:00–17:59) and evening jingle (18:00–04:59)', () {
    for (final hour in [5, 8, 12, 17]) {
      expect(
        splashAudioAssetFor(DateTime(2026, 12, 11, hour, 30)),
        splashMorningAudioAsset,
        reason: 'hour $hour should play morning jingle',
      );
    }
    for (final hour in [18, 20, 23, 0, 3, 4]) {
      expect(
        splashAudioAssetFor(DateTime(2026, 12, 11, hour, 30)),
        splashEveningAudioAsset,
        reason: 'hour $hour should play evening jingle',
      );
    }
  });

  test('both morning and evening M4A splash audio assets exist and are valid', () {
    final morning = File(splashMorningAudioAsset);
    final evening = File(splashEveningAudioAsset);
    expect(morning.existsSync(), isTrue);
    expect(evening.existsSync(), isTrue);
    expect(morning.lengthSync(), greaterThan(10000));
    expect(evening.lengthSync(), greaterThan(10000));
  });

  testWidgets('SplashScreen mounts and animates cleanly without audio errors', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(430, 900));
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SplashScreen())),
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('AppSettingsScreen toggles splash sound and persists preference', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(430, 900));
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AppSettingsScreen())),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final toggle = find.byKey(const Key('splash-sound-switch'));
    await tester.scrollUntilVisible(
      toggle,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(Storage.read(StorageKeys.splashSoundEnabled), isNot(false));

    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 400));
    expect(Storage.read(StorageKeys.splashSoundEnabled), isFalse);

    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 400));
    expect(Storage.read(StorageKeys.splashSoundEnabled), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
  });
}
