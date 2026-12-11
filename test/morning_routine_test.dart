import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/utils/dates.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/data/kid_models.dart';
import 'package:home_helper/features/kids/logic/stars_provider.dart';
import 'package:home_helper/features/kids/morning/logic/morning_checklist.dart';
import 'package:home_helper/features/kids/morning/data/morning_jobs.dart';
import 'package:home_helper/features/kids/morning/ui/morning_routine_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('morning_routine');
    await Storage.initForTest(dir.path);
  });

  setUp(() async {
    await Storage.write(
      StorageKeys.kidSettings,
      const KidSettings(dailyLimitMinutes: 0, breakEveryMinutes: 0).toJson(),
    );
    await Storage.write(StorageKeys.watchUsage, {
      'date': dateKey(DateTime.now()),
      'secondsWatched': 0,
    });
    await Storage.write(StorageKeys.stars, const StarState().toJson());
    await Storage.write(morningRoutineKey, {
      'date': dateKey(DateTime.now()),
      'done': <String>[],
      'starred': <String>[],
    });
  });

  test('a finished job earns one star, and a repeat does not', () {
    final now = DateTime(2026, 12, 9, 8);
    final empty = MorningChecklist(date: dateKey(now));
    final first = finishMorningJob(empty, 'teeth', now);
    expect(first.giveStar, isTrue);
    expect(first.checklist.done, {'teeth'});
    expect(first.checklist.starred, {'teeth'});

    final again = finishMorningJob(first.checklist, 'teeth', now);
    expect(again.giveStar, isFalse);
    expect(again.checklist.done, {'teeth'});

    final nextDay = finishMorningJob(
      first.checklist,
      'teeth',
      DateTime(2026, 12, 10, 8),
    );
    expect(nextDay.giveStar, isTrue);
    expect(nextDay.checklist.date, '2026-12-10');
    expect(nextDay.checklist.done, {'teeth'});
  });

  testWidgets('morning jobs fit a phone and a wide window', (tester) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await Storage.write(StorageKeys.notes, <String, Object>{'flush': true});
      await tester.binding.setSurfaceSize(null);
    });

    await _pump(tester, const Size(390, 844));
    expect(tester.takeException(), isNull);
    _expectOnScreen(tester, const Size(390, 844));
    final phoneTeeth = tester.getRect(_job('teeth'));
    final phoneDress = tester.getRect(_job('dress'));
    expect(phoneDress.top, greaterThan(phoneTeeth.bottom - 1));

    await _pump(tester, const Size(1024, 768));
    expect(tester.takeException(), isNull);
    _expectOnScreen(tester, const Size(1024, 768));
    final wideTeeth = tester.getRect(_job('teeth'));
    final wideDress = tester.getRect(_job('dress'));
    final wideBag = tester.getRect(_job('bag'));
    expect((wideTeeth.top - wideDress.top).abs(), lessThan(24));
    expect((wideTeeth.center.dx - wideDress.center.dx).abs(), greaterThan(80));
    expect(wideBag.top, greaterThan(wideTeeth.bottom - 1));
  });

  testWidgets('the first tap today saves one star and a reopen does not', (
    tester,
  ) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await Storage.write(StorageKeys.notes, <String, Object>{'flush': true});
      await tester.binding.setSurfaceSize(null);
    });

    await _pump(tester, const Size(390, 844));
    await _tapJob(tester, 'teeth');

    final teeth = morningJobs.firstWhere((job) => job.id == 'teeth');
    expect(_stars(tester).todayStars, [teeth.starArabic]);

    final saved = Storage.read(morningRoutineKey) as Map;
    expect(saved['date'], dateKey(DateTime.now()));
    expect(saved['done'], contains('teeth'));
    expect(saved['starred'], contains('teeth'));

    await _pump(tester, const Size(390, 844));
    expect(_stars(tester).todayStars, [teeth.starArabic]);
    await _tapJob(tester, 'teeth');
    expect(_stars(tester).todayStars, [teeth.starArabic]);

    final breakfast = morningJobs.firstWhere((job) => job.id == 'breakfast');
    await _tapJob(tester, 'breakfast');
    expect(_stars(tester).todayStars, [teeth.starArabic, breakfast.starArabic]);
  });
}

Finder _job(String id) => find.byKey(ValueKey('morning-job-$id'));

StarState _stars(WidgetTester tester) {
  final context = tester.element(find.byType(MorningRoutineScreen));
  return ProviderScope.containerOf(context).read(starsProvider);
}

void _expectOnScreen(WidgetTester tester, Size size) {
  expect(find.text('روتين الصباح'), findsOneWidget);
  for (final job in morningJobs) {
    final rect = tester.getRect(_job(job.id));
    expect(rect.width, greaterThan(120));
    expect(rect.height, greaterThan(72));
    expect(rect.left, greaterThanOrEqualTo(-1));
    expect(rect.top, greaterThanOrEqualTo(-1));
    expect(rect.right, lessThanOrEqualTo(size.width + 1));
    expect(rect.bottom, lessThanOrEqualTo(size.height + 1));
    expect(find.text(job.wordArabic), findsOneWidget);
  }
}

Future<void> _tapJob(WidgetTester tester, String id) async {
  await tester.tap(_job(id));
  await tester.pump();
}

Future<void> _pump(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(
    ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: true),
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: MorningRoutineScreen(),
        ),
      ),
    ),
  );
  await tester.pump();
}
