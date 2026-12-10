import 'package:flutter/material.dart';

enum DuaCategory { morningNight, food, homeOut, daily }

extension DuaCategoryInfo on DuaCategory {
  String label({required bool arabic}) => switch (this) {
    DuaCategory.morningNight => arabic ? 'الصباح والنوم' : 'Morning & Sleep',
    DuaCategory.food => arabic ? 'الأكل والشرب' : 'Food & Drink',
    DuaCategory.homeOut => arabic ? 'البيت والخروج' : 'Home & Out',
    DuaCategory.daily => arabic ? 'أدعية يومية' : 'Everyday',
  };

  String get emoji => switch (this) {
    DuaCategory.morningNight => '🌙',
    DuaCategory.food => '🍽️',
    DuaCategory.homeOut => '🚪',
    DuaCategory.daily => '🤲',
  };
}

/// A kid-friendly daily dua card.
class DailyDua {
  const DailyDua({
    required this.id,
    required this.category,
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.arabicText,
    required this.meaningAr,
    required this.meaningEn,
    required this.accent,
    required this.wash,
  });

  final String id;
  final DuaCategory category;
  final String emoji;
  final String titleAr;
  final String titleEn;
  final String arabicText;
  final String meaningAr;
  final String meaningEn;
  final Color accent;
  final Color wash;
}

const dailyDuas = <DailyDua>[
  // Morning & Sleep
  DailyDua(
    id: 'wake_up',
    category: DuaCategory.morningNight,
    emoji: '☀️',
    titleAr: 'دعاء الاستيقاظ',
    titleEn: 'Waking Up',
    arabicText:
        'الحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',
    meaningAr: 'بنحمد ربنا إنه صحّانا بخير ليوم جديد جميل',
    meaningEn: 'Praise be to Allah who gave us life after sleep',
    accent: Color(0xFFD97706),
    wash: Color(0xFFFFF3C7),
  ),
  DailyDua(
    id: 'morning_remembrance',
    category: DuaCategory.morningNight,
    emoji: '🌤️',
    titleAr: 'دعاء الصباح',
    titleEn: 'Morning Dua',
    arabicText: 'اللَّهُمَّ بِكَ أَصْبَحْنَا وَبِكَ أَمْسَيْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ',
    meaningAr: 'بنبدأ صباحنا بذكر ربنا عشان يومنا يكون كله بركة',
    meaningEn: 'O Allah, by You we enter the morning and evening',
    accent: Color(0xFFE08A12),
    wash: Color(0xFFFFEDD5),
  ),
  DailyDua(
    id: 'before_sleep',
    category: DuaCategory.morningNight,
    emoji: '🌙',
    titleAr: 'دعاء قبل النوم',
    titleEn: 'Before Sleep',
    arabicText: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
    meaningAr: 'بننام في أمان وحفظ ربنا سبحانه وتعالى',
    meaningEn: 'In Your name, O Allah, I sleep and I wake',
    accent: Color(0xFF5B4BC4),
    wash: Color(0xFFE6E0FF),
  ),
  DailyDua(
    id: 'wear_clothes',
    category: DuaCategory.morningNight,
    emoji: '👕',
    titleAr: 'دعاء لبس الهدوم',
    titleEn: 'Getting Dressed',
    arabicText: 'الحَمْدُ لِلَّهِ الَّذِي كَسَانِي هَذَا وَرَزَقَنِيهِ',
    meaningAr: 'بنشكر ربنا على هدومنا الحلوة اللي بتدفينا',
    meaningEn: 'Praise be to Allah who clothed me with this',
    accent: Color(0xFF7C3AED),
    wash: Color(0xFFEDE9FE),
  ),

  // Food & Drink
  DailyDua(
    id: 'before_eat',
    category: DuaCategory.food,
    emoji: '🍽️',
    titleAr: 'قبل الأكل',
    titleEn: 'Before Eating',
    arabicText: 'بِسْمِ اللَّهِ',
    meaningAr: 'بنبدأ أكلنا باسم ربنا عشان يبارك فيه',
    meaningEn: 'In the name of Allah',
    accent: Color(0xFF1F8750),
    wash: Color(0xFFDCF8E8),
  ),
  DailyDua(
    id: 'forgot_bismillah',
    category: DuaCategory.food,
    emoji: '🥄',
    titleAr: 'لو نسيت أقول بسم الله',
    titleEn: 'If I Forgot Bismillah',
    arabicText: 'بِسْمِ اللَّهِ فِي أَوَّلِهِ وَآخِرِهِ',
    meaningAr: 'لو افتكرت في نص الأكل بقوله عشان ربنا يبارك في أكلي',
    meaningEn: 'In the name of Allah at the beginning and the end',
    accent: Color(0xFF15803D),
    wash: Color(0xFFDCFCE7),
  ),
  DailyDua(
    id: 'after_eat',
    category: DuaCategory.food,
    emoji: '😋',
    titleAr: 'بعد الأكل',
    titleEn: 'After Eating',
    arabicText:
        'الحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ',
    meaningAr: 'بنشكر ربنا على الأكل والشرب الحلو',
    meaningEn: 'Praise be to Allah who fed us and gave us drink',
    accent: Color(0xFF2FA86E),
    wash: Color(0xFFD8F5EA),
  ),
  DailyDua(
    id: 'drink_milk',
    category: DuaCategory.food,
    emoji: '🥛',
    titleAr: 'عند شرب اللبن',
    titleEn: 'Drinking Milk',
    arabicText: 'اللَّهُمَّ بَارِكْ لَنَا فِيهِ وَزِدْنَا مِنْهُ',
    meaningAr: 'بندعي ربنا يبارك لنا في اللبن ويزودنا صحة وقوة',
    meaningEn: 'O Allah, bless us in it and give us more of it',
    accent: Color(0xFF0284C7),
    wash: Color(0xFFE0F2FE),
  ),

  // Home & Out
  DailyDua(
    id: 'leave_home',
    category: DuaCategory.homeOut,
    emoji: '🚪',
    titleAr: 'الخروج من البيت',
    titleEn: 'Leaving Home',
    arabicText:
        'بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    meaningAr: 'ربنا يحفظنا ويحمينا وإحنا خارجين',
    meaningEn: 'In the name of Allah, I place my trust in Allah',
    accent: Color(0xFF2074B8),
    wash: Color(0xFFDFEEFF),
  ),
  DailyDua(
    id: 'enter_home',
    category: DuaCategory.homeOut,
    emoji: '🏡',
    titleAr: 'دخول البيت',
    titleEn: 'Entering Home',
    arabicText: 'بِسْمِ اللَّهِ وَلَجْنَا، وَبِسْمِ اللَّهِ خَرَجْنَا، وَعَلَى اللَّهِ رَبِّنَا تَوَكَّلْنَا',
    meaningAr: 'بندخل بيتنا بذكر ربنا والسلام على أهل البيت',
    meaningEn: 'In the name of Allah we enter and in His name we leave',
    accent: Color(0xFF2563EB),
    wash: Color(0xFFDBEAFE),
  ),
  DailyDua(
    id: 'riding',
    category: DuaCategory.homeOut,
    emoji: '🚗',
    titleAr: 'دعاء الركوب',
    titleEn: 'Riding in the Car',
    arabicText: 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ',
    meaningAr: 'بنقوله لما نركب العربية عشان ربنا يوصلنا بالسلامة',
    meaningEn: 'Glory to Him who made this ride easy for us',
    accent: Color(0xFF0D9488),
    wash: Color(0xFFD6F5F2),
  ),
  DailyDua(
    id: 'enter_bathroom',
    category: DuaCategory.homeOut,
    emoji: '🧼',
    titleAr: 'دخول الحمام',
    titleEn: 'Entering Bathroom',
    arabicText: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الخُبُثِ وَالخَبَائِثِ',
    meaningAr: 'بنقوله قبل ما ندخل الحمام برجْلِنا الشمال',
    meaningEn: 'O Allah, I seek refuge in You from all evil',
    accent: Color(0xFF0891B2),
    wash: Color(0xFFCFFAFE),
  ),
  DailyDua(
    id: 'exit_bathroom',
    category: DuaCategory.homeOut,
    emoji: '✨',
    titleAr: 'الخروج من الحمام',
    titleEn: 'Leaving Bathroom',
    arabicText: 'غُفْرَانَكَ',
    meaningAr: 'بنقوله وإحنا خارجين من الحمام برجْلِنا اليمين',
    meaningEn: 'I seek Your forgiveness, O Allah',
    accent: Color(0xFF0F766E),
    wash: Color(0xFFCCFBF1),
  ),

  // Everyday
  DailyDua(
    id: 'sneeze',
    category: DuaCategory.daily,
    emoji: '🤧',
    titleAr: 'بعد العطس',
    titleEn: 'After Sneezing',
    arabicText: 'الحَمْدُ لِلَّهِ',
    meaningAr: 'بنشكر ربنا على الصحة والعافية',
    meaningEn: 'Praise be to Allah',
    accent: Color(0xFFE05A8D),
    wash: Color(0xFFFFE0EC),
  ),
  DailyDua(
    id: 'parents',
    category: DuaCategory.daily,
    emoji: '💛',
    titleAr: 'دعاء لماما وبابا',
    titleEn: 'For Mom & Dad',
    arabicText: 'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
    meaningAr: 'بندعي لربنا يحفظ ماما وبابا ويسعدهم',
    meaningEn: 'My Lord, have mercy on them as they raised me',
    accent: Color(0xFFD63B78),
    wash: Color(0xFFFFD8E8),
  ),
  DailyDua(
    id: 'study',
    category: DuaCategory.daily,
    emoji: '📚',
    titleAr: 'دعاء المذاكرة والعلم',
    titleEn: 'For Learning',
    arabicText: 'رَبِّ زِدْنِي عِلْمًا',
    meaningAr: 'بندعي ربنا يزودنا علم وفهم وشطارة',
    meaningEn: 'My Lord, increase me in knowledge',
    accent: Color(0xFF6366F1),
    wash: Color(0xFFE0E7FF),
  ),
  DailyDua(
    id: 'rain',
    category: DuaCategory.daily,
    emoji: '🌧️',
    titleAr: 'عند نزول المطر',
    titleEn: 'When It Rains',
    arabicText: 'اللَّهُمَّ صَيِّبًا نَافِعًا',
    meaningAr: 'بندعي ربنا يكون المطر خير وبركة علينا',
    meaningEn: 'O Allah, make it a beneficial rain',
    accent: Color(0xFF3B82F6),
    wash: Color(0xFFDBEAFE),
  ),
  DailyDua(
    id: 'mirror',
    category: DuaCategory.daily,
    emoji: '🪞',
    titleAr: 'عند النظر في المراية',
    titleEn: 'Looking in the Mirror',
    arabicText: 'اللَّهُمَّ كَمَا حَسَّنْتَ خَلْقِي فَحَسِّنْ خُلُقِي',
    meaningAr: 'بندعي ربنا يخلي أخلاقنا حلوة زي شكلنا الجميل',
    meaningEn: 'O Allah, just as You made my appearance good, make my character good',
    accent: Color(0xFFEC4899),
    wash: Color(0xFFFCE7F3),
  ),
];

enum DuaVoiceRole { mom, dad }

class DuaVoiceRecording {
  const DuaVoiceRecording({
    required this.duaId,
    required this.filePath,
    required this.role,
    required this.durationSeconds,
  });

  final String duaId;
  final String filePath;
  final DuaVoiceRole role;
  final int durationSeconds;

  String label({required bool arabic}) {
    if (arabic) {
      return role == DuaVoiceRole.mom ? 'بصوت ماما' : 'بصوت بابا';
    }
    return role == DuaVoiceRole.mom ? 'Mom’s voice' : 'Dad’s voice';
  }

  String get emoji => role == DuaVoiceRole.mom ? '💛' : '💙';

  Map<String, dynamic> toJson() => {
    'duaId': duaId,
    'filePath': filePath,
    'role': role.name,
    'durationSeconds': durationSeconds,
  };

  factory DuaVoiceRecording.fromJson(Map<String, dynamic> j) {
    final roleName = j['role'] as String? ?? DuaVoiceRole.mom.name;
    final role =
        DuaVoiceRole.values.asNameMap()[roleName] ?? DuaVoiceRole.mom;
    return DuaVoiceRecording(
      duaId: j['duaId'] as String? ?? '',
      filePath: j['filePath'] as String? ?? '',
      role: role,
      durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}
