import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/data/kid_models.dart';
import 'package:home_helper/features/kids/games/data/pattern_game.dart';
import 'package:home_helper/features/kids/games/ui/pattern_game_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('pattern_game');
    await Storage.initForTest(dir.path);
  });

  setUp(() async {
    await Storage.write(patternClearedKey, 0);
    await Storage.write(StorageKeys.kidSettings, const KidSettings().toJson());
    await Storage.write(StorageKeys.watchUsage, {
      'date': '2000-01-01',
      'secondsWatched': 0,
    });
  });

  test('hub can open the screen with no arguments', () {
    const screen = PatternGameScreen();
    expect(screen.level, 0);
    expect(screen.seed, isNull);
  });

  test('each level has one choice that continues the pattern', () {
    const periods = [1, 2, 3];
    const shownCounts = [3, 4, 5];
    const choiceCounts = [2, 3, 3];

    for (var level = 0; level < 3; level++) {
      for (var seed = 0; seed < 24; seed++) {
        final puzzle = PatternPuzzle.deal(level: level, random: Random(seed));
        final period = periods[level];
        expect(puzzle.shown, hasLength(shownCounts[level]));
        expect(puzzle.choices, hasLength(choiceCounts[level]));
        expect(puzzle.choices.toSet(), hasLength(choiceCounts[level]));
        expect(puzzle.shown.take(period).toSet(), hasLength(period));
        for (var i = 0; i < puzzle.shown.length; i++) {
          expect(puzzle.shown[i], puzzle.shown[i % period]);
        }
        final next = puzzle.shown[puzzle.shown.length % period];
        expect(puzzle.answer, next);
        expect(puzzle.choices.where((emoji) => emoji == next), hasLength(1));
        final hits = [
          for (var i = 0; i < puzzle.choices.length; i++)
            if (puzzle.correct(i)) i,
        ];
        expect(hits, hasLength(1));
        expect(puzzle.choices[hits.single], next);
        expect(puzzle.correct(-1), isFalse);
        expect(puzzle.correct(puzzle.choices.length), isFalse);

        if (level == 0) {
          final outsiders = puzzle.choices.where((emoji) => emoji != next);
          expect(outsiders, hasLength(1));
          expect(puzzle.shown, isNot(contains(outsiders.single)));
        } else if (level == 1) {
          expect(puzzle.choices, contains(puzzle.shown[0]));
          expect(puzzle.choices, contains(puzzle.shown[1]));
          final outsiders = puzzle.choices.where(
            (emoji) => !puzzle.shown.contains(emoji),
          );
          expect(outsiders, hasLength(1));
        } else {
          for (final choice in puzzle.choices) {
            expect(puzzle.shown, contains(choice));
          }
        }
      }
    }
  });

  test('levels outside 0 to 2 use the nearest pattern', () {
    for (var seed = 0; seed < 8; seed++) {
      final low = PatternPuzzle.deal(level: -3, random: Random(seed));
      final first = PatternPuzzle.deal(level: 0, random: Random(seed));
      expect(low.shown, first.shown);
      expect(low.answer, first.answer);
      expect(low.choices, first.choices);

      final high = PatternPuzzle.deal(level: 6, random: Random(seed));
      final last = PatternPuzzle.deal(level: 2, random: Random(seed));
      expect(high.shown, last.shown);
      expect(high.answer, last.answer);
      expect(high.choices, last.choices);
    }
  });

  test('clearing a level stores the best count', () async {
    expect(readPatternCleared(), 0);
    await writePatternCleared(0);
    expect(Storage.read(patternClearedKey), 1);
    await writePatternCleared(0);
    expect(readPatternCleared(), 1);
    await writePatternCleared(2);
    expect(readPatternCleared(), 3);
  });

  testWidgets('pattern game fits a phone and a wide window', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [const Size(390, 844), const Size(1024, 768)]) {
      for (final level in [0, 1, 2]) {
        await _pump(tester, size, PatternGameScreen(level: level, seed: 3));
        expect(tester.takeException(), isNull);
        expect(find.text('كمّل الصف'), findsOneWidget);
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('a wrong tap stays on the round, and four right taps win', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const seed = 4;
    await _pump(
      tester,
      const Size(390, 844),
      const PatternGameScreen(level: 0, seed: seed),
    );

    final first = PatternPuzzle.deal(level: 0, random: Random(seed));
    final wrong = first.choices.indexWhere((emoji) => emoji != first.answer);
    await tester.tap(find.byKey(ValueKey('pattern-choice-$wrong-0')));
    await tester.pump();
    expect(find.byKey(const ValueKey('pattern-row-0')), findsOneWidget);
    expect(find.text('تاني'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (var round = 0; round < patternRoundsToClear; round++) {
      final puzzle = PatternPuzzle.deal(level: 0, random: Random(seed + round));
      final index = puzzle.choices.indexOf(puzzle.answer);
      await tester.tap(find.byKey(ValueKey('pattern-choice-$index-$round')));
      await tester.pump();
    }
    expect(find.text('برافو!'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pump();
    expect(readPatternCleared(), 1);

    await tester.tap(find.text('المستوى الجاي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('إيه اللي بعد كده · مستوى 2'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _pump(
      tester,
      const Size(1024, 768),
      const PatternGameScreen(level: 2, seed: 8),
    );
    for (var round = 0; round < patternRoundsToClear; round++) {
      final puzzle = PatternPuzzle.deal(level: 2, random: Random(8 + round));
      final index = puzzle.choices.indexOf(puzzle.answer);
      await tester.tap(find.byKey(ValueKey('pattern-choice-$index-$round')));
      await tester.pump();
    }
    expect(find.text('برافو!'), findsWidgets);
    expect(find.text('المستوى الجاي'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

Future<void> _pump(WidgetTester tester, Size size, Widget home) async {
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    ),
  );
  await tester.pump();
}
