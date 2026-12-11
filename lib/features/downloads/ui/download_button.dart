import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/cached_image.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../kids/data/kid_models.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_copy.dart';
import '../logic/downloads_provider.dart';

/// App Store style download control: arrow, then a filling ring with a stop
/// square, then a check. Each state morphs into the next.
class DownloadButton extends ConsumerWidget {
  const DownloadButton({super.key, required this.video, this.size = 36});

  final KidVideo video;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(downloadsProvider.select((s) => s[video.youtubeId]));
    final notifier = ref.read(downloadsProvider.notifier);
    final accent = ref.watch(kidAccentProvider);
    final copy = currentAppCopy();

    final (Widget child, VoidCallback onTap, String label) = switch (item?.status) {
      null => (
        _Circle(
          key: const ValueKey('idle'),
          size: size,
          color: accent.withValues(alpha: 0.12),
          child: Icon(AppIcons.download, size: size * 0.55, color: accent),
        ),
        () {
          HapticFeedback.lightImpact();
          notifier.download(video);
        },
        copy.downloadForOffline,
      ),
      DownloadStatus.queued => (
        _Ring(key: const ValueKey('queued'), size: size, value: null, color: accent),
        () => notifier.remove(video.youtubeId),
        copy.downloadQueuedCancel,
      ),
      DownloadStatus.downloading => (
        _Ring(key: const ValueKey('downloading'), size: size, value: item!.progress, color: accent),
        () => notifier.remove(video.youtubeId),
        copy.downloadProgressCancel((item.progress * 100).round()),
      ),
      DownloadStatus.done => (
        _Circle(
          key: const ValueKey('done'),
          size: size,
          color: successColor.withValues(alpha: 0.12),
          child: Icon(AppIcons.check, size: size * 0.55, color: successColor),
        ),
        () => _confirmDelete(context, ref, item!),
        copy.downloadDoneDelete,
      ),
      DownloadStatus.failed => (
        _Circle(
          key: const ValueKey('failed'),
          size: size,
          color: dangerColor.withValues(alpha: 0.1),
          child: Icon(AppIcons.retry, size: size * 0.55, color: dangerColor),
        ),
        () {
          HapticFeedback.lightImpact();
          notifier.retry(video.youtubeId);
        },
        copy.downloadFailedRetry(item!.error),
      ),
    };

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: size < 44 ? 44 : size,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, a) => ScaleTransition(
                scale: a,
                child: FadeTransition(opacity: a, child: child),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmDelete(BuildContext context, WidgetRef ref, DownloadItem item) async {
  final copy = currentAppCopy();
  final ok = await showIosConfirm(
    context,
    title: copy.deleteDownloadTitle,
    message: copy.deleteDownloadMessage(formatBytes(item.total)),
    confirm: copy.delete,
    destructive: true,
  );
  if (ok) await ref.read(downloadsProvider.notifier).remove(item.youtubeId);
}

class _Circle extends StatelessWidget {
  const _Circle({super.key, required this.size, required this.child, this.color});

  final double size;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color ?? kidColor.withValues(alpha: 0.12), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// Spinning while waiting in line, filling once bytes arrive.
class _Ring extends StatelessWidget {
  const _Ring({super.key, required this.size, required this.value, this.color = kidColor});

  final double size;
  final double? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: value == null
                ? const CircularProgressIndicator(strokeWidth: 2.5, color: CupertinoColors.systemGrey2)
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: value),
                    duration: const Duration(milliseconds: 250),
                    builder: (_, v, _) => CircularProgressIndicator(
                      value: v,
                      strokeWidth: 2.5,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.15),
                    ),
                  ),
          ),
          Icon(AppIcons.stop, size: size * 0.42, color: value == null ? CupertinoColors.systemGrey : color),
        ],
      ),
    );
  }
}

/// The saved picture when it is on disk, otherwise the online one.
class DownloadThumb extends ConsumerWidget {
  const DownloadThumb({super.key, required this.youtubeId, this.fit = BoxFit.cover});

  final String youtubeId;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dir = ref.watch(downloadsDirProvider).value;
    final file = dir == null ? null : File('${dir.path}/$youtubeId.jpg');
    final fallback = ColoredBox(
      color: pageBgOf(context),
      child: Icon(AppIcons.video, color: CupertinoColors.systemGrey),
    );
    if (file != null && file.existsSync()) {
      return Image.file(
        file,
        fit: fit,
        cacheWidth: 480,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return CachedImage(
      'https://i.ytimg.com/vi/$youtubeId/hqdefault.jpg',
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
