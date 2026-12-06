import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../../downloads/logic/downloads_provider.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../meals/logic/lunch_days.dart';
import '../../meals/ui/lunch_child_screen.dart';
import '../../settings/logic/app_language_provider.dart';
import '../games/ui/game_toast.dart';
import '../games/ui/games_hub_screen.dart';
import '../games/ui/kids_play_frame.dart';
import '../games/ui/soft_game_route.dart';
import '../logic/kids_providers.dart';
import '../logic/stars_provider.dart';
import 'player/kids_player_screen.dart';
import 'time_up_screen.dart';

/// Calm fork: videos or games, after the kid profile card.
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
    HapticFeedback.selectionClick();
    if (!context.mounted) return;
    await Navigator.push(context, gamesHubRoute());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final settings = ref.watch(kidSettingsProvider);
    final videos = ref.watch(kidVideosProvider);
    final hasVideos = videos.isNotEmpty;
    final showGames = settings.gamesEnabled;
    final todayFoods = lunchFoods(
      ref.watch(lunchDaysProvider)[dateKey(dateOnly(DateTime.now()))] ??
          const [],
    );

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kidsPlaySky, Color(0xFFF8FCFF), kidsPlaySkyDeep],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EntranceAnimation(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(AppIcons.back, color: accent),
                        tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              copy.kidCornerTitle(kid.name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF243047),
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              copy.kidsPickSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF6B6475),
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
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Pressable(
                  onTap: () => openLunchChild(context),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4D8),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: Row(
                      children: [
                        const Text('🍱', style: TextStyle(fontSize: 28)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                copy.g(
                                  'علبة النهاردة',
                                  'علبة النهاردة',
                                  'Today’s box',
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF243047),
                                ),
                              ),
                              Text(
                                todayFoods.isEmpty
                                    ? copy.g(
                                        'ماما لسه محضّرتش العلبة',
                                        'ماما لسه محضّرش العلبة',
                                        'Lunch isn’t packed yet',
                                      )
                                    : todayFoods
                                          .map((food) => food.title(copy.isArabic))
                                          .join(' · '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF6B6475),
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
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 600;
                    final cards = <Widget>[
                      EntranceAnimation(
                        index: 0,
                        child: _PickCard(
                          emoji: '🎬',
                          title: copy.kidsPickVideos,
                          subtitle: hasVideos
                              ? copy.kidsPickVideosReady(videos.length)
                              : copy.kidsPickVideosEmpty,
                          color: const Color(0xFFFFE0EC),
                          banner: const Color(0xFFE45C8A),
                          enabled: true,
                          dimmed: !hasVideos,
                          onTap: () => _openVideos(context, ref),
                        ),
                      ),
                      if (showGames)
                        EntranceAnimation(
                          index: 1,
                          child: _PickCard(
                            emoji: '🧩',
                            title: copy.kidsPickGames,
                            subtitle: copy.kidsPickGamesReady,
                            color: const Color(0xFFE8E4FF),
                            banner: const Color(0xFF7A6AD8),
                            enabled: true,
                            dimmed: false,
                            onTap: () => _openGames(context, ref),
                          ),
                        ),
                    ];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 840),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          child: cards.length == 1
                              ? cards[0]
                              : wide
                              ? Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: cards[0]),
                                    const SizedBox(width: 16),
                                    Expanded(child: cards[1]),
                                  ],
                                )
                              : Column(
                                  children: [
                                    Expanded(child: cards[0]),
                                    const SizedBox(height: 14),
                                    Expanded(child: cards[1]),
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

class _PickCard extends StatelessWidget {
  const _PickCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.banner,
    required this.enabled,
    required this.dimmed,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final Color banner;
  final bool enabled;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: dimmed ? 0.72 : 1,
      child: Pressable(
        onTap: enabled ? onTap : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A2A1E3C),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(29),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: FloatingMotion(
                      distance: 6,
                      child: EmojiIcon(emoji, size: 88),
                    ),
                  ),
                ),
                ColoredBox(
                  color: banner.withValues(alpha: 0.92),
                  child: SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Column(
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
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
