import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/data/kid_models.dart';
import 'package:home_helper/features/kids/games/data/game_progress.dart';
import 'package:home_helper/features/kids/games/data/puzzle_game.dart';
import 'package:home_helper/features/kids/games/ui/puzzle_game_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('puzzle_game');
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

  test('a solved board is detected and place and swap are correct', () {
    expect(puzzleRoundShapes.map((shape) => shape.count), [4, 6]);
    expect(puzzleRoundShapes.first.columns, 2);
    expect(puzzleRoundShapes.first.rows, 2);
    expect(puzzleRoundShapes.last.columns, 3);
    expect(puzzleRoundShapes.last.rows, 2);

    final empty = PuzzleBoard(
      columns: 2,
      rows: 2,
      slots: const <int?>[null, null, null, null],
      loose: const [0, 1, 2, 3],
    );
    expect(empty.solved, isFalse);

    final placed = empty.place(1, 1);
    expect(placed.slots, <int?>[null, 1, null, null]);
    expect(placed.loose, [0, 2, 3]);
    expect(placed.solved, isFalse);
    expect(identical(placed.place(1, 0), placed), isTrue);
    expect(identical(placed.place(0, 1), placed), isTrue);

    var board = empty;
    for (var piece = 0; piece < 4; piece++) {
      board = board.place(piece, piece);
    }
    expect(board.loose, isEmpty);
    expect(board.solved, isTrue);

    final wrong = PuzzleBoard(
      columns: 2,
      rows: 2,
      slots: const <int?>[1, 0, 2, 3],
      loose: const [],
    );
    expect(wrong.solved, isFalse);
    expect(identical(wrong.swap(0, 0), wrong), isTrue);
    expect(identical(wrong.swap(0, 4), wrong), isTrue);
    final fixed = wrong.swap(0, 1);
    expect(fixed.slots, <int?>[0, 1, 2, 3]);
    expect(fixed.solved, isTrue);

    final one = empty.place(0, 0);
    expect(identical(one.swap(0, 1), one), isTrue);
    final moved = one.move(0, 2);
    expect(moved.slots, <int?>[null, null, 0, null]);
    expect(moved.loose, [1, 2, 3]);
    expect(identical(one.move(1, 2), one), isTrue);

    final shuffled = PuzzleBoard.shuffled(
      columns: 3,
      rows: 2,
      random: Random(1),
    );
    expect(shuffled.loose, hasLength(6));
    expect(shuffled.slots.every((slot) => slot == null), isTrue);
    expect(shuffled.solved, isFalse);
  });

  testWidgets('puzzle fits a phone and a wide window', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in const [Size(390, 844), Size(1024, 768)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_app(const PuzzleGameScreen(seed: 1)));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(_app(const PuzzleGameScreen(seed: 1)));
    await tester.pump();
    final board = PuzzleBoard.shuffled(columns: 2, rows: 2, random: Random(1));
    for (final piece in board.loose) {
      await tester.tap(find.byKey(Key('puzzle-loose-$piece')));
      await tester.pump();
      await tester.tap(find.byKey(Key('puzzle-slot-$piece')));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('المستوى الجاي'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1024, 768));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('المستوى الجاي'));
    await tester.pump();
    expect(find.byKey(const Key('puzzle-slot-5')), findsOneWidget);
    expect(find.byKey(const Key('puzzle-loose-5')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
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
