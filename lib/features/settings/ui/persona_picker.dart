import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/motion.dart';
import '../data/app_persona.dart';
import '../logic/app_copy.dart';

/// Hero picker: morphing wash + sliding segment + live speech preview.
class PersonaPicker extends StatelessWidget {
  const PersonaPicker({super.key, required this.selected, required this.onSelect});

  final AppPersona selected;
  final ValueChanged<AppPersona> onSelect;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final arabic = copy.isArabic;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            selected.accentSoft,
            cardColorOf(context),
            selected.accent.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: selected.accent.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: selected.accent.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -30,
            start: selected.isFeminine ? -20 : null,
            end: selected.isFeminine ? null : -20,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 320),
              opacity: 0.35,
              child: EmojiIcon(selected.emoji, size: 120),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: selected.gradient),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: selected.accent.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(selected.icon, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.whoIsUsing,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: inkOf(context)),
                          ),
                          const SizedBox(height: 2),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 250),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected.accent,
                            ),
                            child: Text(selected.subtitle(arabic)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _SegmentTrack(selected: selected, onSelect: onSelect, isArabic: arabic),
                const SizedBox(height: 16),
                _SpeechPreview(persona: selected),
                const SizedBox(height: 14),
                _ColorStrip(persona: selected, isArabic: arabic),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTrack extends StatelessWidget {
  const _SegmentTrack({
    required this.selected,
    required this.onSelect,
    required this.isArabic,
  });

  final AppPersona selected;
  final ValueChanged<AppPersona> onSelect;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final options = [AppPersona.feminine, AppPersona.masculine];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = (constraints.maxWidth - 8) / 2;
        final index = options.indexOf(selected);
        final align = index == 0
            ? AlignmentDirectional.centerStart
            : AlignmentDirectional.centerEnd;

        return Container(
          height: 108,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: cardColorOf(context).withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cardColorOf(context)),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                alignment: align,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  width: w,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: selected.gradient,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: selected.accent.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final p in options)
                    Expanded(
                      child: _SegmentCell(
                        persona: p,
                        selected: selected == p,
                        isArabic: isArabic,
                        onTap: () => onSelect(p),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SegmentCell extends StatelessWidget {
  const _SegmentCell({
    required this.persona,
    required this.selected,
    required this.isArabic,
    required this.onTap,
  });

  final AppPersona persona;
  final bool selected;
  final bool isArabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : mutedInkOf(context);
    final soft = selected ? Colors.white.withValues(alpha: 0.9) : mutedInkOf(context);

    return Pressable(
      onTap: onTap,
      child: SizedBox.expand(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              scale: selected ? 1.12 : 1,
              child: Icon(persona.icon, size: 30, color: fg),
            ),
            const SizedBox(height: 6),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: fg,
                height: 1.1,
              ),
              child: Text(persona.callWord(isArabic)),
            ),
            const SizedBox(height: 2),
            Text(
              persona.label(isArabic),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: soft),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeechPreview extends StatelessWidget {
  const _SpeechPreview({required this.persona});

  final AppPersona persona;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(8),
          topLeft: Radius.circular(20),
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        border: Border.all(color: persona.accent.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: persona.accent.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: persona.accentSoft, shape: BoxShape.circle),
            child: Icon(AppIcons.sparkle, size: 18, color: persona.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentAppCopy().t('مثال الكلام', 'Speech sample'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: persona.accent.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.15),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                    AppCopy(persona: persona, language: currentAppCopy().language).personaSample,
                    key: ValueKey('${persona.name}-${currentAppCopy().language.name}'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: inkOf(context),
                      height: 1.35,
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

class _ColorStrip extends StatelessWidget {
  const _ColorStrip({required this.persona, required this.isArabic});

  final AppPersona persona;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final shades = [
      persona.accent,
      Color.lerp(persona.accent, Colors.white, 0.25)!,
      Color.lerp(persona.accent, Colors.black, 0.12)!,
      persona.accentSoft,
    ];
    final accentLabel = persona.colorLabel(isArabic);
    final caption = isArabic ? 'اللون الطاغي: $accentLabel' : 'Accent: $accentLabel';

    return Row(
      children: [
        for (final (i, c) in shades.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: i == 0 ? 28 : 22,
            height: i == 0 ? 28 : 22,
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: persona.accent.withValues(alpha: 0.2),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: i == 0 ? const Icon(AppIcons.check, size: 14, color: Colors.white) : null,
          ),
        ],
        const Spacer(),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: persona.accent),
          child: Text(caption),
        ),
      ],
    );
  }
}
