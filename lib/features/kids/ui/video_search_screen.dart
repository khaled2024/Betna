import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/cache/thumb_cache.dart';
import '../../../core/media/local_video_import.dart';
import '../../../core/tiktok/tiktok_link.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_popups.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/cached_image.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../../core/youtube/youtube_link.dart';
import '../../../core/youtube/youtube_playlist.dart';
import '../../../core/youtube/youtube_search.dart';
import '../../../core/youtube/youtube_sheet.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/kid_models.dart';
import '../logic/kids_providers.dart';

class _SuggestionGroup {
  const _SuggestionGroup({
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.itemsAr,
    required this.itemsEn,
  });

  final String emoji;
  final String titleAr;
  final String titleEn;
  final List<String> itemsAr;
  final List<String> itemsEn;
}

const _suggestionGroups = <_SuggestionGroup>[
  _SuggestionGroup(
    emoji: '🎬',
    titleAr: 'كرتون وحكايات',
    titleEn: 'Cartoons & Shows',
    itemsAr: [
      'كرتون عربي للأطفال',
      'ماشا والدب عربي',
      'بيبا بيج عربي',
      'بلوي عربي',
      'توم وجيري',
      'عالم سمسم',
    ],
    itemsEn: [
      'Kids cartoons',
      'Bluey episodes',
      'Peppa Pig',
      'Masha and the Bear',
      'Sesame Street',
      'Tom and Jerry',
    ],
  ),
  _SuggestionGroup(
    emoji: '🕌',
    titleAr: 'قرآن وأدعية وقصص أنبياء',
    titleEn: 'Quran & Islamic Kids',
    itemsAr: [
      'قرآن كريم للأطفال معلم',
      'قصص الأنبياء للأطفال',
      'أذكار الأطفال بالصوت',
      'تعليم الوضوء والصلاة للأطفال',
      'سيرة النبي للأطفال',
    ],
    itemsEn: [
      'Quran for kids',
      'Prophet stories for kids',
      'Daily duas for kids',
      'How to pray for kids',
      'Islamic nasheed for kids',
    ],
  ),
  _SuggestionGroup(
    emoji: '🎓',
    titleAr: 'تعليم وحروف وأرقام',
    titleEn: 'Learning & Skills',
    itemsAr: [
      'تعليم الحروف العربية للأطفال',
      'تعليم الأرقام والعد',
      'تعليم الألوان والأشكال',
      'أصوات الحيوانات للأطفال',
      'تعليم الإنجليزية للأطفال',
      'تجارب علمية بسيطة للأطفال',
    ],
    itemsEn: [
      'ABC phonics song',
      'Counting numbers for kids',
      'Colors and shapes',
      'Animal sounds for kids',
      'Fun science for kids',
      'Arabic alphabet for kids',
    ],
  ),
  _SuggestionGroup(
    emoji: '🎵',
    titleAr: 'أناشيد وأغاني وحدوتة النوم',
    titleEn: 'Songs & Bedtime',
    itemsAr: [
      'أناشيد أطفال بدون إيقاع',
      'أغاني أطفال تعليمية',
      'قصص قبل النوم للأطفال',
      'Baby Shark',
      'Cocomelon',
    ],
    itemsEn: [
      'Kids songs',
      'Bedtime stories',
      'Lullabies for kids',
      'Baby Shark',
      'Cocomelon',
    ],
  ),
  _SuggestionGroup(
    emoji: '🎨',
    titleAr: 'رسم وأشغال يدوية',
    titleEn: 'Drawing & Crafts',
    itemsAr: [
      'تعليم الرسم للأطفال خطوة بخطوة',
      'أشغال يدوية سهلة للأطفال',
      'تشكيل بالصلصال للأطفال',
    ],
    itemsEn: [
      'Easy drawing for kids',
      'Simple paper crafts for kids',
      'Playdough ideas for kids',
    ],
  ),
];

class VideoSearchScreen extends ConsumerStatefulWidget {
  const VideoSearchScreen({super.key});

  @override
  ConsumerState<VideoSearchScreen> createState() => _VideoSearchScreenState();
}

class _VideoSearchScreenState extends ConsumerState<VideoSearchScreen> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  var _shorts = false;
  var _results = <YoutubeResult>[];
  String? _nextPage;
  var _loading = false;
  Object? _error;
  final _addedNow = <String>{};
  int _searchId = 0;
  VideoCategory? _selectedCategory;
  var _loadingPlaylist = false;
  var _loadingTiktok = false;
  var _importingGallery = false;

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  ParsedYoutubeLink? get _link => parseYoutubeLink(_query.text);

  String? get _playlistId => parseYoutubePlaylistId(_query.text);

  String? get _tiktokUrl => extractTikTokUrl(_query.text);

  Future<void> _search([String? text]) async {
    if (text != null) _query.text = text;
    final q = _query.text.trim();
    if (q.isEmpty || _link != null || _playlistId != null || _tiktokUrl != null) {
      return;
    }
    _focus.unfocus();
    final id = ++_searchId;
    setState(() {
      _loading = true;
      _error = null;
      _results = [];
      _nextPage = null;
    });
    await _fetch(id, q, null);
  }

  Future<void> _loadMore() async {
    if (_loading || _nextPage == null) return;
    setState(() => _loading = true);
    await _fetch(_searchId, _query.text.trim(), _nextPage);
  }

  Future<void> _fetch(int id, String q, String? pageToken) async {
    try {
      final page = await cachedSearchYoutube(
        apiKey: ref.read(apiKeysProvider).youtubeKey,
        query: q,
        shorts: _shorts,
        pageToken: pageToken,
      );
      if (!mounted || id != _searchId) return;
      warmThumbs([
        for (final result in page.results) ...[
          result.thumbnailUrl,
          if (_shorts) portraitThumbUrl(result.youtubeId),
        ],
      ]);
      final seen = _results.map((r) => r.youtubeId).toSet();
      setState(() {
        _results = [
          ..._results,
          ...page.results.where((r) => seen.add(r.youtubeId)),
        ];
        _nextPage = page.nextPageToken;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || id != _searchId) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _toggle({
    required String youtubeId,
    required String title,
    required bool isShort,
  }) async {
    final notifier = ref.read(kidVideosProvider.notifier);
    final existing = ref
        .read(kidVideosProvider)
        .where((v) => v.youtubeId == youtubeId)
        .firstOrNull;
    if (existing != null) {
      HapticFeedback.selectionClick();
      await notifier.remove(existing.id);
      setState(() => _addedNow.remove(youtubeId));
      return;
    }
    HapticFeedback.mediumImpact();
    final cat = _selectedCategory ??
        VideoCategoryInfo.guess('$title ${_query.text}');
    await notifier.add(
      KidVideo(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        youtubeId: youtubeId,
        title: title,
        isShort: isShort,
        category: cat,
      ),
    );
    setState(() => _addedNow.add(youtubeId));
  }

  Future<void> _importPlaylist(String playlistId) async {
    if (_loadingPlaylist) return;
    _focus.unfocus();
    setState(() => _loadingPlaylist = true);
    try {
      final data = await fetchYoutubePlaylist(playlistId);
      if (!mounted) return;
      setState(() => _loadingPlaylist = false);
      if (data.videos.isEmpty) {
        final copy = ref.read(appCopyProvider);
        showAppToast(
          context,
          copy.t('القائمة فاضية أو مش متاحة', 'Playlist is empty or unavailable'),
          icon: AppIcons.warning,
        );
        return;
      }
      final addedCount = await showAppBottomSheet<int>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => _PlaylistImportSheet(
          playlist: data,
          initialCategory:
              _selectedCategory ?? VideoCategoryInfo.guess(data.title),
        ),
      );
      if (addedCount != null && addedCount > 0 && mounted) {
        final copy = ref.read(appCopyProvider);
        setState(() {
          for (var i = 0; i < addedCount; i++) {
            _addedNow.add('pl_${playlistId}_$i');
          }
          _query.clear();
        });
        showAppToast(
          context,
          copy.t('اتضاف $addedCount فيديو من القائمة 🎬',
              'Added $addedCount videos from playlist 🎬'),
          icon: AppIcons.checkCircle,
          celebrate: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPlaylist = false);
      final copy = ref.read(appCopyProvider);
      showAppToast(
        context,
        copy.t('مقدرناش نفتح القائمة، اتأكد إنها عامة (Public)',
            'Could not load playlist — make sure it is Public'),
        icon: AppIcons.warning,
      );
    }
  }

  Future<void> _addFromLink(ParsedYoutubeLink link) async {
    final count = ref.read(kidVideosProvider).length;
    final copy = ref.read(appCopyProvider);
    await _toggle(
      youtubeId: link.id,
      title: link.isShort
          ? copy.t('ريلز ${count + 1}', 'Reel ${count + 1}')
          : copy.t('فيديو ${count + 1}', 'Video ${count + 1}'),
      isShort: link.isShort,
    );
    _query.clear();
  }

  Future<void> _addFromTikTok(String url) async {
    if (_loadingTiktok) return;
    _focus.unfocus();
    setState(() => _loadingTiktok = true);
    final copy = ref.read(appCopyProvider);
    final count = ref.read(kidVideosProvider).length;
    try {
      final info = await resolveTikTokLink(
        url,
        fallbackTitle: copy.t('ريلز تيك توك ${count + 1}', 'TikTok Reel ${count + 1}'),
      );
      if (!mounted) return;
      setState(() => _loadingTiktok = false);
      if (info == null) {
        showAppToast(
          context,
          copy.t(
            'مقدرناش نقرأ لينك تيك توك ده — جرب تنسخه تاني من زر المشاركة',
            'Could not read this TikTok link — try copying it from Share again',
          ),
          icon: AppIcons.warning,
        );
        return;
      }
      final cat = _selectedCategory ?? VideoCategoryInfo.guess(info.title);
      final added = await ref.read(kidVideosProvider.notifier).add(
        KidVideo(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          youtubeId: info.mediaKey,
          title: info.title,
          isShort: true,
          category: cat,
          source: VideoSource.tiktok,
          customThumbnailUrl: info.thumbnailUrl,
        ),
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      if (added) {
        setState(() {
          _addedNow.add(info.mediaKey);
          _query.clear();
        });
        showAppToast(
          context,
          copy.t('اتضاف ريلز تيك توك بنجاح 🎵', 'TikTok reel added 🎵'),
          icon: AppIcons.checkCircle,
          celebrate: true,
        );
      } else {
        showAppToast(
          context,
          copy.t('الريلز ده موجود بالفعل في القائمة', 'This reel is already in the list'),
          icon: AppIcons.checkCircle,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingTiktok = false);
      showAppToast(
        context,
        copy.t('حصلت مشكلة في تحميل لينك تيك توك', 'Could not load TikTok link'),
        icon: AppIcons.warning,
      );
    }
  }

  Future<void> _importFromGallery() async {
    if (_importingGallery) return;
    _focus.unfocus();
    setState(() => _importingGallery = true);
    final copy = ref.read(appCopyProvider);
    final count = ref.read(kidVideosProvider).length;
    try {
      final imported = await pickAndImportLocalVideo(
        fallbackTitle: copy.t('فيديو من الجهاز ${count + 1}', 'Device Video ${count + 1}'),
      );
      if (!mounted) return;
      setState(() => _importingGallery = false);
      if (imported == null) return;

      final titleCtrl = TextEditingController(text: imported.suggestedTitle);
      var pickedCat = _selectedCategory ??
          VideoCategoryInfo.guess(imported.suggestedTitle);
      final confirmed = await showAppBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
            final accent = ref.read(kidAccentProvider);
            return Container(
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 22),
              decoration: sheetCardDecorationOf(ctx),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppSheetDragHandle(),
                  const SizedBox(height: 14),
                  Text(
                    copy.t('إضافة فيديو من الجهاز 📱', 'Add Video from Device 📱'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: inkOf(ctx),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    copy.t(
                      'هيشتغل أوفلاين من غير نت جوه ركن الأطفال',
                      'Plays completely offline inside the kids corner',
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      color: mutedInkOf(ctx),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CupertinoTextField(
                    controller: titleCtrl,
                    placeholder: copy.t('اسم الفيديو', 'Video title'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: pageBgOf(ctx),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final cat in VideoCategory.values)
                        _CategoryChip(
                          label: '${cat.emoji} ${cat.label(arabic: copy.isArabic)}',
                          selected: pickedCat == cat,
                          color: cat.color,
                          onTap: () => setSheetState(() => pickedCat = cat),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  GlowButton(
                    label: copy.t('حفظ وإضافة للطفل ✨', 'Save & Add ✨'),
                    icon: AppIcons.checkCircle,
                    colors: gradientFor(accent),
                    onTap: () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            );
          },
        ),
      );
      final finalTitle = titleCtrl.text.trim().isEmpty
          ? imported.suggestedTitle
          : titleCtrl.text.trim();
      titleCtrl.dispose();

      if (confirmed != true) {
        await deleteLocalVideoFile(imported.localPath);
        return;
      }

      await ref.read(kidVideosProvider.notifier).add(
        KidVideo(
          id: imported.id,
          youtubeId: imported.mediaKey,
          title: finalTitle,
          isShort: imported.isShort,
          category: pickedCat,
          source: VideoSource.local,
          localPath: imported.localPath,
        ),
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _addedNow.add(imported.mediaKey));
      showAppToast(
        context,
        copy.t('اتضاف الفيديو من الجهاز وهيشتغل أوفلاين 📱✨',
            'Device video added for offline play 📱✨'),
        icon: AppIcons.checkCircle,
        celebrate: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _importingGallery = false);
      showAppToast(
        context,
        copy.t('مقدرناش نستورد الفيديو من المعرض', 'Could not import video from gallery'),
        icon: AppIcons.warning,
      );
    }
  }

  void _clearSearch() {
    _searchId++;
    _focus.unfocus();
    setState(() {
      _query.clear();
      _results = [];
      _nextPage = null;
      _error = null;
      _loading = false;
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text == null) return;
    setState(() => _query.text = data!.text!.trim());
    if (_link == null && _playlistId == null && _tiktokUrl == null) _search();
  }

  @override
  Widget build(BuildContext context) {
    final added = {for (final v in ref.watch(kidVideosProvider)) v.youtubeId};
    final hasKey = ref.watch(apiKeysProvider).hasYoutube;
    final kidAccent = ref.watch(kidAccentProvider);
    final copy = ref.watch(appCopyProvider);
    final link = _link;
    final playlistId = _playlistId;
    final tiktokUrl = _tiktokUrl;
    final doneLabel = copy.g(
      'تمام، ضفتي ${_addedNow.length}',
      'تمام، ضفت ${_addedNow.length}',
      'Done — added ${_addedNow.length}',
    );

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.pixels > n.metrics.maxScrollExtent - 600) _loadMore();
          return false;
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: _header(context, hasKey, kidAccent, copy),
            ),
            if (tiktokUrl != null)
              SliverToBoxAdapter(
                child: _tiktokCard(tiktokUrl, kidAccent, copy),
              ),
            if (playlistId != null)
              SliverToBoxAdapter(
                child: _playlistCard(playlistId, kidAccent, copy),
              ),
            if (link != null)
              SliverToBoxAdapter(
                child: _linkCard(
                  link,
                  added.contains(link.id),
                  kidAccent,
                  copy,
                ),
              )
            else if (playlistId != null || tiktokUrl != null)
              const SliverToBoxAdapter(child: SizedBox.shrink())
            else if (_error != null)
              SliverToBoxAdapter(
                child: ApiErrorView(error: _error!, onRetry: _search),
              )
            else if (_results.isEmpty && _loading)
              _skeletonGrid()
            else if (_results.isEmpty)
              SliverToBoxAdapter(child: _intro(kidAccent, copy))
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Text(
                        copy.t(
                          'نتائج البحث (${_results.length})',
                          'Results (${_results.length})',
                        ),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: mutedInkOf(context),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _clearSearch();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: kidAccent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('✨', style: TextStyle(fontSize: 13)),
                              const SizedBox(width: 4),
                              Text(
                                copy.t('الاقتراحات', 'Suggestions'),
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
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _shorts ? 3 : 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                    childAspectRatio: _shorts ? 0.52 : 0.92,
                  ),
                  itemCount: _results.length,
                  itemBuilder: (context, i) {
                    final r = _results[i];
                    return EntranceAnimation(
                      key: ValueKey(r.youtubeId),
                      index: i % 6,
                      child: _ResultCard(
                        result: r,
                        isShort: _shorts,
                        added: added.contains(r.youtubeId),
                        accent: kidAccent,
                        onToggle: () => _toggle(
                          youtubeId: r.youtubeId,
                          title: r.title,
                          isShort: _shorts,
                        ),
                        onPreview: () => _preview(r),
                      ),
                    );
                  },
                ),
              ),
            ],
            if (_results.isNotEmpty && _loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CupertinoActivityIndicator(),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AnimatedSlide(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        offset: _addedNow.isNotEmpty ? Offset.zero : const Offset(0, 2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GlowButton(
            colors: [kidAccent],
            icon: AppIcons.checkCircle,
            label: doneLabel,
            onTap: () => Navigator.pop(context),
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    bool hasKey,
    Color accent,
    AppCopy copy,
  ) {
    final videosLabel = copy.t('فيديوهات', 'Videos');
    final reelsLabel = copy.t('ريلز', 'Reels');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenHeader(
          title: copy.t('إضافة فيديوهات', 'Add Videos'),
          emoji: '🎬',
          pastel: Pastel.fromAccent(accent),
          subtitle: copy.g(
            'اللي تضيفيه بس هو اللي هيظهر في ركن الأطفال',
            'اللي تضيفه بس هو اللي هيظهر في ركن الأطفال',
            'Only what you add shows in the kids corner',
          ),
          trailing: CircleIconButton(
            label: copy.settingsTitle,
            icon: hasKey ? AppIcons.settings : AppIcons.warning,
            color: hasKey ? inkOf(context) : warningColor,
            onTap: () => openApiSettings(context),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Search / Link bar
              Container(
                decoration: cardDecorationOf(context),
                child: CupertinoTextField(
                  controller: _query,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  onChanged: (text) {
                    if (text.trim().isEmpty &&
                        (_results.isNotEmpty || _error != null)) {
                      _clearSearch();
                    } else {
                      setState(() {});
                    }
                  },
                  placeholder: copy.g(
                    'ابحثي، أو الزقي لينك يوتيوب / تيك توك / Playlist',
                    'ابحث، أو الزق لينك يوتيوب / تيك توك / Playlist',
                    'Search, or paste YouTube / TikTok / Playlist link',
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                  decoration: null,
                  prefix: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 14),
                    child: Icon(AppIcons.search, color: accent),
                  ),
                  suffix: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: _query.text.isEmpty && _results.isEmpty
                        ? _paste
                        : _clearSearch,
                    child: Icon(
                      _query.text.isEmpty && _results.isEmpty
                          ? AppIcons.paste
                          : AppIcons.clear,
                      color: CupertinoColors.systemGrey,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Compact Videos / Reels toggle + Category row
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cardColorOf(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: hairlineOf(context).withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: pageBgOf(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          for (final (shorts, label) in [
                            (false, videosLabel),
                            (true, reelsLabel),
                          ])
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  if (_shorts == shorts) return;
                                  HapticFeedback.selectionClick();
                                  setState(() => _shorts = shorts);
                                  if (_query.text.trim().isNotEmpty) _search();
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _shorts == shorts
                                        ? cardColorOf(context)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9),
                                    boxShadow: _shorts == shorts
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.05,
                                              ),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: _shorts == shorts
                                          ? accent
                                          : mutedInkOf(context),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 32,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _CategoryChip(
                            label: copy.t('✨ تلقائي', '✨ Auto'),
                            selected: _selectedCategory == null,
                            color: accent,
                            onTap: () =>
                                setState(() => _selectedCategory = null),
                          ),
                          for (final cat in VideoCategory.values) ...[
                            const SizedBox(width: 6),
                            _CategoryChip(
                              label:
                                  '${cat.emoji} ${cat.label(arabic: copy.isArabic)}',
                              selected: _selectedCategory == cat,
                              color: cat.color,
                              onTap: () =>
                                  setState(() => _selectedCategory = cat),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tiktokCard(String url, Color accent, AppCopy copy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF151822), Color(0xFF23192D)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: const Color(0xFF25F4EE).withValues(alpha: 0.45),
            width: 1.4,
          ),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF25F4EE), Color(0xFFFE2C55)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: const Text('🎵', style: TextStyle(fontSize: 25)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t('ريلز تيك توك (تشغيل آمن)', 'TikTok Reel (Safe Embed)'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    copy.t(
                      'هيشتغل جوه التطبيق من غير كومنتات ولا فيديوهات عشوائية',
                      'Plays locked inside the app with no comments or random feed',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFE2C55),
                foregroundColor: Colors.white,
              ),
              onPressed: _loadingTiktok ? null : () => _addFromTikTok(url),
              child: _loadingTiktok
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(copy.t('إضافة', 'Add')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playlistCard(String playlistId, Color accent, AppCopy copy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.5),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: const Text('📋', style: TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t('قائمة تشغيل يوتيوب (Playlist)', 'YouTube Playlist'),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    copy.t(
                      'استورد الفيديوهات واختار اللي يعجبك منها بضغطة',
                      'Fetch videos and pick which ones to add',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: mutedInkOf(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: accent),
              onPressed:
                  _loadingPlaylist ? null : () => _importPlaylist(playlistId),
              child: _loadingPlaylist
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(copy.t('استيراد', 'Import')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intro(Color accent, AppCopy copy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Organized Quick-Add cards (Device Gallery & TikTok Link)
          Row(
            children: [
              Expanded(
                child: _QuickAddCard(
                  emoji: '📱',
                  title: copy.t('من المعرض', 'From Gallery'),
                  subtitle: copy.t('يشتغل أوفلاين', 'Offline play'),
                  color: const Color(0xFF0D9488),
                  loading: _importingGallery,
                  onTap: _importingGallery ? null : _importFromGallery,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickAddCard(
                  emoji: '🎵',
                  title: copy.t('لينك تيك توك', 'TikTok Link'),
                  subtitle: copy.t('لزق رابط ريلز', 'Paste reel URL'),
                  color: const Color(0xFF1F2430),
                  onTap: _paste,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Text('✨', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  copy.t('اقتراحات جاهزة للبحث', 'Quick Suggestions'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: inkOf(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final group in _suggestionGroups) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: BoxDecoration(
                color: cardColorOf(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: hairlineOf(context).withValues(alpha: 0.7),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(group.emoji, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        copy.t(group.titleAr, group.titleEn),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: inkOf(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final q
                          in copy.isArabic ? group.itemsAr : group.itemsEn)
                        PillChip(
                          label: q,
                          color: accent,
                          onTap: () => _search(q),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _skeletonGrid() {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _shorts ? 3 : 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 12,
          childAspectRatio: _shorts ? 0.52 : 0.92,
        ),
        itemCount: 6,
        itemBuilder: (_, _) => const Shimmer(radius: 18),
      ),
    );
  }

  Widget _linkCard(
    ParsedYoutubeLink link,
    bool isAdded,
    Color accent,
    AppCopy copy,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _ResultCard(
        result: YoutubeResult(
          youtubeId: link.id,
          title: link.isShort
              ? copy.t('ريلز من اللينك', 'Reel from link')
              : copy.t('فيديو من اللينك', 'Video from link'),
          channel: copy.g('دوسي عشان تضيفيه', 'دوس عشان تضيفه', 'Tap to add'),
          thumbnailUrl: 'https://i.ytimg.com/vi/${link.id}/hqdefault.jpg',
        ),
        isShort: false,
        added: isAdded,
        accent: accent,
        onToggle: () => _addFromLink(link),
        onPreview: () => _preview(
          YoutubeResult(
            youtubeId: link.id,
            title: '',
            channel: '',
            thumbnailUrl: '',
          ),
        ),
      ),
    );
  }

  void _preview(YoutubeResult r) =>
      showYoutubeSheet(context, youtubeId: r.youtubeId, title: r.title);
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.isShort,
    required this.added,
    required this.accent,
    required this.onToggle,
    required this.onPreview,
  });

  final YoutubeResult result;
  final bool isShort;
  final bool added;
  final Color accent;
  final VoidCallback onToggle;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onPreview,
      child: Pressable(
        onTap: onToggle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: cardColorOf(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: added ? accent : Colors.transparent,
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: (added ? accent : Colors.black).withValues(
                  alpha: added ? 0.25 : 0.06,
                ),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedImage(
                      result.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: pageBgOf(context),
                        child: Icon(
                          AppIcons.video,
                          color: CupertinoColors.systemGrey,
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: AnimatedScale(
                        scale: added ? 1.1 : 1,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: added
                                ? accent
                                : Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Icon(
                            added ? AppIcons.check : AppIcons.add,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isShort ? 12 : 14,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    if (!isShort) ...[
                      const SizedBox(height: 2),
                      Text(
                        result.channel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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
    return Pressable(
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
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : inkOf(context),
          ),
        ),
      ),
    );
  }
}

class _PlaylistImportSheet extends ConsumerStatefulWidget {
  const _PlaylistImportSheet({
    required this.playlist,
    required this.initialCategory,
  });

  final YoutubePlaylistData playlist;
  final VideoCategory initialCategory;

  @override
  ConsumerState<_PlaylistImportSheet> createState() =>
      _PlaylistImportSheetState();
}

class _PlaylistImportSheetState extends ConsumerState<_PlaylistImportSheet> {
  late VideoCategory _category = widget.initialCategory;
  late final Set<String> _already;
  late final Set<String> _picked;

  @override
  void initState() {
    super.initState();
    _already = {
      for (final v in ref.read(kidVideosProvider)) v.youtubeId,
    };
    _picked = {
      for (final v in widget.playlist.videos)
        if (!_already.contains(v.youtubeId)) v.youtubeId,
    };
  }

  void _toggleAll() {
    HapticFeedback.selectionClick();
    final selectable = [
      for (final v in widget.playlist.videos)
        if (!_already.contains(v.youtubeId)) v.youtubeId,
    ];
    setState(() {
      if (_picked.length == selectable.length) {
        _picked.clear();
      } else {
        _picked
          ..clear()
          ..addAll(selectable);
      }
    });
  }

  Future<void> _confirm() async {
    if (_picked.isEmpty) return;
    HapticFeedback.mediumImpact();
    var seq = DateTime.now().microsecondsSinceEpoch;
    final toAdd = [
      for (final v in widget.playlist.videos)
        if (_picked.contains(v.youtubeId))
          KidVideo(
            id: '${seq++}',
            youtubeId: v.youtubeId,
            title: v.title,
            isShort: v.isLikelyShort,
            category: _category,
          ),
    ];
    final count = await ref.read(kidVideosProvider.notifier).addMany(toAdd);
    if (mounted) Navigator.pop(context, count);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final videos = widget.playlist.videos;
    final selectableCount =
        videos.where((v) => !_already.contains(v.youtubeId)).length;
    final allPicked = selectableCount > 0 && _picked.length == selectableCount;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.82,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.playlist.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: inkOf(context),
                        ),
                      ),
                      Text(
                        copy.t(
                          '${videos.length} فيديو في القائمة',
                          '${videos.length} videos in playlist',
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: selectableCount == 0 ? null : _toggleAll,
                  child: Text(
                    allPicked
                        ? copy.t('إلغاء الكل', 'Deselect all')
                        : copy.t('تحديد الكل', 'Select all'),
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final cat in VideoCategory.values) ...[
                  _CategoryChip(
                    label: '${cat.emoji} ${cat.label(arabic: copy.isArabic)}',
                    selected: _category == cat,
                    color: cat.color,
                    onTap: () => setState(() => _category = cat),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: videos.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final v = videos[i];
                final isAdded = _already.contains(v.youtubeId);
                final selected = _picked.contains(v.youtubeId);
                return Pressable(
                  onTap: isAdded
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (selected) {
                              _picked.remove(v.youtubeId);
                            } else {
                              _picked.add(v.youtubeId);
                            }
                          });
                        },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected
                            ? accent
                            : hairlineOf(context),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 78,
                            height: 48,
                            child: CachedImage(
                              v.thumbnailUrl,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                v.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: inkOf(context),
                                ),
                              ),
                              if (isAdded)
                                Text(
                                  copy.t('مضاف بالفعل ✓', 'Already added ✓'),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: successColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isAdded || selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isAdded
                              ? successColor
                              : selected
                              ? accent
                              : mutedInkOf(context),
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
                backgroundColor: accent,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _picked.isEmpty ? null : _confirm,
              child: Text(
                copy.t(
                  'إضافة ${_picked.length} فيديو',
                  'Add ${_picked.length} videos',
                ),
                style: const TextStyle(
                  fontSize: 16,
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

class _QuickAddCard extends StatelessWidget {
  const _QuickAddCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    this.loading = false,
    this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColorOf(context),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: color,
                        ),
                      )
                    : Text(emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: inkOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: mutedInkOf(context),
                      ),
                    ),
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
