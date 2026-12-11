import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../data/islamic_story.dart';
import '../../logic/prophet_progress.dart';
import '../../logic/story_magazine_cache.dart';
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

const _emerald = Color(0xFF1B6B56);
const _emeraldDeep = Color(0xFF0E4537);
const _gold = Color(0xFFD9A648);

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
    final doneIds = ref.watch(prophetProgressProvider);
    final totalStories = _catalog?.stories.length ?? 0;
    final doneCount = doneIds.length;
    final progress = totalStories == 0
        ? 0.0
        : (doneCount / totalStories).clamp(0.0, 1.0);
    final items = _visible;

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // Emerald & Gold Canopy Header + Prophets Path Journey Card
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                18,
                MediaQuery.paddingOf(context).top + 10,
                18,
                22,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_emeraldDeep, _emerald, Color(0xFF287D64)],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(34),
                ),
              ),
              child: Stack(
                children: [
                  PositionedDirectional(
                    end: -24,
                    top: -18,
                    child: IgnorePointer(
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _gold.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Bar
                      Row(
                        children: [
                          if (Navigator.canPop(context))
                            Pressable(
                              onTap: () => Navigator.maybePop(context),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  AppIcons.back,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: _gold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('⭐', style: TextStyle(fontSize: 14)),
                                const SizedBox(width: 5),
                                Text(
                                  totalStories > 0
                                      ? '$doneCount / $totalStories'
                                      : '$doneCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Title & Progress
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  copy.islamicStoriesTitle,
                                  style: TextStyle(
                                    fontFamily: copy.isArabic
                                        ? 'ArefRuqaa'
                                        : appFont,
                                    fontSize: copy.isArabic ? 32 : 26,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  copy.islamicStoriesSubtitle,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.84),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          const FloatingMotion(
                            distance: 4,
                            child: EmojiIcon('🕌', size: 46),
                          ),
                        ],
                      ),
                      if (totalStories > 0) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.18,
                            ),
                            valueColor: const AlwaysStoppedAnimation(
                              Color(0xFFFFE082),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Integrated Prophets Path Journey Banner
                      Pressable(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          openProphetsPath(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE7BA5C), Color(0xFFC99335)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const EmojiIcon('🌙', size: 24),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      copy.prophetsPathTitle,
                                      style: const TextStyle(
                                        color: Color(0xFF2B1C00),
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      copy.prophetsPathSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF4F3600),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2B1C00),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  copy.t('ابدأ', 'Start'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Compact Horizontal "Play & Learn" Carousel
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  const Text('🎮', style: TextStyle(fontSize: 17)),
                  const SizedBox(width: 6),
                  Text(
                    copy.t('العب واتعلم', 'Play & Learn'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: inkOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 98,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _LearnChipCard(
                    emoji: '❓',
                    color: const Color(0xFFE23B58),
                    label: copy.t('مين ده؟', 'Who is this?'),
                    onTap: () => openProphetWhoGame(context),
                  ),
                  _LearnChipCard(
                    emoji: '🔢',
                    color: const Color(0xFF3A7BD5),
                    label: copy.t('ترتيب الأنبياء', 'Prophet order'),
                    onTap: () => openProphetOrderQuiz(context),
                  ),
                  _LearnChipCard(
                    emoji: '⭐',
                    color: const Color(0xFFD98B00),
                    label: copy.t('نجوم الأنبياء', 'Prophet stars'),
                    onTap: () => openProphetStars(context),
                  ),
                  _LearnChipCard(
                    emoji: '📍',
                    color: const Color(0xFF1F9E89),
                    label: copy.t('مكان الحكاية', 'Story place'),
                    onTap: () => openProphetPlaces(context),
                  ),
                  _LearnChipCard(
                    emoji: '🤝',
                    color: const Color(0xFF7A5AF8),
                    label: copy.t('صلة القرابة', 'Kinship'),
                    onTap: () => openProphetPairs(context),
                  ),
                  _LearnChipCard(
                    emoji: '🌳',
                    color: const Color(0xFF2E9E47),
                    label: copy.t('عيلة إبراهيم', 'Ibrahim’s family'),
                    onTap: () => openProphetFamily(context),
                  ),
                ],
              ),
            ),
          ),

          // Filter Chips + Library Header
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final filter in _IslamicFilter.values)
                          PillChip(
                            label: switch (filter) {
                              _IslamicFilter.all => copy.islamicFilterAll,
                              _IslamicFilter.prophets =>
                                copy.islamicFilterProphets,
                              _IslamicFilter.companions =>
                                copy.islamicFilterCompanions,
                            },
                            selected: _filter == filter,
                            color: _emerald,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _filter = filter);
                            },
                          ),
                      ],
                    ),
                  ),
                  if (_catalog != null)
                    Text(
                      '${items.length}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: mutedInkOf(context),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Illustrated Storybook 2-Column Cover Gallery
          if (_error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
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
                padding: EdgeInsets.all(48),
                child: Center(child: CupertinoActivityIndicator()),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 36),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final item = items[i];
                  final isDone = doneIds.contains(item.id);
                  return _StoryBookCoverCard(
                    item: item,
                    kindLabel: item.isProphet
                        ? copy.islamicFilterProphets
                        : copy.islamicFilterCompanions,
                    isDone: isDone,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      openIslamicStory(context, item);
                    },
                  );
                }, childCount: items.length),
              ),
            ),
        ],
      ),
    );
  }
}

enum _IslamicFilter { all, prophets, companions }

class _LearnChipCard extends StatelessWidget {
  const _LearnChipCard({
    required this.emoji,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final String emoji;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          width: 112,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: dark ? 0.28 : 0.16),
                color.withValues(alpha: dark ? 0.14 : 0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: color.withValues(alpha: dark ? 0.34 : 0.22),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1F1D2B) : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: EmojiIcon(emoji, size: 21),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: inkOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryBookCoverCard extends StatelessWidget {
  const _StoryBookCoverCard({
    required this.item,
    required this.kindLabel,
    required this.isDone,
    required this.onTap,
  });

  final IslamicStory item;
  final String kindLabel;
  final bool isDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final asset = 'assets/islamic_stories/magazines/${item.id}/000.jpg';
    final badgeColor = item.isProphet ? _emerald : _gold;

    return Pressable(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDone
                ? _gold.withValues(alpha: 0.8)
                : badgeColor.withValues(alpha: 0.24),
            width: isDone ? 2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isDarkOf(context) ? 0.32 : 0.12,
              ),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full-bleed cover illustration
            Image.asset(
              asset,
              fit: BoxFit.cover,
              cacheWidth: 480,
              errorBuilder: (context, error, stackTrace) =>
                  FutureBuilder<File?>(
                    future: StoryMagazineCache.coverFile(item.id),
                    builder: (context, snap) {
                      final file = snap.data;
                      if (file != null) {
                        return Image.file(file, fit: BoxFit.cover, cacheWidth: 480);
                      }
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              badgeColor.withValues(alpha: 0.35),
                              badgeColor.withValues(alpha: 0.15),
                            ],
                          ),
                        ),
                        child: Center(child: EmojiIcon(item.emoji, size: 54)),
                      );
                    },
                  ),
            ),

            // Rich bottom gradient scrim for crystal-clear title contrast
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.38, 0.72, 1.0],
                  colors: [
                    Color(0x00000000),
                    Color(0x990D2820),
                    Color(0xEB0A1F19),
                  ],
                ),
              ),
            ),

            // Top badges
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  kindLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (isDone)
              PositionedDirectional(
                top: 10,
                end: 10,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFD54F),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text('⭐', style: TextStyle(fontSize: 15)),
                ),
              ),

            // Title at bottom
            PositionedDirectional(
              start: 12,
              end: 12,
              bottom: 12,
              child: Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                  shadows: [
                    Shadow(
                      color: Color(0x88000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
