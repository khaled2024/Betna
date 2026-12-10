import 'dart:math' as math;

import 'package:flutter/material.dart';

enum ScavengerCategory { color, letter, shape, home }

class ScavengerMission {
  const ScavengerMission({
    required this.id,
    required this.category,
    required this.emoji,
    required this.promptAr,
    required this.promptEn,
    required this.aiCriteria,
    required this.wash,
    required this.ink,
  });

  final String id;
  final ScavengerCategory category;
  final String emoji;
  final String promptAr;
  final String promptEn;

  /// Clear English rule sent to the vision model.
  final String aiCriteria;
  final Color wash;
  final Color ink;
}

const scavengerMissions = <ScavengerMission>[
  // Colors
  ScavengerMission(
    id: 'color_red',
    category: ScavengerCategory.color,
    emoji: '🔴',
    promptAr: 'صوّر حاجة لونها أحمر في الأوضة!',
    promptEn: 'Find something RED in the room!',
    aiCriteria: 'Any object that is clearly red or has prominent red color.',
    wash: Color(0xFFFFE1E6),
    ink: Color(0xFFC92A47),
  ),
  ScavengerMission(
    id: 'color_blue',
    category: ScavengerCategory.color,
    emoji: '🔵',
    promptAr: 'صوّر حاجة لونها أزرق!',
    promptEn: 'Find something BLUE!',
    aiCriteria: 'Any object that is clearly blue or has prominent blue color.',
    wash: Color(0xFFDDF0FF),
    ink: Color(0xFF1D6FB8),
  ),
  ScavengerMission(
    id: 'color_green',
    category: ScavengerCategory.color,
    emoji: '🟢',
    promptAr: 'صوّر حاجة لونها أخضر!',
    promptEn: 'Find something GREEN!',
    aiCriteria: 'Any object or plant that is clearly green.',
    wash: Color(0xFFDCF8E8),
    ink: Color(0xFF1E824C),
  ),
  ScavengerMission(
    id: 'color_yellow',
    category: ScavengerCategory.color,
    emoji: '🟡',
    promptAr: 'صوّر حاجة لونها أصفر!',
    promptEn: 'Find something YELLOW!',
    aiCriteria: 'Any object that is clearly yellow or golden yellow.',
    wash: Color(0xFFFFF4CC),
    ink: Color(0xFF9C6900),
  ),
  // Letters
  ScavengerMission(
    id: 'letter_m',
    category: ScavengerCategory.letter,
    emoji: '🔤',
    promptAr: 'صوّر حاجة بتبدأ بحرف «م» (زي مخدة أو معلقة أو مفتاح)!',
    promptEn: 'Find something starting with M (like a Mug or Mat)!',
    aiCriteria:
        'An everyday object whose Arabic name starts with م (e.g. مخدة/pillow, معلقة/spoon, مفتاح/key, مروحة/fan, مج/mug) OR English name starts with M.',
    wash: Color(0xFFEBE4FF),
    ink: Color(0xFF5D46B8),
  ),
  ScavengerMission(
    id: 'letter_k',
    category: ScavengerCategory.letter,
    emoji: '📖',
    promptAr: 'صوّر حاجة بتبدأ بحرف «ك» (زي كتاب أو كوباية أو كرسي)!',
    promptEn: 'Find something starting with B (like a Book or Ball)!',
    aiCriteria:
        'An everyday object whose Arabic name starts with ك (e.g. كتاب/book, كوباية/cup, كرسي/chair, كرة/ball) OR English name starts with B.',
    wash: Color(0xFFFFE9D6),
    ink: Color(0xFFC45C18),
  ),
  ScavengerMission(
    id: 'letter_s',
    category: ScavengerCategory.letter,
    emoji: '⏰',
    promptAr: 'صوّر حاجة بتبدأ بحرف «س» (زي ساعة أو سجادة أو سرير)!',
    promptEn: 'Find something starting with S (like a Sock or Spoon)!',
    aiCriteria:
        'An everyday object whose Arabic name starts with س (e.g. ساعة/clock, سجادة/rug, سرير/bed, سماعة) OR English name starts with S.',
    wash: Color(0xFFDFF6F5),
    ink: Color(0xFF167973),
  ),
  ScavengerMission(
    id: 'letter_t',
    category: ScavengerCategory.letter,
    emoji: '🍽️',
    promptAr: 'صوّر حاجة بتبدأ بحرف «ط» (زي طبق أو طرابيزة)!',
    promptEn: 'Find something starting with T (like a Toy or Table)!',
    aiCriteria:
        'An everyday object whose Arabic name starts with ط (e.g. طبق/plate, طرابيزة/table, طاقية/hat) OR English name starts with T.',
    wash: Color(0xFFFFE4F0),
    ink: Color(0xFFB83370),
  ),
  // Shapes
  ScavengerMission(
    id: 'shape_circle',
    category: ScavengerCategory.shape,
    emoji: '⭕',
    promptAr: 'صوّر حاجة شكلها مدوّر زي الدائرة!',
    promptEn: 'Find something ROUND like a circle!',
    aiCriteria: 'Any round or circular object (plate, ball, clock, cup rim, wheel, coin, lid).',
    wash: Color(0xFFE0ECFF),
    ink: Color(0xFF2E5DB8),
  ),
  ScavengerMission(
    id: 'shape_square',
    category: ScavengerCategory.shape,
    emoji: '🟦',
    promptAr: 'صوّر حاجة شكلها مربع أو مستطيل!',
    promptEn: 'Find something SQUARE or rectangular!',
    aiCriteria: 'Any square or rectangular object (book, box, cushion, screen, frame, tile).',
    wash: Color(0xFFE7F7E1),
    ink: Color(0xFF337A2C),
  ),
  // Around home
  ScavengerMission(
    id: 'home_toy',
    category: ScavengerCategory.home,
    emoji: '🧸',
    promptAr: 'صوّر لعبتك المفضلة!',
    promptEn: 'Take a photo of your favorite toy!',
    aiCriteria: 'Any child toy, stuffed animal, doll, blocks, or play item.',
    wash: Color(0xFFFFE8D6),
    ink: Color(0xFFC2641A),
  ),
  ScavengerMission(
    id: 'home_book',
    category: ScavengerCategory.home,
    emoji: '📚',
    promptAr: 'صوّر كتاب أو قصة حلوة!',
    promptEn: 'Find a book or storybook!',
    aiCriteria: 'Any book, notebook, magazine, or children storybook.',
    wash: Color(0xFFEDE4FF),
    ink: Color(0xFF6644B8),
  ),
  ScavengerMission(
    id: 'home_pillow',
    category: ScavengerCategory.home,
    emoji: '🛏️',
    promptAr: 'صوّر مخدة ناعمة!',
    promptEn: 'Find a soft pillow or cushion!',
    aiCriteria: 'Any pillow, cushion, or soft bedding.',
    wash: Color(0xFFFFE3EC),
    ink: Color(0xFFC43B6E),
  ),
  ScavengerMission(
    id: 'home_cup',
    category: ScavengerCategory.home,
    emoji: '🥤',
    promptAr: 'صوّر كوباية أو زمزمية!',
    promptEn: 'Find a cup or water bottle!',
    aiCriteria: 'Any cup, mug, glass, or water bottle.',
    wash: Color(0xFFDDF5FF),
    ink: Color(0xFF1A739C),
  ),
];

ScavengerMission nextScavengerMission(String? excludeId) {
  final pool = scavengerMissions.where((m) => m.id != excludeId).toList();
  return pool[math.Random().nextInt(pool.length)];
}
