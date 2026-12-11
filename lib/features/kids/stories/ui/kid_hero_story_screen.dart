import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../app/theme.dart';
import '../../../../core/api/api_keys.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../../core/audio/speak.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../profiles/ui/avatar_view.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../../stories/data/story.dart';
import '../../../stories/logic/parent_voice_store.dart';
import '../../../stories/logic/stories_provider.dart';
import '../../../stories/logic/story_ai.dart';
import '../../../stories/ui/story_magazine_screen.dart';
import '../../games/ui/game_toast.dart';
import '../../games/ui/kids_play_frame.dart';
import '../../games/ui/soft_game_route.dart';
import '../../pet/logic/pet_provider.dart';

Route<void> kidHeroStoryRoute() =>
    softGameRoute(builder: (_) => const KidHeroStoryScreen());

class _AdventureTopic {
  const _AdventureTopic({
    required this.id,
    required this.emoji,
    required this.ar,
    required this.en,
    required this.hintAr,
    required this.hintEn,
    required this.wash,
    required this.ink,
  });

  final String id;
  final String emoji;
  final String ar;
  final String en;
  final String hintAr;
  final String hintEn;
  final Color wash;
  final Color ink;
}

const _topics = <_AdventureTopic>[
  _AdventureTopic(
    id: 'space',
    emoji: '🚀',
    ar: 'رحلة للفضاء',
    en: 'Space trip',
    hintAr: 'رحلة مبهجة بصاروخ للفضاء والقمر والنجوم المبتسمة',
    hintEn: 'a joyful rocket trip to the moon and smiling stars',
    wash: Color(0xFFE0E7FF),
    ink: Color(0xFF3E4EB8),
  ),
  _AdventureTopic(
    id: 'forest',
    emoji: '🦁',
    ar: 'غابة الحيوانات',
    en: 'Animal forest',
    hintAr: 'مغامرة لطيفة مع حيوانات الغابة الطيبة زي الأرنب والأسد الصغير',
    hintEn: 'a gentle adventure with friendly forest animals',
    wash: Color(0xFFDCFCE7),
    ink: Color(0xFF1F7A4C),
  ),
  _AdventureTopic(
    id: 'sea',
    emoji: '🐬',
    ar: 'قاع البحر',
    en: 'Under the sea',
    hintAr: 'رحلة تحت البحر مع الدولفين والأسماك الملونة والكنز المضحك',
    hintEn: 'an underwater trip with a friendly dolphin and colorful fish',
    wash: Color(0xFFD9F3FF),
    ink: Color(0xFF186FA3),
  ),
  _AdventureTopic(
    id: 'castle',
    emoji: '🏰',
    ar: 'قلعة السحاب',
    en: 'Cloud castle',
    hintAr: 'قلعة بيضاء ناعمة فوق السحاب فيها ألعاب وقوس قزح',
    hintEn: 'a fluffy white castle in the clouds with rainbows',
    wash: Color(0xFFF3E8FF),
    ink: Color(0xFF7B3FA0),
  ),
  _AdventureTopic(
    id: 'train',
    emoji: '🚂',
    ar: 'قطر الألعاب',
    en: 'Toy train',
    hintAr: 'قطار ألعاب سحري بيلف في مدينة الحلوى واللعب',
    hintEn: 'a magical toy train riding through toy town',
    wash: Color(0xFFFFE7D6),
    ink: Color(0xFFC85D1A),
  ),
  _AdventureTopic(
    id: 'garden',
    emoji: '🌈',
    ar: 'حديقة الألوان',
    en: 'Rainbow garden',
    hintAr: 'حديقة مليانة فراشات وورد ملون وقوس قزح بيلمع',
    hintEn: 'a sunny garden full of butterflies and rainbow flowers',
    wash: Color(0xFFFFE0EC),
    ink: Color(0xFFC7336D),
  ),
  _AdventureTopic(
    id: 'kindness',
    emoji: '💖',
    ar: 'مساعدة صديق',
    en: 'Helping a friend',
    hintAr: 'قصة عن الصدق ومساعدة صديق صغير والمشاركة بحب',
    hintEn: 'a warm story about honesty, sharing, and helping a friend',
    wash: Color(0xFFFFF1C9),
    ink: Color(0xFF9A6200),
  ),
  _AdventureTopic(
    id: 'mosque',
    emoji: '🕌',
    ar: 'مسجد النور',
    en: 'Mosque of light',
    hintAr: 'قصة هادية عن حب الله والوضوء والدعاء بقلب طيب',
    hintEn: 'a calm story about kindness, gratitude, and loving Allah',
    wash: Color(0xFFDDF5F0),
    ink: Color(0xFF1B7A6E),
  ),
];

/// Kid-facing studio where the child picks themselves (or both siblings)
/// as the hero of a brand-new illustrated AI story.
class KidHeroStoryScreen extends ConsumerStatefulWidget {
  const KidHeroStoryScreen({super.key});

  @override
  ConsumerState<KidHeroStoryScreen> createState() => _KidHeroStoryScreenState();
}

class _KidHeroStoryScreenState extends ConsumerState<KidHeroStoryScreen> {
  final _speaker = ArabicSpeaker();
  final _parentPlayer = AudioPlayer();

  // 0 = child 0, 1 = child 1, 2 = both siblings together
  int _heroChoice = 0;
  String _topicId = _topics.first.id;
  bool _loading = false;
  bool _speaking = false;
  bool _playingParent = false;
  BedtimeStory? _activeStory;
  String? _error;

  @override
  void initState() {
    super.initState();
    _heroChoice = ref.read(activeChildIndexProvider);
    _parentPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      final done = state.processingState == ProcessingState.completed;
      if (done) {
        _parentPlayer.seek(Duration.zero);
        _parentPlayer.pause();
      }
      setState(() => _playingParent = state.playing && !done);
    });
  }

  @override
  void dispose() {
    _speaker.dispose();
    _parentPlayer.dispose();
    super.dispose();
  }

  Future<void> _stopAudio() async {
    await _speaker.stop();
    await _parentPlayer.stop();
    if (mounted) {
      setState(() {
        _speaking = false;
        _playingParent = false;
      });
    }
  }

  Future<void> _createStory() async {
    final copy = ref.read(appCopyProvider);
    final keys = ref.read(apiKeysProvider);
    if (!keys.hasGroq) {
      showGameToast(
        context,
        emoji: '🔑',
        message: copy.t(
          'ماما محتاجة تضيف مفتاح Groq في الإعدادات الأول',
          'Ask a parent to add the Groq key in Settings first',
        ),
      );
      return;
    }

    await _stopAudio();
    final kids = ref.read(kidProfilesProvider);
    final topic = _topics.firstWhere((t) => t.id == _topicId);

    late final String mainHero;
    String? coHero;
    if (_heroChoice == -1 && kids.length >= 2) {
      mainHero = kids[0].name;
      coHero = kids.skip(1).map((k) => k.name).join(copy.isArabic ? ' و' : ' & ');
    } else {
      mainHero = kids[_heroChoice.clamp(0, kids.length - 1)].name;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();

    try {
      final recent = [for (final s in ref.read(storiesProvider)) s.title];
      final story = await generateBedtimeStory(
        apiKey: keys.groqKey,
        kidName: mainHero,
        coHeroName: coHero,
        hint: copy.isArabic ? topic.hintAr : topic.hintEn,
        length: StoryLength.small,
        recentTitles: recent,
      );
      await ref.read(storiesProvider.notifier).add(story);
      await ref
          .read(petProvider.notifier)
          .reward(
            treats: 1,
            xp: 10,
            reason: copy.t('قصة جديدة 📖', 'New hero story 📖'),
          );
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _activeStory = story;
        _loading = false;
      });
      showGameToast(
        context,
        emoji: '✨',
        message: copy.t(
          'قصتك جاهزة وكسبت أكل لصاحبك! 🎉',
          'Your story is ready + a treat for your buddy! 🎉',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  Future<void> _toggleSpeak(BedtimeStory story) async {
    HapticFeedback.selectionClick();
    if (_speaking) {
      await _speaker.stop();
      if (mounted) setState(() => _speaking = false);
      return;
    }
    await _parentPlayer.stop();
    setState(() {
      _playingParent = false;
      _speaking = true;
    });
    try {
      final keys = ref.read(apiKeysProvider);
      await _speaker.speak(
        story.fullText,
        geminiKey: keys.geminiKey,
        groqKey: keys.groqKey,
        cacheKey: story.id,
        allowSystemFallback: true,
      );
    } catch (_) {}
    if (mounted) setState(() => _speaking = false);
  }

  Future<void> _toggleParentVoice(ParentVoiceRecording rec) async {
    HapticFeedback.selectionClick();
    if (_playingParent) {
      await _parentPlayer.pause();
      return;
    }
    await _speaker.stop();
    setState(() => _speaking = false);
    if (!File(rec.filePath).existsSync()) return;
    try {
      await _parentPlayer.setVolume(1.0);
      await _parentPlayer.setFilePath(rec.filePath);
      unawaited(_parentPlayer.play());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final kids = ref.watch(kidProfilesProvider);
    final stories = ref.watch(storiesProvider);
    final voices = ref.watch(parentVoiceProvider);
    final accent = ref.watch(kidAccentProvider);

    return KidsPlayFrame(
      title: copy.t('قصتي السحرية', 'My Hero Story'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_activeStory != null) ...[
              _HeroStoryReaderCard(
                story: _activeStory!,
                ar: ar,
                accent: accent,
                speaking: _speaking,
                playingParent: _playingParent,
                parentVoice: voices[_activeStory!.id],
                onSpeak: () => _toggleSpeak(_activeStory!),
                onPlayParent: voices[_activeStory!.id] != null
                    ? () => _toggleParentVoice(voices[_activeStory!.id]!)
                    : null,
                onMagazine: () async {
                  await _stopAudio();
                  if (!context.mounted) return;
                  await openStoryMagazine(context, _activeStory!);
                },
                onClose: () async {
                  await _stopAudio();
                  if (mounted) setState(() => _activeStory = null);
                },
              ),
              const SizedBox(height: 22),
            ],

            // Step 1: Pick the Hero
            Text(
              copy.t('١. مين بطل القصة النهاردة؟ 🌟', '1. Who is the hero today? 🌟'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: inkOf(context),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 102,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < kids.length; i++) ...[
                    SizedBox(
                      width: 108,
                      child: _HeroPickCard(
                        profile: kids[i],
                        selected: _heroChoice == i,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _heroChoice = i);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  if (kids.length >= 2)
                    SizedBox(
                      width: 112,
                      child: _BothHeroesCard(
                        label: copy.t('كلنا سوا!', 'All of us!'),
                        selected: _heroChoice == -1,
                        accent: accent,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _heroChoice = -1);
                        },
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Step 2: Pick Adventure
            Text(
              copy.t('٢. اختار المغامرة ✨', '2. Pick the adventure ✨'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: inkOf(context),
              ),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _topics.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.15,
              ),
              itemBuilder: (_, i) {
                final t = _topics[i];
                final selected = t.id == _topicId;
                final dark = isDarkOf(context);
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _topicId = t.id);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: dark
                          ? Color.lerp(const Color(0xFF201B2D), t.ink, 0.24)
                          : t.wash,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? (dark
                                  ? Color.lerp(t.ink, Colors.white, 0.35)!
                                  : t.ink)
                            : (dark
                                  ? t.ink.withValues(alpha: 0.28)
                                  : Colors.transparent),
                        width: selected ? 2.5 : 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(t.emoji, style: const TextStyle(fontSize: 28)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ar ? t.ar : t.en,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: dark
                                  ? Color.lerp(t.ink, Colors.white, 0.55)
                                  : t.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 18),

            if (_error != null) ...[
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFD63B5C),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
            ],

            GlowButton(
              label: _loading
                  ? copy.t('بنكتب قصتك السحرية...', 'Writing your magic story...')
                  : copy.t('اعمل قصتي دلوقتي! ✨', 'Create my story! ✨'),
              height: 64,
              colors: [accent, accent.withValues(alpha: 0.78)],
              foreground: Colors.white,
              loading: _loading,
              onTap: _loading ? null : _createStory,
            ),

            // Saved Library
            if (stories.isNotEmpty) ...[
              const SizedBox(height: 26),
              Text(
                copy.t('مكتبة قصصي 📚', 'My Story Library 📚'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: inkOf(context),
                ),
              ),
              const SizedBox(height: 10),
              for (final s in stories.take(12)) ...[
                GestureDetector(
                  onTap: () async {
                    await _stopAudio();
                    if (!mounted) return;
                    HapticFeedback.selectionClick();
                    setState(() => _activeStory = s);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _activeStory?.id == s.id
                            ? accent
                            : hairlineOf(context),
                        width: _activeStory?.id == s.id ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(s.emoji, style: const TextStyle(fontSize: 30)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: inkOf(context),
                                ),
                              ),
                              if (s.heroLabel.isNotEmpty ||
                                  voices[s.id] != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  [
                                    if (s.heroLabel.isNotEmpty)
                                      '⭐ ${s.heroLabel}',
                                    if (voices[s.id] != null)
                                      '${voices[s.id]!.emoji} ${voices[s.id]!.label(arabic: ar)}',
                                  ].join('  •  '),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(
                          Icons.auto_stories_rounded,
                          color: accent.withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroPickCard extends StatelessWidget {
  const _HeroPickCard({
    required this.profile,
    required this.selected,
    required this.onTap,
  });

  final Profile profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = profile.accent;
    final dark = isDarkOf(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: dark ? 0.24 : 0.14)
              : cardColorOf(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? accent : hairlineOf(context),
            width: selected ? 2.4 : 1,
          ),
        ),
        child: Column(
          children: [
            AvatarView(profile: profile, size: 46, color: accent),
            const SizedBox(height: 6),
            Text(
              profile.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: selected ? accent : inkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BothHeroesCard extends StatelessWidget {
  const _BothHeroesCard({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: dark ? 0.24 : 0.14)
              : cardColorOf(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? accent : hairlineOf(context),
            width: selected ? 2.4 : 1,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(
              height: 46,
              child: Center(
                child: Text('👧👦', style: TextStyle(fontSize: 30)),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: selected ? accent : inkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStoryReaderCard extends StatelessWidget {
  const _HeroStoryReaderCard({
    required this.story,
    required this.ar,
    required this.accent,
    required this.speaking,
    required this.playingParent,
    required this.parentVoice,
    required this.onSpeak,
    required this.onPlayParent,
    required this.onMagazine,
    required this.onClose,
  });

  final BedtimeStory story;
  final bool ar;
  final Color accent;
  final bool speaking;
  final bool playingParent;
  final ParentVoiceRecording? parentVoice;
  final VoidCallback onSpeak;
  final VoidCallback? onPlayParent;
  final VoidCallback onMagazine;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return EntranceAnimation(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF2A1B4D), Color(0xFF45307A)],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2A1B4D).withValues(alpha: 0.28),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(story.emoji, style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (story.heroLabel.isNotEmpty)
                        Text(
                          ar
                              ? 'البطل: ${story.heroLabel} 🌟'
                              : 'Hero: ${story.heroLabel} 🌟',
                          style: const TextStyle(
                            color: Color(0xFFFFE8A3),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (final p in story.paragraphs) ...[
              Text(
                p,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.7,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (story.moral.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '✨ ${story.moral}',
                  style: const TextStyle(
                    color: Color(0xFFFFE8A3),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (parentVoice != null && onPlayParent != null) ...[
              GlowButton(
                label: playingParent
                    ? (ar ? 'إيقاف الصوت' : 'Pause')
                    : '${parentVoice!.emoji} ${ar ? 'اسمعها ${parentVoice!.label(arabic: true)}' : 'Listen (${parentVoice!.label(arabic: false)})'}',
                height: 54,
                colors: const [Color(0xFFFFE8A3), Color(0xFFFFC857)],
                foreground: const Color(0xFF2B1C00),
                onTap: onPlayParent,
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: GlowButton(
                    label: speaking
                        ? (ar ? 'إيقاف' : 'Stop')
                        : (ar ? 'اسمعها 🔊' : 'Read aloud 🔊'),
                    height: 52,
                    colors: const [Color(0xFFFFB347)],
                    foreground: const Color(0xFF3B2208),
                    onTap: onSpeak,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlowButton(
                    label: ar ? 'المجلة المصوّرة 🎨' : 'Picture Book 🎨',
                    height: 52,
                    colors: [accent, accent.withValues(alpha: 0.8)],
                    foreground: Colors.white,
                    onTap: onMagazine,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
