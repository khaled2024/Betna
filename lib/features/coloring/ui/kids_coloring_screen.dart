import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../stories/data/islamic_story.dart';
import 'cover_coloring_screen.dart';
import '../../stories/ui/prophets/islamic_story_screen.dart';
import 'kid_art_gallery_screen.dart';
import '../logic/kid_art_store.dart';
import 'color_by_numbers_screen.dart';

const _ink = Color(0xFF2A2438);
const _muted = Color(0xFF7A6F62);
const _peach = Color(0xFFFFF1E0);
const _coral = Color(0xFFFF8A5C);
const _sun = Color(0xFFFFC857);
const _lilac = Color(0xFFE8E0FF);
const _rose = Color(0xFFFFD6E8);

/// Kids' story corner: Prophets + Companions to color.
class KidsColoringScreen extends ConsumerWidget {
  const KidsColoringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final artCount = ref.watch(kidArtProvider).length;
    final title = copy.t('لون قصصي', 'Color my stories');
    final subtitle = copy.t('اختار قصة ولونها', 'Pick a story and color it');
    final prophets = copy.t('الأنبياء', 'Prophets');
    final companions = copy.t('الصحابة', 'Companions');
    final loadFail = copy.t(
      'معرفناش نحمّل القصص',
      'Couldn’t load the stories',
    );

    final dark = isDarkOf(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [
                    Color(0xFF14111D),
                    Color(0xFF191524),
                    Color(0xFF12101A),
                  ]
                : const [_peach, Color(0xFFFFF8F0), Color(0xFFF8FCFF)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -70,
              right: -50,
              child: _Blob(
                color: dark
                    ? const Color(0x22FFC857)
                    : const Color(0x55FFC857),
                size: 200,
              ),
            ),
            Positioned(
              top: 220,
              left: -80,
              child: _Blob(
                color: dark
                    ? const Color(0x1FFF8A5C)
                    : const Color(0x44FF8A5C),
                size: 180,
              ),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _Header(
                      title: title,
                      subtitle: subtitle,
                      backLabel: copy.g('ارجعي', 'ارجع', 'Back'),
                      onBack: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: FutureBuilder<IslamicStoriesCatalog>(
                      future: IslamicStoriesCatalog.load(),
                      builder: (context, snap) {
                        if (snap.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                '$loadFail\n${snap.error}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: inkOf(context),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }
                        if (!snap.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(color: _coral),
                          );
                        }
                        final cat = snap.data!;
                        return ListView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          children: [
                            _HeroBanner(
                              chip: copy.t('ألوان براية', 'Crayon colors'),
                              line: copy.t(
                                'دوس على القصة\nوإلعب بالألوان',
                                'Tap a story\nand play with colors',
                              ),
                            ),
                            const SizedBox(height: 14),
                            // Featured Creative Modes: Blank Canvas + Color by Numbers
                            Row(
                              children: [
                                Expanded(
                                  child: _CreativeModeCard(
                                    emoji: '✏️',
                                    title: copy.t('ورقة بيضاء', 'Blank Canvas'),
                                    subtitle: copy.t(
                                      'ارسم بألوان وأختام سحرية',
                                      'Free draw with crayons & stamps',
                                    ),
                                    colors: const [
                                      Color(0xFF7C4DFF),
                                      Color(0xFFB388FF),
                                    ],
                                    onTap: () => openBlankColoring(context),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _CreativeModeCard(
                                    emoji: '🔢',
                                    title: copy.t(
                                      'لوّن بالأرقام',
                                      'Color by Numbers',
                                    ),
                                    subtitle: copy.t(
                                      'طابق الرقم مع اللون',
                                      'Match numbers & colors',
                                    ),
                                    colors: const [
                                      Color(0xFFFF8A3D),
                                      Color(0xFFFFCA28),
                                    ],
                                    onTap: () => openColorByNumbers(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _FridgeBanner(
                              count: artCount,
                              title: copy.t('تلاجة رسوماتي', 'My Fridge Gallery'),
                              subtitle: artCount == 0
                                  ? copy.t(
                                      'كل رسمة تخلصها بتتعلق هنا',
                                      'Finished drawings hang here',
                                    )
                                  : copy.t(
                                      '$artCount رسمة متعلقة — دوس عشان تشوفها وتبعتها',
                                      '$artCount saved — tap to view & share',
                                    ),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.push(
                                  context,
                                  kidArtGalleryRoute(fromKids: true),
                                );
                              },
                            ),
                            const SizedBox(height: 22),
                            _Section(
                              title: prophets,
                              emoji: '🕌',
                              tint: _lilac,
                              accent: const Color(0xFF6B5CC8),
                              colorLabel: copy.t('لوّن', 'Color'),
                              missingSheet: copy.t(
                                'مفيش ورقة تلوين للقصة دي',
                                'No coloring sheet for this story',
                              ),
                              stories: cat.prophets,
                            ),
                            const SizedBox(height: 26),
                            _Section(
                              title: companions,
                              emoji: '🌟',
                              tint: _rose,
                              accent: const Color(0xFFD45C8A),
                              colorLabel: copy.t('لوّن', 'Color'),
                              missingSheet: copy.t(
                                'مفيش ورقة تلوين للقصة دي',
                                'No coloring sheet for this story',
                              ),
                              stories: cat.companions,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.backLabel,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final String backLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Row(
      children: [
        Tooltip(
          message: backLabel,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF231E2E) : Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: dark
                      ? const Color(0x40000000)
                      : const Color(0x1A2A2438),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onBack,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(AppIcons.back, color: _coral, size: 18),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: inkOf(context),
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mutedInkOf(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FloatingMotion(
          distance: 3,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_sun, _coral],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33FF8A5C),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Text('🎨', style: TextStyle(fontSize: 26)),
          ),
        ),
      ],
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.chip, required this.line});

  final String chip;
  final String line;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: dark
              ? const [Color(0xFF332524), Color(0xFF2B1F2A), Color(0xFF231B2C)]
              : const [Color(0xFFFFE7B8), Color(0xFFFFD0A8), Color(0xFFFFC4B0)],
        ),
        border: dark
            ? Border.all(color: _coral.withValues(alpha: 0.32))
            : null,
        boxShadow: [
          BoxShadow(
            color: dark ? const Color(0x44000000) : const Color(0x1A2A2438),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0x33FF8A5C)
                          : Colors.white.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '🖍️  $chip',
                      style: TextStyle(
                        color: dark
                            ? const Color(0xFFFFC857)
                            : const Color(0xFF8A4A20),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    line,
                    style: TextStyle(
                      color: dark ? inkOf(context) : _ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FloatingMotion(
              distance: 5,
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF2F253A)
                      : Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(28),
                ),
                alignment: Alignment.center,
                child: const Text('🖼️', style: TextStyle(fontSize: 44)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.emoji,
    required this.tint,
    required this.accent,
    required this.colorLabel,
    required this.missingSheet,
    required this.stories,
  });

  final String title;
  final String emoji;
  final Color tint;
  final Color accent;
  final String colorLabel;
  final String missingSheet;
  final List<IslamicStory> stories;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: inkOf(context),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDarkOf(context)
                    ? accent.withValues(alpha: 0.24)
                    : tint,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${stories.length}',
                style: TextStyle(
                  color: isDarkOf(context)
                      ? Color.lerp(accent, Colors.white, 0.4)
                      : accent,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stories.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 200,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, i) => _StoryCard(
            story: stories[i],
            tint: tint,
            accent: accent,
            colorLabel: colorLabel,
            missingSheet: missingSheet,
          ),
        ),
      ],
    );
  }
}

void _openColoring(BuildContext context, IslamicStory story, String missing) {
  final coloring = storyColoringAsset(story.id);
  if (coloring == null) {
    showAppToast(
      context,
      missing,
      icon: AppIcons.warning,
      tone: AppToastTone.warning,
    );
    return;
  }
  final colored = storyColoredAsset(story.id);
  openCoverColoring(
    context,
    title: story.title,
    lineArt: true,
    image: AssetImage(coloring),
    colored: colored != null ? AssetImage(colored) : null,
    caption: storyColoringCaption(story.id),
    id: story.id,
  );
}

Widget _coloringThumb(IslamicStory story) {
  final colored = storyColoredAsset(story.id);
  final coloring = storyColoringAsset(story.id);
  final image = colored ?? coloring;
  if (image == null) {
    return Center(
      child: Text(story.emoji, style: const TextStyle(fontSize: 52)),
    );
  }
  return Image(
    image: AssetImage(image),
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) =>
        Center(child: Text(story.emoji, style: const TextStyle(fontSize: 52))),
  );
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.story,
    required this.tint,
    required this.accent,
    required this.colorLabel,
    required this.missingSheet,
  });

  final IslamicStory story;
  final Color tint;
  final Color accent;
  final String colorLabel;
  final String missingSheet;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        _openColoring(context, story, missingSheet);
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(26),
          border: dark ? Border.all(color: hairlineOf(context)) : null,
          boxShadow: [
            BoxShadow(
              color: dark ? const Color(0x44000000) : const Color(0x1A2A2438),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: dark
                          ? Color.lerp(const Color(0xFF221D2E), accent, 0.2)!
                          : tint,
                      child: _coloringThumb(story),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: dark
                              ? const Color(0xE8231E2E)
                              : Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1A2A2438),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          story.emoji,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          colorLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                color: cardColorOf(context),
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: Column(
                  children: [
                    Text(
                      story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: inkOf(context),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 28,
                      height: 4,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(99),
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

class _CreativeModeCard extends StatelessWidget {
  const _CreativeModeCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: EmojiIcon(emoji, size: 25),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FridgeBanner extends StatelessWidget {
  const _FridgeBanner({
    required this.count,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final int count;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2FA86E), Color(0xFF4CD396)],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x282FA86E),
              blurRadius: 16,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: const Text('🧲', style: TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (count > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Color(0xFF1F7A54),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
