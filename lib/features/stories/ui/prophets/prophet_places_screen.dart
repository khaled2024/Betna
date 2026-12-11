import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/ios_page.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../data/islamic_story.dart';
import 'islamic_story_screen.dart';

/// Story-place words a child can use to tell the tales apart.
/// Not a geographic map.
const _prophetPlaces = <String, ({String ar, String en})>{
  'islamic_adam': (ar: 'الجنة', en: 'The garden'),
  'islamic_idris': (ar: 'السماء', en: 'The sky'),
  'islamic_nuh': (ar: 'السفينة', en: 'The ark'),
  'islamic_hud': (ar: 'الريح', en: 'The wind'),
  'islamic_salih': (ar: 'الجبل', en: 'The mountain'),
  'islamic_ibrahim': (ar: 'النجوم', en: 'The stars'),
  'islamic_lut': (ar: 'سدوم', en: 'Sodom'),
  'islamic_ismail': (ar: 'مكة', en: 'Makkah'),
  'islamic_ishaq': (ar: 'الشام', en: 'The Levant'),
  'islamic_yaqub': (ar: 'الشام', en: 'The Levant'),
  'islamic_yusuf': (ar: 'مصر', en: 'Egypt'),
  'islamic_ayyub': (ar: 'البيت', en: 'Home'),
  'islamic_dhul_kifl': (ar: 'الصبر', en: 'Patience'),
  'islamic_shuaib': (ar: 'مدين', en: 'Madyan'),
  'islamic_harun': (ar: 'مصر', en: 'Egypt'),
  'islamic_musa': (ar: 'البحر', en: 'The sea'),
  'islamic_dawud': (ar: 'الملك', en: 'The kingdom'),
  'islamic_sulaiman': (ar: 'الملك', en: 'The kingdom'),
  'islamic_ilyas': (ar: 'قومه', en: 'His people'),
  'islamic_alyasa': (ar: 'قومه', en: 'His people'),
  'islamic_yunus': (ar: 'البحر', en: 'The sea'),
  'islamic_zakariyya': (ar: 'المحراب', en: 'The sanctuary'),
  'islamic_yahya': (ar: 'المحراب', en: 'The sanctuary'),
  'islamic_isa': (ar: 'المهد', en: 'The cradle'),
  'islamic_muhammad': (ar: 'مكة', en: 'Makkah'),
};

const _accent = Color(0xFF1F6F5B);

void openProphetPlaces(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const ProphetPlacesScreen()),
);

/// One place word for [id]. Unknown ids return an empty string.
String prophetPlace(String id, {required bool arabic}) {
  final place = _prophetPlaces[id];
  if (place == null) return '';
  return arabic ? place.ar : place.en;
}

class ProphetPlacesScreen extends ConsumerStatefulWidget {
  const ProphetPlacesScreen({super.key});

  @override
  ConsumerState<ProphetPlacesScreen> createState() =>
      _ProphetPlacesScreenState();
}

class _ProphetPlacesScreenState extends ConsumerState<ProphetPlacesScreen> {
  IslamicStoriesCatalog? _catalog;
  Object? _error;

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

  List<IslamicStory> get _stories {
    final catalog = _catalog;
    if (catalog == null) return const [];
    final byId = {for (final story in catalog.prophets) story.id: story};
    return [
      for (final id in _prophetPlaces.keys)
        if (byId[id] != null) byId[id]!,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final stories = _stories;
    final width = MediaQuery.sizeOf(context).width;
    const column = 560.0;
    final side = width > column + 32 ? (width - column) / 2 : 16.0;

    return IosPage(
      title: copy.t('مكان الحكاية', 'Story place'),
      subtitle: copy.t('كلمة واحدة لكل نبي', 'One word for each prophet'),
      emoji: '📍',
      pastel: Pastel.fromAccent(_accent),
      slivers: [
        if (_error != null)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '📖',
              title: copy.t(
                'مش قادرين نفتح الحكايات',
                'The stories did not open',
              ),
              message: copy.t(
                'جرّب تاني بعد شوية',
                'Try again in a little bit',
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
        else if (stories.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '📖',
              title: copy.t('لسه مفيش حكايات', 'No stories yet'),
              message: copy.t(
                'لما الحكايات تيجي هتلاقي كلمة المكان هنا',
                'Each story will show one place word here',
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 4, side, 24),
            sliver: SliverList.separated(
              itemCount: stories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final story = stories[index];
                return _PlaceRow(
                  story: story,
                  place: prophetPlace(story.id, arabic: copy.isArabic),
                  arabic: copy.isArabic,
                  onTap: () => openIslamicStory(context, story),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.story,
    required this.place,
    required this.arabic,
    required this.onTap,
  });

  final IslamicStory story;
  final String place;
  final bool arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gap = arabic ? '، ' : ', ';
    final label = place.isEmpty ? story.title : '$place$gap${story.title}';
    final dark = isDarkOf(context);
    final placeColor = dark
        ? Color.lerp(_accent, Colors.white, 0.55)!
        : _accent;

    return Semantics(
      button: true,
      label: label,
      child: ExcludeSemantics(
        child: Pressable(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: cardDecorationOf(context),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final roomy = constraints.maxWidth >= 480;
                final shown = place.isEmpty ? story.title : place;
                return Row(
                  children: [
                    Container(
                      width: roomy ? 60 : 52,
                      height: roomy ? 60 : 52,
                      decoration: BoxDecoration(
                        color: _accent.withValues(alpha: dark ? 0.28 : 0.12),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: EmojiIcon(story.emoji, size: roomy ? 32 : 28),
                    ),
                    SizedBox(width: roomy ? 16 : 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            shown,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: roomy ? 32 : 26,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                              color: place.isEmpty
                                  ? inkOf(context)
                                  : placeColor,
                            ),
                          ),
                          if (place.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              story.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: roomy ? 16 : 14,
                                height: 1.2,
                                fontWeight: FontWeight.w700,
                                color: mutedInkOf(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
