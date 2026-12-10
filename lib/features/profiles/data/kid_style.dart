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

/// Cute nicknames from whatever the parent typed. Empty input → stock lists.
List<String> suggestNamesFromInput(
  String raw, {
  required bool isKid,
  KidGender gender = KidGender.girl,
}) {
  final name = _stripTashkeel(raw.trim());
  if (name.isEmpty) {
    if (!isKid) return momNameSuggestions;
    return gender.isGirl ? girlNameSuggestions : boyNameSuggestions;
  }
  if (_looksLatin(name)) {
    return _latinNicknames(name, isKid: isKid, girl: !isKid || gender.isGirl);
  }
  return _arabicNicknames(name, isKid: isKid, girl: !isKid || gender.isGirl);
}

String _stripTashkeel(String s) =>
    s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');

bool _looksLatin(String s) => RegExp(r'^[A-Za-z].*').hasMatch(s);

/// Soft 2-letter seed: ليلى → لو ، مروان → مر ، سارة → سا
String _arabicSeed(String name) {
  var stem = name;
  if (stem.length > 2 && 'ةهياىىاأإآو'.contains(stem[stem.length - 1])) {
    stem = stem.substring(0, stem.length - 1);
  }
  if (stem.length >= 2) {
    final a = stem[0];
    final b = stem[1];
    if (b == 'ي' || b == 'ى') return '$aو';
    return '$a$b';
  }
  return stem.isEmpty ? name : stem;
}

String _arabicTrio(String name) {
  var stem = name;
  if (stem.length > 3 && 'ةهياىىاأإآ'.contains(stem[stem.length - 1])) {
    stem = stem.substring(0, stem.length - 1);
  }
  return stem.length <= 3 ? stem : stem.substring(0, 3);
}

List<String> _arabicNicknames(
  String name, {
  required bool isKid,
  required bool girl,
}) {
  final seed = _arabicSeed(name);
  final trio = _arabicTrio(name);
  final out = <String>[];

  void add(String value) {
    final v = value.trim();
    if (v.isEmpty || v.length > 20) return;
    if (!out.contains(v)) out.add(v);
  }

  add(name);

  if (!isKid) {
    add('$seed$seed');
    add('${seed}و');
    add('${seed}يمي');
    add('${trio}ة');
    add('ماما');
    add('ماما $name');
    add('${seed}ورة');
    add(trio);
    return out.take(10).toList();
  }

  if (girl) {
    add('${seed}وله');
    add('$seed$seed');
    add('${seed}لي');
    add('${seed}ولا');
    add('${seed}يتا');
    add('${seed}وتي');
    add(trio);
    add('${trio}تي');
    add('الأميرة');
  } else {
    add('${seed}و');
    add('$seed$seed');
    add('${seed}ومي');
    add('${trio}ان');
    add(trio);
    add('${seed}وس');
    add('أبو $trio');
    add('الأمير');
  }

  return out.take(10).toList();
}

List<String> _latinNicknames(
  String name, {
  required bool isKid,
  required bool girl,
}) {
  final base = name[0].toUpperCase() + name.substring(1).toLowerCase();
  final lower = name.toLowerCase();
  final syl = lower.length >= 2 ? lower.substring(0, 2) : lower;
  final soft = (syl.endsWith('i') || syl.endsWith('y')) && syl.isNotEmpty
      ? '${syl[0]}o'
      : syl;
  final titled = soft.isEmpty
      ? soft
      : soft[0].toUpperCase() + soft.substring(1);
  final out = <String>[];

  void add(String value) {
    final v = value.trim();
    if (v.isEmpty || v.length > 20) return;
    if (!out.contains(v)) out.add(v);
  }

  add(base);
  if (!isKid) {
    add('$titled$soft');
    add('Mama');
    add('Mama $base');
    add('${soft}mi');
    return out.take(10).toList();
  }
  if (girl) {
    add('${titled}${soft}a');
    add('$soft$soft');
    add('${soft}li');
    add('${soft}ita');
    add('${soft}uti');
    add('Princess');
  } else {
    add('${soft}o');
    add('$soft$soft');
    add('${soft}y');
    add('${soft}an');
    add('Prince');
  }
  return out.take(10).toList();
}

const girlEmojiSuggestions = [
  '👧', '👶', '🧒', '👸', '🧚', '👼', '💃', '🧘‍♀️', '🤸‍♀️', '🧑‍🎤',
  '🐰', '🦄', '🐱', '🐻', '🐼', '🐶', '🦊', '🐹', '🐨', '🐷', '🐥', '🐤',
  '🦋', '🐝', '🐞', '🦩', '🦢', '🐠', '🐙', '🌸', '🌺', '🌼', '🌷', '🌹',
  '🌻', '🌈', '⭐', '🌟', '✨', '💫', '🍓', '🍒', '🍉', '🍑', '🍭', '🍬',
  '🍦', '🧁', '🍩', '🍪', '🎀', '🩰', '👗', '👠', '👒', '🎈', '🎁', '🧸',
  '🪄', '🫧', '💖', '💗', '💓', '💞', '💕', '🩷', '💜', '🤍',
];

const boyEmojiSuggestions = [
  '👦', '👶', '🧒', '🦸', '🧙', '🥷', '👮', '🧑‍🚀', '🧑‍🚒', '🤴',
  '🐯', '🦁', '🐶', '🦊', '🐻', '🐼', '🐵', '🐸', '🦖', '🦕', '🐉', '🦅',
  '🚀', '✈️', '🚁', '🚂', '🏎️', '🚓', '🚒', '⚽', '🏀', '🎾', '🏈', '⚾',
  '🎮', '🕹️', '🎯', '🧩', '🎲', '🎸', '🥁', '🌟', '⭐', '🌈', '⚡', '🔥',
  '🐬', '🦈', '🐋', '🍦', '🍪', '🍩', '🍕', '🍔', '🎈', '🎁', '🪄', '💙',
  '🩵', '💚', '🖤', '🤍', '💪', '🏆', '🥇', '🛡️',
];

const momEmojiSuggestions = [
  '👩', '👩‍🦱', '👩‍🦰', '👩‍🦳', '🧕', '👩‍🍳', '👩‍⚕️', '👩‍🏫', '👩‍💻', '👩‍🎨',
  '👸', '👰', '💃', '🧘‍♀️', '🧑‍🌾', '💐', '🌷', '🌹', '🌺', '🌻', '🌼', '🪻',
  '🦋', '🦩', '🦢', '🕊️', '☕', '🍵', '🫖', '🧁', '🍪', '🍰', '🍫', '🍯',
  '💜', '🩷', '💖', '💝', '🤍', '❤️', '🧡', '💛', '⭐', '✨', '🌟', '💫',
  '🌞', '🌙', '☁️', '💅', '💄', '💋', '👗', '👚', '👜', '👒', '🕶️', '💍',
  '🪴', '🪞', '🕯️', '🧺', '📖', '📚', '🎵', '🎶', '🎨', '🧵', '🧶', '🏠',
];

final kidAvatarPresets = [
  for (var i = 1; i <= 24; i++) 'assets/avatars/kid_$i.svg',
];
final momAvatarPresets = [
  for (var i = 1; i <= 24; i++) 'assets/avatars/mom_$i.svg',
];

/// True when [argb] is unset or still one of the gender stock defaults.
bool isStockKidAccent(int? argb) =>
    argb == null ||
    argb == KidGender.girl.defaultAccent.toARGB32() ||
    argb == KidGender.boy.defaultAccent.toARGB32();
