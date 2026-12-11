import 'package:flutter/material.dart';

/// Visual type for the custom-painted Wudu step illustration.
enum WuduArtKind {
  bismillah,
  hands,
  mouth,
  nose,
  face,
  arms,
  head,
  ears,
  feet,
  dua,
}

class WuduStep {
  const WuduStep({
    required this.id,
    required this.number,
    required this.art,
    required this.emoji,
    required this.repeats,
    required this.titleAr,
    required this.titleEn,
    required this.instructionAr,
    required this.instructionEn,
    required this.spokenAr,
    this.duaAr,
    required this.accent,
    required this.wash,
  });

  final String id;
  final int number;
  final WuduArtKind art;
  final String emoji;
  final int repeats;
  final String titleAr;
  final String titleEn;
  final String instructionAr;
  final String instructionEn;
  final String spokenAr;
  final String? duaAr;
  final Color accent;
  final Color wash;
}

const wuduSteps = <WuduStep>[
  WuduStep(
    id: 'bismillah',
    number: 1,
    art: WuduArtKind.bismillah,
    emoji: '✨',
    repeats: 1,
    titleAr: 'النية وبسم الله',
    titleEn: 'Intention & Bismillah',
    instructionAr: 'ننوي الوضوء في قلبنا ونقول بصوت حلو: بِسْمِ اللَّهِ',
    instructionEn: 'Make the intention in your heart and say: Bismillah',
    spokenAr: 'أول خطوة في الوضوء: ننوي في قلبنا ونقول بسم الله',
    duaAr: 'بِسْمِ اللَّهِ',
    accent: Color(0xFF0284C7),
    wash: Color(0xFFE0F2FE),
  ),
  WuduStep(
    id: 'hands',
    number: 2,
    art: WuduArtKind.hands,
    emoji: '🤲',
    repeats: 3,
    titleAr: 'غسل الكفين',
    titleEn: 'Wash Both Hands',
    instructionAr: 'نغسل إيدينا الاتنين كويس لحد الرسغين وبين صوابعنا 3 مرات',
    instructionEn: 'Wash both hands up to the wrists and between fingers 3 times',
    spokenAr: 'نغسل إيدينا الاتنين كويس وبين صوابعنا تلات مرات',
    accent: Color(0xFF0891B2),
    wash: Color(0xFFCFFAFE),
  ),
  WuduStep(
    id: 'mouth',
    number: 3,
    art: WuduArtKind.mouth,
    emoji: '💧',
    repeats: 3,
    titleAr: 'المضمضة',
    titleEn: 'Rinse Your Mouth',
    instructionAr: 'ناخد شوية مية بإيدنا اليمين ونمضمض بقنا كويس 3 مرات',
    instructionEn: 'Take water with your right hand and rinse your mouth 3 times',
    spokenAr: 'المضمضة: ناخد شوية مية بإيدنا اليمين ونمضمض بقنا تلات مرات',
    accent: Color(0xFF0EA5E9),
    wash: Color(0xFFE0F2FE),
  ),
  WuduStep(
    id: 'nose',
    number: 4,
    art: WuduArtKind.nose,
    emoji: '🌬️',
    repeats: 3,
    titleAr: 'الاستنشاق',
    titleEn: 'Rinse Your Nose',
    instructionAr: 'ندخل شوية مية بالراحة في مناخيرنا ونطلعها 3 مرات',
    instructionEn: 'Gently sniff a little water into your nose and blow out 3 times',
    spokenAr: 'الاستنشاق: ندخل شوية مية بالراحة في مناخيرنا ونطلعها تلات مرات',
    accent: Color(0xFF0D9488),
    wash: Color(0xFFCCFBF1),
  ),
  WuduStep(
    id: 'face',
    number: 5,
    art: WuduArtKind.face,
    emoji: '😊',
    repeats: 3,
    titleAr: 'غسل الوجه',
    titleEn: 'Wash Your Face',
    instructionAr: 'نغسل وشنا كله بالمية من أول الشعر لحد الدقن 3 مرات',
    instructionEn: 'Wash your whole face from forehead to chin and ear to ear 3 times',
    spokenAr: 'نغسل وشنا كله بالمية كويس تلات مرات',
    accent: Color(0xFF2563EB),
    wash: Color(0xFFDBEAFE),
  ),
  WuduStep(
    id: 'arms',
    number: 6,
    art: WuduArtKind.arms,
    emoji: '💪',
    repeats: 3,
    titleAr: 'غسل اليدين للمرفقين',
    titleEn: 'Wash Arms to Elbows',
    instructionAr: 'نغسل إيدنا اليمين لحد الكوع 3 مرات، وبعدها الشمال 3 مرات',
    instructionEn: 'Wash your right arm to the elbow 3 times, then your left arm 3 times',
    spokenAr: 'نغسل إيدنا اليمين لحد الكوع تلات مرات، وبعدها إيدنا الشمال تلات مرات',
    accent: Color(0xFF0284C7),
    wash: Color(0xFFE0F2FE),
  ),
  WuduStep(
    id: 'head',
    number: 7,
    art: WuduArtKind.head,
    emoji: '💆',
    repeats: 1,
    titleAr: 'مسح الرأس',
    titleEn: 'Wipe Your Head',
    instructionAr: 'نبلّ إيدينا ونمسح على راسنا من قدام لورا ونرجع تاني مرة واحدة',
    instructionEn: 'With wet hands, wipe gently over your head from front to back once',
    spokenAr: 'نمسح على راسنا بالمية من قدام لورا ونرجع تاني مرة واحدة',
    accent: Color(0xFF6366F1),
    wash: Color(0xFFE0E7FF),
  ),
  WuduStep(
    id: 'ears',
    number: 8,
    art: WuduArtKind.ears,
    emoji: '👂',
    repeats: 1,
    titleAr: 'مسح الأذنين',
    titleEn: 'Wipe Your Ears',
    instructionAr: 'نمسح وداننا الاتنين من جوه ومن بره بالراحة مرة واحدة',
    instructionEn: 'Gently wipe the inside and outside of both ears once',
    spokenAr: 'نمسح وداننا من جوه ومن بره بالراحة مرة واحدة',
    accent: Color(0xFF7C3AED),
    wash: Color(0xFFEDE9FE),
  ),
  WuduStep(
    id: 'feet',
    number: 9,
    art: WuduArtKind.feet,
    emoji: '🦶',
    repeats: 3,
    titleAr: 'غسل الرجلين',
    titleEn: 'Wash Both Feet',
    instructionAr: 'نغسل رجلنا اليمين لحد الكعبين 3 مرات، وبعدها الشمال 3 مرات',
    instructionEn: 'Wash your right foot up to the ankle 3 times, then your left foot 3 times',
    spokenAr: 'نغسل رجلنا اليمين لحد الكعبين تلات مرات، وبعدها الشمال تلات مرات',
    accent: Color(0xFF0D9488),
    wash: Color(0xFFCCFBF1),
  ),
  WuduStep(
    id: 'dua',
    number: 10,
    art: WuduArtKind.dua,
    emoji: '🕌',
    repeats: 1,
    titleAr: 'دعاء بعد الوضوء',
    titleEn: 'Dua After Wudu',
    instructionAr: 'خلصنا الوضوء! نقول دعاء بعد الوضوء بقلب فرحان',
    instructionEn: 'Wudu is complete! Say the Shahada with a happy heart',
    spokenAr:
        'خلصنا الوضوء! نقول مع بعض: أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
    duaAr:
        'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
    accent: Color(0xFF1F8750),
    wash: Color(0xFFDCF8E8),
  ),
];
