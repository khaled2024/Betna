import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/storage/storage.dart';
import 'core/widgets/home_screen_widget.dart';
import 'features/health/logic/health_reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Storage.init();
  HealthReminders.init();
  // Ignore widget sync failures (e.g. desktop / missing native setup).
  unawaited(HomeScreenWidget.sync().catchError((_) {}));
  runApp(const ProviderScope(child: HomeApp()));
}
