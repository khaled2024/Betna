import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/storage/storage.dart';
import '../core/ui/motion.dart';
import '../features/profiles/ui/profiles_screen.dart';
import '../features/settings/data/app_language.dart';
import '../features/settings/logic/app_language_provider.dart';
import 'theme.dart';

class _TourSlide {
  const _TourSlide({
    required this.emoji,
    required this.badgeAr,
    required this.badgeEn,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    required this.chipsAr,
    required this.chipsEn,
    required this.orbitItems,
    required this.colors,
  });

  final String emoji;
  final String badgeAr;
  final String badgeEn;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final List<String> chipsAr;
  final List<String> chipsEn;
  final List<(String emoji, String ar, String en)> orbitItems;
  final List<Color> colors;
}

const _slides = <_TourSlide>[
  _TourSlide(
    emoji: '🏡',
    badgeAr: 'مرحباً بك في بيتنا',
    badgeEn: 'Welcome to Our Home',
    titleAr: 'كل احتياجات البيت\nوالأطفال في مكان واحد',
    titleEn: 'Everything for your home\n& kids in one cozy place',
    bodyAr:
        'مساعدك اليومي لتنظيم المطبخ والبيت وصحة الأسرة، مع عالم آمن وممتع ومفيد للأطفال.',
    bodyEn:
        'Your daily family companion for meals, health, and home organization — plus a safe, joyful world for kids.',
    chipsAr: ['تنظيم يومي', 'عربي وإنجليزي', 'يعمل أوفلاين'],
    chipsEn: ['Daily planner', 'Arabic & English', 'Works offline'],
    orbitItems: [
      ('👨‍👩‍👧‍👦', 'للعيلة كلها', 'Whole family'),
      ('🔒', 'آمن 100%', '100% Safe'),
      ('✨', 'سهل وسريع', 'Fast & simple'),
    ],
    colors: [Color(0xFFFF5D9E), Color(0xFFFF8E6E)],
  ),
  _TourSlide(
    emoji: '🎬',
    badgeAr: 'ركن الأطفال الآمن',
    badgeEn: 'Safe Kids Corner',
    titleAr: 'فيديوهات مختارة بإيدك\nووقت شاشة متوازن',
    titleEn: 'Hand-picked videos &\nbalanced screen time',
    bodyAr:
        'أضف فيديوهات من يوتيوب أو تيك توك أو المعرض أوفلاين، مع حد يومي للوقت، استراحة للعين، وقفل بالرقم السري والبصمة.',
    bodyEn:
        'Add videos from YouTube, TikTok, or your gallery offline — with daily limits, eye breaks, and PIN/biometric lock.',
    chipsAr: ['يوتيوب وتيك توك', 'أوفلاين من الجهاز', 'قفل بالبصمة'],
    chipsEn: ['YouTube & TikTok', 'Offline gallery', 'Biometric PIN'],
    orbitItems: [
      ('⏳', 'وقت يومي', 'Daily limit'),
      ('👀', 'راحة للعين', 'Eye break'),
      ('🎵', 'ريلز آمنة', 'Safe reels'),
    ],
    colors: [Color(0xFF4F46E5), Color(0xFF38BDF8)],
  ),
  _TourSlide(
    emoji: '🕌',
    badgeAr: 'الوضوء والأذكار والقصص',
    badgeEn: 'Wudu, Duas & Stories',
    titleAr: 'تعلّم الوضوء والأذكار\nبصوت دافي وتفاعلي',
    titleEn: 'Interactive Wudu, Duas\n& bedtime stories',
    bodyAr:
        'خطوات الوضوء التفاعلية والأذكار اليومية بالصوت أو بصوت ماما وبابا، مع قصص الأنبياء وحواديت قبل النوم.',
    bodyEn:
        'Step-by-step Wudu and daily Duas with warm narration or parent recordings, plus prophet & bedtime stories.',
    chipsAr: ['الوضوء بالخطوات', 'تسجيل صوت الأهل', 'حواديت النوم'],
    chipsEn: ['Guided Wudu', 'Parent voice', 'Bedtime stories'],
    orbitItems: [
      ('💧', 'وضوء تفاعلي', 'Wudu steps'),
      ('🤲', '18 دعاء يومي', '18 Daily Duas'),
      ('🌙', 'حدوتة النوم', 'Bedtime tale'),
    ],
    colors: [Color(0xFF059669), Color(0xFF34D399)],
  ),
  _TourSlide(
    emoji: '🎮',
    badgeAr: 'ألعاب وتلوين وحيوان أليف',
    badgeEn: 'Games, Art & Pet',
    titleAr: 'لعب وتلوين ومكافآت\nبتشجّع الطفل كل يوم',
    titleEn: 'Play, color & grow\na virtual pet friend',
    bodyAr:
        'أكتر من 15 لعبة ذكاء أوفلاين، استوديو تلوين بيحفظ الرسومات على التلاجة، وحيوان أليف بيكبر مع إنجازات الطفل.',
    bodyEn:
        '15+ offline educational games, a coloring studio with a fridge gallery, and a virtual pet rewarded for good habits.',
    chipsAr: ['15+ لعبة أوفلاين', 'تلاجة الرسومات', 'صاحبي الأليف'],
    chipsEn: ['15+ offline games', 'Fridge gallery', 'Virtual pet'],
    orbitItems: [
      ('🎨', 'استوديو تلوين', 'Color studio'),
      ('🐱', 'حيوان أليف', 'Virtual pet'),
      ('⭐', 'نجوم ومكافآت', 'Star rewards'),
    ],
    colors: [Color(0xFFF59E0B), Color(0xFFFB7185)],
  ),
  _TourSlide(
    emoji: '🥪',
    badgeAr: 'مطبخ ماما وعلبة السناك',
    badgeEn: 'Kitchen & Lunchbox',
    titleAr: 'جدول أكل الأسبوع\nوعلبة لانش بوكس ممتعة',
    titleEn: 'Weekly meal planning\n& fun bento lunchbox',
    bodyAr:
        'خطّطي وجبات الأسبوع وقائمة المقاضي، ورتّبي علبة السناك اليومية بتقطيع تفاعلي ممتع وتوازن صحي.',
    bodyEn:
        'Plan weekly meals and shopping lists, and pack a balanced interactive bento lunchbox every school day.',
    chipsAr: ['جدول الأسبوع', 'علبة السناك', 'المقاضي والميزانية'],
    chipsEn: ['Weekly meals', 'Bento lunchbox', 'Shopping & budget'],
    orbitItems: [
      ('🥗', 'أكل صحي', 'Healthy mix'),
      ('🛒', 'قائمة مشتريات', 'Shopping list'),
      ('📅', 'خطة الأسبوع', 'Week plan'),
    ],
    colors: [Color(0xFFEA580C), Color(0xFFF59E0B)],
  ),
  _TourSlide(
    emoji: '💊',
    badgeAr: 'صحة العيلة والمفكرة',
    badgeEn: 'Family Health & Notes',
    titleAr: 'تذكيرات الأدوية\nوملاحظات البيت دايماً جاهزة',
    titleEn: 'Medicine reminders &\nfamily notes at hand',
    bodyAr:
        'تابعي مواعيد الأدوية والتطعيمات وملاحظات البيت اليومية عشان كل تفاصيل عيلتك تبقى منظّمة ومريحة.',
    bodyEn:
        'Track medicine schedules, health logs, and everyday family notes so nothing important ever slips through.',
    chipsAr: ['تنبيهات الأدوية', 'متابعة الصحة', 'جاهزين نبدأ!'],
    chipsEn: ['Med reminders', 'Health tracker', 'Ready to start!'],
    orbitItems: [
      ('🔔', 'تنبيه ذكي', 'Smart alerts'),
      ('📝', 'ملاحظات البيت', 'Home notes'),
      ('🚀', 'يلا نبدأ!', 'Let’s go!'),
    ],
    colors: [Color(0xFF7C3AED), Color(0xFFEC4899)],
  ),
];

/// Smooth, animated first-launch feature tour for Betna / Our Home.
/// Can also be replayed from Settings (`replay: true`).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  /// When true, closing/finishing simply pops back to Settings instead of
  /// replacing the route with [ProfilesScreen].
  final bool replay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  int _index = 0;
  double _pageOffset = 0;

  @override
  void initState() {
    super.initState();
    _pages.addListener(() {
      if (!mounted) return;
      setState(() => _pageOffset = _pages.page ?? _index.toDouble());
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _float.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    if (Storage.isReady) {
      await Storage.write(StorageKeys.onboardingDone, true);
    }
    if (!mounted) return;
    if (widget.replay) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, _, _) => const ProfilesScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.95, end: 1).animate(curve),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_index >= _slides.length - 1) {
      _finish();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _prev() {
    if (_index <= 0) return;
    HapticFeedback.selectionClick();
    _pages.previousPage(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLanguageProvider);
    final ar = lang.isArabic;
    final dark = isDarkOf(context);
    final slide = _slides[_index];
    final accent = slide.colors.first;
    final isLast = _index == _slides.length - 1;

    final bgTop = dark
        ? Color.lerp(const Color(0xFF10131C), accent, 0.16)!
        : Color.lerp(const Color(0xFFFFFCFA), accent, 0.12)!;
    final bgBottom = dark ? const Color(0xFF0C0E14) : const Color(0xFFFFFBF8);

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgTop, bgBottom],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: Language toggle + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(appLanguageProvider.notifier)
                            .setLanguage(
                              ar ? AppLanguage.english : AppLanguage.arabic,
                            );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: cardColorOf(context).withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: hairlineOf(context).withValues(alpha: 0.7),
                          ),
                        ),
                        child: Text(
                          ar ? 'EN' : 'عربي',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: inkOf(context),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Step counter pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${_index + 1} / ${_slides.length}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: isLast ? 0 : 1,
                      duration: const Duration(milliseconds: 220),
                      child: IgnorePointer(
                        ignoring: isLast,
                        child: TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            foregroundColor: mutedInkOf(context),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                          ),
                          child: Text(
                            ar ? 'تخطي' : 'Skip',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Main swipeable tour pages
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final s = _slides[i];
                    final delta = (i - _pageOffset).clamp(-1.0, 1.0);
                    return _SlidePage(
                      slide: s,
                      arabic: ar,
                      delta: delta,
                      float: _float,
                    );
                  },
                ),
              ),

              // Bottom dots + Prev / Next CTA
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          GestureDetector(
                            onTap: () => _pages.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 340),
                              curve: Curves.easeOutCubic,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: i == _index ? 26 : 8,
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? accent
                                    : accent.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: _index > 0 ? 54 : 0,
                          child: _index > 0
                              ? Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 10,
                                  ),
                                  child: Material(
                                    color: cardColorOf(context),
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: _prev,
                                      child: Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: hairlineOf(context),
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Icon(
                                          Icons.arrow_back_ios_new_rounded,
                                          size: 18,
                                          color: inkOf(context),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: _next,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: 54,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: slide.colors,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.36),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    isLast
                                        ? (widget.replay
                                              ? (ar ? 'تم، رجوع ✨' : 'Done ✨')
                                              : (ar
                                                    ? 'يلا نبدأ! 🚀'
                                                    : 'Let’s Start! 🚀'))
                                        : (ar ? 'التالي' : 'Next'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  if (!isLast) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({
    required this.slide,
    required this.arabic,
    required this.delta,
    required this.float,
  });

  final _TourSlide slide;
  final bool arabic;
  final double delta;
  final Animation<double> float;

  @override
  Widget build(BuildContext context) {
    final accent = slide.colors.first;
    final secondary = slide.colors.last;
    final dark = isDarkOf(context);
    final noMotion = reduceMotion(context);
    final chips = arabic ? slide.chipsAr : slide.chipsEn;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
      child: Column(
        children: [
          // Illustrated floating hero card with subtle parallax
          SizedBox(
            height: 256,
            child: AnimatedBuilder(
              animation: float,
              builder: (context, _) {
                final bob = noMotion ? 0.0 : math.sin(float.value * math.pi) * 7;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Soft radiant halo
                    Container(
                      width: 214,
                      height: 214,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(alpha: dark ? 0.28 : 0.22),
                            secondary.withValues(alpha: dark ? 0.08 : 0.04),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    // Subtle dashed-style concentric ring
                    Container(
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: 0.16),
                          width: 1.5,
                        ),
                      ),
                    ),
                    // Main floating hero medallion
                    Transform.translate(
                      offset: Offset(delta * 28, -bob),
                      child: Container(
                        width: 132,
                        height: 132,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: slide.colors,
                          ),
                          borderRadius: BorderRadius.circular(38),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.36),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          alignment: Alignment.center,
                          child: EmojiIcon(slide.emoji, size: 62),
                        ),
                      ),
                    ),
                    // 3 Orbiting feature pills with parallax
                    _OrbitBadge(
                      alignment: const Alignment(-0.88, -0.68),
                      offset: Offset(delta * 46, bob * 0.7),
                      emoji: slide.orbitItems[0].$1,
                      label: arabic ? slide.orbitItems[0].$2 : slide.orbitItems[0].$3,
                      accent: accent,
                    ),
                    _OrbitBadge(
                      alignment: const Alignment(0.9, -0.34),
                      offset: Offset(delta * 54, -bob * 0.6),
                      emoji: slide.orbitItems[1].$1,
                      label: arabic ? slide.orbitItems[1].$2 : slide.orbitItems[1].$3,
                      accent: secondary,
                    ),
                    _OrbitBadge(
                      alignment: const Alignment(-0.72, 0.74),
                      offset: Offset(delta * 40, bob * 0.5),
                      emoji: slide.orbitItems[2].$1,
                      label: arabic ? slide.orbitItems[2].$2 : slide.orbitItems[2].$3,
                      accent: accent,
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Category eyebrow pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: dark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              arabic ? slide.badgeAr : slide.badgeEn,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Bold headline
          Text(
            arabic ? slide.titleAr : slide.titleEn,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.28,
              color: inkOf(context),
            ),
          ),

          const SizedBox(height: 12),

          // Warm description
          Text(
            arabic ? slide.bodyAr : slide.bodyEn,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.55,
              color: mutedInkOf(context),
            ),
          ),

          const SizedBox(height: 20),

          // Highlight chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final chip in chips)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: cardColorOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        chip,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: inkOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrbitBadge extends StatelessWidget {
  const _OrbitBadge({
    required this.alignment,
    required this.offset,
    required this.emoji,
    required this.label,
    required this.accent,
  });

  final Alignment alignment;
  final Offset offset;
  final String emoji;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Transform.translate(
        offset: offset,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: cardColorOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: inkOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
