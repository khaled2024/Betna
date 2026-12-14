import 'package:flutter/material.dart';

enum HomeTaskCategory {
  kitchen('🍳', 'المطبخ', 'Kitchen', Color(0xFFEA580C)),
  cleaning('🧹', 'تنظيف وترتيب', 'Cleaning', Color(0xFF0EA5E9)),
  laundry('🧺', 'الغسيل', 'Laundry', Color(0xFF8B5CF6)),
  kids('🧸', 'الأطفال', 'Kids', Color(0xFFEC4899)),
  errands('🛍️', 'مشاوير وطلبات', 'Errands', Color(0xFF10B981)),
  selfCare('☕', 'وقت لنفسي', 'Self-care', Color(0xFFD97706));

  const HomeTaskCategory(this.emoji, this.ar, this.en, this.color);

  final String emoji;
  final String ar;
  final String en;
  final Color color;

  static HomeTaskCategory byNameOrDefault(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return HomeTaskCategory.cleaning;
  }
}

enum HomeTaskSlot {
  morning('🌅', 'الصبح', 'Morning'),
  afternoon('☀️', 'الظهر', 'Afternoon'),
  evening('🌙', 'المسا', 'Evening'),
  anytime('✨', 'أي وقت', 'Anytime');

  const HomeTaskSlot(this.emoji, this.ar, this.en);

  final String emoji;
  final String ar;
  final String en;

  static HomeTaskSlot byNameOrDefault(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return HomeTaskSlot.anytime;
  }
}

class HomeTask {
  const HomeTask({
    required this.id,
    required this.title,
    required this.emoji,
    required this.category,
    this.slot = HomeTaskSlot.anytime,
    this.minutes = 15,
    this.done = false,
    this.kidHelper = false,
    this.aiSuggested = false,
    this.reminderHour,
    this.reminderMinute,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String emoji;
  final HomeTaskCategory category;
  final HomeTaskSlot slot;
  final int minutes;
  final bool done;
  final bool kidHelper;
  final bool aiSuggested;
  final int? reminderHour;
  final int? reminderMinute;
  final int createdAt;

  bool get hasReminder => reminderHour != null && reminderMinute != null;

  String formattedReminder({required bool arabic}) {
    if (!hasReminder) return '';
    final h = reminderHour!;
    final m = reminderMinute!.toString().padLeft(2, '0');
    final isPm = h >= 12;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final period = arabic ? (isPm ? 'م' : 'ص') : (isPm ? 'PM' : 'AM');
    return '$h12:$m $period';
  }

  HomeTask copyWith({
    String? title,
    String? emoji,
    HomeTaskCategory? category,
    HomeTaskSlot? slot,
    int? minutes,
    bool? done,
    bool? kidHelper,
    bool? aiSuggested,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
  }) => HomeTask(
    id: id,
    title: title ?? this.title,
    emoji: emoji ?? this.emoji,
    category: category ?? this.category,
    slot: slot ?? this.slot,
    minutes: minutes ?? this.minutes,
    done: done ?? this.done,
    kidHelper: kidHelper ?? this.kidHelper,
    aiSuggested: aiSuggested ?? this.aiSuggested,
    reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
    reminderMinute:
        clearReminder ? null : (reminderMinute ?? this.reminderMinute),
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'emoji': emoji,
    'category': category.name,
    'slot': slot.name,
    'minutes': minutes,
    'done': done,
    'kidHelper': kidHelper,
    'aiSuggested': aiSuggested,
    if (reminderHour != null) 'reminderHour': reminderHour,
    if (reminderMinute != null) 'reminderMinute': reminderMinute,
    'createdAt': createdAt,
  };

  factory HomeTask.fromJson(Map<String, dynamic> j) => HomeTask(
    id: (j['id'] as String? ?? '').trim(),
    title: (j['title'] as String? ?? '').trim(),
    emoji: (j['emoji'] as String? ?? '✨').trim(),
    category: HomeTaskCategory.byNameOrDefault(j['category'] as String?),
    slot: HomeTaskSlot.byNameOrDefault(j['slot'] as String?),
    minutes: ((j['minutes'] as num?)?.round() ?? 15).clamp(5, 120),
    done: j['done'] == true,
    kidHelper: j['kidHelper'] == true,
    aiSuggested: j['aiSuggested'] == true,
    reminderHour: (j['reminderHour'] as num?)?.toInt(),
    reminderMinute: (j['reminderMinute'] as num?)?.toInt(),
    createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
  );
}
