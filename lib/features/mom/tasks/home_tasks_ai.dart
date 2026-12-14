import 'package:http/http.dart' as http;

import '../../../core/api/groq.dart';
import '../../settings/logic/app_copy.dart';
import 'home_task_models.dart';

class AiTaskPack {
  const AiTaskPack({
    required this.id,
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.promptAr,
  });

  final String id;
  final String emoji;
  final String titleAr;
  final String titleEn;
  final String promptAr;
}

const aiTaskPacks = <AiTaskPack>[
  AiTaskPack(
    id: 'rescue_15',
    emoji: '⚡',
    titleAr: 'إنقاذ البيت في ١٥ دقيقة',
    titleEn: '15-Min Quick Reset',
    promptAr: 'خطة سريعة جداً لترويق البيت في 15 دقيقة فقط بدون تعب',
  ),
  AiTaskPack(
    id: 'kids_team',
    emoji: '⭐',
    titleAr: 'مهام يشاركني فيها الأطفال',
    titleEn: 'Kid-Helper Team Tasks',
    promptAr: 'مهام بيت لطيفة وسهلة يقدر الطفل يساعد ماما فيها ويكسب نجوم',
  ),
  AiTaskPack(
    id: 'bedtime_reset',
    emoji: '🌙',
    titleAr: 'ترتيب هادي قبل النوم',
    titleEn: 'Calm Bedtime Reset',
    promptAr: 'ترتيب خفيف للمطبخ والبيت قبل النوم عشان نصحى على بيت رايق',
  ),
  AiTaskPack(
    id: 'weekend_guests',
    emoji: '🏡',
    titleAr: 'تجهيز الويك إند والضيوف',
    titleEn: 'Weekend & Guests Prep',
    promptAr: 'تجهيز البيت والضيافة وتجديد الطاقة للويك إند أو استقبال ضيوف',
  ),
  AiTaskPack(
    id: 'mom_balance',
    emoji: '💐',
    titleAr: 'توازن البيت + دلع لنفسي',
    titleEn: 'Light Chores + Self-Care',
    promptAr: 'مهام خفيفة للبيت مع فقرتين راحة وعناية وهدوء للأم',
  ),
];

/// Suggests smart, practical Egyptian-Arabic home tasks via Groq AI when an API
/// key is configured, and gracefully falls back to curated smart packs offline!
Future<List<HomeTask>> suggestHomeTasks({
  required String apiKey,
  required List<String> existingTitles,
  String packId = 'rescue_15',
  String customHint = '',
  http.Client? client,
}) async {
  final now = DateTime.now();
  final copy = currentAppCopy();

  if (apiKey.trim().isNotEmpty) {
    try {
      final pack = aiTaskPacks.firstWhere(
        (p) => p.id == packId,
        orElse: () => aiTaskPacks.first,
      );
      final timeLabel = now.hour < 12
          ? 'الصباح'
          : (now.hour < 17 ? 'الظهر' : 'المساء');
      final system = StringBuffer()
        ..writeln(
          'أنتِ مساعدة ذكية حنونة وعملية لتنظيم البيت للأسرة المصرية.',
        )
        ..writeln(copy.aiLanguageRule)
        ..writeln(
          'ردي دائماً بـ JSON فقط بدون أي كلام خارجي بالشكل التالي:',
        )
        ..writeln(
          '{"tasks":[{"title":"مهمة قصيرة واضحة","emoji":"إيموجي واحد",'
          '"category":"kitchen|cleaning|laundry|kids|errands|selfCare",'
          '"slot":"morning|afternoon|evening|anytime","minutes":10,"kidHelper":false}]}',
        );

      final user = StringBuffer()
        ..writeln('الوقت الآن: $timeLabel.')
        ..writeln('اقترحي 5 مهام عملية ومبتكرة ولطيفة للبيت.')
        ..writeln('التركيز المطلوب: ${customHint.trim().isNotEmpty ? customHint.trim() : pack.promptAr}.');
      if (existingTitles.isNotEmpty) {
        user.writeln('تجنبي تكرار هذه المهام: ${existingTitles.take(12).join('، ')}.');
      }

      final decoded = await groqJson(
        apiKey: apiKey,
        system: system.toString(),
        user: user.toString(),
        client: client,
      );
      final list = decoded is List
          ? decoded
          : (decoded as Map)['tasks'] as List? ?? const [];
      final out = <HomeTask>[];
      for (final item in list) {
        if (item is! Map) continue;
        final m = Map<String, dynamic>.from(item);
        final title = (m['title'] as String? ?? '').trim();
        if (title.isEmpty) continue;
        out.add(
          HomeTask(
            id: 'ai_${out.length}',
            title: title,
            emoji: (m['emoji'] as String? ?? '✨').trim(),
            category: HomeTaskCategory.byNameOrDefault(m['category'] as String?),
            slot: HomeTaskSlot.byNameOrDefault(m['slot'] as String?),
            minutes: ((m['minutes'] as num?)?.round() ?? 10).clamp(5, 60),
            kidHelper: m['kidHelper'] == true,
            aiSuggested: true,
            createdAt: now.millisecondsSinceEpoch + out.length,
          ),
        );
      }
      if (out.isNotEmpty) return out;
    } catch (_) {
      // Fall back to curated offline suggestions seamlessly.
    }
  }

  return _offlineSuggestions(packId, customHint: customHint);
}

List<HomeTask> _offlineSuggestions(String packId, {String customHint = ''}) {
  final ts = DateTime.now().millisecondsSinceEpoch;
  HomeTask t(
    int i,
    String title,
    String emoji,
    HomeTaskCategory cat,
    HomeTaskSlot slot,
    int min, {
    bool kid = false,
  }) => HomeTask(
    id: 'off_${packId}_$i',
    title: title,
    emoji: emoji,
    category: cat,
    slot: slot,
    minutes: min,
    kidHelper: kid,
    aiSuggested: true,
    createdAt: ts + i,
  );

  // If Mom typed a custom keyword offline, tailor suggestions smartly!
  final hint = customHint.toLowerCase();
  if (hint.contains('مطبخ') || hint.contains('غدا') || hint.contains('أكل')) {
    return [
      t(1, 'تفريغ الحوض ومسح الرخامة بسبراي معطّر', '🧽', HomeTaskCategory.kitchen, HomeTaskSlot.anytime, 10),
      t(2, 'تجهيز تتبيلة أو خضار الغدا بدري', '🥗', HomeTaskCategory.kitchen, HomeTaskSlot.morning, 15),
      t(3, 'مراجعة التلاجة وكتابة النواقص في المشتريات', '🧊', HomeTaskCategory.kitchen, HomeTaskSlot.afternoon, 5),
      t(4, 'تلميع البوتاجاز بعد الطبخ', '✨', HomeTaskCategory.kitchen, HomeTaskSlot.evening, 10),
      t(5, 'تجهيز علبة اللانش بوكس لبكرة', '🍱', HomeTaskCategory.kids, HomeTaskSlot.evening, 10, kid: true),
    ];
  }

  return switch (packId) {
    'kids_team' => [
      t(1, 'سباق لمّ اللعب في البوكس في ٥ دقايق', '🧸', HomeTaskCategory.kids, HomeTaskSlot.evening, 5, kid: true),
      t(2, 'تطبيق الفوط الصغيرة مع بعض', '🧺', HomeTaskCategory.laundry, HomeTaskSlot.afternoon, 10, kid: true),
      t(3, 'سقي الزرع في البلكونة بالرشاشة', '🌱', HomeTaskCategory.cleaning, HomeTaskSlot.morning, 5, kid: true),
      t(4, 'ترتيب الجزم عند باب الشقة صف واحد', '👟', HomeTaskCategory.cleaning, HomeTaskSlot.afternoon, 5, kid: true),
      t(5, 'تجهيز هدوم بكرة وشنطة الحضانة/المدرسة', '🎒', HomeTaskCategory.kids, HomeTaskSlot.evening, 10, kid: true),
    ],
    'bedtime_reset' => [
      t(1, 'تشطيب حوض المطبخ عشان نصحى على مطبخ رايق', '🍽️', HomeTaskCategory.kitchen, HomeTaskSlot.evening, 10),
      t(2, 'لمّ الكوشن والبطانيات في الصالة', '🛋️', HomeTaskCategory.cleaning, HomeTaskSlot.evening, 5, kid: true),
      t(3, 'تجهيز زجاجات المياه وشنط الصبح', '💧', HomeTaskCategory.kids, HomeTaskSlot.evening, 5),
      t(4, 'تشغيل دورة غسيل سريعة أو نشر الغسيل', '🫧', HomeTaskCategory.laundry, HomeTaskSlot.evening, 10),
      t(5, '١٠ دقايق استرخاء وقراءة أو مشروب دافي', '🍵', HomeTaskCategory.selfCare, HomeTaskSlot.evening, 10),
    ],
    'weekend_guests' => [
      t(1, 'تعطير الصالة وتلميع الترابيزة والمرايات', '💐', HomeTaskCategory.cleaning, HomeTaskSlot.morning, 15),
      t(2, 'تغيير فوط الحمام وتجهيز صابون معطّر', '🧼', HomeTaskCategory.cleaning, HomeTaskSlot.morning, 10),
      t(3, 'تجهيز صينية الضيافة والشاي والقهوة', '🫖', HomeTaskCategory.kitchen, HomeTaskSlot.afternoon, 10),
      t(4, 'شراء فاكهة وحاجة حلوة سريعة للضيوف', '🍓', HomeTaskCategory.errands, HomeTaskSlot.morning, 20),
      t(5, 'ترتيب أوضة الأطفال عشان يلعبوا براحتهم', '🎈', HomeTaskCategory.kids, HomeTaskSlot.afternoon, 10, kid: true),
    ],
    'mom_balance' => [
      t(1, '١٠ دقايق ترويق سريع لأكتر ركن مضايقك بس', '✨', HomeTaskCategory.cleaning, HomeTaskSlot.morning, 10),
      t(2, 'تطبيق غسيل خفيف مع سماع بودكاست أو قرآن', '🎧', HomeTaskCategory.laundry, HomeTaskSlot.afternoon, 15),
      t(3, 'ماسك ترطيب أو روتين عناية بالبشرة ١٠ دقايق', '🌸', HomeTaskCategory.selfCare, HomeTaskSlot.evening, 10),
      t(4, 'مشروبك المفضل في هدوء من غير موبايل', '☕', HomeTaskCategory.selfCare, HomeTaskSlot.afternoon, 15),
      t(5, 'تخطيط وجبة بكرة في دقيقتين عشان متحتاريش', '📋', HomeTaskCategory.kitchen, HomeTaskSlot.evening, 5),
    ],
    _ => [
      t(1, 'لمّ أي حاجة مش في مكانها من الصالة في ٥ دقايق', '⚡', HomeTaskCategory.cleaning, HomeTaskSlot.anytime, 5, kid: true),
      t(2, 'تنظيف رخامة المطبخ والحوض سريعاً', '🧽', HomeTaskCategory.kitchen, HomeTaskSlot.anytime, 5),
      t(3, 'تظبيط السراير وتهوية الأوض', '🛏️', HomeTaskCategory.cleaning, HomeTaskSlot.morning, 5),
      t(4, 'لمّ الغسيل المتفرق في سبت واحد', '🧺', HomeTaskCategory.laundry, HomeTaskSlot.anytime, 5, kid: true),
      t(5, 'رش معطّر جو وتشغيل إضاءة دافية', '🕯️', HomeTaskCategory.selfCare, HomeTaskSlot.evening, 5),
    ],
  };
}
