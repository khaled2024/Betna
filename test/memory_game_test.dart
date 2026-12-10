import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/data/kid_models.dart';
import 'package:home_helper/features/kids/games/data/color_game.dart';
import 'package:home_helper/features/kids/games/data/count_game.dart';
import 'package:home_helper/features/kids/games/data/find_game.dart';
import 'package:home_helper/features/kids/games/data/game_progress.dart';
import 'package:home_helper/features/kids/games/data/memory_game.dart';
import 'package:home_helper/features/kids/games/data/mole_game.dart';
import 'package:home_helper/features/kids/games/data/more_game.dart';
import 'package:home_helper/features/kids/games/data/odd_game.dart';
import 'package:home_helper/features/kids/games/data/snakes_game.dart';
import 'package:home_helper/features/kids/games/data/ttt_game.dart';
import 'package:home_helper/features/kids/games/logic/games_provider.dart';
import 'package:home_helper/features/kids/games/ui/color_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/games_hub_screen.dart';
import 'package:home_helper/features/kids/games/ui/memory_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/more_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/odd_game_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp('kid_games');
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

  group('memory board', () {
    test('deals pairs and a match clears them', () {
      final board = MemoryBoard.deal(pairs: 2, random: Random(1));
      expect(board.cards, hasLength(4));
      for (var pair = 0; pair < 2; pair++) {
        expect(board.cards.where((c) => c.pair == pair), hasLength(2));
      }

      final first = _indexes(board, 0);
      final opened = board.flip(first[0]);
      expect(opened.up, [first[0]]);
      final matched = opened.flip(first[1]);
      expect(matched.matched, {0});
      expect(matched.up, isEmpty);
      expect(matched.won, isFalse);
      expect(identical(matched.flip(first[0]), matched), isTrue);
    });

    test('a mismatch stays up until it is hidden, and blocks other taps', () {
      final board = MemoryBoard.deal(pairs: 2, random: Random(1));
      final a = _indexes(board, 0).first;
      final b = _indexes(board, 1).first;
      final pending = board.flip(a).flip(b);
      expect(pending.pendingMismatch, isTrue);
      expect(identical(pending.flip(_indexes(board, 0).last), pending), isTrue);
      final hidden = pending.hideMismatch();
      expect(hidden.up, isEmpty);
      expect(hidden.matched, isEmpty);
    });

    test('clearing every pair wins', () {
      var board = MemoryBoard.deal(pairs: 2, random: Random(1));
      for (var pair = 0; pair < 2; pair++) {
        final indexes = _indexes(board, pair);
        board = board.flip(indexes[0]).flip(indexes[1]);
      }
      expect(board.won, isTrue);
    });

    test('levels unlock in order and the grid follows the window width', () {
      expect(memoryLevelUnlocked(level: 0, cleared: 0), isTrue);
      expect(memoryLevelUnlocked(level: 1, cleared: 0), isFalse);
      expect(memoryLevelUnlocked(level: 1, cleared: 1), isTrue);
      expect(memoryLevelUnlocked(level: 2, cleared: 3), isTrue);
      expect(memoryGridColumns(390), 2);
      expect(memoryGridColumns(390, 12), 4);
      expect(memoryGridColumns(700), 4);
      expect(memoryGridColumns(1024), 5);
    });

    test('count choices include the answer, and find includes the target', () {
      final count = CountPuzzle.deal(maxCount: 5, random: Random(1));
      expect(count.answer, inInclusiveRange(1, 5));
      expect(count.choices, hasLength(3));
      expect(count.choices.where((n) => n == count.answer), hasLength(1));

      final find = FindPuzzle.deal(choices: 4, random: Random(2));
      expect(find.options, hasLength(4));
      expect(
        find.options.map((face) => face.emoji),
        contains(find.target.emoji),
      );
      expect(findGridColumns(390, 6), 2);
      expect(findGridColumns(700, 6), 3);
      expect(nextGameLevel(0, 3), 0);
      expect(nextGameLevel(2, 3), 2);
      expect(nextGameLevel(3, 3), 2);
    });

    test('mole stays long enough for a child and skips the last hole', () {
      expect(moleStayFor(0), greaterThanOrEqualTo(3000));
      expect(moleStayFor(2), greaterThanOrEqualTo(2000));
      expect(moleGapFor(2), greaterThanOrEqualTo(500));
      expect(moleHitsFor(2), lessThanOrEqualTo(8));
      final rng = Random(1);
      var previous = -1;
      for (var i = 0; i < 20; i++) {
        final round = MoleRound.spawn(holes: 9, avoid: previous, random: rng);
        expect(round.active, isNot(previous));
        expect(round.active, inInclusiveRange(0, 8));
        previous = round.active;
      }
    });

    test('odd, more, and color puzzles have one clear answer', () {
      final odd = OddPuzzle.deal(tiles: 4, random: Random(3));
      expect(odd.tiles, hasLength(4));
      expect(
        odd.tiles.where((tile) => tile == odd.tiles[odd.oddIndex]),
        hasLength(1),
      );
      expect(odd.correct(odd.oddIndex), isTrue);

      final more = MorePuzzle.deal(minGap: 3, maxCount: 5, random: Random(4));
      expect((more.left - more.right).abs(), greaterThanOrEqualTo(3));
      expect(more.left == more.right, isFalse);
      final bigger = more.answer == 0 ? more.left : more.right;
      final smaller = more.answer == 0 ? more.right : more.left;
      expect(bigger, greaterThan(smaller));

      final color = ColorPuzzle.deal(choices: 3, random: Random(5));
      expect(color.choices, hasLength(3));
      expect(
        color.choices.map((paint) => paint.argb),
        contains(color.target.argb),
      );
      expect(
        color.choices.indexWhere((paint) => paint.argb == color.target.argb),
        color.choices.indexWhere(
          (paint) => color.correct(color.choices.indexOf(paint)),
        ),
      );
    });

    test('snakes climb and slide, and tic-tac-toe finds a winner', () {
      final climb = const SnakesBoard(cell: 2).apply(
        const SnakesTurn(roll: 1, from: 2, landed: 3, finalCell: 21, bonus: 21),
      );
      expect(climb.cell, 21);
      expect(snakesBoardSize, 100);
      expect(SnakesBoard.rowCol(1), (0, 0));
      expect(SnakesBoard.rowCol(10), (0, 9));
      expect(SnakesBoard.rowCol(11), (1, 9));

      final slide = const SnakesBoard(cell: 22).apply(
        const SnakesTurn(roll: 1, from: 22, landed: 23, finalCell: 4, bonus: 4),
      );
      expect(slide.cell, 4);

      var board = TttBoard.empty();
      board = board.play(0).play(3).play(1).play(4).play(2);
      expect(board.winner, TttWinner.kid);
    });
  });

  test('saved settings without the games flag stay on', () {
    expect(
      KidSettings.fromJson({'dailyLimitMinutes': 30}).gamesEnabled,
      isTrue,
    );
    expect(KidSettings.fromJson({'gamesEnabled': false}).gamesEnabled, isFalse);
  });

  test('clearing a memory level keeps the best score', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(gameProgressProvider.notifier);
    expect(container.read(gameProgressProvider).memoryCleared, 0);
    await notifier.clearMemoryLevel(0);
    expect(container.read(gameProgressProvider).memoryCleared, 1);
    await notifier.clearMemoryLevel(0);
    expect(container.read(gameProgressProvider).memoryCleared, 1);
    await notifier.clearMemoryLevel(2);
    expect(container.read(gameProgressProvider).memoryCleared, 3);
  });

  testWidgets('games fit a phone and a wide window, and a match celebrates', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final size in [
      const Size(390, 844),
      const Size(700, 900),
      const Size(1024, 768),
    ]) {
      await _pumpGame(tester, size);
      expect(tester.takeException(), isNull);
      await _pumpHub(tester, size);
      expect(tester.takeException(), isNull);
      for (final title in [
        'طابق',
        'عدّ',
        'دور',
        'المختلف',
        'مين أكتر',
        'اللون',
        'اضرب الخلد',
        'سلم وتعبان',
        'إكس أو',
      ]) {
        await tester.scrollUntilVisible(
          find.text(title),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(title), findsOneWidget);
      }
      await _pump(tester, size, const OddGameScreen(level: 0, seed: 1));
      expect(tester.takeException(), isNull);
      await _pump(tester, size, const OddGameScreen(level: 1, seed: 1));
      expect(tester.takeException(), isNull);
      await _pump(tester, size, const MoreGameScreen(level: 2, seed: 1));
      expect(tester.takeException(), isNull);
      await _pump(tester, size, const ColorGameScreen(level: 2, seed: 1));
      expect(tester.takeException(), isNull);
      await _pump(tester, size, const MemoryLevelsScreen());
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 1));
    }

    await _pumpGame(tester, const Size(390, 844));
    final pairs = memoryPairCounts[0];
    final board = MemoryBoard.deal(pairs: pairs, random: Random(1));
    for (var pair = 0; pair < pairs; pair++) {
      final indexes = _indexes(board, pair);
      await tester.tap(find.byKey(Key('memory-card-${indexes[0]}')));
      await tester.pump();
      await tester.tap(find.byKey(Key('memory-card-${indexes[1]}')));
      await tester.pump();
    }
    expect(find.text('برافو!'), findsNWidgets(2));

    await tester.pumpWidget(const SizedBox.shrink());
  });
}

List<int> _indexes(MemoryBoard board, int pair) => [
  for (var i = 0; i < board.cards.length; i++)
    if (board.cards[i].pair == pair) i,
];

Future<void> _pumpGame(WidgetTester tester, Size size) =>
    _pump(tester, size, const MemoryGameScreen(level: 0, seed: 1));

Future<void> _pumpHub(WidgetTester tester, Size size) =>
    _pump(tester, size, const GamesHubScreen());

Future<void> _pump(WidgetTester tester, Size size, Widget home) async {
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(_app(home));
  await tester.pump();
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
