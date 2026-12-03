import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/islamic_story.dart';
import '../logic/story_audio_cache.dart';
import '../logic/story_magazine_cache.dart';
import 'islamic_story_screen.dart';
import 'prophet_family_screen.dart';
import 'prophet_order_quiz_screen.dart';
import 'prophet_pairs_screen.dart';
import 'prophet_places_screen.dart';
import 'prophet_stars_screen.dart';
import 'prophet_who_game_screen.dart';
import 'prophets_path_screen.dart';

void openIslamicStories(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const IslamicStoriesScreen()),
);

class IslamicStoriesScreen extends ConsumerStatefulWidget {
  const IslamicStoriesScreen({super.key});

  @override
  ConsumerState<IslamicStoriesScreen> createState() =>
      _IslamicStoriesScreenState();
}

class _IslamicStoriesScreenState extends ConsumerState<IslamicStoriesScreen> {
  IslamicStoriesCatalog? _catalog;
  Object? _error;
  var _filter = _IslamicFilter.all;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final catalog = await IslamicStoriesCatalog.load();
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  List<IslamicStory> get _visible {
    final catalog = _catalog;
    if (catalog == null) return const [];
    return switch (_filter) {
      _IslamicFilter.all => catalog.stories,
      _IslamicFilter.prophets => catalog.prophets,
      _IslamicFilter.companions => catalog.companions,
    };
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = const Color(0xFF1F6F5B);
    final items = _visible;

    return IosPage(
      title: copy.islamicStoriesTitle,
      subtitle: copy.islamicStoriesSubtitle,
      emoji: '🕌',
      pastel: Pastel.fromAccent(accent),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Pressable(
              onTap: () => openProphetsPath(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1F6F5B), Color(0xFFC4A15A)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: softShadowOf(context),
                ),
                child: Row(
                  children: [
                    const EmojiIcon('🌙', size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.prophetsPathTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            copy.prophetsPathSubtitle,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(AppIcons.forward, color: Colors.white, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.35,
              children: [
                _LearnTile(
                  emoji: '❓',
                  label: copy.t('مين ده؟', 'Who is this?'),
                  onTap: () => openProphetWhoGame(context),
                ),
                _LearnTile(
                  emoji: '🔢',
                  label: copy.t('ترتيب الأنبياء', 'Prophet order'),
                  onTap: () => openProphetOrderQuiz(context),
                ),
                _LearnTile(
                  emoji: '⭐',
                  label: copy.t('نجوم الأنبياء', 'Prophet stars'),
                  onTap: () => openProphetStars(context),
                ),
                _LearnTile(
                  emoji: '📍',
                  label: copy.t('مكان الحكاية', 'Story place'),
                  onTap: () => openProphetPlaces(context),
                ),
                _LearnTile(
                  emoji: '🤝',
                  label: copy.t('صلة القرابة للأنبياء', 'Prophet kinship'),
                  onTap: () => openProphetPairs(context),
                ),
                _LearnTile(
                  emoji: '🌳',
                  label: copy.t('عيلة إبراهيم', 'Ibrahim’s family'),
                  onTap: () => openProphetFamily(context),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final filter in _IslamicFilter.values)
                  PillChip(
                    label: switch (filter) {
                      _IslamicFilter.all => copy.islamicFilterAll,
                      _IslamicFilter.prophets => copy.islamicFilterProphets,
                      _IslamicFilter.companions => copy.islamicFilterCompanions,
                    },
                    selected: _filter == filter,
                    color: accent,
                    onTap: () => setState(() => _filter = filter),
                  ),
              ],
            ),
          ),
        ),
        if (_error != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '$_error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: dangerColor),
              ),
            ),
          )
        else if (_catalog == null)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CupertinoActivityIndicator()),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                final story = item.toBedtimeStory();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Pressable(
                    onTap: () => openIslamicStory(context, item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: cardColorOf(context),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: softShadowOf(context),
                      ),
                      child: Row(
                        children: [
                          _Cover(
                            storyId: item.id,
                            emoji: item.emoji,
                            accent: accent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: inkOf(context),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.isProphet
                                      ? copy.islamicFilterProphets
                                      : copy.islamicFilterCompanions,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: mutedInkOf(context),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FutureBuilder<bool>(
                            future: StoryMagazineCache.hasBundledAssets(
                              item.id,
                            ),
                            builder: (context, snap) {
                              final mag =
                                  (snap.data ?? false) ||
                                  StoryMagazineCache.isReady(story.id);
                              final audio = StoryAudioCache.isReady(
                                story.id,
                                StoryVoiceDialect.egyptian,
                              );
                              if (!mag && !audio) {
                                return Icon(
                                  AppIcons.forward,
                                  color: mutedInkOf(context),
                                  size: 18,
                                );
                              }
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(AppIcons.check, color: accent, size: 18),
                                  const SizedBox(width: 6),
                                  Icon(
                                    AppIcons.forward,
                                    color: mutedInkOf(context),
                                    size: 18,
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

enum _IslamicFilter { all, prophets, companions }

class _LearnTile extends StatelessWidget {
  const _LearnTile({
    required this.emoji,
    required this.label,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(18),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          children: [
            EmojiIcon(emoji, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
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

class _Cover extends StatelessWidget {
  const _Cover({
    required this.storyId,
    required this.emoji,
    required this.accent,
  });

  final String storyId;
  final String emoji;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final asset = 'assets/islamic_stories/magazines/$storyId/000.jpg';
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 52,
        height: 52,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => FutureBuilder<File?>(
            future: StoryMagazineCache.coverFile(storyId),
            builder: (context, snap) {
              final file = snap.data;
              if (file != null) {
                return Image.file(file, fit: BoxFit.cover);
              }
              return ColoredBox(
                color: accent.withValues(alpha: 0.12),
                child: Center(child: EmojiIcon(emoji, size: 26)),
              );
            },
          ),
        ),
      ),
    );
  }
}
