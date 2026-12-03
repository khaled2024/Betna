import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../data/kid_models.dart';
import '../logic/kids_providers.dart';
import 'pin_dialog.dart';
import 'video_search_screen.dart';
import 'watch_history_screen.dart';
import '../../../core/ui/cached_image.dart';
import '../../downloads/ui/download_button.dart';
import '../../downloads/ui/downloads_screen.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';

const _limitOptions = [0, 15, 30, 45, 60, 90, 120];
const _breakOptions = [0, 10, 15, 20, 30];
const _nightOptions = [0, 18, 19, 20, 21];

String _limitLabel(AppCopy copy, int m) =>
    m == 0 ? copy.noLimit : copy.minutesShort(m);

String _breakLabel(AppCopy copy, int m) =>
    m == 0 ? copy.breakOff : copy.everyMinutes(m);

String _watchedLabel(AppCopy copy, int seconds) {
  if (seconds < 60) return copy.t('$seconds ث', '${seconds}s');
  if (seconds < 3600) return copy.minutesShort(seconds ~/ 60);
  final h = seconds ~/ 3600;
  final m = seconds % 3600 ~/ 60;
  return copy.t('$h س $m د', '${h}h ${m}m');
}

class ParentPanelScreen extends ConsumerWidget {
  const ParentPanelScreen({super.key});

  Future<void> _pickLimit(BuildContext context, WidgetRef ref) async {
    final copy = ref.read(appCopyProvider);
    final minutes = await showIosActionSheet<int>(
      context,
      title: copy.dailyWatchLimit,
      actions: [
        for (final m in _limitOptions) IosAction(_limitLabel(copy, m), m),
      ],
    );
    if (minutes != null) {
      await ref.read(kidSettingsProvider.notifier).setDailyLimit(minutes);
    }
  }

  Future<void> _pickBreak(BuildContext context, WidgetRef ref) async {
    final copy = ref.read(appCopyProvider);
    final minutes = await showIosActionSheet<int>(
      context,
      title: copy.eyeBreak,
      message: copy.eyeBreakHint,
      actions: [
        for (final m in _breakOptions) IosAction(_breakLabel(copy, m), m),
      ],
    );
    if (minutes != null) {
      await ref.read(kidSettingsProvider.notifier).setBreakEvery(minutes);
    }
  }

  Future<void> _pickNight(BuildContext context, WidgetRef ref) async {
    final copy = ref.read(appCopyProvider);
    final hour = await showIosActionSheet<int>(
      context,
      title: copy.sleepMode,
      message: copy.sleepModeHint,
      actions: [
        for (final h in _nightOptions) IosAction(copy.nightFromHour(h), h),
      ],
    );
    if (hour != null) {
      await ref.read(kidSettingsProvider.notifier).setNightFrom(hour);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videos = ref.watch(kidVideosProvider);
    final settings = ref.watch(kidSettingsProvider);
    final stats = ref.watch(kidStatsProvider);
    final copy = ref.watch(appCopyProvider);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final kidAccent = ref.watch(kidAccentProvider);
    final topWatched =
        [...videos.where((v) => (stats.watchedSeconds[v.youtubeId] ?? 0) >= 30)]
          ..sort(
            (a, b) => stats.watchedSeconds[b.youtubeId]!.compareTo(
              stats.watchedSeconds[a.youtubeId]!,
            ),
          );
    ref.watch(watchUsageProvider);
    final usage = ref.read(watchUsageProvider.notifier);
    final watchedMinutes = usage.todaySeconds ~/ 60;
    final limit = settings.dailyLimitMinutes;

    return IosPage(
      title: copy.kidsVideosTitle(kid.name),
      subtitle: copy.parentPanelSubtitle,
      emoji: '🎬',
      pastel: Pastel.fromAccent(kidAccent),
      trailing: videos.isEmpty
          ? null
          : CircleIconButton(
              icon: AppIcons.trash,
              color: dangerColor,
              label: copy.deleteAllVideos,
              onTap: () async {
                final ok = await showIosConfirm(
                  context,
                  title: copy.deleteAllVideosTitle,
                  message: copy.deleteAllVideosMessage(videos.length),
                  confirm: copy.deleteAll,
                  destructive: true,
                );
                if (ok) await ref.read(kidVideosProvider.notifier).clearAll();
              },
            ),
      floatingActionButton: IosAddButton(
        label: copy.searchAndAdd,
        icon: AppIcons.search,
        colors: gradientFor(kidAccent),
        onPressed: () => Navigator.push(
          context,
          CupertinoPageRoute(builder: (_) => const VideoSearchScreen()),
        ),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: CupertinoListSection.insetGrouped(
            backgroundColor: pageBgOf(context),
            decoration: sectionDecorationOf(context),
            header: IosSectionHeader(copy.timeSection),
            children: [
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.timer,
                  color: CupertinoColors.systemIndigo,
                ),
                title: Text(copy.dailyWatchLimit),
                additionalInfo: Text(_limitLabel(copy, limit)),
                trailing: const CupertinoListTileChevron(),
                onTap: () => _pickLimit(context, ref),
              ),
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.chart,
                  color: CupertinoColors.systemTeal,
                ),
                title: Text(copy.watchedToday),
                subtitle: limit == 0
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(
                              end: (watchedMinutes / limit)
                                  .clamp(0, 1)
                                  .toDouble(),
                            ),
                            duration: const Duration(milliseconds: 500),
                            builder: (_, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 5,
                              backgroundColor: pageBgOf(context),
                              color: kidAccent,
                            ),
                          ),
                        ),
                      ),
                additionalInfo: Text(copy.minutesShort(watchedMinutes)),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: usage.todaySeconds == 0 ? null : usage.reset,
                  child: Text(copy.resetToday),
                ),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: CupertinoListSection.insetGrouped(
            backgroundColor: pageBgOf(context),
            decoration: sectionDecorationOf(context),
            header: IosSectionHeader(copy.playbackSection),
            children: [
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.games,
                  color: CupertinoColors.systemIndigo,
                ),
                title: Text(copy.kidsGamesShowTitle),
                trailing: CupertinoSwitch(
                  value: settings.gamesEnabled,
                  activeTrackColor: successColor,
                  onChanged: ref
                      .read(kidSettingsProvider.notifier)
                      .setGamesEnabled,
                ),
              ),
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.shuffle,
                  color: warningColor,
                ),
                title: Text(copy.shufflePlay),
                trailing: CupertinoSwitch(
                  value: settings.shuffle,
                  activeTrackColor: successColor,
                  onChanged: ref.read(kidSettingsProvider.notifier).setShuffle,
                ),
              ),
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.repeat,
                  color: CupertinoColors.systemPurple,
                ),
                title: Text(copy.repeatSameVideo),
                subtitle: Text(copy.repeatSameVideoSub),
                trailing: CupertinoSwitch(
                  value: settings.repeatVideo,
                  activeTrackColor: successColor,
                  onChanged: ref
                      .read(kidSettingsProvider.notifier)
                      .setRepeatVideo,
                ),
              ),
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.eye,
                  color: successColor,
                ),
                title: Text(copy.eyeBreak),
                additionalInfo: Text(
                  _breakLabel(copy, settings.breakEveryMinutes),
                ),
                trailing: const CupertinoListTileChevron(),
                onTap: () => _pickBreak(context, ref),
              ),
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.moon,
                  color: CupertinoColors.systemIndigo,
                ),
                title: Text(copy.sleepMode),
                additionalInfo: Text(
                  copy.nightFromHour(settings.nightFromHour),
                ),
                trailing: const CupertinoListTileChevron(),
                onTap: () => _pickNight(context, ref),
              ),
              CupertinoListTile.notched(
                leading: IosIconBox(icon: AppIcons.smiley, color: kidAccent),
                title: Text(copy.simpleKidControls),
                subtitle: Text(copy.simpleKidControlsSub),
                trailing: CupertinoSwitch(
                  value: settings.simpleControls,
                  activeTrackColor: successColor,
                  onChanged: ref
                      .read(kidSettingsProvider.notifier)
                      .setSimpleControls,
                ),
              ),
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: AppIcons.lock,
                  color: CupertinoColors.systemGrey,
                ),
                title: Text(copy.momPin),
                trailing: const CupertinoListTileChevron(),
                onTap: () => changeParentPin(context, ref),
              ),
              const DownloadsSummaryTile(),
            ],
          ),
        ),
        if (stats.dailySeconds.isNotEmpty)
          SliverToBoxAdapter(
            child: CupertinoListSection.insetGrouped(
              backgroundColor: pageBgOf(context),
              decoration: sectionDecorationOf(context),
              header: IosSectionHeader(copy.last7Days),
              children: [
                _WeekChart(daily: stats.dailySeconds),
                CupertinoListTile.notched(
                  leading: const IosIconBox(
                    icon: AppIcons.history,
                    color: CupertinoColors.systemBlue,
                  ),
                  title: Text(copy.watchHistory),
                  additionalInfo: Text(copy.byDays),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => Navigator.push(
                    context,
                    CupertinoPageRoute(
                      builder: (_) => const WatchHistoryScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (topWatched.isNotEmpty)
          SliverToBoxAdapter(
            child: CupertinoListSection.insetGrouped(
              backgroundColor: pageBgOf(context),
              decoration: sectionDecorationOf(context),
              header: IosSectionHeader(copy.mostWatched),
              children: [
                for (final v in topWatched.take(5))
                  CupertinoListTile.notched(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: CachedImage(
                        v.thumbnailUrl,
                        width: 40,
                        height: 30,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          AppIcons.video,
                          color: CupertinoColors.systemGrey,
                        ),
                      ),
                    ),
                    title: Text(
                      v.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    additionalInfo: Text(
                      _watchedLabel(copy, stats.watchedSeconds[v.youtubeId]!),
                    ),
                    trailing: stats.favorites.contains(v.youtubeId)
                        ? Icon(AppIcons.heart, color: kidAccent, size: 20)
                        : null,
                  ),
              ],
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(36, 8, 36, 8),
          sliver: SliverToBoxAdapter(
            child: IosSectionHeader(
              videos.isEmpty
                  ? copy.videosSection
                  : copy.videosReorderHint(videos.length),
            ),
          ),
        ),
        if (videos.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '🎬',
              title: copy.listEmpty,
              message: copy.searchYoutube,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverReorderableList(
              itemCount: videos.length,
              onReorderStart: (_) => HapticFeedback.mediumImpact(),
              onReorderItem: ref.read(kidVideosProvider.notifier).reorder,
              itemBuilder: (context, i) => _VideoTile(
                key: ValueKey(videos[i].id),
                index: i,
                video: videos[i],
              ),
            ),
          ),
      ],
    );
  }
}

/// Minutes actually watched on each of the last seven days, today last.
class _WeekChart extends ConsumerWidget {
  const _WeekChart({required this.daily});

  final Map<String, int> daily;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kidAccent = ref.watch(kidAccentProvider);
    final copy = ref.watch(appCopyProvider);
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    final minutes = [for (final d in days) (daily[dateKey(d)] ?? 0) ~/ 60];
    final top = minutes.fold(1, (a, b) => b > a ? b : a);
    final total = minutes.fold(0, (a, b) => a + b);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy.avgMinutesPerDay(total ~/ 7),
            style: TextStyle(color: mutedInkOf(context), fontSize: 13),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 148,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          Text(
                            '${minutes[i]}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: i == 6 ? kidAccent : mutedInkOf(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(end: minutes[i] / top),
                              duration: Duration(milliseconds: 400 + i * 60),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, _) => Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  width: 18,
                                  height: (4 + 88 * v).clamp(4, 92),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    color: i == 6
                                        ? kidAccent
                                        : kidAccent.withValues(alpha: 0.35),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            i == 6
                                ? copy.todayShort
                                : copy.weekdayShort(days[i].weekday),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: mutedInkOf(context),
                            ),
                          ),
                        ],
                      ),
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

class _VideoTile extends ConsumerWidget {
  const _VideoTile({super.key, required this.index, required this.video});

  final int index;
  final KidVideo video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kidAccent = ref.watch(kidAccentProvider);
    final copy = ref.watch(appCopyProvider);
    return ReorderableDelayedDragStartListener(
      index: index,
      child: EntranceAnimation(
        index: index.clamp(0, 8),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Dismissible(
            key: ValueKey('dismiss-${video.id}'),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) => showIosConfirm(
              context,
              title: copy.deleteThisVideo,
              message: video.title,
              confirm: copy.delete,
              destructive: true,
            ),
            onDismissed: (_) =>
                ref.read(kidVideosProvider.notifier).remove(video.id),
            background: Container(
              decoration: BoxDecoration(
                color: dangerColor,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: AlignmentDirectional.centerEnd,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Icon(AppIcons.trash, color: Colors.white),
            ),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: cardColorOf(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: video.isShort ? 64 : 112,
                    height: video.isShort ? 96 : 68,
                    child: CachedImage(
                      video.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: pageBgOf(context),
                        child: Icon(
                          AppIcons.video,
                          color: CupertinoColors.systemGrey,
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
                          video.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: kidAccent.withValues(
                              alpha: video.isShort ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            video.isShort ? copy.reelBadge : copy.videoBadge,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: kidAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  DownloadButton(video: video, size: 32),
                  const Icon(
                    AppIcons.dragHandle,
                    color: CupertinoColors.systemGrey2,
                  ),
                  const SizedBox(width: 14),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
