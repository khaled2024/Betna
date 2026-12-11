import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/features/stories/data/islamic_story.dart';
import 'package:home_helper/features/stories/ui/prophets/prophets_path_screen.dart';

void main() {
  testWidgets('prophets path lists Adam first and Muhammad last', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(IslamicStoriesCatalog.load);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const ProphetsPathScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));

    expect(find.textContaining('آدم'), findsWidgets);
    expect(find.textContaining('هارون'), findsWidgets);
    expect(find.textContaining('موسى'), findsWidgets);
    expect(find.textContaining('محمد'), findsWidgets);
    expect(find.text('امشي في الطريق'), findsOneWidget);
    final rendered = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? '')
        .join('\n');
    expect(
      rendered.indexOf('أول إنسان'),
      lessThan(rendered.indexOf('السفينة')),
    );
    expect(
      rendered.indexOf('الأخ الكبير'),
      lessThan(rendered.indexOf('العصا')),
    );
    expect(
      rendered.indexOf('العصا'),
      lessThan(rendered.indexOf('آخر الأنبياء')),
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('امشي في الطريق'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1300));

    expect(find.text('وقف'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
