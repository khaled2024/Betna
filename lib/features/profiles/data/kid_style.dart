import 'package:flutter/material.dart';

/// Kid gender for profile copy, defaults, and suggested accents.
enum KidGender {
  girl,
  boy;

  bool get isGirl => this == KidGender.girl;

  String label(bool isArabic) => isArabic
      ? (isGirl ? 'بنت' : 'ولد')
      : (isGirl ? 'Girl' : 'Boy');

  IconData get icon => isGirl ? Icons.girl_rounded : Icons.boy_rounded;

  Color get defaultAccent => isGirl ? kidGirlAccent : kidBoyAccent;

  String get defaultEmoji => isGirl ? '👧' : '👦';

  static KidGender fromStorage(Object? raw) {
    if (raw == 'boy') return KidGender.boy;
    return KidGender.girl;
  }
}

const kidGirlAccent = Color(0xFFFF6F9C);
const kidBoyAccent = Color(0xFF5B9BD5);

/// Soft suggested accents for the kid profile card and kids area.
const kidAccentChoices = <Color>[
  kidGirlAccent,
  Color(0xFFFF8A65),
  Color(0xFFE07AD5),
  Color(0xFFFFB347),
  kidBoyAccent,
  Color(0xFF4ECDC4),
  Color(0xFF7EBF8A),
  Color(0xFF8B7EC8),
];

const girlNameSuggestions = [
  'ليلوله',
  'لولو',
  'ليلي',
  'لوله',
  'لولا',
  'ليلى',
  'لوليتا',
  'لولوتي',
  'نونو',
  'الأميرة',
];

const boyNameSuggestions = [
  'مروان',
  'آدم',
  'يوسف',
  'علي',
  'كريم',
  'زياد',
  'حسن',
  'عمر',
  'يحيى',
  'الأمير',
];

const momNameSuggestions = [
  'مراميرو',
  'ماما',
  'مرمر',
  'ميرو',
  'ميمي',
  'مرا',
  'ميمو',
  'مرمرة',
  'مرام',
  'ماما ميرو',
];

const girlEmojiSuggestions = [
  '👧', '👶', '🧒', '👸', '🧚', '🐰', '🦄', '🐱', '🐻', '🐼', '🐶', '🦊',
  '🐥', '🦋', '🦩', '🌸', '🌺', '🌼', '🌈', '⭐', '🌟', '🍓', '🍭', '🍦',
  '🧁', '🎀', '🩰', '🎈', '🧸', '🪄', '🫧', '💖',
];

const boyEmojiSuggestions = [
  '👦', '👶', '🧒', '🦸', '🧙', '🐯', '🦁', '🐶', '🦊', '🐻', '🐼', '🦖',
  '🚀', '⚽', '🏀', '🎮', '🏎️', '✈️', '🌟', '⭐', '🌈', '🦕', '🐬', '🦈',
  '🍦', '🍪', '🍩', '🎈', '🎯', '🧩', '🪄', '💙',
];

const momEmojiSuggestions = [
  '👩', '👩‍🦱', '👩‍🦰', '🧕', '👩‍🍳', '👸', '💐', '🌷', '🌹', '🌺', '🌻', '🌼',
  '🪻', '🦋', '🦩', '☕', '🍵', '🫖', '🧁', '🍪', '🍰', '💜', '🩷', '💖',
  '💝', '🤍', '⭐', '✨', '🌞', '🌙', '💅', '💄', '👗', '👒', '🪴', '🪞',
  '🧺', '📖', '🎵', '🎨', '🧵', '🧶',
];

final kidAvatarPresets = [for (var i = 1; i <= 12; i++) 'assets/avatars/kid_$i.svg'];
final momAvatarPresets = [for (var i = 1; i <= 12; i++) 'assets/avatars/mom_$i.svg'];

/// True when [argb] is unset or still one of the gender stock defaults.
bool isStockKidAccent(int? argb) =>
    argb == null ||
    argb == KidGender.girl.defaultAccent.toARGB32() ||
    argb == KidGender.boy.defaultAccent.toARGB32();
