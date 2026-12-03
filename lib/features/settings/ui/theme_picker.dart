import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/ui/motion.dart';
import '../data/app_theme_mode.dart';

class ThemePicker extends StatelessWidget {
  const ThemePicker({
    super.key,
    required this.selected,
    required this.isArabic,
    required this.onSelect,
  });

  final AppThemeMode selected;
  final bool isArabic;
  final ValueChanged<AppThemeMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecorationOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: brand.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.contrast_rounded, color: brand, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'المظهر' : 'Appearance',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: inkOf(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic ? 'فاتح، داكن، أو حسب الجهاز' : 'Light, dark, or match device',
                      style: TextStyle(fontSize: 13, color: mutedInkOf(context), fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final mode in AppThemeMode.values) ...[
                if (mode != AppThemeMode.values.first) const SizedBox(width: 8),
                Expanded(
                  child: _ThemeCard(
                    mode: mode,
                    selected: selected == mode,
                    isArabic: isArabic,
                    accent: brand,
                    onTap: () => onSelect(mode),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.mode,
    required this.selected,
    required this.isArabic,
    required this.accent,
    required this.onTap,
  });

  final AppThemeMode mode;
  final bool selected;
  final bool isArabic;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final previewPage = switch (mode) {
      AppThemeMode.light => AppPalette.light.page,
      AppThemeMode.dark => AppPalette.dark.page,
      AppThemeMode.system => isDarkOf(context) ? AppPalette.dark.page : AppPalette.light.page,
    };
    final previewCard = switch (mode) {
      AppThemeMode.light => AppPalette.light.card,
      AppThemeMode.dark => AppPalette.dark.card,
      AppThemeMode.system => isDarkOf(context) ? AppPalette.dark.card : AppPalette.light.card,
    };
    final previewInk = switch (mode) {
      AppThemeMode.light => AppPalette.light.ink,
      AppThemeMode.dark => AppPalette.dark.ink,
      AppThemeMode.system => isDarkOf(context) ? AppPalette.dark.ink : AppPalette.light.ink,
    };

    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.12) : pageBgOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? accent : hairlineOf(context),
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: previewPage,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: hairlineOf(context).withValues(alpha: 0.7)),
              ),
              padding: const EdgeInsets.all(6),
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: previewCard,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: previewInk.withValues(alpha: 0.12)),
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 5),
                      child: Container(
                        width: 18,
                        height: 4,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Icon(mode.icon, size: 20, color: selected ? accent : inkOf(context)),
            const SizedBox(height: 6),
            Text(
              mode.label(isArabic),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: selected ? accent : inkOf(context),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              mode.subtitle(isArabic),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: selected ? accent.withValues(alpha: 0.9) : mutedInkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
