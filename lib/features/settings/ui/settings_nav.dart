import 'package:flutter/cupertino.dart';

import 'app_settings_screen.dart';

void openAppSettings(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const AppSettingsScreen()),
);

/// Keys are bundled in the app; the keys screen is hidden from users.
void openApiSettings(BuildContext context) {}
