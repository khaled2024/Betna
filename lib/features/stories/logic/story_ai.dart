import 'package:http/http.dart' as http;

import '../../../core/api/api_keys.dart';
import '../../../core/api/groq.dart';
import '../../settings/logic/app_copy.dart';
import '../data/story.dart';

/// Writes a short bedtime story for [kidName], with expressive cartoon scene cues.
Future<BedtimeStory> generateBedtimeStory({
  required String apiKey,
  required String kidName,
  String? coHeroName,
  String hint = '',
  StoryLength length = StoryLength.small,
  List<String> recentTitles = const [],
  http.Client? client,
}) async {
  if (apiKey.isEmpty) throw missingGroqKey;
  final copy = currentAppCopy();
  final ar = copy.isArabic;
  final coHero = (coHeroName ?? '').trim();
  final hasCoHero = coHero.isNotEmpty && coHero != kidName;
  final heroDisplay = hasCoHero
      ? (ar ? '$kidName و$coHero' : '$kidName & $coHero')
      : kidName;

  final system = ar
      ? '${copy.aiStoryWriter} '
          '${copy.aiVoiceRule} '
          '${copy.aiLanguageRule} '
          '${copy.aiStoryBodyLanguage} '
          'الكلام هادئ ومبهج ومناسب لسن سنتين إلى خمس سنين، من غير رعب ولا عنف ولا ألفاظ شوارع. '
          'الأسماء لطيفة، والنهاية سعيدة. '
          'مهم جدًا لرسوم المجلة: '
          '1) cast: وصف إنجليزي ثابت للشخصيات والمكان (شكل، ملابس، ألوان، حيوانات) يُعاد في كل صفحة. '
          '2) visuals: لكل فقرة وصف إنجليزي تفصيلي يطابق معناها حرفيًا: مين موجود، فين، بيعمل إيه، الإحساس، الأشياء المهمة. '
          '3) coverVisual و closingVisual بنفس شخصيات cast ويعبّران عن قصة الحدوتة مش سماء عامة. '
          'ممنوع visuals عامة زي "cute night sky" من غير أحداث القصة. '
          'لو القصة عن بطة سوداء لازم تظهر البطة السوداء، مش أطفال أو قطط عشوائية. '
          'visuals و cast و coverVisual و closingVisual بالإنجليزي فقط بدون أي حروف عربية. '
          'ممنوع أي كلام أو لافتات أو كتابة داخل الصورة. '
          '${copy.replyVerb} بـ JSON فقط بالشكل: '
          '{"title":"عنوان قصير","emoji":"إيموجي واحد",'
          '"cast":"English character lock...","paragraphs":["فقرة","فقرة"],'
          '"visuals":["detailed English scene matching paragraph 1","..."],'
          '"coverVisual":"English cover scene","closingVisual":"English closing scene",'
          '"moral":"عبرة قصيرة جملة واحدة"}'
      : '${copy.aiStoryWriter} '
          '${copy.aiVoiceRule} '
          '${copy.aiLanguageRule} '
          '${copy.aiStoryBodyLanguage} '
          'Keep it calm and joyful for ages 2–5. No fear, violence, or slang. '
          'Happy ending. Lovely names. '
          'Magazine art rules: '
          '1) cast: fixed English character lock (looks, clothes, colors, animals) reused on every page. '
          '2) visuals: detailed English scene for each paragraph — who, where, what, mood, key props. '
          '3) coverVisual and closingVisual must use the same cast and match the story, not a generic night sky. '
          'No generic visuals. If the story is about a black duck, show that black duck. '
          'cast/visuals/coverVisual/closingVisual English only. No text or signs inside images. '
          '${copy.replyVerb} with JSON only: '
          '{"title":"short title","emoji":"one emoji",'
          '"cast":"English character lock...","paragraphs":["paragraph","paragraph"],'
          '"visuals":["detailed English scene matching paragraph 1","..."],'
          '"coverVisual":"English cover scene","closingVisual":"English closing scene",'
          '"moral":"one short moral"}';

  final big = length == StoryLength.big;
  final user = StringBuffer();
  if (ar) {
    user
      ..writeln(big
          ? copy.pick(
              'اكتبي حدوتة جديدة يكون بطلها $heroDisplay من 6 إلى 8 فقرات. كل فقرة من 6 إلى 8 جمل كاملة، فيها حوار لطيف ووصف هادي. خلي الكلام كتير عشان لما تتقرأ بصوت تبقى حدوتة طويلة. ممنوع الاختصار.',
              'اكتب حدوتة جديدة يكون بطلها $heroDisplay من 6 إلى 8 فقرات. كل فقرة من 6 إلى 8 جمل كاملة، فيها حوار لطيف ووصف هادي. خلي الكلام كتير عشان لما تتقرأ بصوت تبقى حدوتة طويلة. ممنوع الاختصار.',
            )
          : copy.pick(
              'اكتبي حدوتة جديدة يكون بطلها $heroDisplay، من 4 إلى 5 فقرات قصيرة، كل فقرة جملتان فقط.',
              'اكتب حدوتة جديدة يكون بطلها $heroDisplay، من 4 إلى 5 فقرات قصيرة، كل فقرة جملتان فقط.',
            ))
      ..writeln(copy.pick(
        'اظهري اسم $heroDisplay كبطل القصة بشكل طبيعي ومبهج.',
        'اظهر اسم $heroDisplay كبطل القصة بشكل طبيعي ومبهج.',
      ))
      ..writeln(copy.pick(
        'اجعلي عدد visuals مساويًا لعدد paragraphs، وكل visual يعبّر عن نفس أحداث الفقرة.',
        'اجعل عدد visuals مساويًا لعدد paragraphs، وكل visual يعبّر عن نفس أحداث الفقرة.',
      ))
      ..writeln(hasCoHero
          ? 'في cast اذكر $kidName و$coHero بوضوح كطفلين ثابتَي الشكل عبر كل الصفحات.'
          : copy.pick(
              'في cast اذكري $kidName بوضوح كطفلة واحدة ثابتة الشكل عبر كل الصفحات.',
              'في cast اذكر $kidName بوضوح كطفل واحد ثابت الشكل عبر كل الصفحات.',
            ));
    if (hint.trim().isNotEmpty) user.writeln('أريد الحدوتة عن: ${hint.trim()}');
    if (recentTitles.isNotEmpty) {
      user.writeln('تجنّبي تكرار هذه العناوين: ${recentTitles.take(8).join('، ')}');
    }
  } else {
    user
      ..writeln(big
          ? 'Write a new bedtime story starring $heroDisplay as the hero, 6 to 8 paragraphs. Each paragraph is 6 to 8 full sentences, with gentle dialogue and calm detail. Make the spoken story long. Do not shorten it.'
          : 'Write a new bedtime story starring $heroDisplay as the hero, 4 to 5 short paragraphs, only 2 sentences each.')
      ..writeln('Include $heroDisplay naturally as the hero of the story.')
      ..writeln('Make visuals count equal paragraphs; each visual must match that paragraph.')
      ..writeln(hasCoHero
          ? 'In cast, lock $kidName and $coHero as two consistent sibling children across every page.'
          : 'In cast, lock $kidName as one consistent child across every page.');
    if (hint.trim().isNotEmpty) user.writeln('Theme: ${hint.trim()}');
    if (recentTitles.isNotEmpty) {
      user.writeln('Avoid repeating these titles: ${recentTitles.take(8).join(', ')}');
    }
  }

  final decoded = await groqJson(
    apiKey: apiKey,
    system: system,
    user: user.toString(),
    temperature: 0.9,
    maxTokens: big ? 8000 : null,
    timeout: big ? const Duration(seconds: 90) : const Duration(seconds: 60),
    client: client,
  );
  try {
    final map = Map<String, dynamic>.from(decoded as Map);
    final paragraphs = [
      for (final p in map['paragraphs'] as List? ?? const [])
        if (p.toString().trim().isNotEmpty) p.toString().trim(),
    ];
    if (paragraphs.isEmpty) throw const FormatException();
    final visuals = [
      for (final v in map['visuals'] as List? ?? const [])
        if (v.toString().trim().isNotEmpty) v.toString().trim(),
    ];
    final fallbackTitle = ar ? 'حدوتة $heroDisplay' : '$heroDisplay\'s story';
    return BedtimeStory(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: (map['title'] as String? ?? fallbackTitle).trim(),
      emoji: (map['emoji'] as String? ?? '🌙').trim(),
      paragraphs: paragraphs,
      visuals: visuals,
      cast: (map['cast'] as String? ?? '').trim(),
      coverVisual: (map['coverVisual'] as String? ?? '').trim(),
      closingVisual: (map['closingVisual'] as String? ?? '').trim(),
      moral: (map['moral'] as String? ?? '').trim(),
      heroLabel: heroDisplay,
      createdAt: DateTime.now(),
    );
  } catch (_) {
    throw ApiException(copy.problemRetry);
  }
}
