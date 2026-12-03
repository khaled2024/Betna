import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../data/app_language.dart';
import '../logic/app_copy.dart';

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key, required this.selected, required this.onSelect});

  final AppLanguage selected;
  final ValueChanged<AppLanguage> onSelect;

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
                child: Icon(AppIcons.book, color: brand, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.isArabic ? 'لغة التطبيق' : 'App language',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: inkOf(context)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selected.isArabic
                          ? 'الواجهة والحواديت والمساعد'
                          : 'UI, stories & assistant',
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
              for (final lang in AppLanguage.values) ...[
                if (lang != AppLanguage.values.first) const SizedBox(width: 10),
                Expanded(
                  child: _LangCard(
                    language: lang,
                    selected: selected == lang,
                    accent: brand,
                    onTap: () => onSelect(lang),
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

class _LangCard extends StatelessWidget {
  const _LangCard({
    required this.language,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = currentAppCopy();
    final blurb = language.isArabic
        ? ui.t('حواديت عربي', 'Arabic stories')
        : ui.t('حواديت إنجليزي', 'English stories');
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.12) : chipColorOf(context),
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
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: (selected ? accent : mutedInkOf(context)).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Text(
                language.emoji,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                  color: selected ? accent : inkOf(context),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              language.label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: selected ? accent : inkOf(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              blurb,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? accent.withValues(alpha: 0.9) : mutedInkOf(context),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: selected ? 1 : 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  ui.t('مختار', 'Selected'),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
