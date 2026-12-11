import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:home_helper/app/theme.dart';
import 'package:home_helper/features/coloring/data/color_by_numbers_scenes.dart';
import 'package:home_helper/features/coloring/ui/color_by_numbers_screen.dart';

void main() {
  test('all 12 realistic scenes have valid, exposed, tappable regions', () {
    expect(colorByNumbersScenes.length, 12);

    final seenSceneIds = <String>{};
    const size = Size(400, 400);

    final violations = <String>[];
    for (final scene in colorByNumbersScenes) {
      expect(seenSceneIds.add(scene.id), isTrue, reason: 'duplicate scene ${scene.id}');
      expect(scene.regions.length, greaterThanOrEqualTo(11), reason: '${scene.id} needs rich regions');
      expect(scene.palette.length, greaterThanOrEqualTo(7), reason: '${scene.id} needs rich palette');

      final seenRegionIds = <String>{};
      final usedNumbers = <int>{};
      final paths = [for (final r in scene.regions) r.buildPath(size)];

      for (var i = 0; i < scene.regions.length; i++) {
        final r = scene.regions[i];
        if (!seenRegionIds.add(r.id)) violations.add('duplicate ${scene.id}.${r.id}');
        if (!scene.palette.containsKey(r.number)) violations.add('${scene.id}.${r.id} missing #${r.number}');
        usedNumbers.add(r.number);

        final pt = Offset(r.labelPos.dx * size.width, r.labelPos.dy * size.height);
        if (!paths[i].contains(pt)) {
          violations.add('${scene.id}.${r.id} labelPos ${r.labelPos} outside own path');
        }
        for (var j = i + 1; j < scene.regions.length; j++) {
          if (paths[j].contains(pt)) {
            violations.add('${scene.id}.${r.id} labelPos ${r.labelPos} occluded by ${scene.regions[j].id}');
          }
        }
      }

      for (final key in scene.palette.keys) {
        if (!usedNumbers.contains(key)) violations.add('${scene.id} palette #$key unused');
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  testWidgets('ColorByNumbersScreen renders and opens 12-scene gallery sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const ColorByNumbersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ColorByNumbersScreen), findsOneWidget);

    // Open gallery picker sheet
    await tester.tap(find.byIcon(Icons.grid_view_rounded));
    await tester.pumpAndSettle();

    expect(find.textContaining('12'), findsWidgets);
  });
}
