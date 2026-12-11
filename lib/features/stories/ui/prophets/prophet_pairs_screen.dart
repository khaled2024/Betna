import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/ios_page.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../data/islamic_story.dart';
import 'islamic_story_screen.dart';

const _accent = Color(0xFF1F6F5B);
const _gold = Color(0xFFC4A15A);

/// Inner row width where the link still fits between two big cards.
/// Narrower than this, including a 320-wide phone, the link sits underneath.
const _betweenMinWidth = 400.0;

/// Opens the four prophet pairs. The first person in each pair is on the
/// start side. Tapping a card opens that story with its full title.
void openProphetPairs(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute<void>(builder: (_) => const _ProphetPairsScreen()),
);

/// Harun is the older brother. Sulaiman and Yahya are sons.
/// Ismail is the older of Ibrahim's two sons.
const _pairSpecs = <_PairSpec>[
  _PairSpec(
    startId: 'islamic_harun',
    endId: 'islamic_musa',
    relationAr: 'الأخ الكبير',
    relationEn: 'The older brother',
  ),
  _PairSpec(
    startId: 'islamic_dawud',
    endId: 'islamic_sulaiman',
    relationAr: 'ابنه',
    relationEn: 'His son',
  ),
  _PairSpec(
    startId: 'islamic_zakariyya',
    endId: 'islamic_yahya',
    relationAr: 'ابنه',
    relationEn: 'His son',
  ),
  _PairSpec(
    startId: 'islamic_ismail',
    endId: 'islamic_ishaq',
    relationAr: 'ولاد إبراهيم',
    relationEn: "Ibrahim's sons",
  ),
];

class _PairSpec {
  const _PairSpec({
    required this.startId,
    required this.endId,
    required this.relationAr,
    required this.relationEn,
  });

  final String startId;
  final String endId;
  final String relationAr;
  final String relationEn;
}

class _ReadyPair {
  const _ReadyPair({
    required this.spec,
    required this.start,
    required this.end,
  });

  final _PairSpec spec;
  final IslamicStory start;
  final IslamicStory end;
}

class _ProphetPairsScreen extends ConsumerStatefulWidget {
  const _ProphetPairsScreen();

  @override
  ConsumerState<_ProphetPairsScreen> createState() =>
      _ProphetPairsScreenState();
}

class _ProphetPairsScreenState extends ConsumerState<_ProphetPairsScreen> {
  List<_ReadyPair> _pairs = const [];
  Set<String> _covers = const {};
  var _ready = false;
  var _failed = false;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    if (_busy) return;
    _busy = true;
    try {
      final catalog = await IslamicStoriesCatalog.load();
      if (!mounted) return;
      final byId = {for (final story in catalog.stories) story.id: story};
      final pairs = <_ReadyPair>[
        for (final spec in _pairSpecs)
          if (byId[spec.startId] != null && byId[spec.endId] != null)
            _ReadyPair(
              spec: spec,
              start: byId[spec.startId]!,
              end: byId[spec.endId]!,
            ),
      ];
      final covers = await _coversFor(pairs);
      if (!mounted) return;
      setState(() {
        _pairs = pairs;
        _covers = covers;
        _failed = false;
        _ready = true;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _ready = true;
        _busy = false;
      });
    }
  }

  Future<Set<String>> _coversFor(List<_ReadyPair> pairs) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return {
        for (final pair in pairs) ...[
          if (manifest.getAssetVariants(_coverAsset(pair.start.id)) != null)
            pair.start.id,
          if (manifest.getAssetVariants(_coverAsset(pair.end.id)) != null)
            pair.end.id,
        ],
      };
    } catch (_) {
      return const {};
    }
  }

  void _retry() {
    setState(() {
      _ready = false;
      _failed = false;
      _busy = false;
    });
    _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);

    return IosPage(
      title: copy.t('أزواج واضحين', 'Clear pairs'),
      subtitle: copy.t('كل بطاقة تفتح حكايتها', 'Each card opens its story'),
      emoji: '🤝',
      pastel: Pastel.fromAccent(_accent),
      slivers: [
        if (!_ready)
          SliverToBoxAdapter(child: _Loading(copy: copy))
        else if (_failed)
          SliverToBoxAdapter(
            child: _Notice(copy: copy, failed: true, onRetry: _retry),
          )
        else if (_pairs.isEmpty)
          SliverToBoxAdapter(
            child: _Notice(copy: copy, failed: false, onRetry: _retry),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    children: [
                      for (var i = 0; i < _pairs.length; i++)
                        EntranceAnimation(
                          index: i,
                          child: _PairRow(
                            key: ValueKey(_pairs[i].start.id),
                            pair: _pairs[i],
                            relation: copy.t(
                              _pairs[i].spec.relationAr,
                              _pairs[i].spec.relationEn,
                            ),
                            startCover: _covers.contains(_pairs[i].start.id),
                            endCover: _covers.contains(_pairs[i].end.id),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.copy});

  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        children: [
          const CupertinoActivityIndicator(),
          const SizedBox(height: 12),
          Text(
            copy.t('بنحمّل الأزواج', 'Loading the pairs'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedInkOf(context),
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.copy,
    required this.failed,
    required this.onRetry,
  });

  final AppCopy copy;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final title = failed
        ? copy.t('حصلت مشكلة', 'Something went wrong')
        : copy.t('الأزواج مش موجودين', 'These pairs are missing');
    final body = failed
        ? copy.t(
            'الأزواج هترجع لما نحاول تاني',
            'The pairs come back when we try again',
          )
        : copy.t('الأسماء مش في الحكايات', 'The names are not in the stories');

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: inkOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: mutedInkOf(context),
            ),
          ),
          const SizedBox(height: 16),
          Pressable(
            onTap: onRetry,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _accent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                copy.t('مرة تانية', 'Try again'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PairRow extends StatelessWidget {
  const _PairRow({
    super.key,
    required this.pair,
    required this.relation,
    required this.startCover,
    required this.endCover,
  });

  final _ReadyPair pair;
  final String relation;
  final bool startCover;
  final bool endCover;

  @override
  Widget build(BuildContext context) {
    final startCard = _ProphetCard(story: pair.start, showCover: startCover);
    final endCard = _ProphetCard(story: pair.end, showCover: endCover);

    return Semantics(
      container: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 14),
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDarkOf(context)
                ? hairlineOf(context)
                : _gold.withValues(alpha: 0.35),
          ),
          boxShadow: softShadowOf(context),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final chip = _RelationChip(label: relation);
            // Start card is the first child, so it stays on the start side
            // in both Arabic (right) and English (left).
            if (constraints.maxWidth < _betweenMinWidth) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: startCard),
                      const SizedBox(width: 8),
                      Expanded(child: endCard),
                    ],
                  ),
                  const SizedBox(height: 12),
                  chip,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 11, child: startCard),
                Expanded(
                  flex: 8,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: chip,
                  ),
                ),
                Expanded(flex: 11, child: endCard),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProphetCard extends StatelessWidget {
  const _ProphetCard({required this.story, required this.showCover});

  final IslamicStory story;
  final bool showCover;

  @override
  Widget build(BuildContext context) {
    final label = _cardLabel(story.title);
    final dark = isDarkOf(context);
    final fill = Color.alphaBlend(
      _accent.withValues(alpha: dark ? 0.22 : 0.1),
      cardColorOf(context),
    );

    return Semantics(
      button: true,
      label: story.title,
      child: Pressable(
        onTap: () => openIslamicStory(context, story),
        child: ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth;
              if (!maxWidth.isFinite || maxWidth <= 0) {
                return const SizedBox.shrink();
              }
              final inner = math.max(0.0, maxWidth - 16);
              final emojiSize = math.min(68.0, inner * 0.56);
              final coverSize = showCover ? math.min(40.0, inner * 0.34) : 0.0;
              final showImage = coverSize >= 24;
              final nameSize = maxWidth < 96 ? 13.0 : 15.0;

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: _accent.withValues(alpha: dark ? 0.7 : 0.45),
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showImage) ...[
                      _CoverBadge(storyId: story.id, size: coverSize),
                      const SizedBox(height: 8),
                    ],
                    if (emojiSize >= 8) ...[
                      EmojiIcon(story.emoji, size: emojiSize),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: nameSize,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CoverBadge extends StatelessWidget {
  const _CoverBadge({required this.storyId, required this.size});

  final String storyId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cache = (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(
      48,
      160,
    );
    final inner = math.max(0.0, size - 4);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cardColorOf(context),
        border: Border.all(color: _gold, width: 1.5),
      ),
      child: ClipOval(
        child: Image.asset(
          _coverAsset(storyId),
          width: inner,
          height: inner,
          fit: BoxFit.cover,
          cacheWidth: cache,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) =>
              ColoredBox(color: _accent.withValues(alpha: 0.12)),
        ),
      ),
    );
  }
}

class _RelationChip extends StatelessWidget {
  const _RelationChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ink = isDarkOf(context)
        ? const Color(0xFFE7C56A)
        : const Color(0xFF8A6A12);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final pad = !maxWidth.isFinite
            ? 10.0
            : math.min(10.0, math.max(0.0, maxWidth / 6));
        final barRoom = maxWidth.isFinite
            ? math.max(0.0, maxWidth - pad * 2)
            : 28.0;
        final bar = math.min(28.0, barRoom);

        return Align(
          alignment: Alignment.center,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: isDarkOf(context) ? 0.2 : 0.18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withValues(alpha: 0.7)),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: 13,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (bar >= 12) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: bar,
                      height: 3,
                      decoration: BoxDecoration(
                        color: _gold,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

String _coverAsset(String id) => 'assets/islamic_stories/magazines/$id/000.jpg';

/// Card label only. The story screen still receives the full catalog title.
String _cardLabel(String title) {
  final short = title
      .replaceAll('عليه السلام', '')
      .replaceAll('ﷺ', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return short.isEmpty ? title.trim() : short;
}
