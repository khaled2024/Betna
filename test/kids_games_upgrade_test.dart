import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/features/kids/games/data/jigsaw_game.dart';
import 'package:home_helper/features/kids/games/data/letters_game.dart';
import 'package:home_helper/features/kids/games/data/ttt_game.dart';
import 'package:home_helper/features/kids/games/ui/balance_scale_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/balloon_pop_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/brush_teeth_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/color_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/connect_dots_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/count_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/dress_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/find_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/games_hub_screen.dart';
import 'package:home_helper/features/kids/games/ui/jigsaw_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/letter_fishing_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/letters_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/little_chef_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/memory_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/mole_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/more_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/odd_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/pattern_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/piano_music_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/pillars_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/puzzle_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/scavenger_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/shadow_match_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/snakes_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/ttt_game_screen.dart';
import 'package:home_helper/features/kids/games/ui/water_pipes_game_screen.dart';
import 'package:home_helper/features/kids/pet/data/pet_models.dart';
import 'package:home_helper/features/kids/pet/ui/pet_screen.dart';
import 'package:home_helper/features/kids/ui/hero_certificate_screen.dart';

Widget _wrap(Widget child, {ThemeMode mode = ThemeMode.light}) => ProviderScope(
  child: MaterialApp(
    theme: ThemeData.light(useMaterial3: true),
    darkTheme: ThemeData.dark(useMaterial3: true),
    themeMode: mode,
    home: child,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('kids_games_upgrade');
    await Storage.initForTest(dir.path);
  });

  group('Tic-Tac-Toe AI & winningLine', () {
    test('detects winningLine accurately', () {
      var board = TttBoard.empty();
      // Kid: 0, 1, 2; Parent: 3, 4
      board = board.play(0).play(3).play(1).play(4).play(2);
      expect(board.winner, TttWinner.kid);
      expect(board.winningLine, [0, 1, 2]);
    });

    test('bot plays a valid open move and takes winning shot', () {
      var board = TttBoard.empty();
      // Kid plays 0, Bot plays 3, Kid plays 8, Bot plays 4, Kid plays 6 -> Bot wins at 5!
      board = board.play(0).play(3).play(8).play(4).play(6);
      expect(board.kidTurn, isFalse);
      final botIdx = board.pickBotMove(1);
      expect(botIdx, 5);
    });
  });

  group('All 20 upgraded kids games + Hub render cleanly in Light & Dark', () {
    final screens = <(String, Widget Function())>[
      ('GamesHub', () => const GamesHubScreen()),
      ('Find', () => const FindGameScreen(level: 0, seed: 1)),
      ('Odd', () => const OddGameScreen(level: 0, seed: 1)),
      ('Count', () => const CountGameScreen(level: 0, seed: 1)),
      ('Color', () => const ColorGameScreen(level: 0, seed: 1)),
      ('More', () => const MoreGameScreen(level: 0, seed: 1)),
      ('Pattern', () => const PatternGameScreen(seed: 1)),
      ('Ttt', () => const TttGameScreen()),
      ('Mole', () => const MoleGameScreen(level: 0, seed: 1)),
      ('ShadowMatch', () => const ShadowMatchGameScreen()),
      ('WaterPipes', () => const WaterPipesGameScreen()),
      ('LetterFishing', () => const LetterFishingGameScreen()),
      ('BalanceScale', () => const BalanceScaleGameScreen()),
      ('Pillars', () => const PillarsGameScreen()),
      ('BrushTeeth', () => const BrushTeethGameScreen()),
      ('Letters', () => const LettersGameScreen()),
      ('Scavenger', () => const ScavengerGameScreen()),
      ('Memory', () => const MemoryGameScreen(level: 0, seed: 1)),
      ('Snakes', () => const SnakesGameScreen(seed: 1)),
      ('Puzzle', () => const PuzzleGameScreen(seed: 1)),
      ('Jigsaw', () => const JigsawGameScreen()),
      ('LittleChef', () => const LittleChefGameScreen()),
      ('PianoMusic', () => const PianoMusicGameScreen()),
      ('BalloonPop', () => const BalloonPopGameScreen()),
      ('ConnectDots', () => const ConnectDotsGameScreen()),
      ('PetRoom', () => const PetScreen()),
      ('HeroCertificate', () => const HeroCertificateScreen()),
      ('Dress', () => const DressGameScreen()),
    ];

    for (final (name, build) in screens) {
      testWidgets('$name fits phone Light and wide Dark without errors', (
        tester,
      ) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Phone portrait Light Mode
        await tester.binding.setSurfaceSize(
          name == 'PetRoom' ? const Size(480, 844) : const Size(390, 844),
        );
        await tester.pumpWidget(_wrap(build(), mode: ThemeMode.light));
        await tester.pump(const Duration(milliseconds: 900));
        expect(
          tester.takeException(),
          isNull,
          reason: '$name failed in Light phone layout',
        );

        // Tablet wide Dark Mode
        await tester.binding.setSurfaceSize(const Size(900, 700));
        await tester.pumpWidget(_wrap(build(), mode: ThemeMode.dark));
        await tester.pump(const Duration(milliseconds: 900));
        expect(
          tester.takeException(),
          isNull,
          reason: '$name failed in Dark wide layout',
        );

        // Clean unmount (dispose timers cleanly)
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    }
  });

  group('Interactive upgrades', () {
    testWidgets('Tic-Tac-Toe Robot mode responds after player taps a cell', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrap(const TttGameScreen()));
      await tester.pump();

      // Switch to Robot mode
      await tester.tap(find.textContaining('الروبوت').first);
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('ttt-0-empty')));
      await tester.pump();
      expect(find.byKey(const ValueKey('ttt-0-kid')), findsOneWidget);

      // Wait for robot move (~420ms)
      await tester.pump(const Duration(milliseconds: 600));
      final botCount = [
        for (var i = 0; i < 9; i++)
          if (find.byKey(ValueKey('ttt-$i-parent')).evaluate().isNotEmpty) i,
      ].length;
      expect(botCount, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Games Hub category filter filters games cleanly', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrap(const GamesHubScreen()));
      await tester.pump(const Duration(milliseconds: 900));

      expect(find.text('25 🎮'), findsOneWidget);

      await tester.tap(find.text('ذكاء ومنطق'));
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('9 🎮'), findsOneWidget);

      await tester.tap(find.text('الكل'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('25 🎮'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 600));
    });

    testWidgets('Balance Scale balances target melon (5) with apple (3) + orange (2)', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrap(const BalanceScaleGameScreen()));
      await tester.pump();

      await tester.tap(find.text('+3'));
      await tester.pump();
      await tester.tap(find.text('+2'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('اتوازنوا'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    });

    test('Letter tracing never completes halfway or without dots', () {
      // 1. Halfway down Alif must NOT finish
      final alif = traceLetterAt(0);
      final halfAlif = traceSegment(
        from: const LetterGuidePoint(0.50, 0.14),
        to: const LetterGuidePoint(0.50, 0.56),
      );
      expect(
        letterAllStrokesComplete(letter: alif, finger: halfAlif),
        isFalse,
      );

      // Full top-to-bottom Alif MUST finish
      final fullAlif = [
        const LetterGuidePoint(0.50, 0.14),
        ...traceSegment(
          from: const LetterGuidePoint(0.50, 0.14),
          to: const LetterGuidePoint(0.50, 0.86),
        ),
      ];
      expect(
        letterAllStrokesComplete(letter: alif, finger: fullAlif),
        isTrue,
      );

      // 2. Ba (ب) bowl ONLY without its dot must NOT finish
      final ba = traceLetterAt(1);
      final bowlOnly = ba.strokes.first.points;
      expect(
        letterAllStrokesComplete(letter: ba, finger: bowlOnly),
        isFalse,
      );

      // Ba bowl + dot MUST finish
      final bowlAndDot = [...bowlOnly, ba.strokes[1].points.first];
      expect(
        letterAllStrokesComplete(letter: ba, finger: bowlAndDot),
        isTrue,
      );
    });

    testWidgets('Letters screen does not finish early mid-stroke and completes at end', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrap(const LettersGameScreen()));
      await tester.pump();

      final rect = tester.getRect(find.byKey(const Key('letter-trace-pad')));
      // Trace only 55% of Alif and lift -> should STILL stay on Alif (ا)
      final start = Offset(rect.center.dx, rect.top + rect.height * 0.14);
      final mid = Offset(rect.center.dx, rect.top + rect.height * 0.52);
      final g1 = await tester.startGesture(start);
      for (var i = 1; i <= 8; i++) {
        await g1.moveTo(Offset.lerp(start, mid, i / 8)!);
        await tester.pump();
      }
      await g1.up();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('ألف'), findsOneWidget);

      // Continue all the way to the bottom end -> should finish & celebrate!
      final end = Offset(rect.center.dx, rect.top + rect.height * 0.86);
      final g2 = await tester.startGesture(mid);
      for (var i = 1; i <= 10; i++) {
        await g2.moveTo(Offset.lerp(mid, end, i / 10)!);
        await tester.pump();
      }
      await g2.up();
      await tester.pump();
      expect(find.textContaining('برافو'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Letter Fishing casts line and animates smoothly on tap', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrap(const LetterFishingGameScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      // Tap into the ocean stage to trigger cast, bobber & splash animation
      await tester.tapAt(const Offset(200, 520));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    test('Full Arabic (28), English (26), and Numbers (0-100 both scripts) catalog valid', () {
      expect(traceLetters.length, 28);
      expect(traceLetters.first.glyph, 'ا');
      expect(traceLetters.last.glyph, 'ي');

      expect(traceEnglishLetters.length, 26);
      expect(traceEnglishLetters.first.glyph, 'A');
      expect(traceEnglishLetters.last.glyph, 'Z');

      expect(traceNumbersArabic.length, 101);
      expect(traceNumbersWestern.length, 101);
      expect(traceNumbersArabic[0].glyph, '٠');
      expect(traceNumbersArabic[25].glyph, '٢٥');
      expect(traceNumbersArabic[25].nameAr, 'خمسة وعشرون');
      expect(traceNumbersArabic[100].glyph, '١٠٠');
      expect(traceNumbersArabic[100].nameAr, 'مائة');
      expect(traceNumbersWestern[100].glyph, '100');
      expect(traceNumbersWestern[100].nameEn, 'One Hundred');

      // Every single glyph across all 4 catalogs has valid strokes in [0..1]
      // and passes completion when traced along its own guide!
      for (final item in [
        ...traceLetters,
        ...traceEnglishLetters,
        ...traceNumbersArabic,
        ...traceNumbersWestern,
      ]) {
        expect(item.strokes, isNotEmpty, reason: '${item.glyph} has no strokes');
        for (final pt in item.guide) {
          expect(pt.x, inInclusiveRange(0.0, 1.0), reason: '${item.glyph} x');
          expect(pt.y, inInclusiveRange(0.0, 1.0), reason: '${item.glyph} y');
        }
        expect(
          letterAllStrokesComplete(letter: item, finger: item.guide),
          isTrue,
          reason: '${item.glyph} should complete when guide traced',
        );
      }
    });

    testWidgets('Letters studio switches Arabic, English A-Z, and Numbers 0-100 cleanly', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(_wrap(const LettersGameScreen()));
      await tester.pump();

      // Switch to English A-Z
      await tester.tap(find.text('A B C'));
      await tester.pump();
      expect(find.textContaining('«A»'), findsOneWidget);

      // Switch to Numbers 0-100 (Arabic-Indic default)
      await tester.tap(find.text('٠–١٠٠'));
      await tester.pump();
      expect(find.textContaining('«١»'), findsOneWidget);

      // Toggle to Western numerals (123)
      await tester.tap(find.text('123'));
      await tester.pump();
      expect(find.textContaining('«1»'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    test('Jigsaw edge grid guarantees exact interlocking symmetry & all 6 images exist', () {
      for (final scene in jigsawScenes) {
        final f = File(scene.assetPath);
        expect(f.existsSync(), isTrue, reason: 'Missing ${scene.assetPath}');
        expect(f.lengthSync(), greaterThan(50000));
      }
      for (final diff in JigsawDifficulty.values) {
        final grid = JigsawEdgeGrid(cols: diff.cols, rows: diff.rows, seed: 42);
        for (var r = 0; r < diff.rows; r++) {
          for (var c = 0; c < diff.cols; c++) {
            final e = grid.edgesFor(r, c);
            if (r == 0) expect(e.top, 0);
            if (r == diff.rows - 1) expect(e.bottom, 0);
            if (c == 0) expect(e.left, 0);
            if (c == diff.cols - 1) expect(e.right, 0);
            if (r > 0) expect(e.top, -grid.edgesFor(r - 1, c).bottom);
            if (c > 0) expect(e.left, -grid.edgesFor(r, c - 1).right);
          }
        }
      }
    });

    testWidgets('Jigsaw flows from Gallery -> Difficulty Picker (6/12/20/35) -> Board', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(900, 620));
      await tester.pumpWidget(_wrap(const JigsawGameScreen()));
      await tester.pump();

      // 1. Tap Fish scene in Gallery
      await tester.tap(find.byKey(const ValueKey('jigsaw-scene-fish')));
      await tester.pump();
      expect(find.text('السمكة الملوّنة'), findsOneWidget);
      expect(find.text('٦'), findsOneWidget);
      expect(find.text('١٢'), findsOneWidget);
      expect(find.text('٢٠'), findsOneWidget);
      expect(find.text('٣٥'), findsOneWidget);

      // 2. Pick Easy (6 pieces) -> launches interactive board
      await tester.tap(find.byKey(const ValueKey('jigsaw-diff-easy')));
      await tester.pump();
      expect(find.textContaining('0/6'), findsOneWidget);
      expect(find.byKey(const ValueKey('jigsaw-piece-0')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    test('All 38 Game SFX, studio instrument & animal audio files and Pet Shop catalog are valid', () {
      for (final name in [
        'pop',
        'snap',
        'wrong',
        'balloon_pop',
        'sizzle',
        'win',
        for (var i = 0; i < 8; i++) 'note_$i',
        for (var i = 0; i < 8; i++) 'marimba_$i',
        for (var i = 0; i < 8; i++) 'bell_$i',
        'animal_cat',
        'animal_dog',
        'animal_duck',
        'animal_cow',
        'animal_sheep',
        'animal_lion',
        'animal_frog',
        'animal_rooster',
      ]) {
        final f = File('assets/audio/sfx/$name.m4a');
        expect(f.existsSync(), isTrue, reason: 'Missing SFX $name.m4a');
        expect(f.lengthSync(), greaterThan(2000));
      }
      expect(petShopCatalog.length, greaterThanOrEqualTo(12));
    });

    testWidgets('Piano switches instruments cleanly and Little Chef animates dough tap', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 844));

      await tester.pumpWidget(_wrap(const PianoMusicGameScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.textContaining('ماريمبا'));
      await tester.pump();
      await tester.tap(find.textContaining('أجراس'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(_wrap(const LittleChefGameScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      // Tap dough stage center to trigger rolling pin & flour particles
      await tester.tapAt(const Offset(195, 420));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
