import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_popups.dart';
import '../../../core/ui/motion.dart';
import '../../downloads/logic/downloads_provider.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../profiles/ui/avatar_view.dart';
import '../../lunch_box/logic/lunch_days.dart';
import '../../lunch_box/ui/lunch_child_screen.dart';
import '../../lunch_box/ui/lunch_pack_art.dart';
import '../../settings/logic/app_language_provider.dart';
import '../bedtime/logic/bedtime_gate.dart';
import '../bedtime/ui/bedtime_story_screen.dart';
import '../duas/ui/duas_screen.dart';
import '../games/ui/game_toast.dart';
import '../games/ui/games_hub_screen.dart';
import '../games/ui/scavenger_game_screen.dart';
import '../games/ui/soft_game_route.dart';
import '../logic/kids_providers.dart';
import '../logic/stars_provider.dart';
import '../morning/ui/morning_routine_screen.dart';
import '../pet/data/pet_models.dart';
import '../pet/logic/pet_provider.dart';
import '../pet/ui/pet_screen.dart';
import '../stories/ui/kid_hero_story_screen.dart';
import '../wudu/ui/wudu_screen.dart';
import '../../coloring/logic/kid_art_store.dart';
import '../../coloring/ui/kid_art_gallery_screen.dart';
import '../../coloring/ui/kids_coloring_screen.dart';
import 'pin_dialog.dart';
import 'player/kids_player_screen.dart';
import 'time_up_screen.dart';

/// Calm fork: videos, games or coloring, after the kid profile card.
class KidsPickScreen extends ConsumerWidget {
  const KidsPickScreen({super.key});

  Future<void> _openVideos(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(kidSettingsProvider);
    final videos = ref.read(kidVideosProvider);
    final copy = ref.read(appCopyProvider);
    if (videos.isEmpty) {
      HapticFeedback.lightImpact();
      showGameToast(context, emoji: '🎬', message: copy.kidsPickVideosEmpty);
      return;
    }
    final watched = ref.read(watchUsageProvider.notifier).todaySeconds;
    if (isTimeUp(
      settings,
      watched,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    )) {
      if (!context.mounted) return;
      await Navigator.push(context, timeUpRoute());
      return;
    }
    if (bedtimeBlocksPlay(childIndex: ref.read(activeChildIndexProvider)) &&
        context.mounted) {
      await Navigator.push(
        context,
        softGameRoute(builder: (_) => const BedtimeLockedScreen()),
      );
      return;
    }
    final downloads = ref.read(downloadsProvider);
    final approved = {for (final v in videos) v.youtubeId};
    final canGoOffline = downloads.values.any(
      (i) => i.isDone && approved.contains(i.youtubeId),
    );
    final offline = canGoOffline && !await hasInternet();
    if (!context.mounted) return;
    HapticFeedback.selectionClick();
    if (offline) {
      await Navigator.push(context, offlinePlayerRoute());
      return;
    }
    await Navigator.push(
      context,
      softGameRoute(builder: (_) => const KidsPlayerScreen()),
    );
  }

  Future<void> _openGames(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(kidSettingsProvider);
    final watched = ref.read(watchUsageProvider.notifier).todaySeconds;
    if (isTimeUp(
      settings,
      watched,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    )) {
      if (!context.mounted) return;
      await Navigator.push(context, timeUpRoute());
      return;
    }
    if (bedtimeBlocksPlay(childIndex: ref.read(activeChildIndexProvider)) &&
        context.mounted) {
      await Navigator.push(
        context,
        softGameRoute(builder: (_) => const BedtimeLockedScreen()),
      );
      return;
    }
    HapticFeedback.selectionClick();
    if (!context.mounted) return;
    await Navigator.push(context, gamesHubRoute());
  }

  Future<void> _openLunch(BuildContext context, WidgetRef ref) async {
    if (!await requestParentPin(context, ref) || !context.mounted) return;
    openLunchChild(context);
  }

  Future<void> _openColoring(BuildContext context) {
    HapticFeedback.selectionClick();
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const KidsColoringScreen()),
    );
  }

  Future<void> _switchKid(BuildContext context, WidgetRef ref) async {
    final kids = ref.read(kidProfilesProvider);
    if (kids.length < 2) return;
    final active = ref.read(activeChildIndexProvider);
    final copy = ref.read(appCopyProvider);

    if (kids.length == 2) {
      final next = active == 0 ? 1 : 0;
      HapticFeedback.selectionClick();
      await ref.read(profilesProvider.notifier).setActiveChild(next);
      if (!context.mounted) return;
      showGameToast(
        context,
        emoji: kids[next].emoji,
        message: copy.t('أهلاً يا ${kids[next].name} 👋', 'Hi ${kids[next].name} 👋'),
      );
      return;
    }

    HapticFeedback.selectionClick();
    final picked = await showAppBottomSheet<int>(
      context: context,
      wrapInFrame: true,
      floating: true,
      showDragHandle: true,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            copy.t('مين هيلعب دلوقتي؟', 'Who’s playing now?'),
            style: TextStyle(
              color: inkOf(ctx),
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < kids.length; i++)
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              selected: i == active,
              selectedTileColor: kids[i].accent.withValues(alpha: 0.16),
              leading: AvatarView(
                profile: kids[i],
                size: 42,
                color: kids[i].accent,
              ),
              title: Text(
                kids[i].name,
                style: TextStyle(
                  color: inkOf(ctx),
                  fontWeight: FontWeight.w800,
                ),
              ),
              trailing: i == active
                  ? Icon(Icons.check_circle_rounded, color: kids[i].accent)
                  : null,
              onTap: () => Navigator.pop(ctx, i),
            ),
        ],
      ),
    );
    if (picked == null || picked == active || !context.mounted) return;
    HapticFeedback.selectionClick();
    await ref.read(profilesProvider.notifier).setActiveChild(picked);
    if (!context.mounted) return;
    showGameToast(
      context,
      emoji: kids[picked].emoji,
      message: copy.t('أهلاً يا ${kids[picked].name} 👋', 'Hi ${kids[picked].name} 👋'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final kid = ref.watch(profilesProvider.select((p) => p[ProfileId.kid]!));
    final kids = ref.watch(kidProfilesProvider);
    final activeIndex = ref.watch(activeChildIndexProvider);
    final otherKid = kids.length > 1
        ? kids[(activeIndex + 1) % kids.length]
        : null;
    final showGames = ref.watch(
      kidSettingsProvider.select((s) => s.gamesEnabled),
    );
    final videoCount = ref.watch(kidVideosProvider.select((v) => v.length));
    final pet = ref.watch(petProvider);
    final starsToday = ref.watch(
      starsProvider.select((s) => s.todayStars.length),
    );
    final hasVideos = videoCount > 0;
    final todayKey = dateKey(dateOnly(DateTime.now()));
    final todayFoods = lunchFoods(
      ref.watch(lunchDaysProvider.select((d) => d[todayKey] ?? const <String>[])),
    );
    final fridgeArts = ref.watch(kidArtProvider);
    final fridgeDir = ref.watch(kidArtDirProvider).value;

    final lunchTitle = copy.g('علبة النهاردة', 'علبة النهاردة', 'Today’s box');
    final lunchEmpty = copy.g(
      'ماما لسه محضّرتش العلبة',
      'ماما لسه محضّرتش العلبة',
      'Lunch isn’t packed yet',
    );
    final activities = <_Activity>[
      _Activity(
        emoji: '🎬',
        title: copy.kidsPickVideos,
        subtitle: hasVideos
            ? copy.kidsPickVideosReady(videoCount)
            : copy.kidsPickVideosEmpty,
        wash: const Color(0xFFFFD6E6),
        ink: const Color(0xFFD63B78),
        dimmed: !hasVideos,
        onTap: () => _openVideos(context, ref),
      ),
      if (showGames)
        _Activity(
          emoji: '🧩',
          title: copy.kidsPickGames,
          subtitle: copy.kidsPickGamesReady,
          wash: const Color(0xFFE4DEFF),
          ink: const Color(0xFF6554C8),
          onTap: () => _openGames(context, ref),
        ),
      _Activity(
        emoji: '🌙',
        title: copy.t('وقت النوم', 'Bedtime'),
        subtitle: copy.t(
          'قفل الفيديوهات والألعاب',
          'Locks videos & games',
        ),
        wash: const Color(0xFFD9D4F5),
        ink: const Color(0xFF3F3A7A),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            softGameRoute(builder: (_) => const BedtimeStoryScreen()),
          );
        },
      ),
      _Activity(
        emoji: '🎨',
        title: copy.t('لون قصصي', 'Color stories'),
        subtitle: copy.t('براية وألوان', 'Crayons & colors'),
        wash: const Color(0xFFFFE7B8),
        ink: const Color(0xFFE08A12),
        onTap: () => _openColoring(context),
      ),
      _Activity(
        emoji: '💧',
        title: copy.t('تعلّم الوضوء', 'Learn Wudu'),
        subtitle: copy.t(
          'خطوة بخطوة بالصوت واكسب نجمة',
          'Step-by-step with voice & stars',
        ),
        wash: const Color(0xFFD8F3FF),
        ink: const Color(0xFF0284C7),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, wuduScreenRoute());
        },
      ),
      _Activity(
        emoji: '🤲',
        title: copy.t('أذكار وأدعية', 'Daily Duas'),
        subtitle: copy.t(
          'اسمع وردد واكسب أكل لصاحبك',
          'Listen & earn pet treats',
        ),
        wash: const Color(0xFFD8F5EA),
        ink: const Color(0xFF1F7A54),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, duasScreenRoute());
        },
      ),
      _Activity(
        emoji: '☀️',
        title: copy.t('روتين الصباح', 'Morning Routine'),
        subtitle: copy.t('خلّص مهامك واكسب نجوم!', 'Finish jobs & win stars!'),
        wash: const Color(0xFFFFF2C6),
        ink: const Color(0xFFC27800),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            softGameRoute(builder: (_) => const MorningRoutineScreen()),
          );
        },
      ),
      _Activity(
        emoji: '📖',
        title: copy.t('قصتي السحرية', 'My Hero Story'),
        subtitle: copy.t('أنا بطل القصة!', 'I’m the story hero!'),
        wash: const Color(0xFFE3F4FF),
        ink: const Color(0xFF2074B8),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, kidHeroStoryRoute());
        },
      ),
      _Activity(
        emoji: '📸',
        title: copy.t('مستكشف الكاميرا', 'Camera Hunt'),
        subtitle: copy.t('صوّر واكسب نجوم!', 'Snap & win stars!'),
        wash: const Color(0xFFDCF8E8),
        ink: const Color(0xFF1F8750),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, scavengerGameRoute());
        },
      ),
    ];

    final dark = isDarkOf(context);
    return _PinOnExit(
      builder: (leave) => Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? const [
                      Color(0xFF12101A),
                      Color(0xFF181427),
                      Color(0xFF12101A),
                    ]
                  : const [
                      Color(0xFFF4FAFF),
                      Color(0xFFE7F3FF),
                      Color(0xFFF8FBFF),
                    ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: -80,
                left: -60,
                child: _Blob(
                  color: accent.withValues(alpha: dark ? 0.14 : 0.16),
                  size: 230,
                ),
              ),
              Positioned(
                top: 180,
                right: -70,
                child: _Blob(
                  color: dark
                      ? const Color(0x22FF7EB3)
                      : const Color(0x66FFD0E2),
                  size: 190,
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 600;
                      return SingleChildScrollView(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: 840,
                              minHeight: constraints.maxHeight,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                EntranceAnimation(
                                  child: _PickHeader(
                                    accent: accent,
                                    title: copy.kidCornerTitle(kid.name),
                                    subtitle: copy.kidsPickSubtitle,
                                    backLabel: copy.g('ارجعي', 'ارجع', 'Back'),
                                    switchLabel: otherKid == null
                                        ? null
                                        : copy.t(
                                            'بدّل إلى ${otherKid.name}',
                                            'Switch to ${otherKid.name}',
                                          ),
                                    kid: kid,
                                    otherKid: otherKid,
                                    onBack: leave,
                                    onSwitchKid: otherKid == null
                                        ? null
                                        : () => _switchKid(context, ref),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                // Live Virtual Pet & Stars Hero Banner
                                EntranceAnimation(
                                  index: 1,
                                  child: _BuddyHeroBanner(
                                    pet: pet,
                                    starsToday: starsToday,
                                    arabic: copy.isArabic,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      Navigator.push(context, petScreenRoute());
                                    },
                                  ),
                                ),
                                const SizedBox(height: 12),
                                EntranceAnimation(
                                  index: 2,
                                  child: _LunchCard(
                                    title: lunchTitle,
                                    empty: lunchEmpty,
                                    foods: todayFoods,
                                    arabic: copy.isArabic,
                                    countLabel: copy.t(
                                      '${todayFoods.length} أصناف',
                                      '${todayFoods.length} items',
                                    ),
                                    ctaLabel: todayFoods.isEmpty
                                        ? copy.t('حضّرها ✨', 'Pack it ✨')
                                        : copy.t('افتح العلبة', 'Open box'),
                                    onTap: () => _openLunch(context, ref),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Public Showcase: Kid's Fridge Gallery right on Kids Home!
                                EntranceAnimation(
                                  index: 3,
                                  child: _FridgeArtBanner(
                                    kidName: kid.name,
                                    arts: fridgeArts,
                                    dir: fridgeDir,
                                    arabic: copy.isArabic,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      Navigator.push(
                                        context,
                                        kidArtGalleryRoute(fromKids: true),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                wide
                                    ? _WideActivities(activities: activities)
                                    : _StackedActivities(
                                        activities: activities,
                                      ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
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

class _PinOnExit extends ConsumerStatefulWidget {
  const _PinOnExit({required this.builder});

  final Widget Function(VoidCallback leave) builder;

  @override
  ConsumerState<_PinOnExit> createState() => _PinOnExitState();
}

class _PinOnExitState extends ConsumerState<_PinOnExit> {
  var _leaving = false;
  var _asking = false;

  Future<void> _leave() async {
    if (_asking || _leaving) return;
    _asking = true;
    final ok = await requestParentPin(context, ref);
    _asking = false;
    if (!ok || !mounted) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _leaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: widget.builder(_leave),
    );
  }
}

const _cardShadow = [
  BoxShadow(color: Color(0x14243047), blurRadius: 22, offset: Offset(0, 10)),
];

class _Activity {
  const _Activity({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.wash,
    required this.ink,
    required this.onTap,
    this.dimmed = false,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color wash;
  final Color ink;
  final VoidCallback onTap;
  final bool dimmed;
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}

class _PickHeader extends StatelessWidget {
  const _PickHeader({
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.backLabel,
    required this.kid,
    required this.onBack,
    this.otherKid,
    this.switchLabel,
    this.onSwitchKid,
  });

  final Color accent;
  final String title;
  final String subtitle;
  final String backLabel;
  final Profile kid;
  final VoidCallback onBack;
  final Profile? otherKid;
  final String? switchLabel;
  final VoidCallback? onSwitchKid;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Row(
      children: [
        Tooltip(
          message: backLabel,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF231E2E) : Colors.white,
              shape: BoxShape.circle,
              border: dark
                  ? Border.all(color: accent.withValues(alpha: 0.3))
                  : null,
              boxShadow: [
                BoxShadow(
                  color: dark
                      ? const Color(0x40000000)
                      : const Color(0x14243047),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onBack,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(AppIcons.back, color: accent, size: 18),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: inkOf(context),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mutedInkOf(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (otherKid != null && onSwitchKid != null)
          Tooltip(
            message: switchLabel ?? '',
            child: Pressable(
              onTap: onSwitchKid!,
              child: Container(
                padding: const EdgeInsets.fromLTRB(5, 4, 8, 4),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF231E2E) : Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: accent.withValues(alpha: dark ? 0.38 : 0.25),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: dark
                          ? const Color(0x40000000)
                          : const Color(0x16243047),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarView(profile: kid, size: 42, color: accent),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: 18,
                      color: accent,
                    ),
                    const SizedBox(width: 2),
                    Opacity(
                      opacity: 0.72,
                      child: AvatarView(
                        profile: otherKid!,
                        size: 26,
                        color: otherKid!.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          AvatarView(profile: kid, size: 52, color: accent),
      ],
    );
  }
}

class _LunchCard extends StatelessWidget {
  const _LunchCard({
    required this.title,
    required this.empty,
    required this.foods,
    required this.arabic,
    required this.countLabel,
    required this.ctaLabel,
    required this.onTap,
  });

  final String title;
  final String empty;
  final List<PackFood> foods;
  final bool arabic;
  final String countLabel;
  final String ctaLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasFood = foods.isNotEmpty;
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF282028), Color(0xFF1E1924)]
                : const [Color(0xFFFFFBF5), Color(0xFFFFF2E2)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: const Color(0xFFE08A12).withValues(alpha: dark ? 0.35 : 0.25),
            width: 1.5,
          ),
          boxShadow: dark ? softShadowOf(context) : _cardShadow,
        ),
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFFB74D), Color(0xFFE07A22)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x2EE07A22),
                        blurRadius: 12,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text('🥪', style: TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: inkOf(context),
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (hasFood) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE07A22)
                                    .withValues(alpha: dark ? 0.24 : 0.14),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                countLabel,
                                style: TextStyle(
                                  color: dark
                                      ? const Color(0xFFFFB74D)
                                      : const Color(0xFFB5540E),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        hasFood ? ctaLabel : empty,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedInkOf(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const _EnterMark(color: Color(0xFFE07A22)),
              ],
            ),
            if (hasFood) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final food in foods)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: food.corner.well(dark),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: food.corner
                              .ink(dark)
                              .withValues(alpha: 0.24),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CustomPaint(
                            size: const Size(18, 18),
                            painter: PackIconPainter(
                              food,
                              stamp: FoodArt.stamp,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            food.title(arabic),
                            style: TextStyle(
                              color: inkOf(context),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StackedActivities extends StatelessWidget {
  const _StackedActivities({required this.activities});

  final List<_Activity> activities;

  @override
  Widget build(BuildContext context) {
    final featured = activities.first;
    final rest = activities.skip(1).toList();
    return Column(
      children: [
        EntranceAnimation(
          index: 2,
          child: _FeaturedCard(activity: featured, float: true),
        ),
        if (rest.isEmpty) const SizedBox.shrink() else ...[
          const SizedBox(height: 12),
          if (rest.length == 1)
            EntranceAnimation(
              index: 3,
              child: _FeaturedCard(activity: rest.first),
            )
          else if (rest.length == 2)
            SizedBox(
              height: 176,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: EntranceAnimation(
                      index: 3,
                      child: _TileCard(activity: rest[0]),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: EntranceAnimation(
                      index: 4,
                      child: _TileCard(activity: rest[1]),
                    ),
                  ),
                ],
              ),
            )
          else
            _ActivityGrid(activities: rest, startIndex: 3),
        ],
      ],
    );
  }
}

class _WideActivities extends StatelessWidget {
  const _WideActivities({required this.activities});

  final List<_Activity> activities;

  @override
  Widget build(BuildContext context) {
    return _ActivityGrid(
      activities: activities,
      startIndex: 2,
      roomy: true,
      columns: activities.length <= 4 ? activities.length : 3,
      tileHeight: 228,
    );
  }
}

class _ActivityGrid extends StatelessWidget {
  const _ActivityGrid({
    required this.activities,
    required this.startIndex,
    this.roomy = false,
    this.columns = 2,
    this.tileHeight = 176,
  });

  final List<_Activity> activities;
  final int startIndex;
  final bool roomy;
  final int columns;
  final double tileHeight;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = columns.clamp(1, activities.length);
        final tileW = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < activities.length; i++)
              SizedBox(
                width: tileW,
                height: tileHeight,
                child: EntranceAnimation(
                  index: startIndex + i,
                  child: _TileCard(activity: activities[i], roomy: roomy),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.activity, this.float = false});

  final _Activity activity;
  final bool float;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final icon = _EmojiPlate(emoji: activity.emoji, size: 76);
    final softEnd = Color.lerp(activity.wash, Colors.white, 0.42)!;
    final darkStart = Color.lerp(const Color(0xFF1F1A2B), activity.ink, 0.24)!;
    const darkEnd = Color(0xFF1A1624);
    return Pressable(
      onTap: activity.onTap,
      child: Opacity(
        opacity: activity.dimmed ? 0.62 : 1,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark ? [darkStart, darkEnd] : [activity.wash, softEnd],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: dark
                  ? activity.ink.withValues(alpha: 0.34)
                  : Colors.white.withValues(alpha: 0.85),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: dark
                    ? const Color(0x44000000)
                    : activity.ink.withValues(alpha: 0.16),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -24,
                top: -24,
                child: IgnorePointer(
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activity.ink.withValues(alpha: dark ? 0.16 : 0.08),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    float ? FloatingMotion(distance: 4, child: icon) : icon,
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activity.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: inkOf(context),
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            activity.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: mutedInkOf(context),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _EnterMark(color: activity.ink),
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

class _TileCard extends StatelessWidget {
  const _TileCard({required this.activity, this.roomy = false});

  final _Activity activity;
  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final softEnd = Color.lerp(activity.wash, Colors.white, 0.45)!;
    final darkStart = Color.lerp(const Color(0xFF1F1A2B), activity.ink, 0.22)!;
    const darkEnd = Color(0xFF1A1624);
    return Pressable(
      onTap: activity.onTap,
      child: Opacity(
        opacity: activity.dimmed ? 0.62 : 1,
        child: SizedBox.expand(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark ? [darkStart, darkEnd] : [activity.wash, softEnd],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: dark
                    ? activity.ink.withValues(alpha: 0.32)
                    : Colors.white.withValues(alpha: 0.85),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: dark
                      ? const Color(0x40000000)
                      : activity.ink.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Stack(
              children: [
                PositionedDirectional(
                  end: -22,
                  top: -22,
                  child: IgnorePointer(
                    child: Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: activity.ink.withValues(alpha: dark ? 0.16 : 0.08),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 14, 14, roomy ? 18 : 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _EmojiPlate(emoji: activity.emoji, size: roomy ? 64 : 50),
                      const Spacer(),
                      Text(
                        activity.title,
                        maxLines: 2,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: inkOf(context),
                          fontSize: roomy ? 20 : 16,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activity.subtitle,
                        maxLines: 2,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedInkOf(context),
                          fontSize: roomy ? 14 : 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmojiPlate extends StatelessWidget {
  const _EmojiPlate({required this.emoji, required this.size});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dark
            ? const Color(0xFF2B253B)
            : Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(size * 0.32),
        boxShadow: [
          BoxShadow(
            color: dark ? const Color(0x38000000) : const Color(0x10243047),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: EmojiIcon(emoji, size: size * 0.56),
    );
  }
}

class _EnterMark extends StatelessWidget {
  const _EnterMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(
        rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        color: color,
        size: 22,
      ),
    );
  }
}

class _BuddyHeroBanner extends StatelessWidget {
  const _BuddyHeroBanner({
    required this.pet,
    required this.starsToday,
    required this.arabic,
    required this.onTap,
  });

  final PetState pet;
  final int starsToday;
  final bool arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final accent = pet.species.accent();
    final wash = pet.species.wash();
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [
                    Color.lerp(const Color(0xFF211C30), accent, 0.24)!,
                    const Color(0xFF1A1624),
                  ]
                : [wash, Colors.white],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: accent.withValues(alpha: dark ? 0.42 : 0.32),
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: dark
                  ? const Color(0x44000000)
                  : accent.withValues(alpha: 0.18),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            FloatingMotion(
              distance: 4,
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dark ? const Color(0xFF2A2438) : Colors.white,
                  border: Border.all(
                    color: accent.withValues(alpha: dark ? 0.48 : 0.3),
                    width: 2.5,
                  ),
                ),
                alignment: Alignment.center,
                child: PetGlyph(pet: pet, size: 32),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          pet.displayName(arabic: arabic),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: inkOf(context),
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: dark ? 0.24 : 0.16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${pet.species.treatEmoji()} ${pet.treats}',
                          style: TextStyle(
                            color: accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: dark
                              ? const Color(0x33F59E0B)
                              : const Color(0xFFFFF1C9),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '⭐ $starsToday',
                          style: TextStyle(
                            color: dark
                                ? const Color(0xFFFFD166)
                                : const Color(0xFF9C6500),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: pet.stageProgress,
                      minHeight: 7,
                      backgroundColor: accent.withValues(alpha: 0.18),
                      valueColor: AlwaysStoppedAnimation(accent),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${pet.stageTitle(arabic: arabic)} • ${arabic ? 'اضغط عشان تلعب معاه!' : 'Tap to play & feed!'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: mutedInkOf(context),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _EnterMark(color: accent),
          ],
        ),
      ),
    );
  }
}

/// Prominent Fridge Gallery Showcase right on the Kids Home Screen so the child
/// always sees their hung drawings pinned with colorful magnets!
class _FridgeArtBanner extends StatelessWidget {
  const _FridgeArtBanner({
    required this.kidName,
    required this.arts,
    required this.dir,
    required this.arabic,
    required this.onTap,
  });

  final String kidName;
  final List<KidArt> arts;
  final Directory? dir;
  final bool arabic;
  final VoidCallback onTap;

  static const _magnetColors = [
    Color(0xFFFF6F9C),
    Color(0xFFFFB703),
    Color(0xFF4B8FE8),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final accent = const Color(0xFF0EA5E9);
    final preview = arts.take(3).toList();

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF1B2436), Color(0xFF141B29)]
                : const [Color(0xFFFFFFFF), Color(0xFFEAF4FF)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: accent.withValues(alpha: dark ? 0.35 : 0.28),
            width: 2.2,
          ),
          boxShadow: _cardShadow,
        ),
        child: Row(
          children: [
            // Sleek silver fridge door handle bar
            Container(
              width: 6,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? const [Color(0xFF64748B), Color(0xFF334155)]
                      : const [Color(0xFFCBD5E1), Color(0xFF94A3B8)],
                ),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 12),
            // Live magnetic polaroid miniatures of the child's drawings!
            if (preview.isNotEmpty && dir != null)
              SizedBox(
                width: 96,
                height: 62,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    for (var i = 0; i < preview.length; i++)
                      Positioned(
                        left: i * 24.0,
                        top: i == 1 ? 2 : 7,
                        child: Transform.rotate(
                          angle: (i - 1) * 0.11,
                          child: _MiniPolaroid(
                            file: File('${dir!.path}/${preview[i].fileName}'),
                            magnet: _magnetColors[i % _magnetColors.length],
                          ),
                        ),
                      ),
                  ],
                ),
              )
            else
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: const EmojiIcon('🧲', size: 32),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          arabic
                              ? 'تلاجة رسومات $kidName 🖼️'
                              : '$kidName’s Fridge Gallery 🖼️',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: inkOf(context),
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    arts.isEmpty
                        ? (arabic
                              ? 'رسوماتك وتلوينك بتتعلّق هنا بالمغناطيس!'
                              : 'Your drawings hang right here with magnets!')
                        : (arabic
                              ? '${arts.length} رسمة متعلّقة — اضغط عشان تتفرج عليها ✨'
                              : '${arts.length} drawings hung — tap to admire ✨'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: mutedInkOf(context),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _EnterMark(color: accent),
          ],
        ),
      ),
    );
  }
}

class _MiniPolaroid extends StatelessWidget {
  const _MiniPolaroid({required this.file, required this.magnet});

  final File file;
  final Color magnet;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: 44,
          height: 50,
          padding: const EdgeInsets.fromLTRB(3, 3, 3, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x28000000),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Image.file(
              file,
              fit: BoxFit.cover,
              cacheWidth: 120,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xFFF1F5F9),
                child: Center(child: EmojiIcon('🎨', size: 18)),
              ),
            ),
          ),
        ),
        Positioned(
          top: -4,
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: magnet,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}
