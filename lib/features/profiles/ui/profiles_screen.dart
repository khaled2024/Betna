import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../../kids/ui/kids_entry.dart';
import '../../mom/ui/mom_shell.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/settings_nav.dart';
import '../data/profile.dart';
import '../logic/profiles_provider.dart';
import 'avatar_picker_sheet.dart';
import 'avatar_view.dart';

class ProfilesScreen extends ConsumerWidget {
  const ProfilesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesProvider);
    final kids = ref.watch(kidProfilesProvider);
    final activeChild = ref.watch(activeChildIndexProvider);
    final copy = ref.watch(appCopyProvider);
    final brand = brandOf(context);
    final dark = isDarkOf(context);
    final nowLabel = copy.t('دلوقتي', 'Now');

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? const [Color(0xFF14111D), Color(0xFF1D1829), Color(0xFF14111D)]
                : [
                    const Color(0xFFFFFAF5),
                    Color.alphaBlend(
                      brand.withValues(alpha: 0.06),
                      const Color(0xFFFDF8FA),
                    ),
                    const Color(0xFFF5F3FC),
                  ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Soft ambient corner glows
            Positioned(
              top: -90,
              right: -70,
              child: IgnorePointer(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: brand.withValues(alpha: dark ? 0.14 : 0.10),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -100,
              left: -80,
              child: IgnorePointer(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(
                      0xFFFFB347,
                    ).withValues(alpha: dark ? 0.09 : 0.11),
                  ),
                ),
              ),
            ),

            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 600;
                  final crossAxisCount = kids.length == 1
                      ? 1
                      : (wide && kids.length >= 3 ? 3 : 2);

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      // Header
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 28 : 20,
                          14,
                          wide ? 28 : 20,
                          6,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: EntranceAnimation(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: brand.withValues(
                                            alpha: dark ? 0.2 : 0.11,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                        child: Text(
                                          copy.greetingNow(),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: brand,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        copy.whoIsUsing,
                                        style: TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.5,
                                          height: 1.15,
                                          color: inkOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                _HeaderIconButton(
                                  icon: AppIcons.settings,
                                  onTap: () => openAppSettings(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Kids section label
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 28 : 22,
                          18,
                          wide ? 28 : 22,
                          10,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _SectionPill(
                            emoji: '✨',
                            label: copy.t('ركن الأطفال', 'Kids Corner'),
                            color: inkOf(context),
                          ),
                        ),
                      ),

                      // Kids 2-column expressive grid
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          horizontal: wide ? 28 : 20,
                        ),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: kids.length == 1
                                    ? 1.55
                                    : (wide ? 0.95 : 0.84),
                              ),
                          delegate: SliverChildBuilderDelegate((context, slot) {
                            final kid = kids[slot];
                            return EntranceAnimation(
                              index: slot + 1,
                              child: _KidProfileTile(
                                profile: kid,
                                color: kid.accent,
                                subtitle: copy.kidProfileSubtitle,
                                selected: slot == activeChild,
                                activeLabel: slot == activeChild
                                    ? nowLabel
                                    : null,
                                childSlot: slot,
                                floatDelay: Duration(milliseconds: slot * 350),
                                onTap: () async {
                                  HapticFeedback.selectionClick();
                                  await ref
                                      .read(profilesProvider.notifier)
                                      .setActiveChild(slot);
                                  if (!context.mounted) return;
                                  await openKidsCorner(context, ref);
                                },
                              ),
                            );
                          }, childCount: kids.length),
                        ),
                      ),

                      // Parent section label
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 28 : 22,
                          24,
                          wide ? 28 : 22,
                          10,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _SectionPill(
                            emoji: '🏡',
                            label: copy.t('مساحة الأهل', 'Parent Space'),
                            color: inkOf(context),
                          ),
                        ),
                      ),

                      // Mom / Parent Hero Banner Card
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          wide ? 28 : 20,
                          0,
                          wide ? 28 : 20,
                          28,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: EntranceAnimation(
                            index: kids.length + 1,
                            child: _ParentHeroCard(
                              profile: profiles[ProfileId.mom]!,
                              color: brand,
                              subtitle: copy.parentProfileSubtitle,
                              enterLabel: copy.t('ادخلي', 'Open'),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.push(
                                  context,
                                  CupertinoPageRoute(
                                    builder: (_) => const MomShell(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: cardColorOf(context),
          shape: BoxShape.circle,
          border: Border.all(color: hairlineOf(context)),
          boxShadow: softShadowOf(context),
        ),
        child: Icon(icon, size: 21, color: inkOf(context)),
      ),
    );
  }
}

class _SectionPill extends StatelessWidget {
  const _SectionPill({
    required this.emoji,
    required this.label,
    required this.color,
  });

  final String emoji;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
  }
}

/// Playful, tactile character tile for each child.
class _KidProfileTile extends StatelessWidget {
  const _KidProfileTile({
    required this.profile,
    required this.color,
    required this.subtitle,
    required this.selected,
    required this.activeLabel,
    required this.childSlot,
    required this.floatDelay,
    required this.onTap,
  });

  final Profile profile;
  final Color color;
  final String subtitle;
  final bool selected;
  final String? activeLabel;
  final int childSlot;
  final Duration floatDelay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final base = cardColorOf(context);
    final topTint = Color.alphaBlend(
      color.withValues(alpha: dark ? 0.28 : 0.16),
      base,
    );
    final bottomTint = Color.alphaBlend(
      color.withValues(alpha: dark ? 0.12 : 0.05),
      base,
    );

    return Pressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [topTint, bottomTint],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.28),
            width: selected ? 2.2 : 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: dark ? 0.22 : 0.18),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              // Soft decorative corner bubble
              Positioned(
                top: -28,
                left: -22,
                child: IgnorePointer(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: dark ? 0.16 : 0.12),
                    ),
                  ),
                ),
              ),

              // Center character & name
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 34, 12, 14),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FloatingMotion(
                        delay: floatDelay,
                        distance: 5,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(
                              alpha: dark ? 0.15 : 0.9,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.24),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Hero(
                            tag: avatarHeroTag(
                              profile.id,
                              childSlot: childSlot,
                            ),
                            child: AvatarView(
                              profile: profile,
                              size: 76,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: dark ? Colors.white : color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Active "Now" pill
              if (activeLabel != null)
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            AppIcons.check,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            activeLabel!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Edit pencil button
              PositionedDirectional(
                top: 4,
                end: 4,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(minTapSize, minTapSize),
                  onPressed: () => showAvatarPicker(
                    context,
                    profile.id,
                    color,
                    childSlot: childSlot,
                  ),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: cardColorOf(context).withValues(alpha: 0.88),
                      shape: BoxShape.circle,
                      border: Border.all(color: color.withValues(alpha: 0.22)),
                    ),
                    child: Icon(AppIcons.edit, size: 15, color: color),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Distinct horizontal banner card for Mom / Parent space.
class _ParentHeroCard extends StatelessWidget {
  const _ParentHeroCard({
    required this.profile,
    required this.color,
    required this.subtitle,
    required this.enterLabel,
    required this.onTap,
  });

  final Profile profile;
  final Color color;
  final String subtitle;
  final String enterLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: dark
                ? [
                    Color.alphaBlend(
                      color.withValues(alpha: 0.24),
                      cardColorOf(context),
                    ),
                    cardColorOf(context),
                  ]
                : [
                    Colors.white,
                    Color.alphaBlend(
                      color.withValues(alpha: 0.08),
                      Colors.white,
                    ),
                  ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: color.withValues(alpha: 0.26), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: dark ? 0.22 : 0.14),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            // Mom Avatar with soft ring
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color.withValues(alpha: 0.35),
                    color.withValues(alpha: 0.10),
                  ],
                ),
              ),
              child: FloatingMotion(
                delay: const Duration(milliseconds: 600),
                distance: 4,
                child: Hero(
                  tag: avatarHeroTag(profile.id),
                  child: AvatarView(profile: profile, size: 70, color: color),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Name + Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: dark ? Colors.white : inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(AppIcons.home, size: 14, color: color),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: mutedInkOf(context),
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Edit + Enter controls
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(minTapSize, minTapSize),
                  onPressed: () => showAvatarPicker(context, profile.id, color),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: color.withValues(alpha: 0.18)),
                    ),
                    child: Icon(AppIcons.edit, size: 16, color: color),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    enterLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
