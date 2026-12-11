import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../features/settings/logic/app_copy.dart';
import '../utils/dates.dart';
import 'app_icons.dart';
import 'motion.dart';

const momGradient = feminineGradient;
const kidGradient = [kidColor, Color(0xFFFFA47A)];
const aiGradient = [feminineAccent, Color(0xFF4FACFE)];

/// Soft two-stop gradient from any accent (kid pink/blue, brand, …).
List<Color> gradientFor(Color accent, {bool dark = false}) {
  final soft = Color.lerp(accent, Colors.white, dark ? 0.22 : 0.28) ?? accent;
  return [accent, soft];
}

/// Soft card fill with a darker matching color for its text.
class Pastel {
  const Pastel(this.fill, this.accent);

  final Color fill;
  final Color accent;

  static const lilac = Pastel(Color(0xFFEDE7FB), Color(0xFF5B48A8));
  static const mint = Pastel(Color(0xFFDDF4E8), Color(0xFF1E7F52));
  static const peach = Pastel(Color(0xFFFFE5D6), Color(0xFFC2532A));
  static const butter = Pastel(Color(0xFFFFF1C2), Color(0xFF9A6E00));
  static const sky = Pastel(Color(0xFFDDEBFF), Color(0xFF2A62C4));
  static const blush = Pastel(Color(0xFFFFE1EA), Color(0xFFC93D6B));

  /// Soft banner tinted from a live accent (kid pink/blue or persona brand).
  factory Pastel.fromAccent(Color accent) {
    final fill = Color.alphaBlend(accent.withValues(alpha: 0.16), const Color(0xFFFFFFFF));
    final text = Color.lerp(accent, const Color(0xFF1F1B24), 0.22) ?? accent;
    return Pastel(fill, text);
  }

  /// Soft tinted surface that stays readable in both light and dark themes.
  Pastel resolve(BuildContext context) {
    if (!isDarkOf(context)) return this;
    final base = cardColorOf(context);
    return Pastel(
      Color.alphaBlend(accent.withValues(alpha: 0.22), base),
      Color.lerp(accent, Colors.white, 0.38) ?? accent,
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
    final endFill = Color.lerp(
      tone.fill,
      dark ? Colors.black : Colors.white,
      dark ? 0.12 : 0.36,
    )!;
    final border = dark
        ? tone.accent.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.82);
    return Pressable(
      onTap: onTap,
      child: Container(
        height: height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tone.fill, endFill],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: border, width: 1.4),
          boxShadow: [
            BoxShadow(
              color: tone.accent.withValues(alpha: dark ? 0.22 : 0.13),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -18,
              bottom: -18,
              child: IgnorePointer(
                child: Container(
                  width: emojiSize * 1.45,
                  height: emojiSize * 1.45,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tone.accent.withValues(alpha: dark ? 0.14 : 0.08),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: -6,
              bottom: -6,
              child: Transform.rotate(
                angle: -0.16,
                child: FloatingMotion(
                  distance: 3,
                  child: EmojiIcon(emoji, size: emojiSize),
                ),
              ),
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
                            fontSize: 18,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: tone.accent,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (badge != null)
                        Container(
                          constraints: const BoxConstraints(minWidth: 28),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: tone.accent, borderRadius: BorderRadius.circular(14)),
                          alignment: Alignment.center,
                          child: Text(
                            badge!,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: emojiSize * 0.6),
                      child: Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: tone.accent.withValues(alpha: 0.9),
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
    final fill = colors?.first ?? brandOf(context);
    final isNeutral = fill == Colors.white || fill == cardColorOf(context);
    final gradientColors = isNeutral
        ? null
        : (colors != null && colors!.length >= 2)
        ? colors!
        : [fill, Color.lerp(fill, Colors.white, 0.16)!];
    final enabled = onTap != null && !loading;
    return Pressable(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onTap == null ? 0.45 : 1,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: isNeutral ? fill : null,
            gradient: gradientColors == null
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradientColors,
                  ),
            borderRadius: BorderRadius.circular(height / 2),
            border: isNeutral
                ? Border.all(color: hairlineOf(context))
                : Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1,
                  ),
            boxShadow: isNeutral || onTap == null
                ? null
                : [
                    BoxShadow(
                      color: fill.withValues(alpha: 0.34),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                CupertinoActivityIndicator(color: foreground)
              else if (icon != null)
                Icon(icon, color: foreground, size: 22)
              else if (emoji != null)
                EmojiIcon(emoji!, size: 20),
              if (loading || icon != null || emoji != null) const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(color: foreground, fontSize: 17, fontWeight: FontWeight.w700),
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
            boxShadow: softShadowOf(context),
            border: isDarkOf(context) ? Border.all(color: hairlineOf(context)) : null,
          ),
          child: Icon(icon, color: iconColor, size: 22),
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
            fontSize: emoji == null ? 30 : 26,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: emoji == null ? inkOf(context) : tone.accent,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w500,
              color: emoji == null ? mutedInkOf(context) : tone.accent.withValues(alpha: 0.9),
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
                constraints: const BoxConstraints(minHeight: 114),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tone.fill,
                      Color.lerp(
                        tone.fill,
                        isDarkOf(context) ? Colors.black : Colors.white,
                        isDarkOf(context) ? 0.12 : 0.35,
                      )!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDarkOf(context)
                        ? tone.accent.withValues(alpha: 0.28)
                        : Colors.white.withValues(alpha: 0.85),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tone.accent.withValues(
                        alpha: isDarkOf(context) ? 0.22 : 0.12,
                      ),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    PositionedDirectional(
                      end: -22,
                      bottom: -22,
                      child: IgnorePointer(
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: tone.accent.withValues(
                              alpha: isDarkOf(context) ? 0.14 : 0.08,
                            ),
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: -8,
                      bottom: -10,
                      child: Transform.rotate(
                        angle: -0.16,
                        child: FloatingMotion(
                          distance: 3,
                          child: EmojiIcon(emoji!, size: 84),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        18,
                        18,
                        96,
                        18,
                      ),
                      child: texts,
                    ),
                  ],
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
          color: selected ? chipColor : chipColorOf(context),
          borderRadius: BorderRadius.circular(minTapSize / 2),
          border: Border.all(color: selected ? chipColor : hairlineOf(context)),
          boxShadow: selected
              ? [BoxShadow(color: chipColor.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))]
              : null,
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
