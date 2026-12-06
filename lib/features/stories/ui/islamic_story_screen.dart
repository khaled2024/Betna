import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/speak.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/islamic_story.dart';
import '../logic/prophet_progress.dart';
import '../logic/story_audio_cache.dart';
import '../logic/story_magazine_cache.dart';
import 'cover_coloring_screen.dart';
import 'story_magazine_screen.dart';

void openIslamicStory(BuildContext context, IslamicStory story) =>
    Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => IslamicStoryScreen(story: story)),
    );

const _prophetColoring = <String>{
  'islamic_idris',
  'islamic_nuh',
  'islamic_hud',
  'islamic_salih',
  'islamic_ibrahim',
  'islamic_lut',
  'islamic_ismail',
  'islamic_ishaq',
  'islamic_yaqub',
  'islamic_yusuf',
  'islamic_ayyub',
  'islamic_dhul_kifl',
  'islamic_shuaib',
  'islamic_musa',
  'islamic_harun',
  'islamic_dawud',
  'islamic_sulaiman',
  'islamic_ilyas',
  'islamic_alyasa',
  'islamic_yunus',
  'islamic_zakariyya',
  'islamic_yahya',
  'islamic_isa',
  'islamic_muhammad',
  'islamic_bilal',
  'islamic_abu_bakr',
  'islamic_umar',
  'islamic_khadijah',
  'islamic_uthman',
  'islamic_ali',
  'islamic_salman',
  'islamic_khalid',
  'islamic_aisha',
  'islamic_fatimah',
  'islamic_hamzah',
  'islamic_musab',
  'islamic_zayd',
  'islamic_jafar',
  'islamic_abu_ubaydah',
  'islamic_sad',
  'islamic_abu_dharr',
  'islamic_anas',
};

const _prophetColoringCaption = <String, String>{
  'islamic_adam': 'شجرة التفاح في قصة سيدنا آدم',
  'islamic_idris': 'سيدنا إدريس رفعه ربنا مكان عالي، وكان بيكتب وبيتفرج على النجوم',
  'islamic_nuh': 'سفينة سيدنا نوح، والحمامة، وقوس المطر',
  'islamic_hud': 'قوم هود بنوا أبراج عالية، وربنا بعت عليهم الريح',
  'islamic_salih': 'ناقة سيدنا صالح، وبيوت قومه المحفورة في الجبل',
  'islamic_ibrahim': 'الكعبة، والكبش، والشمس والقمر والنجوم',
  'islamic_lut': 'الفوانيس والطريق، لما ربنا نجّى سيدنا لوط',
  'islamic_ismail': 'بئر زمزم، والكعبة، والكبش',
  'islamic_ishaq': 'الخيمة والمهد والغنم، فرحة مجيء سيدنا إسحاق',
  'islamic_yaqub': 'القميص اللي رجّع النور لعين سيدنا يعقوب',
  'islamic_yusuf': 'البئر، والقميص، وحلم النجوم، وسنابل القمح',
  'islamic_ayyub': 'العين اللي طلعت لسيدنا أيوب بعد ما صبر',
  'islamic_dhul_kifl': 'الورقة والميزان، لأن سيدنا ذو الكفل كان يوفي وعده',
  'islamic_shuaib': 'الميزان والتمر، لأن سيدنا شعيب قال: كيلوا بالعدل',
  'islamic_musa': 'عصا سيدنا موسى، والبحر لما انشق، والجبل، والسلة',
  'islamic_harun': 'عصا سيدنا هارون، وغصن الزيتون، والحمامة',
  'islamic_dawud': 'كتاب الزبور، والعصافير والجبال كانت تسبح مع سيدنا داود',
  'islamic_sulaiman': 'الهدهد والنمل والخاتم والريح في ملك سيدنا سليمان',
  'islamic_ilyas': 'الجبل والمطر، وسيدنا إلياس دعا الناس لعبادة ربنا',
  'islamic_alyasa': 'الكتاب والجرة، وسيدنا اليسع كمّل طريق الخير',
  'islamic_yunus': 'الحوت، والقارب، والنبتة اللي ظللت سيدنا يونس',
  'islamic_zakariyya': 'المحراب والفاكهة والمهد، دعاء سيدنا زكريا',
  'islamic_yahya': 'الكتاب والحمامة، سيدنا يحيى كان طاهر وحكيم',
  'islamic_isa': 'المهد والطائر والنخلة والمائدة في قصة سيدنا عيسى',
  'islamic_muhammad': 'الغار، والمصحف، والجمل، والكعبة',
  'islamic_bilal': 'المئذنة والفجر والسجادة، لأن بلال كان أول مؤذن',
  'islamic_abu_bakr': 'الغار والنعال والعيش، أبو بكر صدّق النبي وخرج معاه وساعد الناس',
  'islamic_umar': 'الفانوس والميزان والباب، عمر كان يتطمن على الناس ويحكم بالعدل',
  'islamic_khadijah': 'الشال والصندوق والمصباح، السيدة خديجة طمنت النبي وصدّقته',
  'islamic_uthman': 'المصاحف والبئر، عثمان جهّز المصحف وحفر بير للناس',
  'islamic_ali': 'السرير والباب والمصباح، علي نام في سرير النبي عشان يحميه',
  'islamic_salman': 'الطريق والمصباح والكتاب، سلمان مشي بلاد كتير لحد ما لقى الحق',
  'islamic_khalid': 'الحصان والراية والدرع، قوة خالد بقت في طريق الخير',
  'islamic_aisha': 'الكتب والمصباح والمخدات، السيدة عائشة كانت تتعلم وتعلّم',
  'islamic_fatimah': 'الورد والفانوس والعيش، فاطمة الزهراء كانت حنونة وبتبر أهلها',
  'islamic_hamzah': 'الأسد الهادئ والعباءة والفانوس، حمزة كان قوي وبيحمي الضعيف',
  'islamic_musab': 'العباءة الغالية والثوب البسيط والنخلة والكتاب، مصعب ساب الترف وعلّم الناس',
  'islamic_zayd': 'البيت والصرّة والفنجانين، زيد اختار الوفاء وفضل مع النبي',
  'islamic_jafar': 'المركب والعيش والجناحين، جعفر هاجر وكان كريم',
  'islamic_abu_ubaydah': 'الصرة والأكل والمفتاح، أبو عبيدة كان أمين الأمة',
  'islamic_sad': 'الباب والنجوم والسهم للسما، سعد ثبت بأدب ودعاؤه كان مستجاب',
  'islamic_abu_dharr': 'الطريق والعيش والجرة، أبو ذر كان صادق وفضّل البساطة',
  'islamic_anas': 'العيش والعشر لمبات والكرة، أنس قعد مع النبي عشر سنين بلطف',
};

String? _prophetColoringAsset(String id) {
  if (id == 'islamic_adam') {
    return 'assets/islamic_stories/magazines/islamic_adam/tree.png';
  }
  if (!_prophetColoring.contains(id)) return null;
  return 'assets/islamic_stories/magazines/$id/coloring.png';
}

/// One story page: written text first, then Egyptian voice and magazine.
class IslamicStoryScreen extends ConsumerStatefulWidget {
  const IslamicStoryScreen({super.key, required this.story});

  final IslamicStory story;

  @override
  ConsumerState<IslamicStoryScreen> createState() => _IslamicStoryScreenState();
}

class _IslamicStoryScreenState extends ConsumerState<IslamicStoryScreen> {
  final _speaker = ArabicSpeaker();
  var _reading = false;
  var _preparing = false;
  String _status = '';
  Object? _voiceError;

  IslamicStory get item => widget.story;

  @override
  void dispose() {
    _speaker.dispose();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (_reading || _preparing) {
      await _speaker.stop();
      if (!mounted) return;
      setState(() {
        _reading = false;
        _preparing = false;
        _status = '';
      });
      return;
    }

    final keys = ref.read(apiKeysProvider);
    final story = item.toBedtimeStory();
    const dialect = StoryVoiceDialect.egyptian;
    final fromCache = StoryAudioCache.isReady(story.id, dialect);
    if (!fromCache && !keys.hasGemini) {
      openApiSettings(context);
      return;
    }

    setState(() {
      _reading = true;
      _preparing = !fromCache;
      _voiceError = null;
      _status = fromCache
          ? currentAppCopy().readingFromCache
          : currentAppCopy().preparingEgyptianVoice;
    });

    final ok = await _speaker.speak(
      story.fullText,
      geminiKey: keys.geminiKey,
      cacheKey: story.id,
      dialect: dialect,
      onPreparing: (status) {
        if (!mounted) return;
        setState(() => _status = status);
      },
      onClip: (index, count) {
        if (!mounted) return;
        setState(() {
          _preparing = false;
          _status = currentAppCopy().readingClip(index + 1, count);
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _preparing = false;
      _status = '';
      _reading = false;
      if (!ok) _voiceError = _spokenError(_speaker.lastError);
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    // Subscribes so the button flips to the earned star after markDone.
    ref.watch(prophetProgressProvider);
    final storyDone = ref
        .read(prophetProgressProvider.notifier)
        .isDone(item.id);
    final accent = const Color(0xFF1F6F5B);
    final story = item.toBedtimeStory();
    final audioReady = StoryAudioCache.isReady(
      story.id,
      StoryVoiceDialect.egyptian,
    );

    return IosPage(
      title: item.title,
      subtitle: item.isProphet
          ? copy.islamicFilterProphets
          : copy.islamicFilterCompanions,
      emoji: item.emoji,
      pastel: Pastel.fromAccent(accent),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardColorOf(context),
                borderRadius: BorderRadius.circular(20),
                boxShadow: softShadowOf(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _Cover(
                        storyId: item.id,
                        emoji: item.emoji,
                        accent: accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: inkOf(context),
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FutureBuilder<bool>(
                    future: StoryMagazineCache.hasBundledAssets(item.id),
                    builder: (context, snap) {
                      final hasMagazine = snap.data == true;
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _ActionButton(
                                  label: _reading
                                      ? (_preparing
                                            ? copy.cancelPrepare
                                            : copy.stopReading)
                                      : copy.readEgyptian,
                                  filled: true,
                                  accent: accent,
                                  active: _reading,
                                  onTap: _toggleVoice,
                                ),
                              ),
                              if (hasMagazine) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _ActionButton(
                                    label: copy.cartoonMagazine,
                                    filled: false,
                                    accent: accent,
                                    onTap: () =>
                                        openStoryMagazine(context, story),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (hasMagazine) ...[
                            const SizedBox(height: 8),
                            _ActionButton(
                              label: copy.colorCover,
                              filled: false,
                              accent: accent,
                              onTap: () {
                                final coloring = _prophetColoringAsset(item.id);
                                if (coloring != null) {
                                  openCoverColoring(
                                    context,
                                    title: item.title,
                                    lineArt: true,
                                    caption: _prophetColoringCaption[item.id],
                                    image: AssetImage(coloring),
                                    colored: AssetImage(
                                      'assets/islamic_stories/magazines/${item.id}/colored.png',
                                    ),
                                    id: item.id,
                                  );
                                  return;
                                }
                                openCoverColoring(
                                  context,
                                  title: item.title,
                                  image: AssetImage(
                                    StoryMagazineCache.bundledPageAsset(
                                      item.id,
                                      0,
                                    ),
                                  ),
                                  id: item.id,
                                );
                              },
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  if (_status.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      _status,
                      style: TextStyle(
                        fontSize: 12,
                        color: mutedInkOf(context),
                      ),
                    ),
                  ],
                  if (_voiceError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '$_voiceError',
                      style: const TextStyle(
                        fontSize: 12,
                        color: dangerColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                  FutureBuilder<bool>(
                    future: StoryMagazineCache.hasBundledAssets(item.id),
                    builder: (context, snap) {
                      final magazineReady =
                          (snap.data ?? false) ||
                          StoryMagazineCache.isReady(story.id);
                      if (!audioReady && !magazineReady) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          [
                            if (audioReady) copy.egyptianVoice,
                            if (magazineReady) copy.cartoonMagazine,
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 11,
                            color: mutedInkOf(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          sliver: SliverList.builder(
            itemCount: item.paragraphs.length,
            itemBuilder: (context, i) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  decoration: BoxDecoration(
                    color: cardColorOf(context),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    item.paragraphs[i],
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.7,
                      fontWeight: FontWeight.w500,
                      color: inkOf(context),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (item.moral.trim().isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.18)),
                ),
                child: Text(
                  copy.moralLabel(item.moral),
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.65,
                    fontWeight: FontWeight.w700,
                    color: inkOf(context),
                  ),
                ),
              ),
            ),
          ),
        if (item.isProphet)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: _FinishStoryButton(
                done: storyDone,
                label: storyDone
                    ? copy.t('خدت النجمة', 'Star earned')
                    : copy.t('خلّصت الحكاية', 'I finished the story'),
                onTap: () => ref
                    .read(prophetProgressProvider.notifier)
                    .markDone(item.id),
              ),
            ),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.accent,
    required this.filled,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final Color accent;
  final bool filled;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : accent;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          gradient: filled && !active
              ? LinearGradient(colors: gradientFor(accent))
              : null,
          color: filled
              ? (active ? const Color(0xFFB42318) : null)
              : accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (active) ...[
              Icon(AppIcons.stop, color: fg, size: 18),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.storyId,
    required this.emoji,
    required this.accent,
  });

  final String storyId;
  final String emoji;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final asset = 'assets/islamic_stories/magazines/$storyId/000.jpg';
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 64,
        height: 64,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => FutureBuilder<File?>(
            future: StoryMagazineCache.coverFile(storyId),
            builder: (context, snap) {
              final file = snap.data;
              if (file != null) {
                return Image.file(file, fit: BoxFit.cover);
              }
              return ColoredBox(
                color: accent.withValues(alpha: 0.12),
                child: Center(child: EmojiIcon(emoji, size: 32)),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Claims the prophet's star. Quiet gold once the story is already finished.
class _FinishStoryButton extends StatefulWidget {
  const _FinishStoryButton({
    required this.done,
    required this.label,
    required this.onTap,
  });

  final bool done;
  final String label;
  final VoidCallback onTap;

  @override
  State<_FinishStoryButton> createState() => _FinishStoryButtonState();
}

class _FinishStoryButtonState extends State<_FinishStoryButton> {
  var _celebrate = false;

  static const _accent = Color(0xFF1F6F5B);
  static const _gold = Color(0xFFC4A15A);

  @override
  void didUpdateWidget(covariant _FinishStoryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.done && widget.done) _celebrate = true;
  }

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotion(context);
    final done = widget.done;
    final dark = isDarkOf(context);
    final celebrate = _celebrate && !calm;
    final labelColor = done
        ? (dark ? const Color(0xFFF3E2B0) : const Color(0xFF7A5C28))
        : Colors.white;

    return Semantics(
      button: true,
      child: Pressable(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: calm ? 0 : 240),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: done ? _gold.withValues(alpha: dark ? 0.22 : 0.16) : _accent,
            borderRadius: BorderRadius.circular(16),
            border: done
                ? Border.all(color: _gold.withValues(alpha: dark ? 0.7 : 0.5))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(celebrate),
                  tween: Tween(begin: celebrate ? 0.64 : 1, end: 1),
                  duration: Duration(milliseconds: celebrate ? 340 : 0),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Icon(
                    AppIcons.star,
                    color: done ? _gold : Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: calm ? 0 : 200),
                  child: Text(
                    widget.label,
                    key: ValueKey(widget.label),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: labelColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? _spokenError(Object? error) {
  if (error is! ApiException) return null;
  final message = error.message.trim();
  if (message.isEmpty ||
      message.contains('Null check') ||
      message.contains('null value')) {
    return null;
  }
  return message;
}
