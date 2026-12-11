import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/cached_image.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/ios_page.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/kid_models.dart';
import '../logic/kids_providers.dart';

/// What the kid watched on each of the last two weeks, newest first, so the
/// parent can spot and remove a video she does not like.
class WatchHistoryScreen extends ConsumerWidget {
  const WatchHistoryScreen({super.key});

  String _dayLabel(String key, AppCopy copy) {
    final day = parseDateKey(key);
    final today = dateOnly(DateTime.now());
    if (day == today) return copy.tabToday;
    if (day == addDays(today, -1)) return copy.t('امبارح', 'Yesterday');
    return '${weekdayNames(copy)[day.weekday]} ${shortDate(day)}';
  }

  String _minutes(int seconds, AppCopy copy) => seconds < 60
      ? copy.t('$seconds ث', '${seconds}s')
      : copy.t('${(seconds / 60).round()} د', '${(seconds / 60).round()}m');

  Future<void> _onVideo(
    BuildContext context,
    WidgetRef ref,
    KidVideo video,
  ) async {
    final copy = ref.read(appCopyProvider);
    final remove = await showIosActionSheet<bool>(
      context,
      title: video.title,
      actions: [
        IosAction(
          copy.g(
            'شيليه من فيديوهات ليلوله',
            'شيله من فيديوهات الطفل',
            'Remove from kid videos',
          ),
          true,
          destructive: true,
        ),
      ],
    );
    if (remove != true || !context.mounted) return;
    HapticFeedback.mediumImpact();
    await ref.read(kidVideosProvider.notifier).remove(video.id);
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final copy = ref.read(appCopyProvider);
    final ok = await showIosConfirm(
      context,
      title: copy.g(
        'تمسحي السجل كله؟',
        'تمسح السجل كله؟',
        'Clear all history?',
      ),
      confirm: copy.delete,
      destructive: true,
    );
    if (ok) ref.read(kidStatsProvider.notifier).clearHistory();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(kidStatsProvider.select((s) => s.history));
    final videos = {
      for (final v in ref.watch(kidVideosProvider)) v.youtubeId: v,
    };
    final copy = ref.watch(appCopyProvider);
    final days = history.keys.toList()..sort((a, b) => b.compareTo(a));

    return IosPage(
      title: copy.t('سجل المشاهدة', 'Watch history'),
      subtitle: copy.t(
        'اتفرجت على إيه آخر أسبوعين',
        'What was watched the last two weeks',
      ),
      emoji: '🕘',
      pastel: Pastel.sky,
      trailing: days.isEmpty
          ? null
          : CircleIconButton(
              icon: AppIcons.trash,
              label: copy.g('امسحي السجل', 'امسح السجل', 'Clear history'),
              onTap: () => _clear(context, ref),
            ),
      slivers: [
        if (days.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '🕘',
              title: copy.t('لسه مفيش سجل', 'No history yet'),
              message: copy.t(
                'أول ما ليلوله تتفرج، الفيديوهات هتظهر هنا بالأيام',
                'Once the kid watches, videos show up here by day',
              ),
            ),
          )
        else
          for (final day in days)
            SliverToBoxAdapter(
              child: CupertinoListSection.insetGrouped(
                backgroundColor: pageBgOf(context),
                decoration: sectionDecorationOf(context),
                header: IosSectionHeader(
                  '${_dayLabel(day, copy)} · ${_minutes(history[day]!.values.fold(0, (a, b) => a + b), copy)}',
                ),
                children: [
                  for (final entry in history[day]!.entries.toList().reversed)
                    if (entry.value >= 5)
                      _HistoryTile(
                        youtubeId: entry.key,
                        video: videos[entry.key],
                        watched: _minutes(entry.value, copy),
                        removedLabel: copy.t('فيديو اتشال', 'Removed video'),
                        onTap: videos[entry.key] == null
                            ? null
                            : () => _onVideo(context, ref, videos[entry.key]!),
                      ),
                ],
              ),
            ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.youtubeId,
    required this.video,
    required this.watched,
    required this.removedLabel,
    this.onTap,
  });

  final String youtubeId;
  final KidVideo? video;
  final String watched;
  final String removedLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final removed = video == null;
    return CupertinoListTile.notched(
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: () {
          final thumb = video != null
              ? video!.thumbnailUrl
              : (youtubeId.startsWith('tt_') || youtubeId.startsWith('local_')
                    ? ''
                    : 'https://i.ytimg.com/vi/$youtubeId/mqdefault.jpg');
          if (thumb.isEmpty) {
            return Container(
              width: 40,
              height: 30,
              color: (video?.source.color ?? CupertinoColors.systemGrey)
                  .withValues(alpha: 0.16),
              alignment: Alignment.center,
              child: Text(
                video?.source.emoji ?? '🎬',
                style: const TextStyle(fontSize: 15),
              ),
            );
          }
          return CachedImage(
            thumb,
            width: 40,
            height: 30,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const Icon(AppIcons.video, color: CupertinoColors.systemGrey),
          );
        }(),
      ),
      title: Text(
        video?.title ?? removedLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: removed ? mutedInkOf(context) : inkOf(context)),
      ),
      additionalInfo: Text(watched),
      trailing: removed ? null : const CupertinoListTileChevron(),
    );
  }
}
