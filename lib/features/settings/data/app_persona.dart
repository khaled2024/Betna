import 'package:flutter/material.dart';

import '../../../app/theme.dart';

/// Who the app is speaking to — drives Arabic gender and the brand color.
enum AppPersona {
  feminine,
  masculine;

  bool get isFeminine => this == AppPersona.feminine;

  String label(bool isArabic) => isArabic
      ? (isFeminine ? 'مؤنث' : 'مذكر')
      : (isFeminine ? 'Feminine' : 'Masculine');

  /// Short vocative shown big on the picker.
  String callWord(bool isArabic) => isArabic
      ? (isFeminine ? 'أنتي' : 'إنت')
      : (isFeminine ? 'You ♀' : 'You ♂');

  String subtitle(bool isArabic) => isArabic
      ? (isFeminine ? 'كلام دافي بصيغة الماما' : 'كلام واضح بصيغة البابا')
      : (isFeminine ? 'Warm words in mom’s tone' : 'Clear words in dad’s tone');

  String colorLabel(bool isArabic) => isArabic
      ? (isFeminine ? 'وردي' : 'أزرق')
      : (isFeminine ? 'Pink' : 'Blue');

  String sampleLine(bool isArabic) => isArabic
      ? (isFeminine ? 'دوسي هنا… وجربي تاني 💕' : 'دوس هنا… وجرب تاني 💙')
      : (isFeminine ? 'Tap here… and try again 💕' : 'Tap here… and try again 💙');

  String get emoji => isFeminine ? '🌸' : '🌊';

  IconData get icon => isFeminine ? Icons.woman_rounded : Icons.man_rounded;

  Color get accent => isFeminine ? feminineAccent : masculineAccent;

  Color get accentSoft => isFeminine ? feminineSoft : masculineSoft;

  List<Color> get gradient => isFeminine ? feminineGradient : masculineGradient;

  static AppPersona fromStorage(Object? raw) {
    if (raw == 'masculine') return AppPersona.masculine;
    return AppPersona.feminine;
  }

  String get storageKey => name;
}
