import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/cached_image.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/motion.dart';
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
        () async {
          HapticFeedback.lightImpact();
          final q = await pickDownloadQuality(
            context,
            ref: ref,
            youtubeId: video.youtubeId,
            videoTitle: video.title,
          );
          if (q != null) notifier.download(video, quality: q);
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

Future<DownloadQuality?> pickDownloadQuality(
  BuildContext context, {
  WidgetRef? ref,
  String? youtubeId,
  String? videoTitle,
}) {
  return showAppBottomSheet<DownloadQuality>(
    context: context,
    wrapInFrame: true,
    floating: true,
    showDragHandle: true,
    builder: (_) => _QualityPickerSheet(
      youtubeId: youtubeId,
      videoTitle: videoTitle,
      loadSizes: (ref != null && youtubeId != null)
          ? () => ref.read(downloadsProvider.notifier).fetchQualitySizes(youtubeId)
          : null,
    ),
  );
}

class _QualityPickerSheet extends StatefulWidget {
  const _QualityPickerSheet({
    this.youtubeId,
    this.videoTitle,
    this.loadSizes,
  });

  final String? youtubeId;
  final String? videoTitle;
  final Future<Map<DownloadQuality, int>> Function()? loadSizes;

  @override
  State<_QualityPickerSheet> createState() => _QualityPickerSheetState();
}

class _QualityPickerSheetState extends State<_QualityPickerSheet> {
  Map<DownloadQuality, int> _sizes = const {};
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.loadSizes != null) {
      _loading = true;
      widget.loadSizes!().then((sizes) {
        if (!mounted) return;
        setState(() {
          _sizes = sizes;
          _loading = false;
        });
      });
    }
  }

  static Pastel _pastelFor(DownloadQuality q) => switch (q) {
    DownloadQuality.p360 => Pastel.mint,
    DownloadQuality.p480 => Pastel.sky,
    DownloadQuality.p720 => Pastel.butter,
    DownloadQuality.p1080 => Pastel.peach,
  };

  static String _emojiFor(DownloadQuality q) => switch (q) {
    DownloadQuality.p360 => '🪶',
    DownloadQuality.p480 => '📱',
    DownloadQuality.p720 => '✨',
    DownloadQuality.p1080 => '🎬',
  };

  static String _fallbackEstimate(DownloadQuality q, bool ar) => switch (q) {
    DownloadQuality.p360 => ar ? '~ 3 MB / دقيقة' : '~ 3 MB / min',
    DownloadQuality.p480 => ar ? '~ 6 MB / دقيقة' : '~ 6 MB / min',
    DownloadQuality.p720 => ar ? '~ 12 MB / دقيقة' : '~ 12 MB / min',
    DownloadQuality.p1080 => ar ? '~ 24 MB / دقيقة' : '~ 24 MB / min',
  };

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final dark = isDarkOf(context);
    final ar = copy.isArabic;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: tactileDecoration(
                fill: Pastel.sky.resolve(context).fill,
                border: Pastel.sky.resolve(context).borderOf(dark: dark),
                rim: Pastel.sky.resolve(context).rimOf(dark: dark),
                radius: 14,
                borderWidth: 1.4,
                rimHeight: 2.5,
                dark: dark,
              ),
              alignment: Alignment.center,
              child: const EmojiIcon('📥', size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t('اختر جودة التحميل', 'Choose download quality'),
                    style: TextStyle(
                      fontFamily: appFont,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.videoTitle?.trim().isNotEmpty == true
                        ? widget.videoTitle!
                        : copy.t(
                            'اختار الجودة المناسبة لمساحة جهازك',
                            'Pick the quality that fits your storage',
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: appFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: mutedInkOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 2x2 Tactile Pastel Quality Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.28,
          children: [
            for (final q in DownloadQuality.values)
              _QualityTile(
                quality: q,
                pastel: _pastelFor(q),
                emoji: _emojiFor(q),
                recommended: q == DownloadQuality.p720,
                recommendedLabel: copy.t('الأفضل', 'Best'),
                subtitle: ar ? q.arSub.split('·').first.trim() : q.enSub.split('·').first.trim(),
                sizeLabel: _sizes[q] != null
                    ? '~ ${formatBytes(_sizes[q]!)}'
                    : (_loading ? null : _fallbackEstimate(q, ar)),
                loading: _loading && _sizes[q] == null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(context, q);
                },
              ),
          ],
        ),
        const SizedBox(height: 14),

        // Tactile Cancel Button
        AppPopupButton(
          label: copy.cancel,
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}

class _QualityTile extends StatelessWidget {
  const _QualityTile({
    required this.quality,
    required this.pastel,
    required this.emoji,
    required this.recommended,
    required this.recommendedLabel,
    required this.subtitle,
    required this.sizeLabel,
    required this.loading,
    required this.onTap,
  });

  final DownloadQuality quality;
  final Pastel pastel;
  final String emoji;
  final bool recommended;
  final String recommendedLabel;
  final String subtitle;
  final String? sizeLabel;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final tone = pastel.resolve(context);
    final border = tone.borderOf(dark: dark);
    final rim = tone.rimOf(dark: dark);

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: tactileDecoration(
          fill: tone.fill,
          border: border,
          rim: rim,
          radius: 18,
          borderWidth: 1.5,
          rimHeight: 3.5,
          dark: dark,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EmojiIcon(emoji, size: 22),
                const Spacer(),
                if (recommended)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: border, width: 1.1),
                    ),
                    child: Text(
                      recommendedLabel,
                      style: TextStyle(
                        fontFamily: appFont,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: tone.accent,
                      ),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              quality.label,
              style: TextStyle(
                fontFamily: appFont,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: inkOf(context),
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: appFont,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: tone.accent,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: cardColorOf(context).withValues(alpha: dark ? 0.45 : 0.85),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: border.withValues(alpha: 0.7), width: 1),
              ),
              child: loading
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.6,
                            color: tone.accent,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '...',
                          style: TextStyle(
                            fontFamily: appFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: mutedInkOf(context),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      sizeLabel ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: appFont,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Concise red failure reason displayed directly below a video when its download fails.
class DownloadErrorNote extends ConsumerWidget {
  const DownloadErrorNote({super.key, required this.youtubeId});

  final String youtubeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(downloadsProvider.select((s) => s[youtubeId]));
    if (item == null || item.status != DownloadStatus.failed) {
      return const SizedBox.shrink();
    }
    final text = item.error ?? currentAppCopy().downloadFailedDefault;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: dangerColor.withValues(alpha: isDarkOf(context) ? 0.18 : 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: dangerColor.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            const Icon(AppIcons.warning, size: 13, color: dangerColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: dangerColor,
                  height: 1.25,
                ),
              ),
            ),
          ],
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

/// Spinning while waiting/preparing, then smoothly filling with live % once progress arrives.
class _Ring extends StatelessWidget {
  const _Ring({super.key, required this.size, required this.value, this.color = kidColor});

  final double size;
  final double? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = value == null ? 0 : (value!.clamp(0.0, 1.0) * 100).round();
    final indeterminate = value == null || pct <= 0;
    final ringSize = size < 36 ? 36.0 : size;

    return SizedBox.square(
      dimension: ringSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: indeterminate
                ? CircularProgressIndicator(
                    strokeWidth: 2.8,
                    strokeCap: StrokeCap.round,
                    color: value == null ? CupertinoColors.systemGrey2 : color,
                    backgroundColor: color.withValues(alpha: 0.14),
                  )
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: value!.clamp(0.0, 1.0)),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => CircularProgressIndicator(
                      value: v,
                      strokeWidth: 3.0,
                      strokeCap: StrokeCap.round,
                      color: color,
                      backgroundColor: color.withValues(alpha: 0.16),
                    ),
                  ),
          ),
          if (indeterminate)
            Icon(
              AppIcons.stop,
              size: ringSize * 0.36,
              color: value == null ? CupertinoColors.systemGrey : color,
            )
          else
            Text(
              '$pct%',
              style: TextStyle(
                fontFamily: appFont,
                fontSize: ringSize * 0.27,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1,
              ),
            ),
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
