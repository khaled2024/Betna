import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/theme.dart';
import '../../../core/ui/motion.dart';
import '../data/profile.dart';

String avatarHeroTag(ProfileId id, {int? childSlot}) =>
    id == ProfileId.kid ? 'avatar-kid-${childSlot ?? 0}' : 'avatar-${id.name}';

class AvatarView extends StatelessWidget {
  const AvatarView({
    super.key,
    required this.profile,
    required this.size,
    required this.color,
  });

  final Profile profile;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final path = profile.imagePath;
    final hasImage = path != null && File(path).existsSync();
    final preset = hasImage ? null : profile.preset;

    final Widget? content = hasImage
        ? null
        : preset != null
        ? ClipOval(
            child: SvgPicture.asset(
              preset,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          )
        : EmojiIcon(profile.emoji, size: size * 0.55);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: Container(
        key: ValueKey('${profile.emoji}|$path|$preset'),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.12),
              color.withValues(alpha: 0.32),
            ],
          ),
          border: Border.all(
            color: isDarkOf(context) ? cardColorOf(context) : Colors.white,
            width: size * 0.04,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: size * 0.15,
              offset: Offset(0, size * 0.05),
            ),
          ],
          image: hasImage
              ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover)
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: content,
      ),
    );
  }
}
