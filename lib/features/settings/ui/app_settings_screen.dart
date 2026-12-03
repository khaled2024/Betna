import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../logic/app_language_provider.dart';
import '../logic/app_persona_provider.dart';
import '../logic/app_theme_mode_provider.dart';
import 'language_picker.dart';
import 'persona_picker.dart';
import 'theme_picker.dart';

class AppSettingsScreen extends ConsumerWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final persona = ref.watch(appPersonaProvider);
    final language = ref.watch(appLanguageProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    final copy = ref.watch(appCopyProvider);

    return IosPage(
      title: copy.settingsTitle,
      subtitle: copy.settingsSubtitle,
      emoji: '⚙️',
      pastel: persona.isFeminine ? Pastel.blush : Pastel.sky,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverToBoxAdapter(
            child: EntranceAnimation(
              child: LanguagePicker(
                selected: language,
                onSelect: (lang) async {
                  if (lang == language) return;
                  HapticFeedback.mediumImpact();
                  await ref.read(appLanguageProvider.notifier).setLanguage(lang);
                  if (context.mounted) {
                    showAppToast(
                      context,
                      ref.read(appCopyProvider).languageToast,
                      icon: AppIcons.sparkle,
                    );
                  }
                },
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverToBoxAdapter(
            child: EntranceAnimation(
              index: 1,
              child: ThemePicker(
                selected: themeMode,
                isArabic: language.isArabic,
                onSelect: (mode) async {
                  if (mode == themeMode) return;
                  HapticFeedback.mediumImpact();
                  await ref.read(appThemeModeProvider.notifier).setMode(mode);
                  if (context.mounted) {
                    showAppToast(
                      context,
                      ref.read(appCopyProvider).themeToast(mode.label(language.isArabic)),
                      icon: mode.icon,
                    );
                  }
                },
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverToBoxAdapter(
            child: EntranceAnimation(
              index: 2,
              child: PersonaPicker(
                selected: persona,
                onSelect: (p) async {
                  if (p == persona) return;
                  HapticFeedback.mediumImpact();
                  await ref.read(appPersonaProvider.notifier).setPersona(p);
                  if (context.mounted) {
                    showAppToast(
                      context,
                      ref.read(appCopyProvider).personaToast,
                      icon: AppIcons.sparkle,
                    );
                  }
                },
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}
