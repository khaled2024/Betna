import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/kids_providers.dart';
import '../../logic/stars_provider.dart';
import '../../ui/hero_certificate_screen.dart';
import '../../ui/time_up_screen.dart';
import '../data/color_game.dart';
import '../data/count_game.dart';
import '../data/find_game.dart';
import '../data/game_progress.dart';
import '../data/memory_game.dart';
import '../data/mole_game.dart';
import '../data/more_game.dart';
import '../data/odd_game.dart';
import '../logic/games_provider.dart';
import '../../bedtime/logic/bedtime_gate.dart';
import '../../bedtime/ui/bedtime_story_screen.dart';
import 'balance_scale_game_screen.dart';
import 'balloon_pop_game_screen.dart';
import 'brush_teeth_game_screen.dart';
import 'color_game_screen.dart';
import 'connect_dots_game_screen.dart';
import 'count_game_screen.dart';
import 'dress_game_screen.dart';
import 'find_game_screen.dart';
import 'jigsaw_game_screen.dart';
import 'letter_fishing_game_screen.dart';
import 'letters_game_screen.dart';
import 'little_chef_game_screen.dart';
import 'pattern_game_screen.dart';
import 'piano_music_game_screen.dart';
import 'pillars_game_screen.dart';
import 'puzzle_game_screen.dart';
import 'more_game_screen.dart';
import 'odd_game_screen.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';
import 'memory_game_screen.dart';
import 'mole_game_screen.dart';
import 'scavenger_game_screen.dart';
import 'shadow_match_game_screen.dart';
import 'snakes_game_screen.dart';
import 'soft_game_route.dart';
import 'ttt_game_screen.dart';
import 'water_pipes_game_screen.dart';

/// Opens the offline games. [returnToVideos] pops back to the player;
/// otherwise leaving the corner asks for the parent PIN.
Route<void> gamesHubRoute({bool returnToVideos = false}) => softGameRoute(
  builder: (_) => GamesHubScreen(returnToVideos: returnToVideos),
);

class GamesHubScreen extends ConsumerStatefulWidget {
  const GamesHubScreen({super.key, this.returnToVideos = false});

  final bool returnToVideos;

  @override
  ConsumerState<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends ConsumerState<GamesHubScreen> {
  _GameCategory _category = _GameCategory.all;

  @override
  void initState() {
    super.initState();
    if (!widget.returnToVideos) unawaited(_setWakelock(true));
  }

  @override
  void dispose() {
    if (!widget.returnToVideos) unawaited(_setWakelock(false));
    dismissGameToast();
    super.dispose();
  }

  Future<void> _setWakelock(bool on) async {
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  bool _timeAllowsPlay() {
    final settings = ref.read(kidSettingsProvider);
    final timeUp = isTimeUp(
      settings,
      ref.read(watchUsageProvider.notifier).todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    );
    if (!timeUp) return true;
    replaceKidsWithTimeUp(context);
    return false;
  }

  void _open(Widget screen) {
    if (bedtimeBlocksPlay(childIndex: ref.read(activeChildIndexProvider))) {
      Navigator.push(
        context,
        softGameRoute(builder: (_) => const BedtimeLockedScreen()),
      );
      return;
    }
    if (!_timeAllowsPlay()) return;
    HapticFeedback.selectionClick();
    Navigator.push(context, softGameRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final progress = ref.watch(gameProgressProvider);
    final stars = ref.watch(starsProvider).total;

    final games = <_HubGame>[
      _HubGame(
        emoji: '🧩',
        title: copy.t('بازل الصور الواقعية', 'Realistic Jigsaw'),
        subtitle: copy.t('٦ لوحات × ٤ مستويات (٦–٣٥ قطعة)', '6 realistic scenes · 6–35 pieces'),
        color: const Color(0xFFFFECD2),
        banner: const Color(0xFFF38B12),
        category: _GameCategory.brain,
        badge: copy.t('جديد ✨', 'New ✨'),
        previewAsset: 'assets/jigsaw/fish.jpg',
        onTap: () => _open(const JigsawGameScreen()),
      ),
      _HubGame(
        emoji: '🍕',
        title: copy.t('مطبخ الشيف الصغير', 'Little Chef'),
        subtitle: copy.t('اطبخ بيتزا وتورتة وسندوتش', 'Cook pizza, cake & sandwich'),
        color: const Color(0xFFFFE4D4),
        banner: const Color(0xFFE65100),
        category: _GameCategory.creative,
        badge: copy.t('جديد ✨', 'New ✨'),
        onTap: () => _open(const LittleChefGameScreen()),
      ),
      _HubGame(
        emoji: '🎹',
        title: copy.t('بيانو الموسيقى', 'Music & Sounds'),
        subtitle: copy.t('عزف حر + أغاني بالنور + حيوانات', 'Free play, songs & animal quiz'),
        color: const Color(0xFFFFE0F0),
        banner: const Color(0xFFEC4899),
        category: _GameCategory.creative,
        badge: copy.t('٣ أوضاع', '3 Modes'),
        onTap: () => _open(const PianoMusicGameScreen()),
      ),
      _HubGame(
        emoji: '🎈',
        title: copy.t('فرقع البالونات', 'Balloon Pop'),
        subtitle: copy.t('أرقام وحروف وألوان طايرة', 'Pop numbers, letters & colors'),
        color: const Color(0xFFD9F2FF),
        banner: const Color(0xFF0EA5E9),
        category: _GameCategory.action,
        badge: copy.t('جديد ✨', 'New ✨'),
        onTap: () => _open(const BalloonPopGameScreen()),
      ),
      _HubGame(
        emoji: '✨',
        title: copy.t('توصيل النقاط', 'Connect Dots'),
        subtitle: copy.t('وصّل النجوم واكتشف الصورة', 'Connect stars to reveal art'),
        color: const Color(0xFFE8E2FF),
        banner: const Color(0xFF7C3AED),
        category: _GameCategory.learn,
        badge: copy.t('فضاء 🚀', 'Space 🚀'),
        onTap: () => _open(const ConnectDotsGameScreen()),
      ),
      _HubGame(
        emoji: '👗',
        title: copy.t('بوتيك تلبيس الدمية', 'Fashion Dress Up'),
        subtitle: copy.t('٦٥+ قطعة و١٠ أفكار لبس', '65+ items & 10 style looks'),
        color: const Color(0xFFFFE0F2),
        banner: const Color(0xFFD45C9A),
        category: _GameCategory.creative,
        badge: copy.t('٦٥+ لبس', '65+ items'),
        onTap: () => _open(const DressGameScreen()),
      ),
      _HubGame(
        emoji: '🦷',
        title: copy.t('نظّف أسنانك', 'Brush Teeth'),
        subtitle: copy.t('افرك الجراثيم بالفرشاة', 'Scrub away the germs'),
        color: const Color(0xFFFFD6EC),
        banner: const Color(0xFFEC407A),
        category: _GameCategory.action,
        onTap: () => _open(const BrushTeethGameScreen()),
      ),
      _HubGame(
        emoji: '🕌',
        title: copy.t('أركان الإسلام', 'Pillars of Islam'),
        subtitle: copy.t('رتّب الأركان الخمسة', 'Build the 5 golden pillars'),
        color: const Color(0xFFD6E4FF),
        banner: const Color(0xFF1E56D9),
        category: _GameCategory.creative,
        onTap: () => _open(const PillarsGameScreen()),
      ),
      _HubGame(
        emoji: '🎣',
        title: copy.t('صيد الحروف', 'Letter Fishing'),
        subtitle: copy.t('اصطاد سمكة الحرف الصح', 'Catch the matching letter fish'),
        color: const Color(0xFFD6F3FF),
        banner: const Color(0xFF0288D1),
        category: _GameCategory.learn,
        onTap: () => _open(const LetterFishingGameScreen()),
      ),
      _HubGame(
        emoji: '💧',
        title: copy.t('هيّا نسقي!', 'Water Pipes'),
        subtitle: copy.t('لفّ المواسير للوردة', 'Rotate pipes to bloom the flower'),
        color: const Color(0xFFD5F5FA),
        banner: const Color(0xFF00ACC1),
        category: _GameCategory.brain,
        onTap: () => _open(const WaterPipesGameScreen()),
      ),
      _HubGame(
        emoji: '🦆',
        title: copy.t('أين ظلّي؟', 'Shadow Match'),
        subtitle: copy.t('ضع كل صورة على ظلّها', 'Drag each shape onto its shadow'),
        color: const Color(0xFFE7DEFF),
        banner: const Color(0xFF6B3FD8),
        category: _GameCategory.brain,
        onTap: () => _open(const ShadowMatchGameScreen()),
      ),
      _HubGame(
        emoji: '⚖️',
        title: copy.t('كفّة وكفّة', 'Balance Scale'),
        subtitle: copy.t('وازن الكفّتين قد بعض', 'Balance both sides evenly'),
        color: const Color(0xFFFFE0EC),
        banner: const Color(0xFFD81B60),
        category: _GameCategory.learn,
        onTap: () => _open(const BalanceScaleGameScreen()),
      ),
      _HubGame(
        emoji: '📸',
        title: copy.t('مستكشف الكاميرا', 'Camera Hunt'),
        subtitle: copy.t('صوّر الحاجات في الأوضة واكسب نجمة', 'Snap things around you & win stars'),
        color: const Color(0xFFDCF8E8),
        banner: const Color(0xFF1F8750),
        category: _GameCategory.action,
        onTap: () => _open(const ScavengerGameScreen()),
      ),
      _HubGame(
        emoji: '🧩',
        title: copy.matchGameTitle,
        subtitle: _progressOr(
          copy,
          progress.memoryCleared,
          memoryPairCounts.length,
          copy.memoryGameSubtitle,
        ),
        color: const Color(0xFFFFE0EC),
        banner: const Color(0xFFE45C8A),
        category: _GameCategory.brain,
        onTap: () => _open(const MemoryLevelsScreen()),
      ),
      _HubGame(
        emoji: '🍎',
        title: copy.countGameTitle,
        subtitle: _progressOr(
          copy,
          progress.countCleared,
          countLevelMax.length,
          copy.countGameSubtitle,
        ),
        color: const Color(0xFFFFE8D2),
        banner: const Color(0xFFE07A3D),
        category: _GameCategory.learn,
        onTap: () => _open(
          CountGameScreen(
            level: nextGameLevel(progress.countCleared, countLevelMax.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '👀',
        title: copy.findGameTitle,
        subtitle: _progressOr(
          copy,
          progress.findCleared,
          findChoiceCounts.length,
          copy.findGameSubtitle,
        ),
        color: const Color(0xFFDFF3FF),
        banner: const Color(0xFF3E8ED0),
        category: _GameCategory.brain,
        onTap: () => _open(
          FindGameScreen(
            level: nextGameLevel(progress.findCleared, findChoiceCounts.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '🔍',
        title: copy.oddGameTitle,
        subtitle: _progressOr(
          copy,
          progress.oddCleared,
          oddTileCounts.length,
          copy.oddGameSubtitle,
        ),
        color: const Color(0xFFFFE4D6),
        banner: const Color(0xFFE06A4A),
        category: _GameCategory.brain,
        onTap: () => _open(
          OddGameScreen(
            level: nextGameLevel(progress.oddCleared, oddTileCounts.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '⭐',
        title: copy.moreGameTitle,
        subtitle: _progressOr(
          copy,
          progress.moreCleared,
          moreMinGap.length,
          copy.moreGameSubtitle,
        ),
        color: const Color(0xFFE3F8F1),
        banner: const Color(0xFF3AAA8A),
        category: _GameCategory.learn,
        onTap: () => _open(
          MoreGameScreen(
            level: nextGameLevel(progress.moreCleared, moreMinGap.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '🎨',
        title: copy.colorGameTitle,
        subtitle: _progressOr(
          copy,
          progress.colorCleared,
          colorChoiceCounts.length,
          copy.colorGameSubtitle,
        ),
        color: const Color(0xFFF3E8FF),
        banner: const Color(0xFF7A6AD8),
        category: _GameCategory.creative,
        onTap: () => _open(
          ColorGameScreen(
            level: nextGameLevel(
              progress.colorCleared,
              colorChoiceCounts.length,
            ),
          ),
        ),
      ),
      _HubGame(
        emoji: '🐹',
        title: copy.moleGameTitle,
        subtitle: _progressOr(
          copy,
          progress.moleCleared,
          moleStayMs.length,
          copy.moleGameSubtitle,
        ),
        color: const Color(0xFFE8F8D8),
        banner: const Color(0xFF5FA86A),
        category: _GameCategory.action,
        onTap: () => _open(
          MoleGameScreen(
            level: nextGameLevel(progress.moleCleared, moleStayMs.length),
          ),
        ),
      ),
      _HubGame(
        emoji: '✏️',
        title: copy.t('الحروف والأرقام', 'Letters & Numbers'),
        subtitle: copy.t('عربي + A–Z + أرقام لحد ١٠٠', 'Arabic, A–Z & 0–100'),
        color: const Color(0xFFFFF4D2),
        banner: const Color(0xFFE0A020),
        category: _GameCategory.learn,
        badge: copy.t('٠–١٠٠', '0–100'),
        onTap: () => _open(const LettersGameScreen()),
      ),
      _HubGame(
        emoji: '🖼️',
        title: copy.t('البازل', 'Puzzle'),
        subtitle: copy.t('رجّع الرسمة مكانها', 'Put the picture back'),
        color: const Color(0xFFE7F0FF),
        banner: const Color(0xFF4C7FD0),
        category: _GameCategory.brain,
        onTap: () => _open(const PuzzleGameScreen()),
      ),
      _HubGame(
        emoji: '🔷',
        title: copy.t('إيه اللي بعد كده', 'What next'),
        subtitle: copy.t('كمّل الصف', 'Finish the row'),
        color: const Color(0xFFE4F4FF),
        banner: const Color(0xFF3A9AD0),
        category: _GameCategory.brain,
        onTap: () => _open(const PatternGameScreen()),
      ),
      _HubGame(
        emoji: '🪜',
        title: copy.snakesGameTitle,
        subtitle: progress.snakesWins > 0
            ? copy.gameWinsLabel(progress.snakesWins)
            : copy.snakesGameSubtitle,
        color: const Color(0xFFFFF1C8),
        banner: const Color(0xFFD4A017),
        category: _GameCategory.action,
        onTap: () => _open(const SnakesGameScreen()),
      ),
      _HubGame(
        emoji: '❌',
        title: copy.tttGameTitle,
        subtitle: progress.tttWins > 0
            ? copy.gameWinsLabel(progress.tttWins)
            : copy.tttGameSubtitle,
        color: const Color(0xFFE8E4FF),
        banner: const Color(0xFF7A6AD8),
        category: _GameCategory.brain,
        badge: copy.t('🤖 روبوت', '🤖 Bot'),
        onTap: () => _open(const TttGameScreen()),
      ),
    ];

    final visibleGames = _category == _GameCategory.all
        ? games
        : games.where((g) => g.category == _category).toList();

    final dark = isDarkOf(context);
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF141024) : const Color(0xFFEBF7FF),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Magical Storybook Sky, Fluffy Clouds, Pastel Rainbow & Rolling Hills
          RepaintBoundary(
            child: CustomPaint(painter: _WonderlandHubPainter(dark: dark)),
          ),
          SafeArea(
            child: Column(
              children: [
                // Playful Toy-Park Top Header
                EntranceAnimation(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        _GlossyNavButton(
                          icon: AppIcons.back,
                          color: const Color(0xFF53B81D),
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: dark
                                    ? const Color(0xE8251E3B)
                                    : Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: dark
                                      ? const Color(0xFF574587)
                                      : const Color(0xFFFFD670),
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: dark
                                        ? const Color(0xFF110C20)
                                        : const Color(0xFFE5B54D),
                                    blurRadius: 0,
                                    offset: const Offset(0, 3.5),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    '🎡',
                                    style: TextStyle(fontSize: 19),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      copy.t('عالم الألعاب', 'Play World'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: dark
                                            ? const Color(0xFFFFF5E6)
                                            : const Color(0xFF2B2138),
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Hero Certificate Trophy Button
                        _GlossyNavButton(
                          icon: Icons.emoji_events_rounded,
                          color: const Color(0xFFF59E0B),
                          onTap: () => _open(const HeroCertificateScreen()),
                        ),
                        const SizedBox(width: 6),
                        // Stars + Games Count Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: dark
                                ? const Color(0xE8251E3B)
                                : Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: const Color(
                                0xFFF59E0B,
                              ).withValues(alpha: dark ? 0.55 : 0.45),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: dark
                                    ? const Color(0x40000000)
                                    : const Color(0x182B2118),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (stars > 0) ...[
                                Text(
                                  '⭐$stars',
                                  style: TextStyle(
                                    color: dark
                                        ? const Color(0xFFFFD54F)
                                        : const Color(0xFFB45309),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                '${visibleGames.length} 🎮',
                                style: TextStyle(
                                  color: dark
                                      ? inkOf(context)
                                      : const Color(0xFF2B2118),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Chunky 3D Candy Category Filter Pills
                SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                    itemCount: _GameCategory.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final cat = _GameCategory.values[i];
                      final active = _category == cat;
                      final catColor = cat.color;
                      return Pressable(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _category = cat);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: active
                                ? LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color.lerp(catColor, Colors.white, 0.2)!,
                                      catColor,
                                    ],
                                  )
                                : null,
                            color: active
                                ? null
                                : (dark
                                      ? const Color(0xDD251E3B)
                                      : Colors.white.withValues(alpha: 0.92)),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: active
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : catColor.withValues(
                                      alpha: dark ? 0.45 : 0.35,
                                    ),
                              width: active ? 2 : 1.6,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: active
                                    ? Color.lerp(catColor, Colors.black, 0.32)!
                                    : (dark
                                          ? const Color(0xFF100B1C)
                                          : catColor.withValues(alpha: 0.2)),
                                blurRadius: 0,
                                offset: Offset(0, active ? 3.5 : 2.5),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                cat.emoji,
                                style: const TextStyle(fontSize: 15),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                cat.label(copy),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: active ? Colors.white : inkOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Scrollable Surprise Banner + 3D Toy-Cartridge Game Cards
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 680;
                      final columns = wide ? 3 : 2;
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 980),
                          child: CustomScrollView(
                            physics: const BouncingScrollPhysics(),
                            slivers: [
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    2,
                                    16,
                                    12,
                                  ),
                                  child: _SurprisePlayBanner(
                                    copy: copy,
                                    dark: dark,
                                    onSurprise: () {
                                      final pick =
                                          visibleGames[math.Random().nextInt(
                                            visibleGames.length,
                                          )];
                                      pick.onTap();
                                    },
                                  ),
                                ),
                              ),
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  28,
                                ),
                                sliver: SliverGrid(
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: columns,
                                        mainAxisSpacing: 16,
                                        crossAxisSpacing: 14,
                                        childAspectRatio: wide ? 0.96 : 0.86,
                                      ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final game = visibleGames[index];
                                      return EntranceAnimation(
                                        index: index.clamp(0, 8),
                                        child: _GameCard(game: game),
                                      );
                                    },
                                    childCount: visibleGames.length,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _progressOr(AppCopy copy, int cleared, int total, String description) {
  if (cleared <= 0) return description;
  return copy.gameClearedLabel(cleared, total);
}

enum _GameCategory {
  all('🎮', Color(0xFFEC4899)),
  brain('🧠', Color(0xFF8B5CF6)),
  learn('✏️', Color(0xFF0EA5E9)),
  action('⚡', Color(0xFFF59E0B)),
  creative('🎨', Color(0xFF10B981));

  const _GameCategory(this.emoji, this.color);
  final String emoji;
  final Color color;

  String label(AppCopy copy) => switch (this) {
    _GameCategory.all => copy.t('الكل', 'All'),
    _GameCategory.brain => copy.t('ذكاء ومنطق', 'Brain'),
    _GameCategory.learn => copy.t('حروف وأرقام', 'Learn'),
    _GameCategory.action => copy.t('أكشن وحركة', 'Action'),
    _GameCategory.creative => copy.t('إبداع وقيم', 'Creative'),
  };
}

class _HubGame {
  const _HubGame({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.banner,
    required this.category,
    required this.onTap,
    this.badge,
    this.previewAsset,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final Color banner;
  final _GameCategory category;
  final VoidCallback onTap;
  final String? badge;
  final String? previewAsset;
}

class _GlossyNavButton extends StatelessWidget {
  const _GlossyNavButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.25)!, color],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game});

  final _HubGame game;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final deep =
        Color.lerp(game.banner, const Color(0xFF140D24), 0.28) ?? game.banner;
    final bright =
        Color.lerp(game.banner, const Color(0xFFFFF1A8), 0.24) ?? game.banner;
    final lip = dark
        ? Color.lerp(game.banner, Colors.black, 0.55)!
        : Color.lerp(game.banner, const Color(0xFF1E1430), 0.18)!
              .withValues(alpha: 0.35);

    return Pressable(
      onTap: game.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF231D35) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: dark
                ? game.banner.withValues(alpha: 0.42)
                : Colors.white,
            width: dark ? 1.8 : 3,
          ),
          boxShadow: [
            // Tactile 3D Toy-Cartridge bottom lip
            BoxShadow(
              color: lip,
              blurRadius: 0,
              offset: const Offset(0, 5.5),
            ),
            BoxShadow(
              color: dark
                  ? const Color(0x48000000)
                  : game.banner.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top 62%: Vibrant Toy Poster Art (or Realistic Image Preview!)
                  Expanded(
                    flex: 62,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (game.previewAsset != null)
                          Image.asset(
                            game.previewAsset!,
                            fit: BoxFit.cover,
                            cacheWidth: 420,
                            errorBuilder: (_, _, _) => DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [bright, game.banner, deep],
                                ),
                              ),
                            ),
                          )
                        else ...[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [bright, game.banner, deep],
                              ),
                            ),
                          ),
                          CustomPaint(
                            painter: _SunburstPainter(
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                          // Glossy top-left toy highlight
                          Positioned(
                            top: -22,
                            left: -22,
                            child: Container(
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                          ),
                          Center(
                            child: FloatingMotion(
                              distance: 4.5,
                              child: Container(
                                width: 74,
                                height: 74,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.26),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    width: 2.6,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: deep.withValues(alpha: 0.26),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: EmojiIcon(game.emoji, size: 46),
                              ),
                            ),
                          ),
                        ],
                        // Cute corner badge (جديد ✨ / ٦٥+ لبس / ٠–١٠٠ / 🤖)
                        if (game.badge != null)
                          PositionedDirectional(
                            top: 8,
                            start: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(99),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                game.badge!,
                                style: TextStyle(
                                  color: deep,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          )
                        else
                          Positioned(
                            top: 10,
                            left: 14,
                            child: Text(
                              '✨',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Bottom 38%: Crisp Toy Footer
                  Expanded(
                    flex: 38,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            game.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkOf(context),
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            game.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: mutedInkOf(context),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Vibrant 3D Play Button overlapping the poster/footer seam
              PositionedDirectional(
                end: 10,
                bottom: 50,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [bright, game.banner],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.4),
                    boxShadow: [
                      BoxShadow(
                        color: deep.withValues(alpha: 0.45),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 20,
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

/// Cheerful "Surprise Game!" toy banner at the top of the arcade grid.
class _SurprisePlayBanner extends StatelessWidget {
  const _SurprisePlayBanner({
    required this.copy,
    required this.dark,
    required this.onSurprise,
  });

  final AppCopy copy;
  final bool dark;
  final VoidCallback onSurprise;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      key: const Key('games-hub-surprise-banner'),
      onTap: onSurprise,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF4A2574), Color(0xFF2F1E59), Color(0xFF1F386B)]
                : const [Color(0xFFFF7EB3), Color(0xFFFF9A62), Color(0xFFFFCA4B)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: Colors.white.withValues(alpha: dark ? 0.25 : 0.85),
            width: 2.2,
          ),
          boxShadow: [
            BoxShadow(
              color: dark
                  ? const Color(0xFF180C2E)
                  : const Color(0xFFE07A3D).withValues(alpha: 0.45),
              blurRadius: 0,
              offset: const Offset(0, 5),
            ),
            const BoxShadow(
              color: Color(0x22000000),
              blurRadius: 16,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.24),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.7),
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: const Text('🎁', style: TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t('لعبة مفاجأة! 🎲', 'Surprise Game! 🎲'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    copy.t(
                      'اضغط هنا ونختارلك لعبة ممتعة حالاً ✨',
                      'Tap to spin and jump into a fun game ✨',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                copy.t('يلا!', 'Play!'),
                style: TextStyle(
                  color: dark
                      ? const Color(0xFF4A2574)
                      : const Color(0xFFE05A3D),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Playful storybook sky with pastel rainbow, fluffy clouds, twinkling stars,
/// and rolling meadow hills (adapts smoothly to twilight starlit sky in Dark Mode).
class _WonderlandHubPainter extends CustomPainter {
  const _WonderlandHubPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Sky gradient
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF151029), Color(0xFF21183D), Color(0xFF19152B)]
              : const [Color(0xFFD6F1FF), Color(0xFFFFF8E8), Color(0xFFFFF2DF)],
        ).createShader(Offset.zero & size),
    );

    // 2. Soft pastel rainbow arc peeking from top-right (Light) or crescent moon (Dark)
    if (!dark) {
      final center = Offset(w * 0.88, h * 0.16);
      const bands = [
        Color(0x38FF7EB3),
        Color(0x38FFBE5C),
        Color(0x386BE08E),
        Color(0x3866C2FF),
      ];
      for (var i = 0; i < bands.length; i++) {
        canvas.drawCircle(
          center,
          128.0 - i * 11.0,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9.0
            ..color = bands[i],
        );
      }
    } else {
      final moon = Offset(w * 0.86, h * 0.11);
      canvas.drawCircle(moon, 20, Paint()..color = const Color(0x44FFE58F));
      canvas.drawCircle(
        moon + const Offset(7, -4),
        17,
        Paint()..color = const Color(0xFF16112B),
      );
    }

    // 3. Fluffy storybook clouds
    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: dark ? 0.06 : 0.72);
    void drawCloud(double cx, double cy, double s) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 74 * s, height: 24 * s),
          const Radius.circular(99),
        ),
        cloudPaint,
      );
      canvas.drawCircle(Offset(cx - 14 * s, cy - 8 * s), 14 * s, cloudPaint);
      canvas.drawCircle(Offset(cx + 10 * s, cy - 11 * s), 17 * s, cloudPaint);
    }

    drawCloud(w * 0.18, h * 0.12, 1.0);
    drawCloud(w * 0.78, h * 0.24, 0.82);
    drawCloud(w * 0.24, h * 0.54, 0.7);

    // 4. Twinkling confetti stars
    final starColor = dark
        ? const Color(0x55FFD54F)
        : const Color(0x55FFAE33);
    final starP = Paint()..color = starColor;
    for (final pt in const [
      Offset(0.10, 0.26),
      Offset(0.90, 0.36),
      Offset(0.08, 0.68),
      Offset(0.92, 0.74),
      Offset(0.50, 0.18),
    ]) {
      canvas.drawCircle(Offset(w * pt.dx, h * pt.dy), 3.6, starP);
    }

    // 5. Rolling storybook hills at the bottom
    final hill1 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.88)
      ..quadraticBezierTo(w * 0.30, h * 0.82, w * 0.64, h * 0.90)
      ..quadraticBezierTo(w * 0.86, h * 0.95, w, h * 0.87)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hill1,
      Paint()
        ..color = dark
            ? const Color(0xFF1F3630).withValues(alpha: 0.42)
            : const Color(0xFF9BE79D).withValues(alpha: 0.35),
    );
    final hill2 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.93)
      ..quadraticBezierTo(w * 0.52, h * 0.87, w, h * 0.94)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hill2,
      Paint()
        ..color = dark
            ? const Color(0xFF162925).withValues(alpha: 0.52)
            : const Color(0xFF69D17B).withValues(alpha: 0.32),
    );
  }

  @override
  bool shouldRepaint(covariant _WonderlandHubPainter old) => old.dark != dark;
}

class _SunburstPainter extends CustomPainter {
  const _SunburstPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.longestSide * 1.1;
    final paint = Paint()..color = color;
    const rays = 10;
    const step = (2 * math.pi) / rays;
    for (var i = 0; i < rays; i++) {
      final a1 = i * step;
      final a2 = a1 + step * 0.42;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(a1) * radius,
          center.dy + math.sin(a1) * radius,
        )
        ..lineTo(
          center.dx + math.cos(a2) * radius,
          center.dy + math.sin(a2) * radius,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SunburstPainter old) => old.color != color;
}

/// The three match levels. Back returns to the game list.
class MemoryLevelsScreen extends ConsumerStatefulWidget {
  const MemoryLevelsScreen({super.key});

  @override
  ConsumerState<MemoryLevelsScreen> createState() => _MemoryLevelsScreenState();
}

class _MemoryLevelsScreenState extends ConsumerState<MemoryLevelsScreen> {
  DateTime? _lockSaid;

  @override
  void dispose() {
    dismissGameToast();
    super.dispose();
  }

  void _openLevel(int level, bool unlocked) {
    final copy = ref.read(appCopyProvider);
    if (!unlocked) {
      final now = DateTime.now();
      if (_lockSaid != null &&
          now.difference(_lockSaid!) < const Duration(milliseconds: 1500)) {
        return;
      }
      _lockSaid = now;
      HapticFeedback.lightImpact();
      showGameToast(context, emoji: '🔒', message: copy.memoryLockedHint);
      return;
    }
    final settings = ref.read(kidSettingsProvider);
    final timeUp = isTimeUp(
      settings,
      ref.read(watchUsageProvider.notifier).todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    );
    if (timeUp) {
      replaceKidsWithTimeUp(context);
      return;
    }
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      softGameRoute(builder: (_) => MemoryGameScreen(level: level)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final progress = ref.watch(gameProgressProvider);
    final dark = isDarkOf(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [Color(0xFF12101B), Color(0xFF181526), Color(0xFF14111E)]
                : const [kidsPlaySky, Color(0xFFF8FCFF), kidsPlaySkyDeep],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(AppIcons.back, color: accent),
                      iconSize: 22,
                      tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.matchGameTitle,
                            style: TextStyle(
                              color: inkOf(context),
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            copy.memoryGameSubtitle,
                            style: TextStyle(
                              color: mutedInkOf(context),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 600;
                    final cards = [
                      for (
                        var level = 0;
                        level < memoryPairCounts.length;
                        level++
                      )
                        EntranceAnimation(
                          index: level,
                          child: _LevelCard(
                            emoji: memoryLevelEmoji[level],
                            title: copy.memoryLevelName(level),
                            subtitle: copy.memoryLevelPairs(
                              memoryPairCounts[level],
                            ),
                            unlocked: memoryLevelUnlocked(
                              level: level,
                              cleared: progress.memoryCleared,
                            ),
                            cleared: level < progress.memoryCleared,
                            onTap: () => _openLevel(
                              level,
                              memoryLevelUnlocked(
                                level: level,
                                cleared: progress.memoryCleared,
                              ),
                            ),
                          ),
                        ),
                    ];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 840),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          child: wide
                              ? Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < cards.length; i++) ...[
                                      if (i > 0) const SizedBox(width: 16),
                                      Expanded(child: cards[i]),
                                    ],
                                  ],
                                )
                              : Column(
                                  children: [
                                    for (var i = 0; i < cards.length; i++) ...[
                                      if (i > 0) const SizedBox(height: 12),
                                      Expanded(child: cards[i]),
                                    ],
                                  ],
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.unlocked,
    required this.cleared,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final bool unlocked;
  final bool cleared;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Opacity(
      opacity: unlocked ? 1 : 0.55,
      child: Pressable(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: unlocked
                  ? (dark
                        ? const [Color(0xFF241E32), Color(0xFF1D1829)]
                        : const [Colors.white, Color(0xFFFFF4F8)])
                  : (dark
                        ? const [Color(0xFF1A1722), Color(0xFF16131D)]
                        : const [Color(0xFFF4F4F6), Color(0xFFECECF0)]),
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: cleared
                  ? const Color(0xFF7BC47F)
                  : (dark ? const Color(0xFF352E44) : Colors.white),
              width: dark ? 2 : 3,
            ),
            boxShadow: [
              BoxShadow(
                color: dark
                    ? const Color(0x44000000)
                    : const Color(0x1A2A1E3C),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  unlocked
                      ? FloatingMotion(
                          distance: 5,
                          child: EmojiIcon(emoji, size: 72),
                        )
                      : const EmojiIcon('🔒', size: 72),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    cleared ? '✓  $subtitle' : subtitle,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: cleared
                          ? const Color(0xFF52B788)
                          : mutedInkOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
