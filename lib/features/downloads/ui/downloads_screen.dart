import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../kids/logic/kids_providers.dart';
import '../../kids/ui/player/kids_player_screen.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../logic/downloads_provider.dart';
import 'download_button.dart';

/// Everything saved for offline: what is downloading, what failed, and what
/// is ready, with the space it takes.
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(downloadsProvider);
    final videos = ref.watch(kidVideosProvider);
    final copy = ref.watch(appCopyProvider);
    final kidAccent = ref.watch(kidAccentProvider);
    final notifier = ref.read(downloadsProvider.notifier);
    final byId = {for (final v in videos) v.youtubeId: v};

    final sorted = items.values.toList()..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    final active = sorted.where((i) => i.isActive).toList()
      ..sort(
        (a, b) =>
            a.status == b.status ? a.addedAt.compareTo(b.addedAt) : (a.status == DownloadStatus.downloading ? -1 : 1),
      );
    final failed = sorted.where((i) => i.status == DownloadStatus.failed).toList();
    final done = sorted.where((i) => i.isDone).toList();
    final missing = videos
        .where((v) => items[v.youtubeId] == null || items[v.youtubeId]!.status == DownloadStatus.failed)
        .toList();

    return IosPage(
      title: copy.downloadsTitle,
      subtitle: copy.downloadsSubtitle,
      emoji: '📥',
      pastel: Pastel.fromAccent(kidAccent),
      trailing: items.isEmpty
          ? null
          : CircleIconButton(
              icon: AppIcons.trash,
              color: dangerColor,
              label: copy.deleteAll,
              onTap: () async {
                final ok = await showIosConfirm(
                  context,
                  title: copy.deleteAll,
                  message: copy.clearAllDownloadsMessage(formatBytes(notifier.usedBytes)),
                  confirm: copy.deleteAll,
                  destructive: true,
                );
                if (ok) notifier.removeAll();
              },
            ),
      slivers: [
        SliverToBoxAdapter(
          child: _Summary(
            copy: copy,
            accent: kidAccent,
            readyCount: done.length,
            usedBytes: notifier.usedBytes,
            activeCount: active.length,
            missingCount: missing.length,
            downloadAllLabel: copy.downloadAll,
            onDownloadAll: missing.isEmpty
                ? null
                : () async {
                    HapticFeedback.mediumImpact();
                    final q = await pickDownloadQuality(context);
                    if (q != null) notifier.downloadAll(missing, quality: q);
                  },
            onWatch: done.any((i) => byId.containsKey(i.youtubeId))
                ? () => Navigator.push(context, offlinePlayerRoute())
                : null,
          ),
        ),
        if (items.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '📥',
              title: copy.listEmpty,
              message: copy.downloadsSubtitle,
            ),
          ),
        if (active.isNotEmpty)
          _Section(
            title: copy.downloadingNowSection(active.length),
            children: [
              for (final item in active)
                _ActiveTile(copy: copy, item: item, onCancel: () => notifier.remove(item.youtubeId)),
            ],
          ),
        if (failed.isNotEmpty)
          _Section(
            title: copy.downloadsFailedSection,
            action: failed.length > 1
                ? (
                    copy.tryAgain,
                    () {
                      for (final i in failed) {
                        notifier.retry(i.youtubeId);
                      }
                    },
                  )
                : null,
            children: [
              for (final item in failed)
                _FailedTile(
                  copy: copy,
                  item: item,
                  onRetry: () => notifier.retry(item.youtubeId),
                  onRemove: () => notifier.remove(item.youtubeId),
                ),
            ],
          ),
        if (done.isNotEmpty)
          _Section(
            title: copy.readyOfflineSection(done.length),
            children: [
              for (final (i, item) in done.indexed)
                _DoneTile(
                  copy: copy,
                  index: i,
                  item: item,
                  approved: byId.containsKey(item.youtubeId),
                  onPlay: byId.containsKey(item.youtubeId)
                      ? () => Navigator.push(context, offlinePlayerRoute(startId: item.youtubeId))
                      : null,
                  onRemove: () => notifier.remove(item.youtubeId),
                ),
            ],
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.copy,
    required this.accent,
    required this.readyCount,
    required this.usedBytes,
    required this.activeCount,
    required this.missingCount,
    required this.downloadAllLabel,
    required this.onDownloadAll,
    required this.onWatch,
  });

  final AppCopy copy;
  final Color accent;
  final int readyCount;
  final int usedBytes;
  final int activeCount;
  final int missingCount;
  final String downloadAllLabel;
  final VoidCallback? onDownloadAll;
  final VoidCallback? onWatch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: EntranceAnimation(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColorOf(context),
            borderRadius: BorderRadius.circular(22),
            boxShadow: softShadowOf(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      icon: AppIcons.downloads,
                      color: successColor,
                      value: '$readyCount',
                      label: copy.downloadsReady,
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      icon: AppIcons.storage,
                      color: CupertinoColors.systemIndigo,
                      value: usedBytes == 0 ? '0' : formatBytes(usedBytes),
                      label: copy.storageSpace,
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      icon: AppIcons.download,
                      color: accent,
                      value: '$activeCount',
                      label: copy.downloadingStat,
                    ),
                  ),
                ],
              ),
              if (onWatch != null || onDownloadAll != null) const SizedBox(height: 16),
              if (onWatch != null)
                GlowButton(
                  label: copy.watchOffline,
                  icon: AppIcons.play,
                  colors: gradientFor(accent),
                  height: 50,
                  onTap: onWatch,
                ),
              if (onWatch != null && onDownloadAll != null) const SizedBox(height: 10),
              if (onDownloadAll != null)
                GlowButton(
                  label: '$downloadAllLabel ($missingCount)',
                  icon: AppIcons.download,
                  colors: [cardColorOf(context)],
                  foreground: inkOf(context),
                  height: 50,
                  onTap: onDownloadAll,
                ),
              const SizedBox(height: 10),
              Text(
                copy.downloadQualityNote,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, height: 1.5, color: mutedInkOf(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.color, required this.value, required this.label});

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IosIconBox(icon: icon, color: color),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            value,
            key: ValueKey(value),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: inkOf(context)),
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: mutedInkOf(context))),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.action});

  final String title;
  final List<Widget> children;
  final (String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      sliver: SliverList.list(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
            child: Row(
              children: [
                Expanded(child: IosSectionHeader(title)),
                if (action != null)
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 32),
                    onPressed: action!.$2,
                    child: Text(action!.$1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.item, required this.child, this.trailing, this.onTap});

  final DownloadItem item;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          SizedBox(
            width: item.isShort ? 60 : 104,
            height: item.isShort ? 90 : 64,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DownloadThumb(youtubeId: item.youtubeId),
                if (item.isDone && onTap != null)
                  const Center(
                    child: Icon(AppIcons.play, color: Colors.white, size: 28, shadows: [Shadow(blurRadius: 8)]),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: inkOf(context), height: 1.3),
                  ),
                  const SizedBox(height: 6),
                  child,
                ],
              ),
            ),
          ),
          ?trailing,
          const SizedBox(width: 6),
        ],
      ),
    );
    return onTap == null ? card : Pressable(onTap: onTap!, child: card);
  }
}

class _ActiveTile extends StatelessWidget {
  const _ActiveTile({required this.copy, required this.item, required this.onCancel});

  final AppCopy copy;
  final DownloadItem item;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final waiting = item.status == DownloadStatus.queued || item.total == 0;
    return _Card(
      item: item,
      trailing: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: onCancel,
        child: Icon(AppIcons.close, color: CupertinoColors.systemGrey, size: 22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: waiting
                ? LinearProgressIndicator(
                    minHeight: 5,
                    color: CupertinoColors.systemGrey3,
                    backgroundColor: pageBgOf(context),
                  )
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: item.progress),
                    duration: const Duration(milliseconds: 250),
                    builder: (_, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 5,
                      color: kidColor,
                      backgroundColor: pageBgOf(context),
                    ),
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            item.status == DownloadStatus.queued
                ? copy.downloadQueuedShort
                : waiting
                ? copy.downloadPreparing
                : copy.downloadProgressLine(
                    (item.progress * 100).round(),
                    formatBytes(item.received),
                    formatBytes(item.total),
                  ),
            style: TextStyle(fontSize: 12, color: mutedInkOf(context)),
          ),
        ],
      ),
    );
  }
}

class _FailedTile extends StatelessWidget {
  const _FailedTile({required this.copy, required this.item, required this.onRetry, required this.onRemove});

  final AppCopy copy;
  final DownloadItem item;
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return _Card(
      item: item,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: onRemove,
            child: const Icon(AppIcons.close, color: CupertinoColors.systemGrey, size: 22),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: onRetry,
            child: const Icon(AppIcons.retry, color: kidColor, size: 24),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(AppIcons.warning, size: 14, color: dangerColor),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              item.error ?? copy.downloadFailedDefault,
              style: const TextStyle(fontSize: 12, color: dangerColor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneTile extends StatelessWidget {
  const _DoneTile({
    required this.copy,
    required this.index,
    required this.item,
    required this.approved,
    required this.onPlay,
    required this.onRemove,
  });

  final AppCopy copy;
  final int index;
  final DownloadItem item;
  final bool approved;
  final VoidCallback? onPlay;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return EntranceAnimation(
      index: index.clamp(0, 8),
      child: Dismissible(
        key: ValueKey('download-${item.youtubeId}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => showIosConfirm(
          context,
          title: copy.deleteDownloadTitle,
          message: item.title,
          confirm: copy.delete,
          destructive: true,
        ),
        onDismissed: (_) => onRemove(),
        background: Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(color: dangerColor, borderRadius: BorderRadius.circular(16)),
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Icon(AppIcons.trash, color: Colors.white),
        ),
        child: _Card(
          item: item,
          onTap: onPlay,
          trailing: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(AppIcons.checkCircle, color: successColor, size: 22),
          ),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Tag(
                text: item.isShort ? copy.reelBadge : copy.videoBadge,
                color: item.isShort ? kidColor : CupertinoColors.systemBlue,
              ),
              Text(
                [formatBytes(item.total), if (item.quality.isNotEmpty) item.quality].join('  ·  '),
                style: TextStyle(fontSize: 12, color: mutedInkOf(context)),
              ),
              if (!approved) _Tag(text: copy.removedFromList, color: warningColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

/// Small row shown in the parent panel that leads to [DownloadsScreen].
class DownloadsSummaryTile extends ConsumerWidget {
  const DownloadsSummaryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(downloadsProvider);
    final copy = ref.watch(appCopyProvider);
    final ready = items.values.where((i) => i.isDone).length;
    final active = items.values.where((i) => i.isActive).length;
    return CupertinoListTile.notched(
      leading: const IosIconBox(icon: AppIcons.downloads, color: successColor),
      title: Text(copy.downloadsTitle),
      subtitle: Text(copy.downloadsSubtitle),
      additionalInfo: Text(
        active > 0
            ? copy.downloadsActiveCount(active)
            : ready > 0
            ? copy.downloadsReadyCount(ready)
            : '',
      ),
      trailing: const CupertinoListTileChevron(),
      onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const DownloadsScreen())),
    );
  }
}
