import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/storage/storage.dart';
import 'core/ui/motion.dart';
import 'core/widgets/home_screen_widget.dart';
import 'features/health/logic/health_reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep decoded image RAM bounded on mid/low-end phones while preserving smooth scrolling.
  PaintingBinding.instance.imageCache
    ..maximumSize = 180
    ..maximumSizeBytes = 64 << 20;
  await Storage.init();
  HealthReminders.init();
  // Preload bundled emoji SVG manifest & widget sync without blocking first frame.
  unawaited(EmojiIcon.warmAssetManifest());
  unawaited(HomeScreenWidget.sync().catchError((_) {}));
  runApp(const ProviderScope(child: HomeApp()));
}
