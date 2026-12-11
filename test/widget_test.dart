import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/app/app.dart';
import 'package:home_helper/core/utils/dates.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/core/ui/app_icons.dart';
import 'package:home_helper/core/youtube/youtube_link.dart';
import 'package:home_helper/features/meals/data/meal.dart';
import 'package:home_helper/features/meals/logic/meal_planner.dart';

void main() {
  group('youtube links', () {
    test('parses watch, short and shorts links', () {
      expect(
        parseYoutubeLink('https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10')
            ?.id,
        'dQw4w9WgXcQ',
      );
      expect(parseYoutubeLink('youtu.be/dQw4w9WgXcQ')?.id, 'dQw4w9WgXcQ');
      final short = parseYoutubeLink(
        'https://youtube.com/shorts/abcdefghijk?feature=share',
      );
      expect(short?.id, 'abcdefghijk');
      expect(short?.isShort, isTrue);
      expect(
        parseYoutubeLink('https://m.youtube.com/watch?v=dQw4w9WgXcQ')?.isShort,
        isFalse,
      );
    });

    test('rejects other links', () {
      expect(
        parseYoutubeLink('https://example.com/watch?v=dQw4w9WgXcQ'),
        isNull,
      );
      expect(parseYoutubeLink('hello'), isNull);
    });
  });

  group('dates', () {
    test('week starts on Saturday', () {
      expect(weekStartOf(DateTime(2026, 11, 26)), DateTime(2026, 11, 21));
      expect(weekStartOf(DateTime(2026, 11, 21)), DateTime(2026, 11, 21));
      expect(
        dateForWeekday(DateTime(2026, 11, 21), DateTime.wednesday),
        DateTime(2026, 11, 25),
      );
    });
  });

  group('planner', () {
    final meals = [
      for (var i = 0; i < 6; i++)
        Meal(id: '$i', name: 'meal $i', ingredients: ['rice', 'item $i']),
    ];
    final thisWeek = DateTime(2026, 11, 21);
    const days = [DateTime.saturday, DateTime.monday, DateTime.wednesday];

    test('avoids meals from the last two weeks', () {
      final plans = {
        dateKey(addDays(thisWeek, -7)): {
          DateTime.saturday: '0',
          DateTime.monday: '1',
          DateTime.wednesday: '2',
        },
      };
      for (var seed = 0; seed < 30; seed++) {
        final plan = generatePlan(
          meals: meals,
          days: days,
          weekStart: thisWeek,
          plans: plans,
          rng: Random(seed),
        );
        expect(plan.keys, days);
        expect(plan.values.toSet().length, 3);
        expect(plan.values.toSet().intersection({'0', '1', '2'}), isEmpty);
      }
    });

    test('falls back when not enough meals', () {
      final plan = generatePlan(
        meals: meals.take(2).toList(),
        days: days,
        weekStart: thisWeek,
        plans: const {},
      );
      expect(plan.length, 3);
    });

    test('swap changes one day only', () {
      final current = {
        DateTime.saturday: '0',
        DateTime.monday: '1',
        DateTime.wednesday: '2',
      };
      final swapped = swapDay(
        meals: meals,
        current: current,
        day: DateTime.monday,
        weekStart: thisWeek,
        plans: const {},
        rng: Random(1),
      );
      expect(swapped[DateTime.saturday], '0');
      expect(swapped[DateTime.wednesday], '2');
      expect(swapped[DateTime.monday], isNot(anyOf('0', '1', '2')));
    });

    test('shopping list merges ingredients', () {
      final items = shoppingItems({
        DateTime.saturday: '0',
        DateTime.monday: '1',
      }, meals);
      expect(items, ['rice', 'item 0', 'item 1']);
    });

    test('purchase lines replace a typed lump sum', () {
      const state = ShoppingState(
        consumed: {'منظفات': 10},
        purchases: {
          'منظفات': [
            SectionPurchase(id: '1', name: 'كلور', amount: 40),
            SectionPurchase(id: '2', name: 'صابون', amount: 25),
          ],
        },
      );
      expect(state.spentFor('منظفات'), 65);
      expect(state.spent, 65);
    });

    test(
      'planned total uses the larger of the section budget and purchases',
      () {
        const state = ShoppingState(
          prices: {'منظفات': 2000, 'أكل': 5000},
          purchases: {
            'منظفات': [SectionPurchase(id: '1', name: 'كلور', amount: 40)],
          },
        );
        expect(shoppingPlanned(state, ['منظفات', 'أكل', 'فاكهة']), 7000);
      },
    );

    test('purchases survive json', () {
      const state = ShoppingState(
        purchases: {
          'منظفات': [SectionPurchase(id: '1', name: 'كلور', amount: 40)],
        },
        consumed: {'منظفات': 40},
      );
      final again = ShoppingState.fromJson(state.toJson());
      expect(again.purchases['منظفات']!.single.name, 'كلور');
      expect(again.purchases['منظفات']!.single.amount, 40);
      expect(again.spent, 40);
    });

    test('month spend includes a week that started last month', () {
      final shopping = {
        '2026-11-28': const ShoppingState(
          consumed: {'ddd': 900},
          prices: {'ddd': 2000},
        ),
        '2026-12-05': const ShoppingState(consumed: {'تلاجة': 500}),
      };
      expect(dateKey(weekStartOf(DateTime(2026, 12, 1))), '2026-11-28');
      expect(shoppingSpentInMonth(shopping, DateTime(2026, 12)), 1400);
      expect(shoppingSpentInMonth(shopping, DateTime(2026, 11)), 900);
    });

    test('splits Arabic commas and new lines', () {
      expect(splitIngredients('رز، فراخ,\nبصل'), ['رز', 'فراخ', 'بصل']);
    });
  });

  testWidgets('shows the parent and both children on launch', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('home_test');
      await Storage.initForTest(dir.path);
    });
    await tester.pumpWidget(
      const ProviderScope(child: HomeApp(showSplash: false)),
    );
    // Avatars float forever, so pump a fixed time instead of settling.
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('ليلوله'), findsOneWidget);
    expect(find.text('مروان'), findsOneWidget);
    expect(find.text('مراميرو'), findsOneWidget);
    expect(find.byIcon(AppIcons.edit), findsNWidgets(3));
  });
}
