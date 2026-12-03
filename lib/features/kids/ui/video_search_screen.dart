import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/cache/thumb_cache.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/cached_image.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../../core/youtube/youtube_link.dart';
import '../../../core/youtube/youtube_search.dart';
import '../../../core/youtube/youtube_sheet.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/kid_models.dart';
import '../logic/kids_providers.dart';

List<String> _quickSearches(bool arabic) => arabic
    ? const ['أغاني أطفال', 'كرتون عربي', 'قصص قبل النوم', 'Baby Shark']
    : const ['Kids songs', 'Cartoons', 'Bedtime stories', 'Baby Shark'];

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

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  ParsedYoutubeLink? get _link => parseYoutubeLink(_query.text);

  Future<void> _search([String? text]) async {
    if (text != null) _query.text = text;
    final q = _query.text.trim();
    if (q.isEmpty || _link != null) return;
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
    await notifier.add(
      KidVideo(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        youtubeId: youtubeId,
        title: title,
        isShort: isShort,
      ),
    );
    setState(() => _addedNow.add(youtubeId));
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

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text == null) return;
    setState(() => _query.text = data!.text!.trim());
    if (_link == null) _search();
  }

  @override
  Widget build(BuildContext context) {
    final added = {for (final v in ref.watch(kidVideosProvider)) v.youtubeId};
    final hasKey = ref.watch(apiKeysProvider).hasYoutube;
    final kidAccent = ref.watch(kidAccentProvider);
    final copy = ref.watch(appCopyProvider);
    final link = _link;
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
            if (link != null)
              SliverToBoxAdapter(
                child: _linkCard(
                  link,
                  added.contains(link.id),
                  kidAccent,
                  copy,
                ),
              )
            else if (_error != null)
              SliverToBoxAdapter(
                child: ApiErrorView(error: _error!, onRetry: _search),
              )
            else if (_results.isEmpty && _loading)
              _skeletonGrid()
            else if (_results.isEmpty)
              SliverToBoxAdapter(child: _intro(kidAccent, copy))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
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
          title: copy.searchYoutube,
          emoji: '🔍',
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: cardDecorationOf(context),
                child: CupertinoTextField(
                  controller: _query,
                  focusNode: _focus,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  onChanged: (_) => setState(() {}),
                  placeholder: copy.g(
                    'اكتبي اسم كرتون أو أغنية، أو الزقي لينك',
                    'اكتب اسم كرتون أو أغنية، أو الزق لينك',
                    'Type a cartoon or song, or paste a link',
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: null,
                  prefix: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 14),
                    child: Icon(AppIcons.search, color: accent),
                  ),
                  suffix: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: _query.text.isEmpty
                        ? _paste
                        : () => setState(_query.clear),
                    child: Icon(
                      _query.text.isEmpty ? AppIcons.paste : AppIcons.clear,
                      color: CupertinoColors.systemGrey,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: hairlineOf(context),
                  borderRadius: BorderRadius.circular(14),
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
                            _search();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _shorts == shorts
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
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
            ],
          ),
        ),
      ],
    );
  }

  Widget _intro(Color accent, AppCopy copy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: FloatingMotion(child: EmojiIcon('🔍', size: 56))),
          const SizedBox(height: 10),
          Text(
            copy.g(
              'دوسي على أي فيديو عشان يتضاف علطول',
              'دوس على أي فيديو عشان يتضاف علطول',
              'Tap any video to add it right away',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            copy.g(
              'البحث آمن للأطفال، ودوسي مطوّل عشان تتفرجي قبل ما تضيفي',
              'البحث آمن للأطفال، ودوس مطوّل عشان تتفرج قبل ما تضيف',
              'Kid-safe search — long-press to preview before adding',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedInkOf(context)),
          ),
          const SizedBox(height: 22),
          Text(
            copy.t('أفكار سريعة', 'Quick ideas'),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: mutedInkOf(context),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in _quickSearches(copy.isArabic))
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8, bottom: 8),
                  child: PillChip(
                    label: q,
                    color: accent,
                    onTap: () => _search(q),
                  ),
                ),
            ],
          ),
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
