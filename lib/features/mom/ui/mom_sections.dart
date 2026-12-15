part of 'mom_home_screen.dart';

/// The one big card of the home screen: what's for lunch today.
class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.copy,
    required this.mealName,
    required this.emoji,
    required this.ingredients,
    required this.nextLabel,
    required this.onTap,
    required this.onShopping,
  });

  final AppCopy copy;
  final String? mealName;
  final String emoji;
  final int ingredients;

  /// Shown when nothing is planned today, e.g. "الخميس: كشري".
  final String? nextLabel;
  final VoidCallback onTap;
  final VoidCallback onShopping;

  @override
  Widget build(BuildContext context) {
    final planned = mealName != null;
    final dark = isDarkOf(context);
    final tone = Pastel.peach.resolve(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: tactileDecoration(
          fill: tone.fill,
          border: tone.borderOf(dark: dark),
          rim: tone.rimOf(dark: dark),
          radius: 20,
          borderWidth: 1.5,
          rimHeight: 3.5,
          dark: dark,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: cardColorOf(context).withValues(alpha: dark ? 0.45 : 0.88),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: tone.borderOf(dark: dark),
                      width: 1.2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: EmojiIcon(planned && emoji.isNotEmpty ? emoji : '🍲', size: 32),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.t('غداء النهارده', 'Today’s lunch'),
                        style: TextStyle(
                          fontSize: 12,
                          color: tone.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        mealName ?? copy.noLunchPlanned,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        planned
                            ? (ingredients == 0
                                ? copy.g('دوسي وشوفي طريقة العمل', 'دوس وشوف طريقة العمل', 'Tap to see the recipe')
                                : copy.t('$ingredients مكونات', '$ingredients ingredients'))
                            : (nextLabel == null
                                ? copy.planLunchCta
                                : copy.t('الجاي: $nextLabel', 'Next: $nextLabel')),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: mutedInkOf(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _HeroChip(
                  icon: planned ? AppIcons.book : AppIcons.calendar,
                  label: planned ? copy.recipeTitle : copy.weekLunch,
                  filled: true,
                  accent: tone.accent,
                  border: tone.borderOf(dark: dark),
                  rim: tone.rimOf(dark: dark),
                  onTap: onTap,
                ),
                const SizedBox(width: 8),
                _HeroChip(
                  icon: AppIcons.cart,
                  label: copy.shopping,
                  accent: tone.accent,
                  border: tone.borderOf(dark: dark),
                  rim: tone.rimOf(dark: dark),
                  onTap: onShopping,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.1),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.accent,
    required this.border,
    required this.rim,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color accent;
  final Color border;
  final Color rim;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: filled
            ? tactileDecoration(
                fill: cardColorOf(context),
                border: border,
                rim: rim,
                radius: 14,
                borderWidth: 1.2,
                rimHeight: 2,
                dark: dark,
              )
            : BoxDecoration(
                color: cardColorOf(context).withValues(alpha: dark ? 0.30 : 0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border, width: 1.2),
              ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(color: inkOf(context), fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Elevated per-child summary card with today's numbers and PIN-protected shortcuts.
class _KidCorner extends StatelessWidget {
  const _KidCorner({
    required this.copy,
    required this.kid,
    required this.stars,
    required this.videos,
    required this.watchedMinutes,
    required this.onVideos,
    required this.onStars,
    required this.onSearch,
  });

  final AppCopy copy;
  final Profile kid;
  final int stars;
  final int videos;
  final int watchedMinutes;
  final VoidCallback onVideos;
  final VoidCallback onStars;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final accent = kid.accent;
    final dark = isDarkOf(context);
    final deep = Color.lerp(accent, const Color(0xFF1A1025), 0.14) ?? accent;
    final bright = Color.lerp(accent, Colors.white, 0.16) ?? accent;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: accent.withValues(alpha: dark ? 0.35 : 0.2),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: dark ? 0.18 : 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vibrant header banner with avatar & lock pill
          Pressable(
            onTap: onVideos,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [deep, accent, bright],
                ),
              ),
              child: Stack(
                children: [
                  const PositionedDirectional(
                    end: -24,
                    top: -34,
                    child: _Bubble(size: 118),
                  ),
                  const PositionedDirectional(
                    start: -18,
                    bottom: -44,
                    child: _Bubble(size: 86),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: AvatarView(
                            profile: kid,
                            size: 48,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                copy.todayWithKid(kid.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      AppIcons.lock,
                                      size: 11,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        copy.kidCornerLocked,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            AppIcons.forward,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Crisp body with high-contrast stats + action button
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _KidStat(
                      emoji: '⭐',
                      value: '$stars',
                      label: copy.starLabel,
                      tint: const Color(0xFFF59E0B),
                      onTap: onStars,
                    ),
                    const SizedBox(width: 8),
                    _KidStat(
                      emoji: '⏳',
                      value: '$watchedMinutes',
                      label: copy.watchMinutesLabel,
                      tint: const Color(0xFF6366F1),
                      onTap: onVideos,
                    ),
                    const SizedBox(width: 8),
                    _KidStat(
                      emoji: '🎬',
                      value: '$videos',
                      label: copy.videoLabel,
                      tint: accent,
                      onTap: onVideos,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Pressable(
                  onTap: onSearch,
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: dark ? 0.2 : 0.11),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: accent.withValues(alpha: dark ? 0.45 : 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(AppIcons.search, color: accent, size: 19),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            copy.searchAddYoutube,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accent,
                              fontSize: 13.5,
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
          ),
        ],
      ),
    );
  }
}

class _KidStat extends StatelessWidget {
  const _KidStat({
    required this.emoji,
    required this.value,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  final String emoji;
  final String value;
  final String label;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Expanded(
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: dark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: tint.withValues(alpha: dark ? 0.28 : 0.16),
            ),
          ),
          child: Column(
            children: [
              EmojiIcon(emoji, size: 22),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  color: inkOf(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mutedInkOf(context),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap, this.color = ink, this.label});

  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Semantics(
        button: true,
        label: label,
        child: Pressable(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cardColorOf(context),
              shape: BoxShape.circle,
              border: Border.all(color: hairlineOf(context)),
            ),
            child: Icon(icon, color: color == ink ? inkOf(context) : color, size: 22),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
      sliver: SliverToBoxAdapter(
        child: Row(
          children: [
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: inkOf(context)),
              ),
            ),
            if (icon != null) ...[SizedBox(width: 6), Icon(icon, size: 18, color: mutedInkOf(context))],
          ],
        ),
      ),
    );
  }
}
