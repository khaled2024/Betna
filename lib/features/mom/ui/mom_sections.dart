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
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 200,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: momGradient,
          ),
          boxShadow: [BoxShadow(color: brandOf(context).withValues(alpha: 0.3), blurRadius: 24, offset: Offset(0, 10))],
        ),
        child: Stack(
          children: [
            const PositionedDirectional(end: -40, top: -50, child: _Bubble(size: 170)),
            const PositionedDirectional(end: 80, bottom: -60, child: _Bubble(size: 110)),
            PositionedDirectional(
              end: 14,
              top: 28,
              child: FloatingMotion(
                distance: 5,
                child: EmojiIcon(planned && emoji.isNotEmpty ? emoji : '🍽️', size: 92),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      copy.t('غداء النهارده', 'Today’s lunch'),
                      style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 112),
                    child: Text(
                      mealName ?? copy.noLunchPlanned,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 26,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 112),
                    child: Text(
                      planned
                          ? (ingredients == 0
                              ? copy.g('دوسي وشوفي طريقة العمل', 'دوس وشوف طريقة العمل', 'Tap to see the recipe')
                              : copy.t('$ingredients مكونات', '$ingredients ingredients'))
                          : (nextLabel == null
                              ? copy.planLunchCta
                              : copy.t('الجاي: $nextLabel', 'Next: $nextLabel')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85)),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      _HeroChip(
                        icon: planned ? AppIcons.book : AppIcons.calendar,
                        label: planned ? copy.recipeTitle : copy.weekLunch,
                        filled: true,
                        onTap: onTap,
                      ),
                      const SizedBox(width: 8),
                      _HeroChip(icon: AppIcons.cart, label: copy.shopping, onTap: onShopping),
                    ],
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

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.1)),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label, required this.onTap, this.filled = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final color = filled ? brandOf(context) : Colors.white;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: minTapSize,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: filled ? Colors.white : Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(minTapSize / 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pink block with today's numbers for the kid and the three PIN-protected shortcuts.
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
    final soft = Color.lerp(accent, Colors.white, 0.28) ?? accent;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [accent, soft],
        ),
        boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Stack(
        children: [
          const PositionedDirectional(end: -30, top: -40, child: _Bubble(size: 140)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(color: cardColorOf(context), shape: BoxShape.circle),
                      child: AvatarView(profile: kid, size: 46, color: accent),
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
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            copy.kidCornerLocked,
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _KidStat(emoji: '⭐', value: '$stars', label: copy.starLabel, onTap: onStars),
                    const SizedBox(width: 8),
                    _KidStat(emoji: '⏳', value: '$watchedMinutes', label: copy.watchMinutesLabel, onTap: onVideos),
                    const SizedBox(width: 8),
                    _KidStat(emoji: '🎬', value: '$videos', label: copy.videoLabel, onTap: onVideos),
                  ],
                ),
                const SizedBox(height: 12),
                Pressable(
                  onTap: onSearch,
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(23)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(AppIcons.search, color: accent, size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            copy.searchAddYoutube,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: accent, fontSize: 14, fontWeight: FontWeight.w800),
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
  const _KidStat({required this.emoji, required this.value, required this.label, required this.onTap});

  final String emoji;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              EmojiIcon(emoji, size: 24),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1),
              ),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12)),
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
