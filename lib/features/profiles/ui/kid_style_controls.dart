import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../data/kid_style.dart';

class KidGenderToggle extends StatelessWidget {
  const KidGenderToggle({
    super.key,
    required this.selected,
    required this.accent,
    required this.onSelect,
    this.isArabic = true,
  });

  final KidGender selected;
  final Color accent;
  final ValueChanged<KidGender> onSelect;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pageBgOf(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final g in KidGender.values)
            Expanded(
              child: Pressable(
                onTap: () => onSelect(g),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selected == g ? accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: selected == g
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(g.icon, size: 22, color: selected == g ? Colors.white : mutedInkOf(context)),
                      const SizedBox(width: 6),
                      Text(
                        g.label(isArabic),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: selected == g ? Colors.white : inkOf(context),
                        ),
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

class KidColorRow extends StatelessWidget {
  const KidColorRow({super.key, required this.selected, required this.onSelect});

  final Color selected;
  final ValueChanged<Color> onSelect;

  @override
  Widget build(BuildContext context) {
    final selectedArgb = selected.toARGB32();
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in kidAccentChoices)
          Pressable(
            onTap: () => onSelect(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selectedArgb == c.toARGB32() ? inkOf(context) : Colors.white,
                  width: selectedArgb == c.toARGB32() ? 2.5 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: c.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: selectedArgb == c.toARGB32()
                  ? const Icon(AppIcons.check, size: 18, color: Colors.white)
                  : null,
            ),
          ),
      ],
    );
  }
}
