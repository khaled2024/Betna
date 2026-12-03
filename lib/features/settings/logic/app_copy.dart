import '../../../core/storage/storage.dart';
import '../data/app_language.dart';
import '../data/app_persona.dart';

part 'app_copy_ui.dart';

/// Reads saved persona + language without Riverpod — safe for AI / background code.
AppCopy currentAppCopy() => AppCopy(
  persona: AppPersona.fromStorage(Storage.read(StorageKeys.appPersona)),
  language: AppLanguage.fromStorage(Storage.read(StorageKeys.appLanguage)),
);

/// Gendered + localized copy for UI and AI prompts.
class AppCopy {
  const AppCopy({required this.persona, required this.language});

  final AppPersona persona;
  final AppLanguage language;

  bool get isFeminine => persona.isFeminine;
  bool get isArabic => language.isArabic;

  String t(String arabic, String english) => isArabic ? arabic : english;

  String pick(String feminine, String masculine) => isFeminine ? feminine : masculine;

  String pickLang({
    required String arF,
    required String arM,
    required String en,
  }) => isArabic ? pick(arF, arM) : en;

  /// Prefer this over [pick] when the string is user-facing and needs English too.
  String g(String arF, String arM, String en) => pickLang(arF: arF, arM: arM, en: en);

  String get tryAgain => pickLang(arF: 'جربي تاني', arM: 'جرب تاني', en: 'Try again');
  String get save => t('حفظ', 'Save');
  String get openSettings =>
      pickLang(arF: 'افتحي الإعدادات', arM: 'افتح الإعدادات', en: 'Open settings');
  String get deleteAll => pickLang(arF: 'امسحي الكل', arM: 'امسح الكل', en: 'Delete all');
  String get searchAndAdd =>
      pickLang(arF: 'دوّري وضيفي', arM: 'دور وضيف', en: 'Search & add');
  String get parentAssistantTitle =>
      pickLang(arF: 'مساعد الماما', arM: 'مساعد البيت', en: 'Home assistant');
  String get parentRoleName =>
      pickLang(arF: 'الماما', arM: 'ولي الأمر', en: 'parent');
  String get kidRoleName => pickLang(arF: 'البنت', arM: 'الطفل', en: 'child');
  String get problemRetry => pickLang(
    arF: 'حصلت مشكلة، جربي تاني',
    arM: 'حصلت مشكلة، جرب تاني',
    en: 'Something went wrong, try again',
  );
  String get storyReady => t('الحدوتة جاهزة ✨', 'Story is ready ✨');
  String get settingsTitle => t('الإعدادات', 'Settings');
  String get settingsSubtitle =>
      t('اللغة والمظهر والصوت والمفاتيح', 'Language, appearance, voice & keys');
  String get keysSection => t('المفاتيح', 'API keys');
  String get keysTitle => t('مفاتيح الخدمات', 'Service keys');
  String get keysReady => t('يوتيوب والأكل شغالين', 'YouTube & meals are ready');
  String get keysNeeded => pickLang(
    arF: 'محتاجين مفتاح أو اتنين',
    arM: 'محتاج مفتاح أو اتنين',
    en: 'Need one or two keys',
  );
  String get languageSection => t('لغة التطبيق', 'App language');
  String get personaToast => isFeminine
      ? t('تمام… هنتكلم بصيغة أنتي 🌸', 'Got it… we’ll use feminine tone 🌸')
      : t('تمام… هنتكلم بصيغة إنت 🌊', 'Got it… we’ll use masculine tone 🌊');
  String get languageToast => isArabic
      ? 'تمام… التطبيق والحواديت بالعربي'
      : 'Done… app & stories in English';

  String get personaSample => isArabic
      ? pick('دوسي هنا… وجربي تاني 💕', 'دوس هنا… وجرب تاني 💙')
      : pick('Tap here… and try again 💕', 'Tap here… and try again 💙');

  /// Injected into AI system prompts.
  String get aiVoiceRule {
    if (isArabic) {
      return isFeminine
          ? 'خاطبي المستخدم دائمًا بصيغة المؤنث (أنتِ، افعلي، دوسي، جربي، قولي، عايزة). '
              'استخدمي عربية فصحى مبسّطة دافية مع لمسة عامية خفيفة.'
          : 'خاطب المستخدم دائمًا بصيغة المذكر (أنتَ، افعل، دوس، جرب، قول، عايز). '
              'استخدم عربية فصحى مبسّطة دافية مع لمسة عامية خفيفة.';
    }
    return isFeminine
        ? 'Always address the user in a warm feminine tone. Write clear, simple English.'
        : 'Always address the user in a warm masculine tone. Write clear, simple English.';
  }

  String get aiLanguageRule => isArabic
      ? 'كل الردود والنصوص للمستخدم بالعربية فقط (إلا حقول visuals/cast الإنجليزية لرسوم المجلة).'
      : 'All user-facing replies and story text must be in English only (except magazine visuals/cast which stay English scene descriptions).';

  String get aiAssistantIdentity => isArabic
      ? (isFeminine
            ? 'أنتِ مساعدة الماما في تطبيق بيت اسمه مراميرو وليلوله.'
            : 'أنت مساعد ولي الأمر في تطبيق بيت اسمه مراميرو وليلوله.')
      : 'You are a helpful home assistant in an app called Mramiro & Lailola.';

  String get aiAssistantTone => isArabic
      ? (isFeminine
            ? 'تكلمين بعربية فصحى مبسّطة دافية، مع لمسة عامية خفيفة، قصيرة وواضحة.'
            : 'تتكلم بعربية فصحى مبسّطة دافية، مع لمسة عامية خفيفة، قصيرة وواضحة.')
      : 'Speak in short, warm, clear English.';

  String get aiStoryWriter => isArabic
      ? (isFeminine
            ? 'أنتِ تكتبين حواديت قبل النوم للأطفال بعربية فصحى مبسّطة دافية، مع لمسة عامية خفيفة مفهومة.'
            : 'أنت تكتب حواديت قبل النوم للأطفال بعربية فصحى مبسّطة دافية، مع لمسة عامية خفيفة مفهومة.')
      : (isFeminine
            ? 'You write gentle bedtime stories for toddlers in simple warm English.'
            : 'You write gentle bedtime stories for toddlers in simple warm English.');

  String get aiStoryBodyLanguage => isArabic
      ? 'اكتب title و paragraphs و moral بالعربية الفصحى المبسّطة الدافية.'
      : 'Write title, paragraphs, and moral in simple warm English suitable for ages 2–5.';

  String get aiChef => isArabic
      ? (isFeminine
            ? 'أنتِ شيف مصرية تشرحين طريقة عمل الأكل البيتي بعربية فصحى مبسّطة مع لمسة عامية خفيفة، خطوة بخطوة وبكلام واضح.'
            : 'أنت شيف مصري تشرح طريقة عمل الأكل البيتي بعربية فصحى مبسّطة مع لمسة عامية خفيفة، خطوة بخطوة وبكلام واضح.')
      : 'You are a home cook explaining Egyptian/home recipes in clear simple English, step by step.';

  String get aiWriteNotes => isArabic
      ? pick('اكتبي الملاحظات بعربية فصحى مبسّطة مع لمسة عامية خفيفة.', 'اكتب الملاحظات بعربية فصحى مبسّطة مع لمسة عامية خفيفة.')
      : 'Write notes in simple clear English.';

  String get aiMealWrite => isArabic
      ? pick('اكتبي بعربية فصحى مبسّطة دافية، مع لمسة عامية خفيفة.', 'اكتب بعربية فصحى مبسّطة دافية، مع لمسة عامية خفيفة.')
      : 'Write in simple warm English.';

  String get replyVerb => isArabic ? pick('ردي', 'رد') : 'Reply';
  String get writeVerb => isArabic ? pick('اكتبي', 'اكتب') : 'Write';

  // --- Stories / voice / magazine (second-person UI) ---

  String get tellNewStory =>
      pickLang(arF: 'احكيلي حدوتة جديدة', arM: 'احكي لي حدوتة جديدة', en: 'Tell me a new story');
  String get writingStory =>
      pickLang(arF: 'بتكتب الحدوتة...', arM: 'بكتب الحدوتة...', en: 'Writing the story...');
  String get cancelPrepare => pickLang(arF: 'إلغي التجهيز', arM: 'الغي التجهيز', en: 'Cancel');
  String get stopReading => pickLang(arF: 'وقّفي القراءة', arM: 'وقّف القراءة', en: 'Stop reading');
  String get readEgyptianCache =>
      pickLang(arF: 'اقري من الكاش (مصري)', arM: 'اقرا من الكاش (مصري)', en: 'Read from cache (Egyptian)');
  String get readSaudiCache =>
      pickLang(arF: 'اقري من الكاش (سعودي)', arM: 'اقرا من الكاش (سعودي)', en: 'Read from cache (Saudi)');
  String get readEgyptian =>
      pickLang(arF: 'اقري بلهجة مصرية', arM: 'اقرا بلهجة مصرية', en: 'Read in Egyptian');
  String get readSaudi =>
      pickLang(arF: 'اقري بلهجة سعودية', arM: 'اقرا بلهجة سعودية', en: 'Read in Saudi');
  String get openCartoonMagazine =>
      pickLang(arF: 'افتحي المجلة الكرتونية', arM: 'افتح المجلة الكرتونية', en: 'Open cartoon magazine');
  String get makeCartoonMagazine =>
      pickLang(arF: 'اعملي مجلة كرتونية', arM: 'اعمل مجلة كرتونية', en: 'Make a cartoon magazine');
  String get pickVoiceAlternative => pickLang(
        arF: 'اختاري بديل تحت من غير ما نقطع الشاشة',
        arM: 'اختار بديل تحت من غير ما نقطع الشاشة',
        en: 'Pick an option below',
      );
  String get emptyStoriesHint => pickLang(
        arF: 'دوسي "احكيلي حدوتة جديدة" وهتكتب حدوتة هادية باسم ليلوله وتتقري بصوت',
        arM: 'دوس "احكي لي حدوتة جديدة" وهتكتب حدوتة هادية باسم ليلوله وتتقري بصوت',
        en: 'Tap “Tell me a new story” for a gentle bedtime tale',
      );
  String get needGeminiVoice => pickLang(
        arF: 'محتاجة مفتاح Gemini أول مرة بس عشان الصوت المصري',
        arM: 'محتاج مفتاح Gemini أول مرة بس عشان الصوت المصري',
        en: 'Need a Gemini key the first time for Egyptian voice',
      );
  String get needGroqVoice => pickLang(
        arF: 'محتاجة مفتاح Groq أول مرة، ووافقي على شروط Orpheus',
        arM: 'محتاج مفتاح Groq أول مرة، ووافق على شروط Orpheus',
        en: 'Need a Groq key the first time, and accept Orpheus terms',
      );
  String get continueLater =>
      pickLang(arF: 'كمّلي بعد شوية', arM: 'كمّل بعد شوية', en: 'Try again later');
  String get readingPhoneVoice =>
      pickLang(arF: 'بتقرا بصوت الموبايل...', arM: 'بقرا بصوت الموبايل...', en: 'Reading with phone voice...');
  String get readingFromCache => pickLang(
        arF: 'بتقرا من الكاش، من غير توكنات',
        arM: 'بقرا من الكاش، من غير توكنات',
        en: 'Reading from cache, no tokens',
      );
  String get preparingEgyptianVoice => pickLang(
        arF: 'بتجهّز الصوت المصري أول مرة...',
        arM: 'بجهّز الصوت المصري أول مرة...',
        en: 'Preparing Egyptian voice (first time)...',
      );
  String get preparingSaudiVoice => pickLang(
        arF: 'بتجهّز اللهجة السعودية أول مرة...',
        arM: 'بجهّز اللهجة السعودية أول مرة...',
        en: 'Preparing Saudi voice (first time)...',
      );
  String get preparingMagazine =>
      pickLang(arF: 'بتجهّز المجلة...', arM: 'بجهّز المجلة...', en: 'Preparing magazine...');
  String get needCloudflareMagazine => pickLang(
        arF: 'محتاجة Cloudflare من الإعدادات عشان صور المجلة',
        arM: 'محتاج Cloudflare من الإعدادات عشان صور المجلة',
        en: 'Need Cloudflare in settings for magazine art',
      );
  String get needGroqMagazine => pickLang(
        arF: 'محتاجة مفتاح Groq عشان وصف مشاهد المجلة يطلع معبّر عن الحدوتة',
        arM: 'محتاج مفتاح Groq عشان وصف مشاهد المجلة يطلع معبّر عن الحدوتة',
        en: 'Need a Groq key for story-aware magazine scenes',
      );
  String readingPage(int page, int total) => pickLang(
        arF: 'بتقرا صفحة $page من $total...',
        arM: 'بقرا صفحة $page من $total...',
        en: 'Reading page $page of $total...',
      );
  String readingCachePage(int page) => pickLang(
        arF: 'بتقرا من الكاش · صفحة $page',
        arM: 'بقرا من الكاش · صفحة $page',
        en: 'From cache · page $page',
      );
  String get needGeminiKeySpeak => pickLang(
        arF: 'محتاجة مفتاح Gemini للصوت المصري أول مرة',
        arM: 'محتاج مفتاح Gemini للصوت المصري أول مرة',
        en: 'Need a Gemini key for Egyptian voice (first time)',
      );
  String get needGroqKeySpeak => pickLang(
        arF: 'محتاجة مفتاح Groq للهجة السعودية أول مرة',
        arM: 'محتاج مفتاح Groq للهجة السعودية أول مرة',
        en: 'Need a Groq key for Saudi voice (first time)',
      );
  String get willReadPhoneVoice =>
      pickLang(arF: 'هقرا بصوت الموبايل...', arM: 'هقرا بصوت الموبايل...', en: 'Will use phone voice...');
  String readingClip(int i, int count) => pickLang(
        arF: 'بتقرا $i من $count...',
        arM: 'بقرا $i من $count...',
        en: 'Reading $i of $count...',
      );
  String get voiceCouldNotFinish => pickLang(
        arF: 'مقدرناش نكمّل الصوت دلوقتي',
        arM: 'مقدرناش نكمّل الصوت دلوقتي',
        en: 'Couldn’t finish the voice right now',
      );
}
