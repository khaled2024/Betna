import 'package:flutter/material.dart';

/// One picture job. The child matches the picture; the star sentence is for the parent.
class MorningJob {
  const MorningJob({
    required this.id,
    required this.emoji,
    required this.wordArabic,
    required this.wordEnglish,
    required this.starArabic,
    required this.starEnglish,
    required this.wash,
    required this.ink,
  });

  final String id;
  final String emoji;
  final String wordArabic;
  final String wordEnglish;
  final String starArabic;
  final String starEnglish;
  final Color wash;
  final Color ink;
}

const morningJobs = <MorningJob>[
  MorningJob(
    id: 'teeth',
    emoji: '🦷',
    wordArabic: 'السنان',
    wordEnglish: 'Teeth',
    starArabic: 'غسلت سنانها',
    starEnglish: 'Brushed teeth',
    wash: Color(0xFFDFF8E8),
    ink: Color(0xFF1F8A70),
  ),
  MorningJob(
    id: 'dress',
    emoji: '👕',
    wordArabic: 'اللبس',
    wordEnglish: 'Clothes',
    starArabic: 'لبست لوحدي',
    starEnglish: 'Got dressed',
    wash: Color(0xFFFFF1E6),
    ink: Color(0xFFD4763A),
  ),
  MorningJob(
    id: 'bag',
    emoji: '👜',
    wordArabic: 'الشنطة',
    wordEnglish: 'Backpack',
    starArabic: 'جهزت الشنطة',
    starEnglish: 'Packed the backpack',
    wash: Color(0xFFE7F3FF),
    ink: Color(0xFF3A7BD5),
  ),
  MorningJob(
    id: 'breakfast',
    emoji: '🥣',
    wordArabic: 'الفطار',
    wordEnglish: 'Breakfast',
    starArabic: 'خلصت الفطار',
    starEnglish: 'Ate breakfast',
    wash: Color(0xFFFFF6D8),
    ink: Color(0xFFC49212),
  ),
];
