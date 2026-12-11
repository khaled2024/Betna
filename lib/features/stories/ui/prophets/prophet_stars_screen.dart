import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/ios_page.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../data/islamic_story.dart';
import '../../logic/prophet_progress.dart';
import 'islamic_story_screen.dart';

const _accent = Color(0xFF1F6F5B);
const _gold = Color(0xFFC4A15A);

/// The 25 prophets, in story order. Titles and emoji come from the catalog.
const _prophetStarIds = <String>[
  'islamic_adam',
  'islamic_idris',
  'islamic_nuh',
  'islamic_hud',
  'islamic_salih',
  'islamic_ibrahim',
  'islamic_lut',
  'islamic_ismail',
  'islamic_ishaq',
  'islamic_yaqub',
  'islamic_yusuf',
  'islamic_ayyub',
  'islamic_dhul_kifl',
  'islamic_shuaib',
  'islamic_harun',
  'islamic_musa',
  'islamic_dawud',
  'islamic_sulaiman',
  'islamic_ilyas',
  'islamic_alyasa',
  'islamic_yunus',
  'islamic_zakariyya',
  'islamic_yahya',
  'islamic_isa',
  'islamic_muhammad',
];

void openProphetStars(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const ProphetStarsScreen()),
);

class ProphetStarsScreen extends ConsumerStatefulWidget {
  const ProphetStarsScreen({super.key});

  @override
  ConsumerState<ProphetStarsScreen> createState() => _ProphetStarsScreenState();
}

class _ProphetStarsScreenState extends ConsumerState<ProphetStarsScreen> {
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
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    ref.watch(prophetProgressProvider);
    final progress = ref.read(prophetProgressProvider.notifier);
    final total = _prophetStarIds.length;
    final doneCount = _prophetStarIds.where(progress.isDone).length;
    final complete = doneCount == total;
    final byId = {
      for (final story in _catalog?.stories ?? const <IslamicStory>[])
        story.id: story,
    };

    return IosPage(
      title: copy.t('نجوم الأنبياء', 'Prophet stars'),
      subtitle: copy.t('$doneCount من $total', '$doneCount of $total'),
      emoji: '⭐',
      pastel: Pastel.fromAccent(_accent),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: _ProgressTrack(done: doneCount, total: total),
                ),
                const SizedBox(height: 8),
                Text(
                  complete
                      ? copy.t('كل النجوم ولعت', 'Every star is lit')
                      : copy.t(
                          'اضغط على النبي عشان تفتح حكايته',
                          'Tap a prophet to open the story',
                        ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: complete
                        ? (isDarkOf(context)
                              ? const Color(0xFFF0D48A)
                              : const Color(0xFF8A6A2F))
                        : mutedInkOf(context),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_error != null)
          SliverToBoxAdapter(
            child: _LoadError(message: '$_error', onRetry: _load),
          )
        else if (_catalog == null)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CupertinoActivityIndicator(color: _accent)),
            ),
          )
        else
          SliverLayoutBuilder(
            builder: (context, constraints) {
              final viewport = constraints.crossAxisExtent;
              final wide = viewport > 1080;
              final gutter = wide ? (viewport - 1080) / 2 : 16.0;
              final columns = _columnsFor(wide ? 1080 : viewport);
              return SliverPadding(
                padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 8),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio:
                        _aspectFor(columns) /
                        MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5),
                  ),
                  itemCount: _prophetStarIds.length,
                  itemBuilder: (context, index) {
                    final id = _prophetStarIds[index];
                    final story = byId[id];
                    final done = progress.isDone(id);
                    final title = story?.title ?? id;
                    return EntranceAnimation(
                      key: ValueKey(id),
                      index: index % 6,
                      child: _ProphetStarCell(
                        title: title,
                        emoji: story?.emoji ?? '📖',
                        done: done,
                        titleSize: columns >= 4 ? 14 : 12.5,
                        emojiSize: columns == 2 ? 40 : 32,
                        semanticLabel: done
                            ? copy.t(
                                '$title، النجمة اتاخدت',
                                '$title, star earned',
                              )
                            : copy.t(
                                '$title، لسه من غير نجمة',
                                '$title, no star yet',
                              ),
                        onTap: story == null
                            ? null
                            : () => openIslamicStory(context, story),
                      ),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}

int _columnsFor(double width) {
  if (width >= 840) return 5;
  if (width >= 600) return 4;
  if (width >= 380) return 3;
  return 2;
}

double _aspectFor(int columns) => switch (columns) {
  2 => 0.86,
  3 => 0.72,
  4 => 0.8,
  _ => 0.86,
};

class _ProgressTrack extends StatelessWidget {
  const _ProgressTrack({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotion(context);
    final fraction = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final dark = isDarkOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 10,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: _accent.withValues(alpha: dark ? 0.28 : 0.14),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: calm ? 0 : 360),
                    curve: Curves.easeOutCubic,
                    width: constraints.maxWidth * fraction,
                    height: 10,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [_accent, _gold],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LoadError extends ConsumerWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
      child: Column(
        children: [
          Text(
            copy.t('الحكايات متفتحتش', 'The stories didn’t open'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: inkOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: mutedInkOf(context)),
          ),
          const SizedBox(height: 14),
          Pressable(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                copy.t('حاول تاني', 'Try again'),
                style: const TextStyle(
                  color: _accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProphetStarCell extends StatelessWidget {
  const _ProphetStarCell({
    required this.title,
    required this.emoji,
    required this.done,
    required this.titleSize,
    required this.emojiSize,
    required this.semanticLabel,
    required this.onTap,
  });

  final String title;
  final String emoji;
  final bool done;
  final double titleSize;
  final double emojiSize;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotion(context);
    final dark = isDarkOf(context);
    final card = cardColorOf(context);
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: Duration(milliseconds: calm ? 0 : 240),
            curve: Curves.easeOut,
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
            decoration: BoxDecoration(
              color: done
                  ? Color.alphaBlend(
                      _gold.withValues(alpha: dark ? 0.18 : 0.12),
                      card,
                    )
                  : card,
              borderRadius: BorderRadius.circular(18),
              boxShadow: softShadowOf(context),
              border: done
                  ? Border.all(
                      color: _gold.withValues(alpha: dark ? 0.75 : 0.55),
                    )
                  : dark
                  ? Border.all(color: hairlineOf(context))
                  : null,
            ),
            child: Column(
              children: [
                EmojiIcon(emoji, size: emojiSize),
                const SizedBox(height: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: titleSize,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: done ? inkOf(context) : mutedInkOf(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _StarMark(done: done),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StarMark extends StatelessWidget {
  const _StarMark({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: Center(
        child: done
            ? const Icon(AppIcons.star, color: _gold, size: 26)
            : Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: mutedInkOf(context).withValues(alpha: 0.28),
                    width: 1.6,
                  ),
                ),
              ),
      ),
    );
  }
}
