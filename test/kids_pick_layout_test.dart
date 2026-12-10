import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/ui/kids_pick_screen.dart';

void main() {
  testWidgets('kids corner lays out on a phone and a wide window', (
    tester,
  ) async {
    if (!Storage.isReady) {
      await tester.runAsync(() async {
        final dir = await Directory.systemTemp.createTemp('kids_pick');
        await Storage.initForTest(dir.path);
      });
    }

    Future<void> pumpAt(Size size) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: true),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              builder: (context, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
              home: const KidsPickScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await pumpAt(const Size(390, 844));
    expect(tester.takeException(), isNull);
    expect(find.text('فيديوهات'), findsOneWidget);
    expect(find.text('ألعاب'), findsOneWidget);
    expect(find.text('لون قصصي'), findsOneWidget);
    expect(find.text('علبة النهاردة'), findsOneWidget);

    await pumpAt(const Size(900, 800));
    expect(tester.takeException(), isNull);
    expect(find.text('فيديوهات'), findsOneWidget);
  });
}
