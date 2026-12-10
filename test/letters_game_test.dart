import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/data/kid_models.dart';
import 'package:home_helper/features/kids/games/data/game_progress.dart';
import 'package:home_helper/features/kids/games/data/letters_game.dart';
import 'package:home_helper/features/kids/games/ui/letters_game_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('letter_trace');
    await Storage.initForTest(dir.path);
  });

  setUp(() async {
    await Storage.write(StorageKeys.kidGames, const GameProgress().toJson());
    await Storage.write(StorageKeys.kidSettings, const KidSettings().toJson());
    await Storage.write(StorageKeys.watchUsage, {
      'date': '2000-01-01',
      'secondsWatched': 0,
    });
  });

  test('points near the guide count as progress', () {
    const guide = [
      LetterGuidePoint(0, 0),
      LetterGuidePoint(0.5, 0),
      LetterGuidePoint(1, 0),
    ];

    expect(
      letterGuideCoverage(
        guide: guide,
        finger: const [LetterGuidePoint(0.5, 0.4)],
        radius: 0.1,
      ),
      0,
    );

    expect(
      coveredGuidePoints(
        guide: guide,
        finger: const [LetterGuidePoint(0.5, 0.1), LetterGuidePoint(0.5, 0.1)],
        radius: 0.1,
      ),
      1,
      reason: 'two samples on one spot cover that spot only',
    );

    expect(
      letterGuideCoverage(
        guide: guide,
        finger: const [
          LetterGuidePoint(0.02, 0),
          LetterGuidePoint(0.5, 0),
          LetterGuidePoint(0.98, 0.02),
        ],
        radius: 0.1,
      ),
      1,
    );
    expect(
      letterTraceComplete(
        guide: guide,
        finger: const [
          LetterGuidePoint(0.02, 0),
          LetterGuidePoint(0.5, 0),
          LetterGuidePoint(0.98, 0.02),
        ],
        radius: 0.1,
      ),
      isTrue,
    );
    expect(
      letterTraceComplete(
        guide: guide,
        finger: const [LetterGuidePoint(0.5, 0)],
        radius: 0.1,
      ),
      isFalse,
    );

    final alif = traceLetterAt(0).guide;
    expect(
      letterGuideCoverage(
        guide: alif,
        finger: const [LetterGuidePoint(0.02, 0.02)],
      ),
      0,
    );
    expect(
      letterTraceComplete(guide: alif, finger: [for (final spot in alif) spot]),
      isTrue,
    );
  });

  test('opens with alif ba ta then the extra letters', () {
    expect(
      [for (final letter in traceLetters) letter.glyph],
      ['ا', 'ب', 'ت', 'ث', 'ج', 'ح', 'د', 'ر', 'س'],
    );
    expect(traceLetterAt(traceLetters.length).glyph, 'ا');
    expect(traceRoundTotal(2), 3);
    expect(traceRoundFilled(2), 2);
    expect(traceLetterIsExtra(2), isFalse);
    expect(traceRoundFilled(3), 0);
    expect(traceRoundTotal(3), traceLetters.length - traceStarterCount);
    expect(traceLetterIsExtra(3), isTrue);
    expect(traceRoundFilled(traceLetters.length), 0);
    expect(traceRoundTotal(traceLetters.length), traceStarterCount);
  });

  testWidgets('the letter stays on screen and a finger can finish it', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in const [Size(390, 844), Size(1024, 768)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_app());
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('ارسم ألف'), findsOneWidget);
      expect(find.byKey(const Key('letter-trace-pad')), findsOneWidget);

      final rect = tester.getRect(find.byKey(const Key('letter-trace-pad')));
      expect(rect.width, greaterThan(120));
      expect(rect.height, rect.width);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(size.width + 0.1));
      expect(rect.bottom, lessThanOrEqualTo(size.height + 0.1));

      final start = Offset(rect.center.dx, rect.top + rect.height * 0.10);
      final end = Offset(rect.center.dx, rect.top + rect.height * 0.92);
      final gesture = await tester.startGesture(start);
      const steps = 12;
      for (var i = 1; i <= steps; i++) {
        await gesture.moveTo(Offset.lerp(start, end, i / steps)!);
      }
      await gesture.up();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('يا سلام'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });
}

Widget _app() {
  return ProviderScope(
    child: MaterialApp(
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const LettersGameScreen(),
    ),
  );
}
