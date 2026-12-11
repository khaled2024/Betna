import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/utils/dates.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/lunch_box/logic/lunch_days.dart';
import 'package:home_helper/core/ui/app_icons.dart';
import 'package:home_helper/features/lunch_box/ui/lunch_pack_art.dart';
import 'package:home_helper/features/lunch_box/ui/lunch_pack_screen.dart';

void main() {
  test('Arabic layout keeps the vegetable corner on the start side', () {
    const size = Size(300, 280);
    final rtl = BentoLayout(size, true);
    final ltr = BentoLayout(size, false);

    expect(
      rtl.well(LunchCorner.veg).left,
      greaterThan(rtl.well(LunchCorner.fruit).left),
    );
    expect(
      ltr.well(LunchCorner.veg).left,
      lessThan(ltr.well(LunchCorner.fruit).left),
    );
    expect(rtl.well(LunchCorner.veg).top, rtl.well(LunchCorner.fruit).top);
    expect(
      rtl.slot(PackFood.carrot).left,
      greaterThan(rtl.slot(PackFood.tomato).left),
    );
    expect(
      rtl.slot(PackFood.carrot, const [PackFood.carrot]).width,
      greaterThan(rtl.slot(PackFood.carrot).width * 2),
    );
  });

  testWidgets('carrot is cut into the box and can be cleared', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LunchPackScreen())),
    );
    await tester.pump();

    expect(find.text('اختاري مكوّن من تحت'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pack-carrot')));
    await tester.pump();
    expect(find.text('جزر بيتقطّع…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.byIcon(AppIcons.close), findsOneWidget);
    expect(find.text('اضغطي على المكوّن عشان تشيله'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pack-carrot')));
    await tester.pump();
    expect(find.byIcon(AppIcons.close), findsNothing);
    expect(find.text('اختاري مكوّن من تحت'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pack-carrot')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.tap(find.byIcon(AppIcons.trash));
    await tester.pump();
    expect(find.byIcon(AppIcons.close), findsNothing);
    expect(find.text('اختاري مكوّن من تحت'), findsOneWidget);
  });

  testWidgets('a section stops at four ingredients', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const LunchPackScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('pack-add-veg')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('extra-pepper')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('extra-broccoli')));
    await tester.pumpAndSettle();
    expect(find.text('القسم مليان، شيلي مكوّن عشان تضيف'), findsNothing);
    expect(find.byKey(const ValueKey('pack-pepper')), findsOneWidget);
    expect(find.byKey(const ValueKey('pack-broccoli')), findsOneWidget);

    Navigator.of(tester.element(find.text('خضار').last)).pop();
    await tester.pumpAndSettle();

    for (final name in ['carrot', 'cucumber', 'tomato', 'pepper']) {
      await tester.tap(find.byKey(ValueKey('pack-$name')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey('pack-broccoli')));
    await tester.pump();
    expect(
      find.text('القسم ده فيه ٤، شيلي واحد عشان تضيف'),
      findsOneWidget,
    );
  });

  testWidgets('new lunch ingredients can be added', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LunchPackScreen())),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('pack-add-carb')));
    await tester.pumpAndSettle();
    expect(find.text('عيش بلدي', skipOffstage: false), findsOneWidget);
    expect(find.text('توست', skipOffstage: false), findsOneWidget);

    Navigator.of(tester.element(find.text('عيش بلدي'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('pack-add-protein')));
    await tester.pumpAndSettle();
    expect(find.text('فول', skipOffstage: false), findsOneWidget);
    expect(find.text('طعمية', skipOffstage: false), findsOneWidget);
  });

  testWidgets('packed box can be saved on a day', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('lunch_days');
      await Storage.initForTest(dir.path);
    });
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const LunchPackScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('pack-carrot')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pack-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('pack-day-${DateTime.saturday}')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    final saved = Storage.read(StorageKeys.lunchDays) as Map;
    final saturday = lunchDateForWeekday(
      lunchWeekStart(DateTime.now()),
      DateTime.saturday,
    );
    expect(saved[dateKey(saturday)], ['carrot']);
  });
}
