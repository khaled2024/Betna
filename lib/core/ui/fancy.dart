import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../features/settings/logic/app_copy.dart';
import '../utils/dates.dart';
import 'app_icons.dart';
import 'motion.dart';

const momGradient = feminineGradient;
const kidGradient = [kidColor, Color(0xFFF0A694)];
const aiGradient = [feminineAccent, Color(0xFF7CA9D8)];

/// Soft two-stop gradient from any accent (kid pink/blue, brand, …).
List<Color> gradientFor(Color accent, {bool dark = false}) {
  final soft = Color.lerp(accent, Colors.white, dark ? 0.16 : 0.22) ?? accent;
  return [accent, soft];
}

/// Direction B tactile pastel card fill with matching warm ink accent.
class Pastel {
  const Pastel(this.fill, this.accent);

  final Color fill;
  final Color accent;

  static const lilac = Pastel(Color(0xFFE6DFFA), Color(0xFF4D3C82));
  static const mint = Pastel(Color(0xFFCBEAD9), Color(0xFF1E5C3E));
  static const peach = Pastel(Color(0xFFFAD6BD), Color(0xFF8B421D));
  static const butter = Pastel(Color(0xFFFDE89E), Color(0xFF7A5708));
  static const sky = Pastel(Color(0xFFC7E3FA), Color(0xFF1D5687));
  static const blush = Pastel(Color(0xFFF9C8C0), Color(0xFF8E342A));

  /// Matching tactile border color for this pastel surface.
  Color borderOf({bool dark = false}) => dark
      ? accent.withValues(alpha: 0.42)
      : Color.lerp(fill, accent, 0.34)!;

  /// Matching tactile 3D bottom-ledge color for this pastel surface.
  Color rimOf({bool dark = false}) => dark
      ? Color.lerp(const Color(0xFF121016), accent, 0.25)!
      : Color.lerp(fill, accent, 0.48)!;

  /// Soft banner tinted from a live accent (kid pink/blue or persona brand).
  factory Pastel.fromAccent(Color accent) {
    final fill = Color.alphaBlend(accent.withValues(alpha: 0.16), const Color(0xFFFCF8F0));
    final text = Color.lerp(accent, const Color(0xFF2D2620), 0.32) ?? accent;
    return Pastel(fill, text);
  }

  /// Soft tinted surface that stays readable in both light and dark themes.
  Pastel resolve(BuildContext context) {
    if (!isDarkOf(context)) return this;
    final base = cardColorOf(context);
    return Pastel(
      Color.alphaBlend(accent.withValues(alpha: 0.22), base),
      Color.lerp(accent, Colors.white, 0.48) ?? accent,
    );
  }
}

/// Colored block for bento-style grids: a big emoji tucked into the corner,
/// a bold title and a short status line.
class BentoCard extends StatelessWidget {
  const BentoCard({
    super.key,
    required this.pastel,
    required this.emoji,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.badge,
    this.height = 150,
    this.emojiSize = 54,
  });

  final Pastel pastel;
  final String emoji;
  final String title;
  final String? subtitle;
  final String? badge;
  final VoidCallback onTap;
  final double height;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    final tone = pastel.resolve(context);
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        height: height,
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
        child: Stack(
          children: [
            PositionedDirectional(
              end: -14,
              bottom: -14,
              child: IgnorePointer(
                child: Container(
                  width: emojiSize * 1.35,
                  height: emojiSize * 1.35,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tone.accent.withValues(alpha: dark ? 0.10 : 0.06),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: 6,
              bottom: 6,
              child: EmojiIcon(emoji, size: emojiSize * 0.82),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: inkOf(context),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (badge != null)
                        Container(
                          constraints: const BoxConstraints(minWidth: 26),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: tone.accent.withValues(alpha: dark ? 0.28 : 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badge!,
                            style: TextStyle(color: tone.accent, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: emojiSize * 0.65),
                      child: Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The one full-width pill call to action of a screen.
class GlowButton extends StatelessWidget {
  const GlowButton({
    super.key,
    required this.label,
    required this.onTap,
    this.emoji,
    this.icon,
    this.colors,
    this.loading = false,
    this.height = 54,
    this.foreground = Colors.white,
  });

  final String label;
  final String? emoji;
  final IconData? icon;
  final VoidCallback? onTap;

  /// Only the first color is used; the button is a solid fill.
  /// When null, follows the feminine/masculine brand accent.
  final List<Color>? colors;
  final bool loading;
  final double height;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final fill = colors?.first ?? brandOf(context);
    final isNeutral = fill == Colors.white || fill == cardColorOf(context);
    final enabled = onTap != null && !loading;
    return Pressable(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onTap == null ? 0.45 : 1,
        child: Container(
          height: height,
          decoration: isNeutral
              ? tactileDecoration(
                  fill: fill,
                  border: hairlineOf(context),
                  rim: dark ? const Color(0xFF0E0C10) : tactileRim,
                  radius: 18,
                  borderWidth: 1.5,
                  rimHeight: 3.5,
                  dark: dark,
                )
              : tactileDecoration(
                  fill: fill,
                  border: Color.lerp(fill, Colors.black, 0.14)!,
                  rim: Color.lerp(fill, Colors.black, 0.28)!,
                  radius: 18,
                  borderWidth: 1.5,
                  rimHeight: 3.5,
                  dark: dark,
                ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                CupertinoActivityIndicator(color: foreground)
              else if (icon != null)
                Icon(icon, color: foreground, size: 20)
              else if (emoji != null)
                EmojiIcon(emoji!, size: 19),
              if (loading || icon != null || emoji != null) const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(color: foreground, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White round icon button used in page headers.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onTap, this.color = ink, this.label});

  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  /// Read by VoiceOver, since the button has no visible text.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final iconColor = color == ink ? inkOf(context) : color;
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: minTapSize,
          height: minTapSize,
          decoration: BoxDecoration(
            color: cardColorOf(context),
            shape: BoxShape.circle,
            border: Border.all(color: hairlineOf(context), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: isDarkOf(context) ? const Color(0xFF0E0C10) : tactileRim,
                blurRadius: 0,
                offset: const Offset(0, 2.5),
              ),
            ],
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
      ),
    );
  }
}

/// Page header: round back button, then the title on a pastel banner with a
/// big emoji (or as plain large text when [emoji] is null).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.emoji,
    this.pastel = Pastel.lilac,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final String? emoji;
  final Pastel pastel;

  @override
  Widget build(BuildContext context) {
    final tone = pastel.resolve(context);
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: emoji == null ? 26 : 22,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: inkOf(context),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: mutedInkOf(context),
            ),
          ),
        ],
      ],
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (Navigator.canPop(context))
                CircleIconButton(
                  icon: AppIcons.back,
                  label: currentAppCopy().back,
                  onTap: () => Navigator.maybePop(context),
                ),
              const Spacer(),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          if (emoji == null)
            Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: texts)
          else
            EntranceAnimation(
              child: Container(
                constraints: const BoxConstraints(minHeight: 88),
                clipBehavior: Clip.antiAlias,
                decoration: tactileDecoration(
                  fill: tone.fill,
                  border: tone.borderOf(dark: isDarkOf(context)),
                  rim: tone.rimOf(dark: isDarkOf(context)),
                  radius: 20,
                  borderWidth: 1.5,
                  rimHeight: 3.5,
                  dark: isDarkOf(context),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: texts),
                      const SizedBox(width: 12),
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: cardColorOf(context).withValues(
                            alpha: isDarkOf(context) ? 0.5 : 0.85,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        alignment: Alignment.center,
                        child: EmojiIcon(emoji!, size: 32),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// White rounded shortcut card with a tinted icon, used on the home screen.
class ShortcutTile extends StatelessWidget {
  const ShortcutTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.badge,
    this.wide = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final String? badge;

  /// Lays the content out in a single row for full-width tiles.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: color, size: 24),
    );
    final badgeChip = badge == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Text(
              badge!,
              style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12),
            ),
          );
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: inkOf(context)),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: mutedInkOf(context)),
        ),
      ],
    );

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecorationOf(context),
        child: wide
            ? Row(
                children: [
                  iconBox,
                  const SizedBox(width: 12),
                  Expanded(child: texts),
                  if (badgeChip != null) ...[const SizedBox(width: 8), badgeChip],
                  const SizedBox(width: 4),
                  const Icon(AppIcons.forward, color: CupertinoColors.tertiaryLabel),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [iconBox, const Spacer(), ?badgeChip]),
                  const Spacer(),
                  texts,
                ],
              ),
      ),
    );
  }
}

Map<int, String> _shortDayNames() {
  final copy = currentAppCopy();
  return {
    for (final d in const [
      DateTime.saturday,
      DateTime.sunday,
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    ])
      d: copy.weekdayShort(d),
  };
}

/// Seven-day strip: today is filled, lunch days get a dot or the meal's emoji.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.weekStart,
    this.lunchDays = const {},
    this.emojis = const {},
    this.onTapDay,
  });

  final DateTime weekStart;

  /// Weekdays that have (or should have) a lunch planned.
  final Set<int> lunchDays;

  /// Weekday to the planned meal's emoji.
  final Map<int, String> emojis;
  final ValueChanged<int>? onTapDay;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          for (final d in weekdayOrder)
            Expanded(
              child: _DayCell(
                name: _shortDayNames()[d]!,
                date: dateForWeekday(weekStart, d),
                isToday: dateForWeekday(weekStart, d) == today,
                isLunch: lunchDays.contains(d),
                emoji: emojis[d] ?? '',
                onTap: onTapDay == null ? null : () => onTapDay!(d),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.name,
    required this.date,
    required this.isToday,
    required this.isLunch,
    required this.emoji,
    this.onTap,
  });

  final String name;
  final DateTime date;
  final bool isToday;
  final bool isLunch;
  final String emoji;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Selected lunch days are solid purple so multi-select is obvious.
    // Today (when not lunch) stays a soft outline, not competing with selection.
    final selected = isLunch;
    final bg = selected
        ? brandOf(context)
        : isToday
        ? brandOf(context).withValues(alpha: 0.12)
        : Colors.transparent;
    final nameColor = selected
        ? Colors.white.withValues(alpha: 0.85)
        : isToday
        ? brandOf(context)
        : mutedInkOf(context);
    final dayColor = selected
        ? Colors.white
        : isToday
        ? brandOf(context)
        : inkOf(context);
    final cell = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: !selected && isToday ? Border.all(color: brandOf(context).withValues(alpha: 0.45)) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            maxLines: 1,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: nameColor),
          ),
          const SizedBox(height: 2),
          Text(
            '${date.day}',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: dayColor),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 16,
            child: Center(
              child: emoji.isNotEmpty
                  ? EmojiIcon(emoji, size: 15)
                  : selected
                  ? Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    )
                  : isToday
                  ? Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: brandOf(context).withValues(alpha: 0.55), shape: BoxShape.circle),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
    return onTap == null ? cell : Pressable(scale: 0.9, onTap: onTap, child: cell);
  }
}

/// Pulsing grey placeholder shown while content loads.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, this.width, this.height, this.radius = 14});

  final double? width;
  final double? height;
  final double radius;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  late final _opacity = Tween(begin: 0.45, end: 1.0).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(color: hairlineOf(context), borderRadius: BorderRadius.circular(widget.radius)),
      ),
    );
  }
}

/// Selectable rounded chip for quick filters and suggestions.
class PillChip extends StatelessWidget {
  const PillChip({super.key, required this.label, required this.onTap, this.selected = false, this.color});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? brandOf(context);
    return Pressable(
      scale: 0.92,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: minTapSize),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? chipColor : cardColorOf(context),
          borderRadius: BorderRadius.circular(minTapSize / 2),
          border: Border.all(
            color: selected
                ? Color.lerp(chipColor, Colors.black, 0.14)!
                : hairlineOf(context),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? Color.lerp(chipColor, Colors.black, 0.28)!
                  : (isDarkOf(context) ? const Color(0xFF0E0C10) : tactileRim),
              blurRadius: 0,
              offset: const Offset(0, 2.5),
            ),
          ],
        ),
        // A Row instead of Container.alignment: alignment makes the chip as
        // wide as its parent inside a Wrap.
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : inkOf(context),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
