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
        emoji: '🥪',
        title: lunchTitle,
        subtitle: todayFoods.isEmpty
            ? lunchEmpty
            : copy.t('${todayFoods.length} أصناف', '${todayFoods.length} items'),
        wash: const Color(0xFFFDE89E),
        ink: const Color(0xFF7A5708),
        onTap: () => _openLunch(context, ref),
      ),
      _Activity(
        emoji: '🎬',
        title: copy.kidsPickVideos,
        subtitle: hasVideos
            ? copy.kidsPickVideosReady(videoCount)
            : copy.kidsPickVideosEmpty,
        wash: const Color(0xFFF9C8C0),
        ink: const Color(0xFF8E342A),
        dimmed: !hasVideos,
        onTap: () => _openVideos(context, ref),
      ),
      if (showGames)
        _Activity(
          emoji: '🧩',
          title: copy.kidsPickGames,
          subtitle: copy.kidsPickGamesReady,
          wash: const Color(0xFFCBEAD9),
          ink: const Color(0xFF1E5C3E),
          onTap: () => _openGames(context, ref),
        ),
      _Activity(
        emoji: '🎨',
        title: copy.t('لون قصصي', 'Coloring'),
        subtitle: copy.t('براية وألوان', 'Crayons & colors'),
        wash: const Color(0xFFFAD6BD),
        ink: const Color(0xFF8B421D),
        onTap: () => _openColoring(context),
      ),
      _Activity(
        emoji: '💧',
        title: copy.t('الوضوء', 'Wudu'),
        subtitle: copy.t('خطوة بخطوة', 'Step-by-step'),
        wash: const Color(0xFFC7E3FA),
        ink: const Color(0xFF1D5687),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, wuduScreenRoute());
        },
      ),
      _Activity(
        emoji: '🤲',
        title: copy.t('الأذكار', 'Duas'),
        subtitle: copy.t('اسمع وردد', 'Listen & earn'),
        wash: const Color(0xFFF7ECE1),
        ink: const Color(0xFF6B4E33),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, duasScreenRoute());
        },
      ),
      _Activity(
        emoji: '☀️',
        title: copy.t('الصباح', 'Morning'),
        subtitle: copy.t('روتين الصباح', 'Morning jobs'),
        wash: const Color(0xFFFDE89E),
        ink: const Color(0xFF7A5708),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            softGameRoute(builder: (_) => const MorningRoutineScreen()),
          );
        },
      ),
      _Activity(
        emoji: '🌙',
        title: copy.t('وقت النوم', 'Bedtime'),
        subtitle: copy.t('حكاية النوم', 'Bedtime calm'),
        wash: const Color(0xFFE6DFFA),
        ink: const Color(0xFF4D3C82),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            softGameRoute(builder: (_) => const BedtimeStoryScreen()),
          );
        },
      ),
      _Activity(
        emoji: '📖',
        title: copy.t('قصتي', 'My Story'),
        subtitle: copy.t('أنا بطل القصة', 'Hero story'),
        wash: const Color(0xFFC7E3FA),
        ink: const Color(0xFF1D5687),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, kidHeroStoryRoute());
        },
      ),
      _Activity(
        emoji: '📸',
        title: copy.t('الكاميرا', 'Hunt'),
        subtitle: copy.t('مستكشف الكاميرا', 'Snap & win'),
        wash: const Color(0xFFCBEAD9),
        ink: const Color(0xFF1E5C3E),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, scavengerGameRoute());
        },
      ),
    ];

    return _PinOnExit(
      builder: (leave) => Scaffold(
        backgroundColor: pageBgOf(context),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 600;
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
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
                          const SizedBox(height: 16),
                          // Big Sky-Blue Tactile Virtual Pet Hero Card (Direction B)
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
                          const SizedBox(height: 16),
                          // 3-Column Tactile Pastel Play Grid (Direction B)
                          _ActivityGrid(
                            activities: activities,
                            startIndex: 2,
                            columns: wide ? 4 : 3,
                            tileHeight: wide ? 142 : 118,
                          ),
                          const SizedBox(height: 16),
                          EntranceAnimation(
                            index: 4,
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
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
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
  BoxShadow(color: Color(0x0A242329), blurRadius: 14, offset: Offset(0, 4)),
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

class _ActivityGrid extends StatelessWidget {
  const _ActivityGrid({
    required this.activities,
    required this.startIndex,
    this.columns = 2,
    this.tileHeight = 176,
  });

  final List<_Activity> activities;
  final int startIndex;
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
                  child: _TileCard(activity: activities[i]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TileCard extends StatelessWidget {
  const _TileCard({required this.activity});

  final _Activity activity;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final bg = dark
        ? Color.alphaBlend(activity.ink.withValues(alpha: 0.22), cardColorOf(context))
        : activity.wash;
    final border = dark
        ? activity.ink.withValues(alpha: 0.42)
        : Color.lerp(activity.wash, activity.ink, 0.34)!;
    final rim = dark
        ? Color.lerp(const Color(0xFF121016), activity.ink, 0.25)!
        : Color.lerp(activity.wash, activity.ink, 0.48)!;
    return Pressable(
      onTap: activity.onTap,
      child: Opacity(
        opacity: activity.dimmed ? 0.62 : 1,
        child: SizedBox.expand(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: tactileDecoration(
              fill: bg,
              border: border,
              rim: rim,
              radius: 20,
              borderWidth: 1.5,
              rimHeight: 3.5,
              dark: dark,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EmojiIcon(activity.emoji, size: 34),
                  const SizedBox(height: 8),
                  Text(
                    activity.title,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: inkOf(context),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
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
    const skyFill = Color(0xFFC7E3FA);
    const skyInk = Color(0xFF1D5687);
    final fill = dark
        ? Color.alphaBlend(skyInk.withValues(alpha: 0.24), cardColorOf(context))
        : skyFill;
    final border = dark
        ? skyInk.withValues(alpha: 0.45)
        : Color.lerp(skyFill, skyInk, 0.34)!;
    final rim = dark
        ? Color.lerp(const Color(0xFF121016), skyInk, 0.25)!
        : Color.lerp(skyFill, skyInk, 0.48)!;

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: tactileDecoration(
          fill: fill,
          border: border,
          rim: rim,
          radius: 22,
          borderWidth: 1.5,
          rimHeight: 4,
          dark: dark,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  pet.displayName(arabic: arabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: inkOf(context),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: tactileDecoration(
                    fill: const Color(0xFFFDE89E),
                    border: const Color(0xFFD5B658),
                    rim: const Color(0xFFC2A03F),
                    radius: 99,
                    borderWidth: 1.2,
                    rimHeight: 2,
                    dark: dark,
                  ),
                  child: Text(
                    '⭐ $starsToday',
                    style: const TextStyle(
                      color: Color(0xFF7A5708),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FloatingMotion(
              distance: 4,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cardColorOf(context).withValues(alpha: dark ? 0.5 : 0.92),
                  border: Border.all(color: border, width: 1.5),
                ),
                alignment: Alignment.center,
                child: PetGlyph(pet: pet, size: 46),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: tactileDecoration(
                fill: cardColorOf(context),
                border: border,
                rim: rim,
                radius: 14,
                borderWidth: 1.3,
                rimHeight: 2.5,
                dark: dark,
              ),
              child: Text(
                arabic
                    ? 'أكّل صاحبك ${pet.species.treatEmoji()} (${pet.treats})'
                    : 'Feed ${pet.species.treatEmoji()} (${pet.treats})',
                style: TextStyle(
                  color: inkOf(context),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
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
