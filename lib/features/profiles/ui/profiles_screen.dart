import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../../kids/ui/kids_entry.dart';
import '../../mom/ui/mom_shell.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/profile.dart';
import '../logic/profiles_provider.dart';
import 'avatar_picker_sheet.dart';
import 'avatar_view.dart';

class ProfilesScreen extends ConsumerWidget {
  const ProfilesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesProvider);
    final kidAccent = ref.watch(kidAccentProvider);
    final copy = ref.watch(appCopyProvider);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(color: pageBgOf(context)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EntranceAnimation(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(copy.greetingNow(), style: TextStyle(fontSize: 15, color: mutedInkOf(context))),
                        const SizedBox(height: 2),
                        Text(
                          copy.whoIsUsing,
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: inkOf(context)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: EntranceAnimation(
                    index: 1,
                    child: _ProfileCard(
                      profile: profiles[ProfileId.kid]!,
                      color: kidAccent,
                      subtitle: copy.kidProfileSubtitle,
                      icon: AppIcons.reels,
                      emphasized: true,
                      onTap: () => openKidsCorner(context, ref),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: EntranceAnimation(
                    index: 2,
                    child: _ProfileCard(
                      profile: profiles[ProfileId.mom]!,
                      color: brandOf(context),
                      subtitle: copy.parentProfileSubtitle,
                      icon: AppIcons.home,
                      floatDelay: const Duration(milliseconds: 900),
                      onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const MomShell())),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.color,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.emphasized = false,
    this.floatDelay = Duration.zero,
  });

  final Profile profile;
  final Color color;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  /// Kid card: soft wash + stronger border so it doesn’t blend with mom when both are pink.
  final bool emphasized;
  final Duration floatDelay;

  @override
  Widget build(BuildContext context) {
    final fill = emphasized
        ? Color.alphaBlend(color.withValues(alpha: isDarkOf(context) ? 0.22 : 0.10), cardColorOf(context))
        : cardColorOf(context);
    final borderColor = emphasized ? color.withValues(alpha: 0.34) : hairlineOf(context);
    final shadows = [
      ...softShadowOf(context),
      if (emphasized)
        BoxShadow(color: color.withValues(alpha: 0.18), blurRadius: 22, offset: const Offset(0, 10)),
    ];

    return Pressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor, width: emphasized ? 1.5 : 1),
          boxShadow: shadows,
        ),
        child: Stack(
          children: [
            Center(
              child: LayoutBuilder(
                builder: (context, c) {
                  final size = (c.maxHeight * 0.46).clamp(80.0, 160.0);
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FloatingMotion(
                        delay: floatDelay,
                        child: Hero(
                          tag: avatarHeroTag(profile.id),
                          child: AvatarView(profile: profile, size: size, color: color),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        profile.name,
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 15, color: mutedInkOf(context)),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: mutedInkOf(context)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            PositionedDirectional(
              top: 12,
              end: 12,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(minTapSize, minTapSize),
                onPressed: () => showAvatarPicker(context, profile.id, color),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withValues(alpha: 0.16)),
                  ),
                  child: Icon(AppIcons.edit, size: 18, color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
