import 'package:flutter/material.dart';

/// App UI + AI content language.
enum AppLanguage {
  arabic,
  english;

  bool get isArabic => this == AppLanguage.arabic;
  bool get isEnglish => this == AppLanguage.english;

  String get label => isArabic ? 'العربية' : 'English';

  String get nativeLabel => isArabic ? 'عربي' : 'English';

  String get subtitle => isArabic
      ? 'الواجهة والحواديت والمساعد بالعربي'
      : 'UI, stories and assistant in English';

  /// Letter badge instead of flag emoji (flags often show as "?" on simulators).
  String get emoji => isArabic ? 'AR' : 'EN';

  Locale get locale => Locale(isArabic ? 'ar' : 'en');

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  static AppLanguage fromStorage(Object? raw) {
    if (raw == 'english') return AppLanguage.english;
    return AppLanguage.arabic;
  }

  String get storageKey => name;
}
