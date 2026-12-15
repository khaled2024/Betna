import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/cached_image.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/ios_page.dart';
import '../../downloads/logic/downloads_provider.dart';
import '../../downloads/ui/download_button.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/kid_models.dart';
import '../logic/kids_providers.dart';
import 'video_search_screen.dart';

/// Full searchable, filterable, multi-select library for managing 100+ videos
/// cleanly without endless scrolling in the main Parent Panel.
class ParentVideosLibraryScreen extends ConsumerStatefulWidget {
  const ParentVideosLibraryScreen({super.key});

  @override
  ConsumerState<ParentVideosLibraryScreen> createState() =>
      _ParentVideosLibraryScreenState();
}

class _ParentVideosLibraryScreenState
    extends ConsumerState<ParentVideosLibraryScreen> {
  final _searchCtrl = TextEditingController();
  VideoCategory? _catFilter;
  VideoSource? _sourceFilter;
  bool _selecting = false;
  final Set<String> _selectedIds = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<KidVideo> _applyFilters(List<KidVideo> all) {
    final q = _searchCtrl.text.trim().toLowerCase();
    return [
      for (final v in all)
        if ((_catFilter == null || v.category == _catFilter) &&
            (_sourceFilter == null || v.source == _sourceFilter) &&
            (q.isEmpty || v.title.toLowerCase().contains(q)))
          v,
    ];
  }

  Future<void> _deleteSelected(AppCopy copy) async {
    if (_selectedIds.isEmpty) return;
    final ok = await showIosConfirm(
      context,
      title: copy.t('حذف الفيديوهات المحددة', 'Delete selected videos'),
      message: copy.t(
        'هيتحذف ${_selectedIds.length} فيديو من القائمة.',
        '${_selectedIds.length} videos will be removed from the list.',
      ),
      confirm: copy.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final count = _selectedIds.length;
    await ref.read(kidVideosProvider.notifier).removeMany({..._selectedIds});
    if (!mounted) return;
    setState(() {
      _selectedIds.clear();
      _selecting = false;
    });
    showAppToast(
      context,
      copy.t('اتحذف $count فيديو', 'Deleted $count videos'),
      icon: AppIcons.checkCircle,
    );
  }

  Future<void> _pickCategory(KidVideo video) async {
    final copy = ref.read(appCopyProvider);
    final chosen = await showIosActionSheet<VideoCategory>(
      context,
      title: copy.t('اختر تصنيف الفيديو', 'Choose video category'),
      message: video.title,
      actions: [
        for (final cat in VideoCategory.values)
          IosAction('${cat.emoji} ${cat.label(arabic: copy.isArabic)}', cat),
      ],
    );
    if (chosen != null) {
      await ref.read(kidVideosProvider.notifier).updateCategory(video.id, chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allVideos = ref.watch(kidVideosProvider);
    final filtered = _applyFilters(allVideos);
    final copy = ref.watch(appCopyProvider);
    final kidAccent = ref.watch(kidAccentProvider);
    final isUnfiltered = _catFilter == null &&
        _sourceFilter == null &&
        _searchCtrl.text.trim().isEmpty;

    final hasTiktok = allVideos.any((v) => v.isTiktok);
    final hasLocal = allVideos.any((v) => v.isLocal);

    return IosPage(
      title: copy.t(
        'مكتبة الفيديوهات (${allVideos.length})',
        'Video Library (${allVideos.length})',
      ),
      subtitle: copy.t(
        'ابحث، فلتر، أو حدّد مجموعة للحذف بسهولة',
        'Search, filter, or bulk-manage videos',
      ),
      emoji: '🎬',
      pastel: Pastel.fromAccent(kidAccent),
      trailing: allVideos.isEmpty
          ? null
          : GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _selecting = !_selecting;
                  _selectedIds.clear();
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: _selecting
                      ? kidAccent.withValues(alpha: 0.16)
                      : cardColorOf(context),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: _selecting
                        ? kidAccent
                        : hairlineOf(context),
                  ),
                ),
                child: Text(
                  _selecting
                      ? copy.t('إلغاء', 'Cancel')
                      : copy.t('تحديد', 'Select'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _selecting ? kidAccent : inkOf(context),
                  ),
                ),
              ),
            ),
      floatingActionButton: _selecting
          ? (_selectedIds.isEmpty
              ? null
              : IosAddButton(
                  label: copy.t(
                    'حذف المحدد (${_selectedIds.length})',
                    'Delete (${_selectedIds.length})',
                  ),
                  icon: AppIcons.trash,
                  colors: const [dangerColor, Color(0xFFDC2626)],
                  onPressed: () => _deleteSelected(copy),
                ))
          : IosAddButton(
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Search bar
                Container(
                  decoration: cardDecorationOf(context),
                  child: CupertinoTextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    placeholder: copy.t(
                      'ابحث في الفيديوهات بالاسم...',
                      'Search videos by title...',
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: null,
                    prefix: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 12),
                      child: Icon(AppIcons.search, color: kidAccent, size: 20),
                    ),
                    suffix: _searchCtrl.text.isEmpty
                        ? null
                        : CupertinoButton(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            onPressed: () => setState(_searchCtrl.clear),
                            child: const Icon(
                              AppIcons.clear,
                              size: 18,
                              color: CupertinoColors.systemGrey,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                // Category & Source filters
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterPill(
                        label: copy.t(
                          '✨ الكل (${allVideos.length})',
                          '✨ All (${allVideos.length})',
                        ),
                        selected: _catFilter == null && _sourceFilter == null,
                        color: kidAccent,
                        onTap: () => setState(() {
                          _catFilter = null;
                          _sourceFilter = null;
                        }),
                      ),
                      for (final cat in VideoCategory.values) ...[
                        const SizedBox(width: 6),
                        _FilterPill(
                          label:
                              '${cat.emoji} ${cat.label(arabic: copy.isArabic)}',
                          selected: _catFilter == cat,
                          color: cat.color,
                          onTap: () => setState(() {
                            _catFilter = _catFilter == cat ? null : cat;
                          }),
                        ),
                      ],
                      if (hasTiktok) ...[
                        const SizedBox(width: 6),
                        _FilterPill(
                          label: copy.t('🎵 تيك توك', '🎵 TikTok'),
                          selected: _sourceFilter == VideoSource.tiktok,
                          color: const Color(0xFF111827),
                          onTap: () => setState(() {
                            _sourceFilter = _sourceFilter == VideoSource.tiktok
                                ? null
                                : VideoSource.tiktok;
                          }),
                        ),
                      ],
                      if (hasLocal) ...[
                        const SizedBox(width: 6),
                        _FilterPill(
                          label: copy.t('📱 من الجهاز', '📱 On Device'),
                          selected: _sourceFilter == VideoSource.local,
                          color: const Color(0xFF0D9488),
                          onTap: () => setState(() {
                            _sourceFilter = _sourceFilter == VideoSource.local
                                ? null
                                : VideoSource.local;
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_selecting && filtered.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        copy.t(
                          'محدد: ${_selectedIds.length} من ${filtered.length}',
                          'Selected: ${_selectedIds.length} of ${filtered.length}',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
                        ),
                      ),
                      const Spacer(),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (_selectedIds.length == filtered.length) {
                              _selectedIds.clear();
                            } else {
                              _selectedIds
                                ..clear()
                                ..addAll(filtered.map((v) => v.id));
                            }
                          });
                        },
                        child: Text(
                          _selectedIds.length == filtered.length
                              ? copy.t('إلغاء الكل', 'Deselect all')
                              : copy.t('تحديد الكل', 'Select all'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: kidAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        if (filtered.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '🔍',
              title: copy.t('مفيش فيديوهات مطابقة', 'No matching videos'),
              message: copy.t(
                'جرّب كلمة تانية أو امسح الفلتر',
                'Try a different search or clear filters',
              ),
            ),
          )
        else if (isUnfiltered && !_selecting)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverReorderableList(
              itemCount: filtered.length,
              onReorderStart: (_) => HapticFeedback.mediumImpact(),
              onReorderItem: ref.read(kidVideosProvider.notifier).reorder,
              itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
                key: ValueKey(filtered[i].id),
                index: i,
                child: _LibraryVideoRow(
                  video: filtered[i],
                  selecting: false,
                  selected: false,
                  showDrag: true,
                  onTapCategory: () => _pickCategory(filtered[i]),
                  onDelete: () =>
                      ref.read(kidVideosProvider.notifier).remove(filtered[i].id),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (context, i) {
                final v = filtered[i];
                final isSelected = _selectedIds.contains(v.id);
                return _LibraryVideoRow(
                  key: ValueKey(v.id),
                  video: v,
                  selecting: _selecting,
                  selected: isSelected,
                  showDrag: false,
                  onToggleSelect: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (isSelected) {
                        _selectedIds.remove(v.id);
                      } else {
                        _selectedIds.add(v.id);
                      }
                    });
                  },
                  onTapCategory: () => _pickCategory(v),
                  onDelete: () =>
                      ref.read(kidVideosProvider.notifier).remove(v.id),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : cardColorOf(context),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? color : hairlineOf(context),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : inkOf(context),
          ),
        ),
      ),
    );
  }
}

class _LibraryVideoRow extends ConsumerWidget {
  const _LibraryVideoRow({
    super.key,
    required this.video,
    required this.selecting,
    required this.selected,
    required this.showDrag,
    required this.onTapCategory,
    required this.onDelete,
    this.onToggleSelect,
  });

  final KidVideo video;
  final bool selecting;
  final bool selected;
  final bool showDrag;
  final VoidCallback onTapCategory;
  final VoidCallback onDelete;
  final VoidCallback? onToggleSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kidAccent = ref.watch(kidAccentProvider);
    final copy = ref.watch(appCopyProvider);
    final dark = isDarkOf(context);
    final dlItem = video.isYoutube
        ? ref.watch(downloadsProvider.select((s) => s[video.youtubeId]))
        : null;

    final card = GestureDetector(
      onTap: selecting ? onToggleSelect : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: tactileDecoration(
          fill: selected
              ? Color.alphaBlend(
                  kidAccent.withValues(alpha: dark ? 0.18 : 0.08),
                  cardColorOf(context),
                )
              : cardColorOf(context),
          border: selected ? kidAccent : hairlineOf(context),
          rim: selected
              ? Color.lerp(kidAccent, Colors.black, 0.2)!
              : (dark ? const Color(0xFF0E0C10) : tactileRim),
          radius: 20,
          borderWidth: 1.5,
          rimHeight: 3,
          dark: dark,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (selecting) ...[
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? kidAccent : mutedInkOf(context),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                ],
                // Inset rounded thumbnail (auto-crops YouTube 4:3 black bars)
                Container(
                  width: video.isShort ? 56 : 92,
                  height: 68,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: hairlineOf(context),
                      width: 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: video.thumbnailUrl.isNotEmpty
                      ? Transform.scale(
                          scale: video.isYoutube && !video.isShort ? 1.34 : 1.0,
                          child: CachedImage(
                            video.thumbnailUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _ThumbFallback(video: video),
                          ),
                        )
                      : _ThumbFallback(video: video),
                ),
                const SizedBox(width: 12),
                // Title + Category & Quality badges
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (!video.isYoutube)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: video.source.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '${video.source.emoji} ${video.source.label(arabic: copy.isArabic)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: video.source.color,
                                ),
                              ),
                            ),
                          GestureDetector(
                            onTap: selecting ? onToggleSelect : onTapCategory,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: video.category.color
                                    .withValues(alpha: dark ? 0.22 : 0.12),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: video.category.color
                                      .withValues(alpha: 0.24),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                '${video.category.emoji} ${video.category.label(arabic: copy.isArabic)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: video.category.color,
                                ),
                              ),
                            ),
                          ),
                          if (dlItem != null && dlItem.isDone)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: successColor.withValues(
                                  alpha: dark ? 0.20 : 0.11,
                                ),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                dlItem.quality.isNotEmpty && dlItem.total > 0
                                    ? '${dlItem.quality} · ${formatBytes(dlItem.total)}'
                                    : formatBytes(dlItem.total),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: successColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // Trailing Download control + drag handle
                if (!selecting) ...[
                  if (video.isYoutube)
                    DownloadButton(video: video, size: 38)
                  else if (video.isLocal)
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: successColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.check,
                        size: 17,
                        color: successColor,
                      ),
                    ),
                  if (showDrag)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 2),
                      child: Icon(
                        AppIcons.dragHandle,
                        color: mutedInkOf(context).withValues(alpha: 0.45),
                        size: 19,
                      ),
                    ),
                ],
              ],
            ),
            if (video.isYoutube)
              DownloadErrorNote(youtubeId: video.youtubeId),
          ],
        ),
      ),
    );

    if (selecting) return card;

    return Dismissible(
      key: ValueKey('lib-dismiss-${video.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => showIosConfirm(
        context,
        title: copy.deleteThisVideo,
        message: video.title,
        confirm: copy.delete,
        destructive: true,
      ),
      onDismissed: (_) => onDelete(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: dangerColor,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(AppIcons.trash, color: Colors.white),
      ),
      child: card,
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback({required this.video});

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
          style: const TextStyle(fontSize: 22),
        ),
      ),
    );
  }
}
