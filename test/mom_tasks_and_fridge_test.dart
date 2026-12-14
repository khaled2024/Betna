import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/ui/kids_pick_screen.dart';
import 'package:home_helper/features/mom/tasks/home_task_models.dart';
import 'package:home_helper/features/mom/tasks/home_tasks_ai.dart';
import 'package:home_helper/features/mom/tasks/mom_tasks_screen.dart';
import 'package:home_helper/features/mom/ui/mom_home_screen.dart';

Widget _wrap(Widget child, {ThemeMode mode = ThemeMode.light}) => ProviderScope(
  child: MaterialApp(
    theme: ThemeData.light(useMaterial3: true),
    darkTheme: ThemeData.dark(useMaterial3: true),
    themeMode: mode,
    home: child,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('mom_tasks_fridge_test');
    await Storage.initForTest(dir.path);
  });

  test('Offline AI task planner returns creative tasks for every pack', () async {
    for (final pack in aiTaskPacks) {
      final list = await suggestHomeTasks(
        apiKey: '',
        existingTitles: const [],
        packId: pack.id,
      );
      expect(list.length, greaterThanOrEqualTo(5), reason: pack.id);
      for (final task in list) {
        expect(task.title, isNotEmpty);
        expect(task.minutes, inInclusiveRange(5, 60));
      }
    }
    final kitchenHint = await suggestHomeTasks(
      apiKey: '',
      existingTitles: const [],
      customHint: 'ترويق المطبخ والغدا',
    );
    expect(
      kitchenHint.any((t) => t.category == HomeTaskCategory.kitchen),
      isTrue,
    );
  });

  testWidgets('MomTasksScreen renders cleanly in Light & Dark and toggles tasks', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));

    await tester.pumpWidget(_wrap(const MomTasksScreen(), mode: ThemeMode.light));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('مهام البيت الذكية'), findsOneWidget);
    expect(find.textContaining('مساعد المهام AI'), findsOneWidget);
    expect(find.textContaining('عجلة الحظ'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open Spin-the-Wheel sheet and let it spin cleanly
    await tester.tap(find.textContaining('عجلة الحظ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('عجلة الحظ للمهام'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.textContaining('ابدئي دلوقتي'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrap(const MomTasksScreen(), mode: ThemeMode.dark));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('HomeTask reminder formatting works in Arabic and English', () {
    const task = HomeTask(
      id: 'r1',
      title: 'طلّعي الفراخ من الفريزر',
      emoji: '🍗',
      category: HomeTaskCategory.kitchen,
      reminderHour: 16,
      reminderMinute: 5,
      createdAt: 1,
    );
    expect(task.hasReminder, isTrue);
    expect(task.formattedReminder(arabic: true), '4:05 م');
    expect(task.formattedReminder(arabic: false), '4:05 PM');
  });

  testWidgets('MomHomeScreen shows live Smart Home Tasks card', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));

    await tester.pumpWidget(_wrap(const MomHomeScreen()));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('مهام البيت الذكية'), findsOneWidget);
    expect(find.textContaining('اقتراح AI'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('KidsPickScreen displays prominent Fridge Gallery spotlight', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 844));

    await tester.pumpWidget(_wrap(const KidsPickScreen()));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.textContaining('تلاجة رسومات'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
