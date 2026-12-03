import 'package:flutter/material.dart';

/// Persisted appearance preference.
enum AppThemeMode {
  system,
  light,
  dark;

  ThemeMode get material => switch (this) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      };

  String get storageKey => name;

  static AppThemeMode fromStorage(Object? raw) {
    return switch (raw) {
      'light' => AppThemeMode.light,
      'dark' => AppThemeMode.dark,
      _ => AppThemeMode.system,
    };
  }

  String label(bool isArabic) => switch (this) {
        AppThemeMode.system => isArabic ? 'تلقائي' : 'System',
        AppThemeMode.light => isArabic ? 'فاتح' : 'Light',
        AppThemeMode.dark => isArabic ? 'داكن' : 'Dark',
      };

  String subtitle(bool isArabic) => switch (this) {
        AppThemeMode.system => isArabic ? 'يتبع إعدادات الجهاز' : 'Follow device setting',
        AppThemeMode.light => isArabic ? 'خلفية ورق دافية' : 'Warm paper look',
        AppThemeMode.dark => isArabic ? 'ليل فحمي ناعم' : 'Soft charcoal night',
      };

  String get emoji => switch (this) {
        AppThemeMode.system => '⚙️',
        AppThemeMode.light => '☀️',
        AppThemeMode.dark => '🌙',
      };

  IconData get icon => switch (this) {
        AppThemeMode.system => Icons.brightness_auto_rounded,
        AppThemeMode.light => Icons.wb_sunny_rounded,
        AppThemeMode.dark => Icons.bedtime_rounded,
      };
}
