part of 'app_copy.dart';

/// Shared UI strings used across tabs, hubs, and dialogs.
extension AppCopyUi on AppCopy {
  String get cancel => t('إلغاء', 'Cancel');
  String get back => t('رجوع', 'Back');
  String get done => pickLang(arF: 'تم', arM: 'تم', en: 'Done');
  String get delete => pickLang(arF: 'امسحي', arM: 'امسح', en: 'Delete');
  String get add => pickLang(arF: 'ضيفي', arM: 'ضيف', en: 'Add');
  String get edit => pickLang(arF: 'عدّلي', arM: 'عدّل', en: 'Edit');
  String get loading => t('جاري التحميل...', 'Loading...');
  String get noInternet => pickLang(
    arF: 'مفيش نت أو النت ضعيف، جربي تاني',
    arM: 'مفيش نت أو النت ضعيف، جرب تاني',
    en: 'No connection or weak network — try again',
  );

  // Greetings / profiles
  String get goodMorning => t('صباح الخير', 'Good morning');
  String get goodAfternoon => t('مساء الفل', 'Good afternoon');
  String get goodEvening => t('مساء الخير', 'Good evening');
  String greetingNow() {
    final hour = DateTime.now().hour;
    if (hour < 12) return goodMorning;
    if (hour < 18) return goodAfternoon;
    return goodEvening;
  }

  String get whoIsUsing => t('مين هيستخدم التطبيق؟', 'Who’s using the app?');
  String get kidProfileSubtitle => t('فيديوهات وألعاب', 'Videos & games');
  String get parentProfileSubtitle =>
      t('الغداء والمشتريات والإعدادات', 'Meals, shopping & settings');

  // Tabs / hubs
  String get tabToday => t('النهارده', 'Today');
  String get tabKitchen => t('المطبخ', 'Kitchen');
  String get tabHealth => t('الصحة', 'Health');
  String get tabStories => t('حواديت', 'Stories');

  String get kitchenTitle => t('المطبخ', 'Kitchen');
  String get kitchenSubtitle => pickLang(
    arF: 'خططي الغداء والمشتريات',
    arM: 'خطط الغداء والمشتريات',
    en: 'Plan meals & shopping',
  );
  String get chefSuggests => t('الشيف يقترح', 'Chef suggests');
  String get chefSuggestsSub => t('أفكار أكل جديدة', 'Fresh meal ideas');
  String get weekLunch => t('غداء الأسبوع', 'Week’s lunches');
  String get weekLunchSub =>
      pickLang(arF: 'وزّعي الأيام', arM: 'وزّع الأيام', en: 'Assign the days');
  String get mealLibrary => t('مكتبة الأكلات', 'Meal library');
  String mealsCount(int n) => t('$n أكلة', n == 1 ? '1 meal' : '$n meals');
  String get shopping => t('المشتريات', 'Shopping');
  String get shoppingWeekList => t('من يوم ١ لآخر الشهر', 'Day 1 to month end');
  String get pantryTitle => t('اللي في التلاجة', 'What’s in the fridge');
  String pantryCount(int n) => t('$n حاجة', n == 1 ? '1 item' : '$n items');

  String get homeNotes => t('ملاحظات البيت', 'Home notes');
  String get homeAssistant => parentAssistantTitle;
  String get noLunchPlanned => t('مفيش غداء متخطط', 'No lunch planned');
  String get planLunchCta => pickLang(
    arF: 'خططي الغداء والمشتريات',
    arM: 'خطط الغداء والمشتريات',
    en: 'Plan lunch & shopping',
  );

  // Stories chrome
  String get storiesTitle => t('حواديت قبل النوم', 'Bedtime stories');
  String get storyHintLabel => pickLang(
    arF: 'عن إيه الحدوتة؟ (اختياري)',
    arM: 'عن إيه الحدوتة؟ (اختياري)',
    en: 'What’s the story about? (optional)',
  );
  String get storyHintPlaceholder =>
      t('قطة، قمر، حديقة، أصدقاء...', 'Cat, moon, garden, friends...');
  String get storySize => t('حجم الحدوتة', 'Story length');
  String get storySmall => t('صغيرة', 'Short');
  String get storyBig => t('كبيرة', 'Long');
  String get storySmallHint =>
      t('كلام قليل، حدوتة سريعة', 'A short, quick story');
  String get storyBigHint =>
      t('كلام أكتر، الحدوتة أطول لما تتسمع', 'More words, a longer listen');
  String get readingVoice => t('صوت القراءة', 'Reading voice');
  // No flag emojis — many iOS simulators render them as "?".
  String get egyptianVoice => t('مصري', 'Egyptian');
  String get saudiVoice => t('سعودي', 'Saudi');
  String get firstReadUsesTokens => t(
    'أول قراءة بتستهلك توكنات، وبعدها من الكاش من غير نت',
    'First read uses tokens, then offline from cache',
  );
  String get previousStories => t('حواديت قبل كده', 'Earlier stories');
  String get islamicStoriesTitle =>
      t('قصص الأنبياء والصحابة', 'Prophets & companions');
  String get islamicStoriesSubtitle =>
      t('جاهزة جوه التطبيق للأطفال', 'Ready inside the app for kids');
  String get islamicStoriesOpen =>
      t('افتح قصص الأنبياء', 'Open prophet stories');
  String get islamicFilterAll => t('الكل', 'All');
  String get islamicFilterProphets => t('أنبياء', 'Prophets');
  String get islamicFilterCompanions => t('صحابة', 'Companions');
  String get prophetsPathTitle => t('طريق الأنبياء', 'Prophets’ path');
  String get prophetsPathSubtitle =>
      t('من آدم لحد محمد ﷺ، بالترتيب', 'From Adam to Muhammad, in order');
  String get prophetsPathWalk => t('امشي في الطريق', 'Walk the path');
  String get prophetsPathStop => t('وقف الطريق', 'Stop the path');
  String get prophetsPathAgain =>
      t('امشي تاني من الأول', 'Walk again from the start');
  String get prophetsPathTap =>
      t('دوس على النبي عشان تسمع حكايته', 'Tap a prophet to hear the story');
  String get prophetsPathOpen => t('افتح الحكاية', 'Open the story');
  String prophetsPathCount(int index, int total) =>
      t('$index من $total', '$index of $total');
  String get noStoriesYet => t('لسه مفيش حواديت', 'No stories yet');
  String moralLabel(String moral) => t('العبرة: $moral', 'Moral: $moral');
  String get cartoonMagazine => t('مجلة كرتونية', 'Cartoon magazine');
  String get colorCover => t('لون الغلاف', 'Color the cover');
  String get colorWithFinger =>
      t('دوس على الجزء عشان يلون', 'Tap a piece to color it');
  String get eraser => t('مساحة', 'Eraser');
  String get stopSound => t('إيقاف الصوت', 'Stop audio');
  String get playSound => t('تشغيل الصوت', 'Play audio');
  String get drawingMagazine => t(
    'برسم صفحات المجلة عبر Cloudflare...',
    'Drawing magazine pages with Cloudflare...',
  );
  String get phoneVoiceChip => t('صوت الموبايل', 'Phone voice');

  // Assistant
  String assistantFor(String name) => t('مساعد $name', '$name’s assistant');
  String get assistantHint => pickLang(
    arF: 'قولي عايزة إيه...',
    arM: 'قول عايز إيه...',
    en: 'Tell me what you need...',
  );
  String get assistantEmpty => pickLang(
    arF: 'قوليلي أضيف حاجة للمشتريات أو فكّريني بميعاد...',
    arM: 'قوليلي أضيف حاجة للمشتريات أو فكّرني بميعاد...',
    en: 'Ask me to add shopping items or remind you of an appointment...',
  );
  String get assistantTypeOrSpeak => pickLang(
    arF: 'اكتبي أو اتكلمي...',
    arM: 'اكتب أو اتكلم...',
    en: 'Type or speak...',
  );
  List<String> get assistantSuggestions => isArabic
      ? (isFeminine
            ? const [
                'ضيفي لبن للمشتريات',
                'فكريني بدكتور الأطفال بكرة الساعة 5',
                'اكتبي ملاحظة أشتري حفاضات',
                'ضيفي بيض للتلاجة',
                'افتحي حواديت قبل النوم',
              ]
            : const [
                'ضيف لبن للمشتريات',
                'فكرني بدكتور الأطفال بكرة الساعة 5',
                'اكتب ملاحظة أشتري حفاضات',
                'ضيف بيض للتلاجة',
                'افتح حواديت قبل النوم',
              ])
      : const [
          'Add milk to the shopping list',
          'Remind me about the pediatrician tomorrow at 5',
          'Note: buy diapers',
          'Add eggs to the fridge',
          'Open bedtime stories',
        ];

  // Notes
  String get notesTitle => t('ملاحظات البيت', 'Home notes');
  String get notesEmpty => t('مفيش ملاحظات', 'No notes yet');
  String get notesHint => pickLang(
    arF: 'اكتبي ملاحظة...',
    arM: 'اكتب ملاحظة...',
    en: 'Write a note...',
  );

  // Meals screens
  String get mealSuggestionsTitle => pickLang(
    arF: 'محتارة تطبخي إيه؟',
    arM: 'محتار تطبخ إيه؟',
    en: 'What should we cook?',
  );
  String get chefThinking => t('الشيف بيفكّر...', 'Chef is thinking...');
  String get recipeTitle => t('طريقة العمل', 'Recipe');
  String get shoppingListTitle => t('ميزانية الشهر', 'Monthly budget');
  String get listEmpty => t('القائمة فاضية', 'The list is empty');
  String get pantryScreenTitle => t('اللي في التلاجة', 'Fridge & pantry');

  // Health
  String healthTitle(String kid) => t('صحة $kid', '$kid’s health');
  String get pickBirthDate => pickLang(
    arF: 'حددي تاريخ الميلاد من التورتة',
    arM: 'حدد تاريخ الميلاد من التورتة',
    en: 'Set the birth date from the cake',
  );
  String get birthDate => t('تاريخ الميلاد', 'Birth date');
  String get medsToday => t('دوا النهارده', 'Today’s meds');
  String get medicines => t('الأدوية', 'Medicines');
  String get vaccines => t('التطعيمات', 'Vaccines');
  String get growth => t('النمو', 'Growth');
  String get doctor => t('الدكتور', 'Doctor');
  String get scanPrescription => pickLang(
    arF: 'اقري الروشتة أو علبة الدوا',
    arM: 'اقرا الروشتة أو علبة الدوا',
    en: 'Scan a prescription or medicine box',
  );
  String get logGrowth => pickLang(
    arF: 'سجلي طول ووزن جديد',
    arM: 'سجل طول ووزن جديد',
    en: 'Log new height & weight',
  );
  String get doctorVisit => t('ميعاد دكتور', 'Doctor visit');

  // Kids / parent
  String get dailyWatchLimit => t('وقت الفيديو والألعاب', 'Video & games time');
  String get eyeBreak => t('راحة للعين', 'Eye break');
  String get sleepMode => t('وضع النوم', 'Sleep mode');
  String get searchYoutube => pickLang(
    arF: 'دوّري في يوتيوب',
    arM: 'دور في يوتيوب',
    en: 'Search YouTube',
  );
  String starsTitle(String kid) => t('نجوم $kid', '$kid’s stars');
  String get momPin => pickLang(
    arF: 'الرقم السري بتاع ماما',
    arM: 'الرقم السري بتاع ولي الأمر',
    en: 'Parent PIN',
  );
  String get timeUpTitle =>
      t('خلاص وقت الفيديوهات خلص النهارده', 'Video time is up for today');
  String get downloadedVideos => t('الفيديوهات المتحملة', 'Downloaded videos');
  String get downloadsTitle => t('التحميلات', 'Downloads');
  String get downloadsSubtitle =>
      t('فيديوهات تشتغل من غير نت', 'Videos that work offline');
  String get downloadAll =>
      pickLang(arF: 'حمّلي الكل', arM: 'حمّل الكل', en: 'Download all');
  String get lockScreen => t('قفل الشاشة', 'Lock screen');
  String kidsVideosTitle(String name) => t('فيديوهات $name', '$name’s videos');

  // Voice input
  String get voiceSpeakHint =>
      pickLang(arF: 'اتكلمي...', arM: 'اتكلم...', en: 'Speak...');
  String get voiceRetryHint => pickLang(
    arF: 'مسمعتش كويس، دوسي على المايك وجربي تاني',
    arM: 'مسمعتش كويس، دوس على المايك وجرب تاني',
    en: 'Didn’t catch that — tap the mic and try again',
  );
  String get voiceNeedMic => pickLang(
    arF: 'محتاجة تسمحي للتطبيق يستخدم المايك من الإعدادات',
    arM: 'محتاج تسمح للتطبيق يستخدم المايك من الإعدادات',
    en: 'Allow microphone access in Settings',
  );

  // Weekdays
  String weekday(int dartWeekday) {
    if (isArabic) {
      return switch (dartWeekday) {
        DateTime.saturday => 'السبت',
        DateTime.sunday => 'الحد',
        DateTime.monday => 'الاتنين',
        DateTime.tuesday => 'التلات',
        DateTime.wednesday => 'الأربع',
        DateTime.thursday => 'الخميس',
        DateTime.friday => 'الجمعة',
        _ => '',
      };
    }
    return switch (dartWeekday) {
      DateTime.saturday => 'Saturday',
      DateTime.sunday => 'Sunday',
      DateTime.monday => 'Monday',
      DateTime.tuesday => 'Tuesday',
      DateTime.wednesday => 'Wednesday',
      DateTime.thursday => 'Thursday',
      DateTime.friday => 'Friday',
      _ => '',
    };
  }

  Map<int, String> get weekdayMap => {
    for (final d in const [
      DateTime.saturday,
      DateTime.sunday,
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    ])
      d: weekday(d),
  };

  // API settings steps (gender + English)
  List<String> get youtubeKeySteps => [
    g(
      'افتحي console.cloud.google.com',
      'افتح console.cloud.google.com',
      'Open console.cloud.google.com',
    ),
    g('اعملي مشروع جديد', 'اعمل مشروع جديد', 'Create a new project'),
    g(
      'من APIs & Services فعّلي YouTube Data API v3',
      'من APIs & Services فعّل YouTube Data API v3',
      'Enable YouTube Data API v3 under APIs & Services',
    ),
    g(
      'من Credentials اعملي API key وانسخيه هنا',
      'من Credentials اعمل API key وانسخه هنا',
      'Create an API key under Credentials and paste it here',
    ),
  ];

  List<String> get groqKeySteps => [
    g(
      'افتحي console.groq.com واعملي حساب ببلاش',
      'افتح console.groq.com واعمل حساب ببلاش',
      'Open console.groq.com and create a free account',
    ),
    g(
      'من API Keys دوسي Create API Key',
      'من API Keys دوس Create API Key',
      'In API Keys, tap Create API Key',
    ),
    g(
      'انسخي المفتاح وحطيه هنا',
      'انسخ المفتاح وحطه هنا',
      'Copy the key and paste it here',
    ),
  ];

  List<String> get geminiKeySteps => [
    g(
      'افتحي aistudio.google.com/apikey',
      'افتح aistudio.google.com/apikey',
      'Open aistudio.google.com/apikey',
    ),
    g('دوسي Create API key', 'دوس Create API key', 'Tap Create API key'),
    g(
      'انسخي المفتاح وحطيه هنا عشان الحواديت تتقرأ بالمصري',
      'انسخ المفتاح وحطه هنا عشان الحواديت تتقرأ بالمصري',
      'Paste the key here so stories can be read in Egyptian',
    ),
  ];

  List<String> get cloudflareKeySteps => [
    g(
      'افتحي dash.cloudflare.com واعملي حساب مجاني',
      'افتح dash.cloudflare.com واعمل حساب مجاني',
      'Open dash.cloudflare.com and create a free account',
    ),
    g(
      'انسخى Account ID من يمين الصفحة الرئيسية',
      'انسخ Account ID من يمين الصفحة الرئيسية',
      'Copy the Account ID from the right side of the home page',
    ),
    g(
      'من My Profile → API Tokens اعملي توكن بصلاحية Workers AI',
      'من My Profile → API Tokens اعمل توكن بصلاحية Workers AI',
      'From My Profile → API Tokens, create a token with Workers AI access',
    ),
    g(
      'حطي الـ Account ID والتوكن هنا — حوالي ١٠٠+ صورة في اليوم',
      'حط الـ Account ID والتوكن هنا — حوالي ١٠٠+ صورة في اليوم',
      'Paste the Account ID and token here — about 100+ images/day',
    ),
  ];

  String get keysSavedLocally =>
      t('المفاتيح بتتحفظ على الموبايل ده بس', 'Keys stay on this phone only');
  String get keysPageSubtitle => t(
    'يوتيوب والأكل والصوت وصور المجلة',
    'YouTube, meals, voice & magazine art',
  );
  String get youtubeSearchKeyTitle => t('البحث في يوتيوب', 'YouTube search');
  String get groqKeyTitle =>
      t('الأكل والمساعد (Groq)', 'Meals & assistant (Groq)');
  String get geminiKeyTitle =>
      t('الصوت المصري (Gemini)', 'Egyptian voice (Gemini)');
  String get cloudflareKeyTitle =>
      t('صور المجلة (Cloudflare فقط)', 'Magazine art (Cloudflare only)');
  String get keyReadyStatus => t('جاهز ويشتغل', 'Ready and working');
  String get keyNeededStatus =>
      t('محتاج مفتاح عشان يشتغل', 'Needs a key to work');
  String get keyOnBadge => t('شغّال', 'On');
  String get keyOffBadge => t('مش متفعّل', 'Off');
  String get hideKeyHelp =>
      pickLang(arF: 'إخفي الشرح', arM: 'إخفي الشرح', en: 'Hide help');
  String get showKeyHelp =>
      pickLang(arF: 'إزاي أجيبه؟', arM: 'إزاي أجيبه؟', en: 'How do I get it?');
  String themeToast(String modeLabel) =>
      isArabic ? 'تمام… المظهر $modeLabel' : 'Done… $modeLabel look';

  // Home leftovers
  String get quickSection => t('سريع', 'Quick');
  String get assistantSubtitle => pickLang(
    arF: 'قولي أي حاجة وهتعملها',
    arM: 'قول أي حاجة وهيعملها',
    en: 'Say anything and it’ll handle it',
  );
  String get healthFromTab => t('من تاب الصحة', 'From the Health tab');
  String dosesLeftLabel(int n) =>
      t('$n جرعة', n == 1 ? '1 dose left' : '$n doses left');
  String doctorOn(String date) => t('دكتور $date', 'Doctor $date');
  String get finishSetup => pickLang(
    arF: 'كمّلي الإعدادات',
    arM: 'كمّل الإعدادات',
    en: 'Finish setup',
  );
  String get finishSetupSub => pickLang(
    arF: 'حطي مفاتيح Groq ويوتيوب عشان الاقتراحات والبحث',
    arM: 'حط مفاتيح Groq ويوتيوب عشان الاقتراحات والبحث',
    en: 'Add Groq & YouTube keys for suggestions and search',
  );
  String notesWaiting(int n) => pickLang(
    arF: '$n حاجة مستنياكي',
    arM: '$n حاجة مستنياك',
    en: n == 1 ? '1 note waiting' : '$n notes waiting',
  );
  String get notesVoiceHint => pickLang(
    arF: 'اكتبي أو قولي بصوتك',
    arM: 'اكتب أو قول بصوتك',
    en: 'Type or speak a note',
  );
  String kidCornerTitle(String name) => t('ركن $name', '$name’s corner');
  String todayWithKid(String name) =>
      t('النهارده مع $name', 'Today with $name');
  String get kidCornerLocked =>
      t('كل حاجة هنا بالرقم السري', 'Everything here needs the PIN');
  String get starLabel => t('نجمة', 'stars');
  String get watchMinutesLabel => t('دقيقة فرجة', 'min watched');
  String get videoLabel => t('فيديو', 'videos');
  String get searchAddYoutube => pickLang(
    arF: 'دوّري وضيفي فيديوهات من يوتيوب',
    arM: 'دور وضيف فيديوهات من يوتيوب',
    en: 'Search & add YouTube videos',
  );
  String get medsOk => t('الدوا تمام', 'Meds OK');
  String notesCountLabel(int n) => t(
    n > 0 ? '$n ملاحظة' : 'ملاحظات',
    n > 0 ? (n == 1 ? '1 note' : '$n notes') : 'Notes',
  );
  String newStoryFor(String name) =>
      t('حدوتة جديدة لـ $name', 'A new story for $name');

  // Health leftovers
  String ageWithPronoun({required bool girl, required String age}) => pickLang(
    arF: girl ? 'عندها $age' : 'عنده $age',
    arM: girl ? 'عندها $age' : 'عنده $age',
    en: girl ? 'She’s $age' : 'He’s $age',
  );
  String get ongoingMed => t('مستمر', 'Ongoing');
  String medDayOf(int day, int total) =>
      t('يوم $day من $total', 'Day $day of $total');
  String medStarts(String date) => t('يبدأ $date', 'Starts $date');
  String get medFinished => t('خلص', 'Done');
  String amPm(bool morning) => t(morning ? 'ص' : 'م', morning ? 'AM' : 'PM');
  String get cmUnit => t('سم', 'cm');
  String get kgUnit => t('كجم', 'kg');
  String get heightLabel => t('الطول', 'Height');
  String get weightLabel => t('الوزن', 'Weight');
  String get growthRecord => t('السجل', 'History');
  String get upcomingLabel => t('الجاية', 'Upcoming');
  String get pastLabel => t('اللي فاتت', 'Past');
  String get noUpcomingAppts =>
      t('مفيش مواعيد جاية', 'No upcoming appointments');
  String get vaccineNeedBirth => pickLang(
    arF: 'حددي تاريخ الميلاد عشان أحسبلك مواعيد التطعيمات',
    arM: 'حدد تاريخ الميلاد عشان أحسبلك مواعيد التطعيمات',
    en: 'Set the birth date so I can calculate vaccine dates',
  );
  String get setBirthDateAction =>
      pickLang(arF: 'حددي التاريخ', arM: 'حدد التاريخ', en: 'Set date');
  String get vaccineScheduleTip => pickLang(
    arF: 'المواعيد تقريبية حسب جدول التطعيمات الإجباري في مصر. اتأكدي دايمًا من كارت التطعيم ومن الدكتور.',
    arM: 'المواعيد تقريبية حسب جدول التطعيمات الإجباري في مصر. اتأكد دايمًا من كارت التطعيم ومن الدكتور.',
    en: 'Dates are approximate based on Egypt’s compulsory vaccine schedule. Always check the vaccine card and the doctor.',
  );
  String get undoVaccineTaken => pickLang(
    arF: 'تلغي إنها اتاخدت؟',
    arM: 'تلغي إنها اتاخدت؟',
    en: 'Undo marking as taken?',
  );
  String get undoAction => pickLang(arF: 'ألغي', arM: 'ألغي', en: 'Undo');
  String get vaccineTakenToday => t('اتاخدت النهارده', 'Taken today');
  String get vaccineTakenOtherDay =>
      t('اتاخدت في يوم تاني', 'Taken on another day');
  String get vaccineTakenWhen => t('اتاخدت إمتى؟', 'When was it taken?');
  String vaccineTakenOn(String date) => t('اتاخدت $date', 'Taken $date');
  String vaccineDueOn(String date) => t('ميعادها $date', 'Due $date');
  String get vaccineOverdue => t('فات ميعادها', 'Overdue');
  String get noMedsToday => t(
    'مفيش دوا النهارده، ربنا يديها الصحة 💚',
    'No meds today — stay healthy 💚',
  );
  String doseTakenToast(String name) =>
      t('اتاخدت جرعة $name ✅', 'Took $name ✅');
  String get addMedEmptyHint => pickLang(
    arF: 'ضيفي الدوا ومواعيده، وكل يوم هيظهر هنا تعلّمي على الجرعة لما تاخدها',
    arM: 'ضيف الدوا ومواعيده، وكل يوم هيظهر هنا علّم على الجرعة لما تاخدها',
    en: 'Add a medicine and its times — each day it’ll show here so you can check off doses',
  );
  String get addMedicineAction =>
      pickLang(arF: 'ضيفي دوا', arM: 'ضيف دوا', en: 'Add medicine');
  String deleteNamed(String name) =>
      pickLang(arF: 'تمسحي $name؟', arM: 'تمسح $name؟', en: 'Delete $name?');
  String deleteGrowthMeasure(String date) => pickLang(
    arF: 'تمسحي قياس $date؟',
    arM: 'تمسح قياس $date؟',
    en: 'Delete measurement from $date?',
  );
  String deleteAppointment(String title) => pickLang(
    arF: 'تمسحي ميعاد $title؟',
    arM: 'تمسح ميعاد $title؟',
    en: 'Delete appointment “$title”?',
  );
  String get scanPrescriptionHint => pickLang(
    arF: 'هتتصور أو تختاري صورة، وبعدين تراجعي الأدوية قبل الحفظ',
    arM: 'هتصور أو تختار صورة، وبعدين تراجع الأدوية قبل الحفظ',
    en: 'Take or pick a photo, then review the medicines before saving',
  );
  String get cameraSource => t('الكاميرا', 'Camera');
  String get gallerySource => t('من الصور', 'Photos');
  String get readingPrescription => pickLang(
    arF: 'بتقرا الروشتة...',
    arM: 'بقرا الروشتة...',
    en: 'Reading prescription...',
  );
  String get couldNotReadPrescription => pickLang(
    arF: 'مقدرتش أقراها',
    arM: 'مقدرش أقراها',
    en: 'Couldn’t read it',
  );
  String get okGotIt => t('تمام', 'OK');
  String get medNameLabel => t('اسم الدوا', 'Medicine name');
  String get medNameHint => t('مثلًا: شراب البرد', 'e.g. cold syrup');
  String get medDoseLabel => t('الجرعة (اختياري)', 'Dose (optional)');
  String get medDoseHint => t('مثلًا: 5 مللي', 'e.g. 5 ml');
  String get medTimesLabel => t('المواعيد', 'Times');
  String get addAnotherTime => t('+ ميعاد تاني', '+ another time');
  String get doseTimeTitle => t('ميعاد الجرعة', 'Dose time');
  String get forDuration => t('لمدة', 'Duration');
  String medDaysChip(int days) => days == 0
      ? ongoingMed
      : t('$days أيام', days == 1 ? '1 day' : '$days days');
  String get newMedicine => t('دوا جديد', 'New medicine');
  String get reviewMedicine =>
      pickLang(arF: 'راجعي الدوا', arM: 'راجع الدوا', en: 'Review medicine');
  String get reviewMedicines => pickLang(
    arF: 'راجعي الأدوية',
    arM: 'راجع الأدوية',
    en: 'Review medicines',
  );
  String get reviewMedsHint => pickLang(
    arF: 'اتأكدي من الاسم والجرعة والمواعيد قبل الحفظ',
    arM: 'اتأكد من الاسم والجرعة والمواعيد قبل الحفظ',
    en: 'Check the name, dose, and times before saving',
  );
  String get noMedsLeft => t('مفيش أدوية متبقية', 'No medicines left');
  String saveMedsCount(int n) => pickLang(
    arF: 'احفظي $n دوا',
    arM: 'احفظ $n دوا',
    en: n == 1 ? 'Save 1 medicine' : 'Save $n medicines',
  );
  String deltaFromLast(String value) =>
      t('$value من آخر مرة', '$value since last');
  String get weightOverTime => t('الوزن مع الوقت', 'Weight over time');
  String get heightOverTime => t('الطول مع الوقت', 'Height over time');
  String get weightShort => t('وزن', 'Wt');
  String get heightShort => t('طول', 'Ht');
  String get needTwoMeasurements => pickLang(
    arF: 'محتاجين قياسين على الأقل',
    arM: 'محتاجين قياسين على الأقل',
    en: 'Need at least two measurements',
  );
  String get todayRelative => t('النهارده', 'Today');
  String get tomorrowRelative => t('بكرة', 'Tomorrow');
  String inDaysRelative(int days) =>
      t('بعد $days يوم', days == 1 ? 'In 1 day' : 'In $days days');
  String get appointmentWhenTitle => t('الميعاد', 'Date & time');
  String get doctorOrReason => t('الدكتور أو السبب', 'Doctor or reason');
  String get doctorOrReasonHint =>
      t('مثلًا: دكتور الأطفال', 'e.g. pediatrician');
  String get noteOptional => t('ملاحظة (اختياري)', 'Note (optional)');

  // Parent panel / kids settings
  String get parentPanelSubtitle =>
      t('الوقت والتشغيل واللي بتحبه', 'Time, playback & favorites');
  String get timeSection => t('الوقت', 'Time');
  String get playbackSection => t('التشغيل', 'Playback');
  String get watchedToday => t('وقت الشاشة النهارده', 'Screen time today');
  String get resetToday => pickLang(arF: 'صفّري', arM: 'صفّر', en: 'Reset');
  String minutesShort(int m) => t('$m د', '$m min');
  String get shufflePlay => t('ترتيب عشوائي', 'Shuffle');
  String get repeatSameVideo => t('يعيد نفس الفيديو', 'Repeat same video');
  String get repeatSameVideoSub =>
      t('بدل ما ينقل على اللي بعده', 'Instead of going to the next one');
  String get simpleKidControls => pickLang(
    arF: 'أزرار بسيطة لليلوله',
    arM: 'أزرار بسيطة للطفل',
    en: 'Simple buttons for the kid',
  );
  String get simpleKidControlsSub =>
      t('التقديم والسرعة بالرقم السري بس', 'Seek & speed need the PIN');
  String kidsGamesTitleFor(String name) => t('ألعاب $name', '$name’s games');
  String get kidsGamesTitle => t('ألعاب', 'Games');
  String get kidsGamesShowTitle => t('إظهار الألعاب', 'Show games');
  String get kidsGamesSubtitle => t(
    'ظاهر = فيديوهات وألعاب. مخفي = فيديوهات بس',
    'On = videos and games. Off = videos only',
  );
  String get kidsPickSubtitle => t('اختار عايز إيه', 'What do you want?');
  String get kidsPickVideos => t('فيديوهات', 'Videos');
  String get kidsPickGames => t('ألعاب', 'Games');
  String kidsPickVideosReady(int n) =>
      t('$n فيديو جاهز', n == 1 ? '1 video ready' : '$n videos ready');
  String get kidsPickVideosEmpty => t('لسه مفيش فيديوهات', 'No videos yet');
  String get kidsPickGamesReady => t('من غير نت', 'Offline');
  String get kidsPickGamesOff => pickLang(
    arF: 'الألعاب مقفولة من الماما',
    arM: 'الألعاب مقفولة من ولي الأمر',
    en: 'Games are turned off',
  );
  String get memoryGameSubtitle =>
      t('دور على الشكلين زي بعض', 'Find the two that match');
  String memoryLevelName(int index) =>
      t('مستوى ${index + 1}', 'Level ${index + 1}');
  String memoryLevelPairs(int n) =>
      t('$n أزواج', n == 1 ? '1 pair' : '$n pairs');
  String get memoryLockedHint =>
      t('خلّص المستوى اللي قبله', 'Finish the level before this');
  String get memoryWinTitle => t('برافو!', 'Great!');
  String get memoryPlayAgain => t('تاني', 'Again');
  String get memoryNextLevel => t('المستوى الجاي', 'Next level');
  String get memoryMatchWord => t('زي بعض', 'A match');
  String get memoryCardHidden => t('كرت مقفول', 'Hidden card');
  String get gamesPickSubtitle => t('اختار لعبة', 'Pick a game');
  String get matchGameTitle => t('طابق', 'Match');
  String get countGameTitle => t('عدّ', 'Count');
  String get countGameSubtitle =>
      t('عدّ الأشكال واختار الرقم', 'Count the pictures and tap the number');
  String get findGameTitle => t('دور', 'Find');
  String get findGameSubtitle => t('دور على الشكل ده', 'Find this picture');
  String get findGamePrompt => t('فين الشكل ده؟', 'Where is this?');
  String get gameCorrect => t('صح!', 'Yes!');
  String get gameTryAgain => t('تاني', 'Try again');
  String gameClearedLabel(int cleared, int total) {
    if (cleared >= total) return t('خلّصت', 'Done');
    if (cleared <= 0) return '';
    return memoryLevelName(cleared - 1);
  }

  String gameWinsLabel(int n) => t('فوز $n', n == 1 ? '1 win' : '$n wins');
  String get moleGameTitle => t('اضرب الخلد', 'Whack');
  String get moleGameSubtitle =>
      t('دوس على اللي يطلع', 'Tap the one that pops up');
  String moleGameHint(int hits, int need) =>
      t('مسكت $hits من $need', 'Caught $hits of $need');
  String get oddGameTitle => t('المختلف', 'Odd one');
  String get oddGameSubtitle =>
      t('دوس على الشكل المختلف', 'Tap the different picture');
  String get oddGamePrompt => t('مين المختلف؟', 'Which one is different?');
  String get moreGameTitle => t('مين أكتر', 'More');
  String get moreGameSubtitle =>
      t('دوس على الجهة الأكتر', 'Tap the side with more');
  String get moreGamePrompt => t('فين الأكتر؟', 'Which side has more?');
  String get colorGameTitle => t('اللون', 'Color');
  String get colorGameSubtitle => t('دوس على نفس اللون', 'Tap the same color');
  String get colorGamePrompt => t('نفس اللون ده', 'Same color');
  String get snakesGameTitle => t('سلم وتعبان', 'Ladders');
  String get snakesGameSubtitle =>
      t('ارمي النرد وارجع للبيت', 'Roll the dice and go home');
  String get snakesGameHint =>
      t('السلّم يطلّعك والتعبان ينزّلك', 'Ladders go up, snakes go down');
  String get snakesRoll => t('ارمي النرد', 'Roll');
  String get snakesLadderToast => t('طلعت بالسلّم!', 'Up the ladder!');
  String get snakesSnakeToast => t('نزلت مع التعبان', 'Down the snake');
  String get snakesStayToast => t('استنّي دور تاني', 'Wait for another turn');
  String get tttGameTitle => t('إكس أو', 'X and O');
  String get tttGameSubtitle => t('العب مع ماما أو بابا', 'Play with a parent');
  String tttGameHint(String kid) =>
      t('$kid ❌، ولي الأمر ⭕', '$kid is ❌, parent is ⭕');
  String tttKidTurn(bool girl) =>
      girl ? t('دور البنت', "Girl's turn") : t('دور الولد', "Boy's turn");
  String get tttParentTurn =>
      pickLang(arF: 'دور الماما', arM: 'دور ولي الأمر', en: 'Parent’s turn');
  String tttKidWin(bool girl) =>
      girl ? t('البنت كسبت!', 'Girl wins!') : t('الولد كسب!', 'Boy wins!');
  String get tttParentWin =>
      pickLang(arF: 'الماما كسبت', arM: 'ولي الأمر كسب', en: 'Parent wins');
  String get tttDraw => t('تعادل!', 'A draw!');

  String get last7Days => t('آخر 7 أيام', 'Last 7 days');
  String get watchHistory => t('سجل المشاهدة', 'Watch history');
  String get byDays => t('بالأيام', 'By day');
  String get mostWatched => t('أكتر حاجة بتتفرج عليها', 'Most watched');
  String get videosSection => t('الفيديوهات', 'Videos');
  String videosReorderHint(int n) => pickLang(
    arF: 'الفيديوهات ($n) - دوسي مطوّل واسحبي عشان ترتبي',
    arM: 'الفيديوهات ($n) - دوس مطوّل واسحب عشان ترتب',
    en: 'Videos ($n) — long-press & drag to reorder',
  );
  String avgMinutesPerDay(int m) =>
      t('المتوسط $m دقيقة في اليوم', 'Avg $m min per day');
  String get todayShort => t('النهاردة', 'Today');
  String get noLimit => t('من غير حد', 'No limit');
  String everyMinutes(int m) => t('كل $m دقيقة', 'Every $m min');
  String get breakOff => t('مقفولة', 'Off');
  String get sleepOff => t('مقفول', 'Off');
  String nightFromHour(int h) {
    if (h == 0) return sleepOff;
    final twelve = h > 12 ? h - 12 : h;
    return t('من $twelve بالليل', 'From $twelve PM');
  }

  String get eyeBreakHint => t(
    'الفيديو يقف 20 ثانية وليلوله تبص على حاجة بعيدة',
    'Video pauses 20 seconds for an eye break',
  );
  String get sleepModeHint => t(
    'الشاشة تغمق ولونها يدفى والصوت يوطى لحد 6 الصبح',
    'Screen dims, warms, and volume lowers until 6 AM',
  );
  String get deleteAllVideos => pickLang(
    arF: 'امسحي كل الفيديوهات',
    arM: 'امسح كل الفيديوهات',
    en: 'Delete all videos',
  );
  String get deleteAllVideosTitle => pickLang(
    arF: 'تمسحي كل الفيديوهات؟',
    arM: 'تمسح كل الفيديوهات؟',
    en: 'Delete all videos?',
  );
  String deleteAllVideosMessage(int n) => pickLang(
    arF: 'هتتمسح $n فيديو من القايمة. التحميلات offline هتفضل لوحدها.',
    arM: 'هيتمسح $n فيديو من القايمة. التحميلات offline هتفضل لوحدها.',
    en: '$n videos will be removed from the list. Offline downloads stay.',
  );
  String get deleteThisVideo => pickLang(
    arF: 'تمسحي الفيديو ده؟',
    arM: 'تمسح الفيديو ده؟',
    en: 'Delete this video?',
  );
  String get reelBadge => t('ريلز', 'Reel');
  String get videoBadge => t('فيديو', 'Video');
  String downloadsReadyCount(int n) =>
      t('$n جاهز', n == 1 ? '1 ready' : '$n ready');
  String downloadsActiveCount(int n) =>
      t('بيتحمل $n', n == 1 ? '1 downloading' : '$n downloading');

  // Meals library / editor
  String get mealLibrarySubtitle => pickLang(
    arF: 'كل الأكلات اللي بتعمليها',
    arM: 'كل الأكلات اللي بتعملها',
    en: 'All the meals you cook',
  );
  String get newMeal => t('أكلة جديدة', 'New meal');
  String get editMeal => t('تعديل الأكلة', 'Edit meal');
  String get mealNameLabel => t('اسم الأكلة', 'Meal name');
  String get mealNameHint => t('مثلًا: محشي', 'e.g. stuffed veggies');
  String get ingredientsLabel => t('المكونات', 'Ingredients');
  String get ingredientsHint => pickLang(
    arF: 'افصلي بينهم بفاصلة أو سطر جديد',
    arM: 'افصل بينهم بفاصلة أو سطر جديد',
    en: 'Separate with commas or new lines',
  );
  String get mealLibraryEmptyHint => pickLang(
    arF: 'ضيفي الأكلات اللي بتعمليها، أو خلّي الشيف يقترح عليكي',
    arM: 'ضيف الأكلات اللي بتعملها، أو خلّي الشيف يقترح عليك',
    en: 'Add meals you cook, or let the chef suggest some',
  );
  String get saveAction => pickLang(arF: 'حفظ', arM: 'حفظ', en: 'Save');
  String get shortcutsSection => t('اختصارات', 'Shortcuts');

  // Notes extras
  String get clearDoneNotes =>
      pickLang(arF: 'امسحي اللي خلص', arM: 'امسح اللي خلص', en: 'Clear done');
  String get speakAndIWrite => pickLang(
    arF: 'اتكلمي وأنا أكتب',
    arM: 'اتكلم وأنا أكتب',
    en: 'Speak and I’ll write',
  );
  String get notesEmptyHint => pickLang(
    arF: 'أي حاجة عاوزة تفتكريها: مكالمة، مشوار، حاجة تتصلح في البيت',
    arM: 'أي حاجة عايز تفتكرها: مكالمة، مشوار، حاجة تتصلح في البيت',
    en: 'Anything to remember: a call, an errand, a home fix',
  );
  String get deleteNoteTitle => pickLang(
    arF: 'تمسحي الملاحظة؟',
    arM: 'تمسح الملاحظة؟',
    en: 'Delete this note?',
  );
  String get notesVoiceExample => pickLang(
    arF: 'قولي الملاحظة، مثلًا: أكلم السباك بكرة',
    arM: 'قول الملاحظة، مثلًا: أكلم السباك بكرة',
    en: 'Say the note, e.g. call the plumber tomorrow',
  );
  String todayAt(String time) => t('النهارده $time', 'Today $time');

  // Downloads button / statuses
  String get downloadForOffline => pickLang(
    arF: 'حمّلي للفرجة من غير نت',
    arM: 'حمّل للفرجة من غير نت',
    en: 'Download to watch offline',
  );
  String get downloadQueuedCancel => pickLang(
    arF: 'مستني دوره، دوسي للإلغاء',
    arM: 'مستني دوره، دوس للإلغاء',
    en: 'Queued — tap to cancel',
  );
  String downloadProgressCancel(int pct) => pickLang(
    arF: 'بيتحمل $pct%، دوسي للإلغاء',
    arM: 'بيتحمل $pct%، دوس للإلغاء',
    en: 'Downloading $pct% — tap to cancel',
  );
  String get downloadDoneDelete => pickLang(
    arF: 'متحمل، دوسي للمسح',
    arM: 'متحمل، دوس للمسح',
    en: 'Downloaded — tap to delete',
  );
  String downloadFailedRetry(String? err) => pickLang(
    arF: '${err ?? 'مقدرش يتحمل'}، دوسي تاني',
    arM: '${err ?? 'مقدرش يتحمل'}، دوس تاني',
    en: '${err ?? 'Couldn’t download'} — tap to retry',
  );
  String get deleteDownloadTitle => pickLang(
    arF: 'تمسحي التحميل؟',
    arM: 'تمسح التحميل؟',
    en: 'Delete download?',
  );
  String deleteDownloadMessage(String size) => t(
    'الفيديو هيفضل في القايمة، بس مش هيشتغل من غير نت. هيوفر $size.',
    'The video stays in the list but won’t work offline. Frees $size.',
  );
  String get downloadingNow => t('بيتحمل دلوقتي', 'Downloading now');
  String get downloadsReady => t('جاهز', 'Ready');
  String get watchOffline => pickLang(
    arF: 'اتفرجي من غير نت',
    arM: 'اتفرج من غير نت',
    en: 'Watch offline',
  );
  String get tapMicToSpeak => pickLang(
    arF: 'دوسي على المايك واتكلمي',
    arM: 'دوس على المايك واتكلم',
    en: 'Tap the mic and speak',
  );

  // Meal suggestions
  String get mealSuggestionsSubtitle => pickLang(
    arF: 'قولي مزاجك أو اللي في التلاجة',
    arM: 'قول مزاجك أو اللي في التلاجة',
    en: 'Say your mood or what’s in the fridge',
  );
  String get addAllSuggestions =>
      pickLang(arF: 'ضيفي الكل', arM: 'ضيف الكل', en: 'Add all');
  String get fridgeHint => pickLang(
    arF: 'عندي في التلاجة...',
    arM: 'عندي في التلاجة...',
    en: 'I have in the fridge...',
  );
  List<String> get mealMoodChips => isArabic
      ? const [
          'سريعة',
          'فراخ',
          'لحمة',
          'سمك',
          'مكرونة',
          'صيامي',
          'اقتصادية',
          'الأطفال بيحبوها',
          'أكلة عزومة',
        ]
      : const [
          'Quick',
          'Chicken',
          'Meat',
          'Fish',
          'Pasta',
          'Vegetarian',
          'Budget',
          'Kids love it',
          'For guests',
        ];
  String minutesTag(int m) => t('$m دقيقة', m == 1 ? '1 min' : '$m min');

  // Week plan
  String get thisWeek => t('الأسبوع ده', 'This week');
  String get pickForMe =>
      pickLang(arF: 'اختار لي', arM: 'اختار لي', en: 'Pick for me');
  String get clearDayFirst => pickLang(
    arF: 'شيلي يوم الأول عشان في يوم فاضي',
    arM: 'شيل يوم الأول عشان في يوم فاضي',
    en: 'Clear a day first — need an empty slot',
  );
  String get previousWeek => t('الأسبوع اللي فات', 'Previous week');
  String get nextWeek => t('الأسبوع الجاي', 'Next week');

  // Shopping
  String get shoppingBudgetTitle => t('ميزانية المشتريات', 'Shopping budget');
  String paidHowMuch(String item) => pickLang(
    arF: 'دفعتي كام في $item؟',
    arM: 'دفعت كام في $item؟',
    en: 'How much for $item?',
  );
  String sectionBudgetTitle(String item) =>
      t('ميزانية $item', 'Budget for $item');
  String get sectionBudgetField => t('ميزانية القسم', 'Section budget');
  String get sectionConsumedField => pickLang(
    arF: 'استهلكتي كام؟',
    arM: 'استهلكت كام؟',
    en: 'How much spent?',
  );
  String get addSectionBudget =>
      pickLang(arF: 'أضيفي ميزانية', arM: 'أضف ميزانية', en: 'Add budget');
  String sectionAllocatedAmount(String amount) =>
      t('مخصص $amount', 'Budget $amount');
  String sectionConsumedAmount(String amount) =>
      t('استهلكت $amount', 'Spent $amount');
  String sectionConsumedOfBudget(String consumed, String budget) =>
      t('استهلكت $consumed من $budget', 'Spent $consumed of $budget');
  String sectionBudgetLeft(String left) => t('فاضل $left', '$left left');
  String sectionBudgetOver(String over) =>
      pickLang(arF: 'زودتي $over', arM: 'زودت $over', en: 'Over by $over');
  String sectionLeftHero(String amount) => t('فاضل $amount', '$amount left');
  String get budgetWontFinish => t('مش هيكمل', 'Won’t last');
  String sectionsWontCover(String planned, String budget, String shortBy) =>
      pickLang(
        arF: 'المجموع $planned والميزانية $budget، ناقص $shortBy',
        arM: 'المجموع $planned والميزانية $budget، ناقص $shortBy',
        en: 'The total is $planned and the budget is $budget, short $shortBy',
      );
  String monthWontLast(String over) => pickLang(
    arF: 'صرف الشهر عدّى الميزانية بـ $over',
    arM: 'صرف الشهر عدّى الميزانية بـ $over',
    en: 'This month is over budget by $over',
  );
  String get sectionPurchasesTitle => t('المشتريات', 'Purchases');
  String get purchasesEmptyHint => pickLang(
    arF: 'اكتبي اللي جيبتيه وبكام',
    arM: 'اكتب اللي جبته وبكام',
    en: 'Write what you bought and the price',
  );
  String get purchaseNameHint =>
      pickLang(arF: 'جيبتي إيه؟', arM: 'جبت إيه؟', en: 'What did you get?');
  String get purchaseAmountHint => t('بكام', 'Price');
  String get addPurchase => pickLang(arF: 'ضيفي', arM: 'ضيف', en: 'Add');
  String get previousAmountName => t('مبلغ سابق', 'Earlier amount');
  String purchaseCount(int n) =>
      t('$n مشتريات', n == 1 ? '1 purchase' : '$n purchases');
  String get monthBudgetLeftLabel => t('فاضل من الميزانية', 'Left in budget');
  String get currencyShort => t('ج', 'EGP');
  String get shareList =>
      pickLang(arF: 'ابعتي اللستة', arM: 'ابعت اللستة', en: 'Share list');
  String get clearShoppingList =>
      pickLang(arF: 'فضّي اللستة', arM: 'فضّي اللستة', en: 'Clear list');

  // Pantry
  String get emptyPantryList =>
      pickLang(arF: 'فضّي اللستة', arM: 'فضّي اللستة', en: 'Clear list');
  String addedToShopping(String item) =>
      t('اتضاف $item للمشتريات', 'Added $item to shopping');
  List<String> get pantryQuickAdd => isArabic
      ? const [
          'بيض',
          'لبن',
          'جبنة',
          'زبادي',
          'طماطم',
          'خيار',
          'بصل',
          'ثوم',
          'بطاطس',
          'أرز',
          'مكرونة',
          'زيت',
          'سكر',
          'ملح',
          'فراخ',
          'لحمة',
          'عيش',
          'فول',
        ]
      : const [
          'Eggs',
          'Milk',
          'Cheese',
          'Yogurt',
          'Tomatoes',
          'Cucumber',
          'Onion',
          'Garlic',
          'Potatoes',
          'Rice',
          'Pasta',
          'Oil',
          'Sugar',
          'Salt',
          'Chicken',
          'Meat',
          'Bread',
          'Beans',
        ];

  // Recipe
  String get bonAppetit => t('بالهنا والشفا 😋', 'Enjoy your meal 😋');
  String get rewriteRecipe => pickLang(
    arF: 'اكتبيها بطريقة تانية',
    arM: 'اكتبها بطريقة تانية',
    en: 'Rewrite another way',
  );
  String get stepsLabel => t('الخطوات', 'Steps');
  String get noRecipeVideos =>
      t('ملقيناش فيديوهات للأكلة دي', 'No videos found for this meal');
  String get videosTab => t('فيديوهات', 'Videos');
  String recipeSearchQuery(String name) =>
      t('طريقة عمل $name', 'how to make $name');

  // Assistant action labels
  String noteApplied(String text) => t('ملاحظة: $text', 'Note: $text');
  String shoppingApplied(String item) => t('مشتريات: $item', 'Shopping: $item');
  String pantryApplied(String item) => t('تلاجة: $item', 'Fridge: $item');
  String medicineApplied(String name) => t('دوا: $name', 'Med: $name');
  String appointmentApplied(String title) => t('ميعاد: $title', 'Appt: $title');
  String openedScreen(String screen) => t('فتح $screen', 'Opened $screen');
  String get noteActionLabel => t('ملاحظة', 'Note');
  String shoppingActionLabel(String item) =>
      t('مشتريات: $item', 'Shopping: $item');
  String pantryActionLabel(String item) => t('تلاجة: $item', 'Fridge: $item');
  String medicineActionLabel(String name) => t('دوا: $name', 'Med: $name');
  String appointmentActionLabel(String title) =>
      t('ميعاد: $title', 'Appt: $title');
  String get openActionLabel => t('فتح', 'Open');
  String ctxActiveMeds(String list) =>
      t('أدوية شغالة: $list', 'Active meds: $list');
  String ctxNextAppt(String title, String day, String time) => t(
    'أقرب ميعاد: $title يوم $day الساعة $time',
    'Next appt: $title on $day at $time',
  );
  String ctxShoppingNeeds(String list) =>
      t('نواقص المشتريات: $list', 'Shopping needs: $list');
  String ctxFridge(String list) =>
      t('في التلاجة: $list', 'In the fridge: $list');
  String ctxOpenNotes(String list) =>
      t('ملاحظات مفتوحة: $list', 'Open notes: $list');

  // PIN / kids player
  String get wrongPin => t('الرقم السري غلط', 'Wrong PIN');
  String get pinChanged => t('الرقم السري اتغير', 'PIN changed');
  String get createNewPin => pickLang(
    arF: 'اعملي رقم سري جديد',
    arM: 'اعمل رقم سري جديد',
    en: 'Create a new PIN',
  );
  String get newPinTitle => t('الرقم السري الجديد', 'New PIN');
  String get confirmPinAgain => pickLang(
    arF: 'اكتبيه تاني للتأكيد',
    arM: 'اكتبه تاني للتأكيد',
    en: 'Enter it again to confirm',
  );
  String get pinsDontMatch => t('الرقمين مش زي بعض', 'PINs don’t match');
  String get offlineBadge => t('من غير نت', 'Offline');
  String get noDownloadedVideos =>
      t('مفيش فيديوهات متحملة', 'No downloaded videos');
  String get lastVideoToday =>
      t('ده آخر فيديو النهارده يا ليلوله', 'That’s the last video for today');
  String get mealSuggestionsHint => pickLang(
    arF: 'اختاري المود أو اكتبي اللي عندك في التلاجة، والشيف هيقترح أكلات مش موجودة في مكتبتك',
    arM: 'اختار المود أو اكتب اللي عندك في التلاجة، والشيف هيقترح أكلات مش موجودة في مكتبتك',
    en: 'Pick a mood or type what’s in the fridge — the chef suggests meals not already in your library',
  );
  String suggestionsForYou(int n) => pickLang(
    arF: '$n اقتراحات ليكي',
    arM: '$n اقتراحات ليك',
    en: n == 1 ? '1 suggestion for you' : '$n suggestions for you',
  );
  String get moreSuggestions => t('اقتراحات تانية', 'More suggestions');
  String get addedToLibrary => t('اتضافت للمكتبة ✓', 'Added to library ✓');
  String get addToLibrary => pickLang(
    arF: 'ضيفيها للمكتبة',
    arM: 'ضيفها للمكتبة',
    en: 'Add to library',
  );
  String get fridgeVoiceHint => pickLang(
    arF: 'قولي اللي عندك، مثلًا: فراخ وبطاطس',
    arM: 'قول اللي عندك، مثلًا: فراخ وبطاطس',
    en: 'Say what you have, e.g. chicken and potatoes',
  );
  String get fridgeOptionalHint => pickLang(
    arF: 'عندي في التلاجة... (اختياري)',
    arM: 'عندي في التلاجة... (اختياري)',
    en: 'In the fridge… (optional)',
  );

  // Stories voice status
  String get nightMode => t('وضع ليلي', 'Night mode');
  String get readEgyptian => t('اتقرت بلهجة مصرية', 'Read in Egyptian');
  String get readSaudi => t('اتقرت بلهجة سعودية', 'Read in Saudi');
  String get preparingVoice => t('بجهّز الصوت...', 'Preparing voice...');
  String get storyMagazineTitle => t('مجلة الحواديت', 'Story magazine');
  String get couldNotPlayAudio =>
      t('مقدرناش نشغّل الصوت', 'Couldn’t play audio');
  String get dayMode => t('وضع نهاري', 'Day mode');
  String get voiceCachedRead => t(
    'الصوت محفوظ — القراءة من غير توكنات',
    'Voice saved — read without using tokens',
  );
  String resumeMagazineFromPage(int saved, int total) => pickLang(
    arF: 'بكمّل من صفحة ${saved + 1} من $total...',
    arM: 'بكمّل من صفحة ${saved + 1} من $total...',
    en: 'Resuming from page ${saved + 1} of $total...',
  );
  String magazinePageOf(int page, int total) =>
      t('صفحة $page من $total', 'Page $page of $total');
  String get magazineFirstReadTokens => t(
    'أول مرة بتستهلك توكنات، وبعدها من الكاش',
    'First read uses tokens, then from cache',
  );
  String get magazineQuotaNote => t(
    'ده مش عطل في التطبيق — حد الصور المجاني خلص مؤقتًا',
    'Not an app bug — the free image quota is temporarily used up',
  );

  bool isVoicePreparingStatus(String status) {
    if (status.isEmpty) return false;
    if (status.contains('جهّز') ||
        status.contains('تجهّز') ||
        status.contains('تحمل') ||
        status.contains('اتخزن')) {
      return true;
    }
    return RegExp(
      r'prepar|download|stor',
      caseSensitive: false,
    ).hasMatch(status);
  }

  // Assistant screen
  String get assistantScreenSubtitle => pickLang(
    arF: 'قولي أي حاجة وهعملها في التطبيق',
    arM: 'قول أي حاجة وهيعملها في التطبيق',
    en: 'Say anything and I’ll do it in the app',
  );
  String assistantActiveMeds(String joined) =>
      t('أدوية شغالة: $joined', 'Active meds: $joined');
  String assistantNextAppointment(String title, String date, String time) =>
      pickLang(
        arF: 'أقرب ميعاد: $title يوم $date الساعة $time',
        arM: 'أقرب ميعاد: $title يوم $date الساعة $time',
        en: 'Next appointment: $title on $date at $time',
      );
  String assistantShoppingGaps(String joined) =>
      t('نواقص المشتريات: $joined', 'Shopping gaps: $joined');
  String assistantPantryContents(String joined) =>
      t('في التلاجة: $joined', 'In the fridge: $joined');
  String assistantOpenNotes(String joined) =>
      t('ملاحظات مفتوحة: $joined', 'Open notes: $joined');
  String assistantAppliedNote(String text) => t('ملاحظة: $text', 'Note: $text');
  String assistantAppliedShopping(String item) =>
      t('مشتريات: $item', 'Shopping: $item');
  String assistantAppliedPantry(String item) =>
      t('تلاجة: $item', 'Fridge: $item');
  String assistantAppliedMedicine(String name) =>
      t('دوا: $name', 'Medicine: $name');
  String assistantAppliedAppointment(String title) =>
      t('ميعاد: $title', 'Appointment: $title');
  String assistantAppliedOpen(String screen) =>
      t('فتح $screen', 'Open $screen');
  String get assistantChipNote => t('ملاحظة', 'Note');
  String assistantChipShopping(String item) =>
      t('مشتريات: $item', 'Shopping: $item');
  String assistantChipPantry(String item) => t('تلاجة: $item', 'Fridge: $item');
  String assistantChipMedicine(String name) =>
      t('دوا: $name', 'Medicine: $name');
  String assistantChipAppointment(String title) =>
      t('ميعاد: $title', 'Appointment: $title');
  String get assistantChipOpen => t('فتح', 'Open');

  // Kids player chrome
  String get clearDisplay => t('شاشة صافية', 'Clear display');
  String playerSpeedLabel(String speed) => t('السرعة $speed', 'Speed $speed');
  String get lockParentButtons => pickLang(
    arF: 'اقفل أزرار الماما',
    arM: 'اقفل أزرار ولي الأمر',
    en: 'Lock parent controls',
  );
  String get unlockParentButtons => pickLang(
    arF: 'أزرار الماما',
    arM: 'أزرار ولي الأمر',
    en: 'Parent controls',
  );
  String kidVideosFeed(String name) => kidsVideosTitle(name);
  String get likeVideo => t('بحبه', 'Like');
  String get allVideos => t('الكل', 'All');
  String get favoritesOnly => t('مفضلتي', 'Favorites');
  String get mutedShort => t('صامت', 'Muted');
  String get soundOn => t('الصوت', 'Sound');
  String get oneMinuteLeft => t('فاضل دقيقة واحدة!', 'One minute left!');
  String get eyeBreakGreatJob =>
      pickLang(arF: 'شاطرة يا ليلوله!', arM: 'شاطر يا بطل!', en: 'Great job!');
  String get eyeBreakLookAway => pickLang(
    arF: 'بصّي على حاجة بعيدة ورمّشي بعينك',
    arM: 'بص على حاجة بعيدة ورمش بعينك',
    en: 'Look at something far away and blink',
  );
  String get eyeBreakRested => pickLang(
    arF: 'عينك ارتاحت، يلا نكمل',
    arM: 'عينك ارتاحت، يلا نكمل',
    en: 'Eyes rested — let’s continue',
  );
  String get letsContinue => t('يلا نكمل', 'Let’s continue');
  String get showButtons => t('إظهار الأزرار', 'Show buttons');
  String get holdToUnlockScreen => pickLang(
    arF: 'دوسي مطوّل عشان تفتحي الشاشة',
    arM: 'دوس مطوّل عشان تفتح الشاشة',
    en: 'Press and hold to unlock',
  );
  String minutesLeftShort(int minutes) =>
      t('فاضل $minutes د', '$minutes min left');
  String get videoWontPlay =>
      t('الفيديو ده مش راضي يشتغل', 'This video won’t play');

  // Downloads screen extras
  String clearAllDownloadsMessage(String size) => pickLang(
    arF: 'هيتوفر $size والفيديوهات هتفضل في القايمة.',
    arM: 'هيتوفر $size والفيديوهات هتفضل في القايمة.',
    en: 'Frees $size. Videos stay in the list.',
  );
  String downloadingNowSection(int n) =>
      t('بيتحمل دلوقتي ($n)', 'Downloading now ($n)');
  String get downloadsFailedSection => t('مقدرش يتحمل', 'Couldn’t download');
  String readyOfflineSection(int n) =>
      t('جاهزة للأوفلاين ($n)', 'Ready offline ($n)');
  String get storageSpace => t('المساحة', 'Storage');
  String get downloadingStat => t('بيتحمل', 'Downloading');
  String get downloadQualityNote => pickLang(
    arF: 'الجودة 360p عشان الفيديو يبقى صغير. التحميل بيكمل لو قفلتي الصفحة، ولو التطبيق اتقفل بيكمل أول ما يتفتح.',
    arM: 'الجودة 360p عشان الفيديو يبقى صغير. التحميل بيكمل لو قفلت الصفحة، ولو التطبيق اتقفل بيكمل أول ما يتفتح.',
    en: '360p keeps files small. Downloads continue if you leave this page and resume when you reopen the app.',
  );
  String get downloadQueuedShort => t('مستني دوره', 'Queued');
  String get downloadPreparing => t('بيجهز...', 'Preparing...');
  String downloadProgressLine(int pct, String received, String total) =>
      t('$pct%  ·  $received من $total', '$pct%  ·  $received of $total');
  String get downloadFailedDefault => t('مقدرش يتحمل', 'Couldn’t download');
  String get removedFromList => t('اتشال من القايمة', 'Removed from list');

  // Week plan extras
  String get weekPlanAssignedToast =>
      t('اتوزّع غداء الأسبوع 🎲', 'Week lunches assigned 🎲');
  String weekLabel(String date) => t('أسبوع $date', 'Week $date');
  String tapLunchDaysHint(int max) => pickLang(
    arF: 'اضغطي على أيام الغداء (لحد $max أيام)',
    arM: 'اضغط على أيام الغداء (لحد $max أيام)',
    en: 'Tap lunch days (up to $max)',
  );
  String lunchDaysSelected(int n, int max) =>
      t('أيام الغداء: $n من $max', 'Lunch days: $n of $max');
  String removeDayFirstSnack(int max) => pickLang(
    arF: 'شيلي يوم الأول، الحد $max أيام',
    arM: 'شيل يوم الأول، الحد $max أيام',
    en: 'Remove a day first — max $max days',
  );
  String get pickDaysToPlan => pickLang(
    arF: 'اختاري يوم أو أكتر عشان أقدر أوزّع الغداء',
    arM: 'اختار يوم أو أكتر عشان أقدر أوزّع الغداء',
    en: 'Pick one or more days so I can assign lunches',
  );
  String get mealWasDeleted => t('الأكلة اتمسحت', 'Meal was removed');
  String get lunchNotYet => t('لسه', 'Not yet');
  String get todayChip => t('النهارده', 'Today');

  // Shopping extras
  String get shoppingVoiceExample => pickLang(
    arF: 'قولي اللي ناقص، مثلًا: عيش ولبن وطماطم',
    arM: 'قول اللي ناقص، مثلًا: عيش ولبن وطماطم',
    en: 'Say what’s missing, e.g. bread, milk, tomatoes',
  );
  String shareAlreadyBought(int n) => t('اتشرى خلاص: $n', 'Already bought: $n');
  String get shoppingBudgetMonthly => t('ميزانية الشهر', 'Monthly budget');
  String get budgetExamplePlaceholder => t('مثلًا 6000', 'e.g. 6000');
  String get resetShoppingChecks =>
      pickLang(arF: 'ابدأ من الأول', arM: 'ابدأ من الأول', en: 'Start over');
  String weekRangeHeader(String start, String end) =>
      t('أسبوع $start - $end', 'Week $start – $end');
  String monthRangeHeader(String start, String end) =>
      t('الشهر: $start - $end', 'Month: $start – $end');
  String get addShoppingExtra => pickLang(
    arF: 'ضيفي حاجة زيادة',
    arM: 'ضيف حاجة زيادة',
    en: 'Add extra item',
  );
  String get shoppingPlanFirstHint => pickLang(
    arF: 'اختاري غداء الأسبوع والمكونات هتنزل هنا لوحدها',
    arM: 'اختار غداء الأسبوع والمكونات هتنزل هنا لوحدها',
    en: 'Plan the week’s lunches and ingredients appear here automatically',
  );
  String get shoppingAllDone => t('كله اتشرى', 'All done');
  String shoppingBoughtProgress(int done, int total) =>
      t('اتشرى $done من $total', '$done of $total bought');
  String get addPrice => t('+ ميزانية', '+ budget');
  String priceWithCurrency(String amount) => t('$amount ج', '$amount EGP');
  String weekSpentThis(String amount) =>
      t('الأسبوع ده: $amount', 'This week: $amount');
  String get setBudgetLabel =>
      pickLang(arF: 'حطي ميزانية', arM: 'حط ميزانية', en: 'Set budget');
  String get editBudgetLabel => t('تعديل', 'Edit');
  String monthSpentOnly(String amount) =>
      t('الشهر ده: $amount', 'This month: $amount');
  String monthSpentOver(String spent, String budget, String over) => pickLang(
    arF: 'الشهر ده: $spent من $budget، زودتي $over',
    arM: 'الشهر ده: $spent من $budget، زودت $over',
    en: 'This month: $spent of $budget — over by $over',
  );
  String monthSpentRemaining(String spent, String budget, String left) =>
      pickLang(
        arF: 'الشهر ده: $spent من $budget، فاضل $left',
        arM: 'الشهر ده: $spent من $budget، فاضل $left',
        en: 'This month: $spent of $budget — $left left',
      );

  // Pantry extras
  String get pantryScreenSubtitle => pickLang(
    arF: 'اكتبي اللي عندك ونقولك تطبخي إيه',
    arM: 'اكتب اللي عندك ونقولك تطبخ إيه',
    en: 'List what you have and we’ll suggest what to cook',
  );
  String get pantryAddPlaceholder => pickLang(
    arF: 'ضيفي حاجة، أو كذا حاجة بفاصلة',
    arM: 'ضيف حاجة، أو كذا حاجة بفاصلة',
    en: 'Add items, comma-separated',
  );
  String get clearPantryTitle => pickLang(
    arF: 'تفضّي اللستة كلها؟',
    arM: 'تفضّي اللستة كلها؟',
    en: 'Clear the whole list?',
  );
  String get clearPantryConfirm =>
      pickLang(arF: 'فضّي', arM: 'فضّي', en: 'Clear');
  String pantryHaveCount(int n) => t('عندك ($n)', 'You have ($n)');
  String get quickAddSection => t('بسرعة', 'Quick add');
  String get pantryEmptyHint => pickLang(
    arF: 'ضيفي اللي عندك في البيت، وهنطلعلك أكلات من مكتبتك ومن الشيف',
    arM: 'ضيف اللي عندك في البيت، وهنطلعلك أكلات من مكتبتك ومن الشيف',
    en: 'Add what’s at home — we’ll match your library and the chef’s ideas',
  );
  String get fromYourLibrary => t('من مكتبتك', 'From your library');
  String get chefIdeasSection => t('أفكار من الشيف', 'Ideas from the chef');
  String get moreChefIdeas => t('أفكار تانية', 'More ideas');
  String addedCountToShopping(int n) =>
      t('اتضاف $n للمشتريات', 'Added $n to shopping');
  String get allIngredientsReady =>
      t('كل حاجة عندك ✓', 'You have everything ✓');
  String missingIngredients(String list) => t('ناقص: $list', 'Missing: $list');
  String ideaMinutesShort(int n) => t('⏱ $n د', '⏱ $n min');

  /// Compact weekday for charts (avoids overflow).
  String weekdayShort(int dartWeekday) {
    if (isArabic) {
      return switch (dartWeekday) {
        DateTime.saturday => 'سبت',
        DateTime.sunday => 'حد',
        DateTime.monday => 'اتن',
        DateTime.tuesday => 'تلات',
        DateTime.wednesday => 'أربع',
        DateTime.thursday => 'خميس',
        DateTime.friday => 'جمعة',
        _ => '',
      };
    }
    return switch (dartWeekday) {
      DateTime.saturday => 'Sat',
      DateTime.sunday => 'Sun',
      DateTime.monday => 'Mon',
      DateTime.tuesday => 'Tue',
      DateTime.wednesday => 'Wed',
      DateTime.thursday => 'Thu',
      DateTime.friday => 'Fri',
      _ => '',
    };
  }
}
