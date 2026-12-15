import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../data/kid_models.dart';
import '../../coloring/ui/kid_art_gallery_screen.dart';
import '../../coloring/logic/kid_art_store.dart';
import '../logic/kids_providers.dart';
import 'parent_videos_library_screen.dart';
import 'pin_dialog.dart';
import 'video_search_screen.dart';
import 'watch_history_screen.dart';
import '../../../core/ui/cached_image.dart';
import '../../downloads/ui/download_button.dart';
import '../../downloads/ui/downloads_screen.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../profiles/ui/avatar_picker_sheet.dart';
import '../../profiles/ui/avatar_view.dart';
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: _ChildSwitcher(
              kids: ref.watch(kidProfilesProvider),
              active: ref.watch(activeChildIndexProvider),
              onSelect: (slot) =>
                  ref.read(profilesProvider.notifier).setActiveChild(slot),
              onAdd: ref.watch(kidProfilesProvider).length < maxKidProfiles
                  ? () => showAddChildSheet(context)
                  : null,
            ),
          ),
        ),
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
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: Icons.fingerprint_rounded,
                  color: Color(0xFF4B8FE8),
                ),
                title: Text(copy.t('فتح القفل بالبصمة', 'Biometric unlock')),
                subtitle: Text(
                  copy.t(
                    'زرار البصمة جنب رقم 0 في شاشة الرقم السري',
                    'Show fingerprint button next to 0 on PIN pad',
                  ),
                ),
                trailing: CupertinoSwitch(
                  value: ref.watch(biometricUnlockProvider),
                  activeTrackColor: successColor,
                  onChanged: ref
                      .read(biometricUnlockProvider.notifier)
                      .setEnabled,
                ),
              ),
              if (ref.watch(kidProfilesProvider).length > 1 && videos.isNotEmpty)
                CupertinoListTile.notched(
                  leading: const IosIconBox(
                    icon: Icons.copy_all_rounded,
                    color: Color(0xFF8B5CF6),
                  ),
                  title: Text(
                    copy.t('نسخ الفيديوهات لطفل تاني', 'Copy videos to another kid'),
                  ),
                  additionalInfo: Text('${videos.length}'),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => _openCopyVideosSheet(context, ref),
                ),
              CupertinoListTile.notched(
                leading: const IosIconBox(
                  icon: Icons.photo_library_rounded,
                  color: Color(0xFF2FA86E),
                ),
                title: Text(copy.t('تلاجة رسومات الطفل 🧲', 'Kid’s Fridge Gallery 🧲')),
                additionalInfo: Text('${ref.watch(kidArtProvider).length}'),
                trailing: const CupertinoListTileChevron(),
                onTap: () => Navigator.push(
                  context,
                  kidArtGalleryRoute(fromKids: false),
                ),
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
                      child: v.thumbnailUrl.isNotEmpty
                          ? CachedImage(
                              v.thumbnailUrl,
                              width: 40,
                              height: 30,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                AppIcons.video,
                                color: CupertinoColors.systemGrey,
                              ),
                            )
                          : Container(
                              width: 40,
                              height: 30,
                              color: v.source.color.withValues(alpha: 0.16),
                              alignment: Alignment.center,
                              child: Text(
                                v.source.emoji,
                                style: const TextStyle(fontSize: 16),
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: IosSectionHeader(
                    videos.isEmpty
                        ? copy.videosSection
                        : copy.t(
                            'الفيديوهات (${videos.length})',
                            'Videos (${videos.length})',
                          ),
                  ),
                ),
                if (videos.isNotEmpty)
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      CupertinoPageRoute(
                        builder: (_) => const ParentVideosLibraryScreen(),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: kidAccent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.search, size: 14, color: kidAccent),
                          const SizedBox(width: 5),
                          Text(
                            copy.t('عرض وبحث الكل', 'Manage All'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: kidAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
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
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverReorderableList(
              itemCount: videos.length > 5 ? 5 : videos.length,
              onReorderStart: (_) => HapticFeedback.mediumImpact(),
              onReorderItem: ref.read(kidVideosProvider.notifier).reorder,
              itemBuilder: (context, i) => _VideoTile(
                key: ValueKey(videos[i].id),
                index: i,
                video: videos[i],
              ),
            ),
          ),
          if (videos.length > 5)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Material(
                  color: cardColorOf(context),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                      context,
                      CupertinoPageRoute(
                        builder: (_) => const ParentVideosLibraryScreen(),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: kidAccent.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('🎬', style: TextStyle(fontSize: 17)),
                          const SizedBox(width: 8),
                          Text(
                            copy.t(
                              'عرض كل الفيديوهات (${videos.length}) · بحث وفلترة وحذف جماعي',
                              'View all ${videos.length} videos · Search, filter & bulk edit',
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: kidAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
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
                    child: video.thumbnailUrl.isNotEmpty
                        ? CachedImage(
                            video.thumbnailUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _LocalThumbFallback(
                              video: video,
                            ),
                          )
                        : _LocalThumbFallback(video: video),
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
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (!video.isYoutube)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: video.source.color.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${video.source.emoji} ${video.source.label(arabic: copy.isArabic)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: video.source.color,
                                  ),
                                ),
                              )
                            else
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
                                  video.isShort
                                      ? copy.reelBadge
                                      : copy.videoBadge,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: kidAccent,
                                  ),
                                ),
                              ),
                            GestureDetector(
                              onTap: () => _pickVideoCategory(context, ref, video),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: video.category.color
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${video.category.emoji} ${video.category.label(arabic: copy.isArabic)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: video.category.color,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (video.isYoutube)
                          DownloadErrorNote(youtubeId: video.youtubeId),
                      ],
                    ),
                  ),
                  if (video.isYoutube)
                    DownloadButton(video: video, size: 32)
                  else if (video.isLocal)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Tooltip(
                        message: copy.t('جاهز أوفلاين', 'Offline ready'),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: successColor.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            AppIcons.check,
                            size: 16,
                            color: successColor,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 8),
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

class _ChildSwitcher extends StatelessWidget {
  const _ChildSwitcher({
    required this.kids,
    required this.active,
    required this.onSelect,
    this.onAdd,
  });

  final List<Profile> kids;
  final int active;
  final ValueChanged<int> onSelect;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final addButton = onAdd == null
        ? null
        : Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: cardColorOf(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: brandOf(context).withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: brandOf(context),
                  size: 26,
                ),
              ),
            ),
          );

    if (kids.length <= 2) {
      return Row(
        children: [
          for (var i = 0; i < kids.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _ChildChip(
                profile: kids[i],
                selected: i == active,
                onTap: () => onSelect(i),
              ),
            ),
          ],
          if (addButton != null) ...[
            const SizedBox(width: 10),
            addButton,
          ],
        ],
      );
    }

    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < kids.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            SizedBox(
              width: 146,
              child: _ChildChip(
                profile: kids[i],
                selected: i == active,
                onTap: () => onSelect(i),
              ),
            ),
          ],
          if (addButton != null) ...[
            const SizedBox(width: 10),
            addButton,
          ],
        ],
      ),
    );
  }
}

class _ChildChip extends StatelessWidget {
  const _ChildChip({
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.16)
                : cardColorOf(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? accent : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              AvatarView(profile: profile, size: 36, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: inkOf(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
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

Future<void> _pickVideoCategory(
  BuildContext context,
  WidgetRef ref,
  KidVideo video,
) async {
  final copy = ref.read(appCopyProvider);
  final picked = await showIosActionSheet<VideoCategory>(
    context,
    title: copy.t('تصنيف الفيديو', 'Video category'),
    actions: [
      for (final cat in VideoCategory.values)
        IosAction('${cat.emoji} ${cat.label(arabic: copy.isArabic)}', cat),
    ],
  );
  if (picked == null || picked == video.category) return;
  HapticFeedback.selectionClick();
  await ref.read(kidVideosProvider.notifier).updateCategory(video.id, picked);
}

Future<void> _openCopyVideosSheet(BuildContext context, WidgetRef ref) async {
  final kids = ref.read(kidProfilesProvider);
  final active = ref.read(activeChildIndexProvider);
  final videos = ref.read(kidVideosProvider);
  if (kids.length < 2 || videos.isEmpty) return;

  final otherSlots = [
    for (var i = 0; i < kids.length; i++)
      if (i != active) i,
  ];
  await showAppBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _CopyVideosSheet(
      otherSlots: otherSlots,
      kids: kids,
      videos: videos,
    ),
  );
}

class _CopyVideosSheet extends ConsumerStatefulWidget {
  const _CopyVideosSheet({
    required this.otherSlots,
    required this.kids,
    required this.videos,
  });

  final List<int> otherSlots;
  final List<Profile> kids;
  final List<KidVideo> videos;

  @override
  ConsumerState<_CopyVideosSheet> createState() => _CopyVideosSheetState();
}

class _CopyVideosSheetState extends ConsumerState<_CopyVideosSheet> {
  late int _targetSlot = widget.otherSlots.first;
  late final Set<String> _selected = {
    for (final v in widget.videos) v.id,
  };

  void _toggleAll() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected.length == widget.videos.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(widget.videos.map((v) => v.id));
      }
    });
  }

  Future<void> _copy() async {
    if (_selected.isEmpty) return;
    final copy = ref.read(appCopyProvider);
    final chosen = [
      for (final v in widget.videos)
        if (_selected.contains(v.id)) v,
    ];
    final added = await ref
        .read(kidVideosProvider.notifier)
        .copyToChild(_targetSlot, chosen);
    if (!mounted) return;
    Navigator.pop(context);
    final targetName = widget.kids[_targetSlot].name;
    showAppToast(
      context,
      added == 0
          ? copy.t(
              'كل الفيديوهات دي موجودة عند $targetName بالفعل ✓',
              'All selected videos are already in $targetName’s list ✓',
            )
          : copy.t(
              'اتنسخ $added فيديو لـ $targetName 🎉',
              'Copied $added videos to $targetName 🎉',
            ),
      icon: AppIcons.checkCircle,
      celebrate: added > 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final allSelected = _selected.length == widget.videos.length;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.78,
      decoration: sheetCardDecorationOf(context, background: pageBgOf(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const AppSheetDragHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    copy.t('نسخ الفيديوهات إلى:', 'Copy videos to:'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: inkOf(context),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _toggleAll,
                  child: Text(
                    allSelected
                        ? copy.t('إلغاء الكل', 'Deselect all')
                        : copy.t('تحديد الكل', 'Select all'),
                    style: TextStyle(color: accent, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final slot in widget.otherSlots)
                  Pressable(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _targetSlot = slot);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _targetSlot == slot
                            ? widget.kids[slot].accent.withValues(alpha: 0.16)
                            : cardColorOf(context),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: _targetSlot == slot
                              ? widget.kids[slot].accent
                              : hairlineOf(context),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AvatarView(
                            profile: widget.kids[slot],
                            size: 24,
                            color: widget.kids[slot].accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.kids[slot].name,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: inkOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: widget.videos.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final v = widget.videos[i];
                final picked = _selected.contains(v.id);
                return Pressable(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (picked) {
                        _selected.remove(v.id);
                      } else {
                        _selected.add(v.id);
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: picked ? accent : hairlineOf(context),
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 68,
                            height: 42,
                            child: CachedImage(v.thumbnailUrl, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                v.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: inkOf(context),
                                ),
                              ),
                              Text(
                                '${v.category.emoji} ${v.category.label(arabic: copy.isArabic)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: v.category.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          picked
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: picked ? accent : mutedInkOf(context),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              MediaQuery.paddingOf(context).bottom + 14,
            ),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: widget.kids[_targetSlot].accent,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _selected.isEmpty ? null : _copy,
              child: Text(
                copy.t(
                  'نسخ ${_selected.length} فيديو إلى ${widget.kids[_targetSlot].name}',
                  'Copy ${_selected.length} videos to ${widget.kids[_targetSlot].name}',
                ),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocalThumbFallback extends StatelessWidget {
  const _LocalThumbFallback({required this.video});

  final KidVideo video;

  @override
  Widget build(BuildContext context) {
    final colors = video.isTiktok
        ? const [Color(0xFF151822), Color(0xFF2D1936)]
        : [
            video.category.color.withValues(alpha: 0.85),
            video.category.color.withValues(alpha: 0.55),
          ];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Text(
          video.isTiktok ? '🎵' : (video.isLocal ? '📱' : '🎬'),
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
