import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:home_helper/app/theme.dart';
import 'package:home_helper/core/storage/storage.dart';
import 'package:home_helper/core/ui/motion.dart';
import 'package:home_helper/features/coloring/data/color_by_numbers_scenes.dart';
import 'package:home_helper/features/coloring/logic/coloring_engine.dart';
import 'package:home_helper/features/mom/ui/mom_shell.dart';

void main() {
  testWidgets('Performance benchmark snapshot', (tester) async {
    late Stopwatch swStorage;
    late Stopwatch swFlood;
    late Stopwatch swAutoColor;
    late Stopwatch swPaths;
    late Stopwatch swBlur;
    var totalAssetDiskBytes = 0;
    var jpgCount = 0;
    var pngCount = 0;
    var estFullDecodedRamBytes = 0;
    var estCachedDecodedRamBytes = 0;

    await tester.runAsync(() async {
      final tmpDir = Directory.systemTemp.createTempSync('perf_bench_');
      try {
        await Storage.initForTest(tmpDir.path);
        await Storage.write(StorageKeys.spotlightMomDone, true);

        // 1. Storage read throughput (1,000 reads of a realistic ~10KB JSON payload)
        final bigPayload = [
          for (var i = 0; i < 60; i++)
            {
              'id': 'item_$i',
              'title': 'فيديو تعليمي للأطفال رقم $i',
              'channel': 'قناة أطفال',
              'duration': 320 + i,
              'tags': ['أطفال', 'تعليم', 'قصص', 'أناشيد'],
            },
        ];
        await Storage.write(StorageKeys.youtubeSearchCache, bigPayload);
        swStorage = Stopwatch()..start();
        for (var i = 0; i < 1000; i++) {
          final v = Storage.read(StorageKeys.youtubeSearchCache);
          expect(v, isNotNull);
        }
        swStorage.stop();

        // 2. Coloring flood-fill & autoColorPlate on a 560x560 plate with 25 regions
        final rgb = Uint8List.fromList(List.filled(560 * 560 * 3, 245));
        // Draw a 5x5 black ink grid (25 distinct regions)
        for (var k = 1; k < 5; k++) {
          final line = (560 * k) ~/ 5;
          for (var x = 0; x < 560; x++) {
            final o1 = (line * 560 + x) * 3;
            rgb[o1] = rgb[o1 + 1] = rgb[o1 + 2] = 0;
            final o2 = (x * 560 + line) * 3;
            rgb[o2] = rgb[o2 + 1] = rgb[o2 + 2] = 0;
          }
        }
        final plate = ColoringPlate(
          width: 560,
          height: 560,
          rgb: rgb,
          lineArt: true,
        );
        final paintBuf = Int32List(560 * 560);
        swFlood = Stopwatch()..start();
        flood(plate, paintBuf, 20 * 560 + 20, 0xFFE45C8A);
        swFlood.stop();

        swAutoColor = Stopwatch()..start();
        autoColorPlate(plate, const [0xFFE45C8A, 0xFF4B8FE8, 0xFF43A047, 0xFFFFCA28]);
        swAutoColor.stop();

        // 3. ColorByNumbers cached path lookup cost (60 frames x all 12 scenes)
        const canvasSize = Size(360, 360);
        swPaths = Stopwatch()..start();
        for (var f = 0; f < 60; f++) {
          for (final s in colorByNumbersScenes) {
            s.cachedPathsFor(canvasSize);
          }
        }
        swPaths.stop();

        // 4. RadialGradient orb drawing cost (same 400 draws, replacing MaskFilter.blur(64))
        swBlur = Stopwatch()..start();
        for (var i = 0; i < 400; i++) {
          final rec = ui.PictureRecorder();
          final c = Canvas(rec);
          for (final orb in const [
            (Offset(100, 100), 185.0),
            (Offset(260, 140), 171.0),
            (Offset(180, 420), 205.0),
          ]) {
            c.drawCircle(
              orb.$1,
              orb.$2,
              Paint()
                ..shader = const RadialGradient(
                  stops: [0.0, 0.52, 1.0],
                  colors: [Color(0x28E45C8A), Color(0x11E45C8A), Color(0x00E45C8A)],
                ).createShader(Rect.fromCircle(center: orb.$1, radius: orb.$2)),
            );
          }
          rec.endRecording().dispose();
        }
        swBlur.stop();

        // 5. Measure disk & decoded bitmap footprint of bundled images
        for (final dirPath in ['assets/islamic_stories', 'assets/lunch_box', 'assets/lunch_pack']) {
          final dir = Directory(dirPath);
          if (!dir.existsSync()) continue;
          for (final ent in dir.listSync(recursive: true).whereType<File>()) {
            final name = ent.path.toLowerCase();
            if (name.endsWith('.jpg') || name.endsWith('.jpeg')) {
              jpgCount++;
              totalAssetDiskBytes += ent.lengthSync();
              estFullDecodedRamBytes += 1024 * 1024 * 4;
              estCachedDecodedRamBytes += 480 * 480 * 4;
            } else if (name.endsWith('.png')) {
              pngCount++;
              totalAssetDiskBytes += ent.lengthSync();
              final bytes = ent.readAsBytesSync();
              if (bytes.length >= 24 && bytes[0] == 0x89 && bytes[1] == 0x50) {
                final bd = ByteData.sublistView(bytes);
                final w = bd.getUint32(16);
                final h = bd.getUint32(20);
                estFullDecodedRamBytes += w * h * 4;
                final cw = w > 520 ? 520 : w;
                final ch = (h * cw / w).round();
                estCachedDecodedRamBytes += cw * ch * 4;
              }
            }
          }
        }
      } finally {
        tmpDir.deleteSync(recursive: true);
      }
    });

    // 6. MomShell startup widget tree & active animations
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const MomShell(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final floatingAll = tester
        .widgetList<FloatingMotion>(
          find.byType(FloatingMotion, skipOffstage: false),
        )
        .length;
    final activeTickers = tester.binding.transientCallbackCount;
    final totalElements = find
        .byWidgetPredicate((_) => true, skipOffstage: false)
        .evaluate()
        .length;

    // ignore: avoid_print
    print('''
=== PERF BENCHMARK ===
storage_1000_reads_ms: ${swStorage.elapsedMilliseconds}
flood_1_region_ms: ${swFlood.elapsedMilliseconds}
autoColor_25_regions_ms: ${swAutoColor.elapsedMilliseconds}
cbn_60x12_paths_ms: ${swPaths.elapsedMilliseconds}
blur_400_draws_us: ${swBlur.elapsedMicroseconds}
mom_shell_floating_motions_total: $floatingAll
mom_shell_active_tickers: $activeTickers
mom_shell_mounted_widgets: $totalElements
assets_jpg_png_count: ${jpgCount + pngCount} (jpg=$jpgCount, png=$pngCount)
assets_disk_mb: ${(totalAssetDiskBytes / 1024 / 1024).toStringAsFixed(2)}
est_full_rgba_mb: ${(estFullDecodedRamBytes / 1024 / 1024).toStringAsFixed(1)}
est_cached_rgba_mb: ${(estCachedDecodedRamBytes / 1024 / 1024).toStringAsFixed(1)}
======================
''');
  });
}
