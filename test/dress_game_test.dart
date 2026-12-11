import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/games/data/dress_game.dart';
import 'package:home_helper/features/kids/games/ui/dress_game_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('dress_game');
    await Storage.initForTest(dir.path);
  });

  test('wearing a piece and tapping it again takes it off', () {
    expect(dressHats.length, greaterThanOrEqualTo(3));
    expect(dressShirts.length, greaterThanOrEqualTo(3));
    expect(dressShoes.length, greaterThanOrEqualTo(3));

    final hat = dressHats[0];
    final shirt = dressShirts[0];
    var look = const DollOutfit();
    expect(look.wearing(hat.id), isFalse);

    look = look.toggle(hat);
    expect(look.hatId, hat.id);
    expect(look.wearing(hat.id), isTrue);

    look = look.toggle(shirt);
    expect(look.shirtId, shirt.id);
    expect(look.wearing(hat.id), isTrue);

    look = look.toggle(hat);
    expect(look.hatId, isNull);
    expect(look.wearing(hat.id), isFalse);
    expect(look.shirtId, shirt.id);
  });

  test('catalog has 60+ items across 9 slots and 10 curated style presets', () {
    expect(DressSlot.values.length, 9);
    expect(dressCatalog.length, greaterThanOrEqualTo(60));
    expect(dressPresets.length, 10);

    for (final preset in dressPresets) {
      expect(preset.outfit.hasAny, isTrue);
      for (final slot in DressSlot.values) {
        final id = preset.outfit.idFor(slot);
        if (id != null) {
          expect(dressPieceById(id), isNotNull, reason: 'preset ${preset.id} unknown $id');
        }
      }
    }

    final randGirl = DollOutfit.random(isBoy: false);
    final randBoy = DollOutfit.random(isBoy: true);
    expect(randGirl.shirtId, isNotNull);
    expect(randBoy.shirtId, isNotNull);
  });

  testWidgets('the dress toy fits a phone and a wide window', (tester) async {
    final semantics = tester.ensureSemantics();
    addTearDown(() => tester.binding.setSurfaceSize(null));
    try {
      for (final size in const [
        Size(390, 844),
        Size(600, 800),
        Size(1024, 768),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(_app(const DressGameScreen()));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_app(const DressGameScreen()));
      await tester.pump();

      final hat = find.byKey(const ValueKey('dress-hat-top'));
      await tester.tap(hat);
      await tester.pump();
      expect(
        tester.getSemantics(hat).flagsCollection.isSelected,
        Tristate.isTrue,
      );

      await tester.tap(hat);
      await tester.pump();
      expect(
        tester.getSemantics(hat).flagsCollection.isSelected,
        Tristate.isFalse,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      semantics.dispose();
    }
  });
}

Widget _app(Widget home) {
  return ProviderScope(
    child: MaterialApp(
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: home,
    ),
  );
}
