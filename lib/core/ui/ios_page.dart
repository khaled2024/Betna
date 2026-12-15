import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'app_icons.dart';
import 'fancy.dart';
import 'motion.dart';

/// Scrolling page that opens with the shared [ScreenHeader].
class IosPage extends StatelessWidget {
  const IosPage({
    super.key,
    required this.title,
    required this.slivers,
    this.trailing,
    this.floatingActionButton,
    this.subtitle,
    this.emoji,
    this.pastel = Pastel.lilac,
  });

  final String title;
  final List<Widget> slivers;
  final Widget? trailing;
  final Widget? floatingActionButton;
  final String? subtitle;
  final String? emoji;
  final Pastel pastel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(
            child: ScreenHeader(title: title, subtitle: subtitle, trailing: trailing, emoji: emoji, pastel: pastel),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 4)),
          ...slivers,
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

/// Rounded tinted square with a colored icon.
class IosIconBox extends StatelessWidget {
  const IosIconBox({super.key, required this.icon, required this.color, this.size = 34});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDarkOf(context) ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(size * 0.30),
      ),
      child: Icon(icon, color: color, size: size * 0.54),
    );
  }
}

/// Section header text for grouped lists.
class IosSectionHeader extends StatelessWidget {
  const IosSectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: 14.5, color: mutedInkOf(context), fontWeight: FontWeight.w700),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.emoji, required this.title, required this.message});

  final String emoji;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
      child: EntranceAnimation(
        child: Column(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: cardColorOf(context),
                shape: BoxShape.circle,
                boxShadow: softShadowOf(context),
                border: Border.all(color: hairlineOf(context), width: 1),
              ),
              alignment: Alignment.center,
              child: EmojiIcon(emoji, size: 48),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: inkOf(context)),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, height: 1.5, color: mutedInkOf(context)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating gradient pill for the main add action of a page.
class IosAddButton extends StatelessWidget {
  const IosAddButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = AppIcons.add,
    this.colors,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  /// Defaults to the live brand gradient (pink/blue from persona).
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final fill = colors?.first ?? brandOf(context);
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onPressed,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: tactileDecoration(
          fill: fill,
          border: Color.lerp(fill, Colors.black, 0.14)!,
          rim: Color.lerp(fill, Colors.black, 0.28)!,
          radius: 26,
          borderWidth: 1.5,
          rimHeight: 3.5,
          dark: dark,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15.5),
            ),
          ],
        ),
      ),
    );
  }
}
