import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../logic/app_language_provider.dart';
import '../logic/app_persona_provider.dart';
import '../logic/app_theme_mode_provider.dart';
import '../logic/game_sfx_provider.dart';
import '../logic/splash_sound_provider.dart';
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
    final splashSound = ref.watch(splashSoundEnabledProvider);
    final gameSfx = ref.watch(gameSfxEnabledProvider);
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
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverToBoxAdapter(
            child: EntranceAnimation(
              index: 3,
              child: _SplashSoundCard(
                enabled: splashSound,
                isArabic: language.isArabic,
                onChanged: (val) async {
                  HapticFeedback.selectionClick();
                  await ref
                      .read(splashSoundEnabledProvider.notifier)
                      .setEnabled(val);
                  if (context.mounted) {
                    showAppToast(
                      context,
                      val
                          ? copy.t(
                              'تم تشغيل نغمة شاشة البداية 🎵',
                              'Splash sound enabled 🎵',
                            )
                          : copy.t(
                              'تم إيقاف نغمة شاشة البداية 🔇',
                              'Splash sound muted 🔇',
                            ),
                      icon: val
                          ? Icons.music_note_rounded
                          : Icons.volume_off_rounded,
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
              index: 4,
              child: _SettingsSwitchCard(
                switchKey: const Key('game-sfx-switch'),
                enabled: gameSfx,
                icon: gameSfx
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                title: language.isArabic
                    ? 'أصوات الألعاب والمؤثرات'
                    : 'Game sound effects',
                subtitle: language.isArabic
                    ? 'أصوات التفاعل، البيانو، تركيب البازل، والفوز'
                    : 'Pops, jigsaw snaps, piano notes & win chimes',
                onChanged: (val) async {
                  HapticFeedback.selectionClick();
                  await ref
                      .read(gameSfxEnabledProvider.notifier)
                      .setEnabled(val);
                  if (context.mounted) {
                    showAppToast(
                      context,
                      val
                          ? copy.t(
                              'تم تشغيل أصوات الألعاب 🔊',
                              'Game sound effects enabled 🔊',
                            )
                          : copy.t(
                              'تم كتم أصوات الألعاب 🔇',
                              'Game sound effects muted 🔇',
                            ),
                      icon: val
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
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

class _SettingsSwitchCard extends StatelessWidget {
  const _SettingsSwitchCard({
    required this.switchKey,
    required this.enabled,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  final Key switchKey;
  final bool enabled;
  final IconData icon;
  final String title;
  final String subtitle;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: brand, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: mutedInkOf(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            key: switchKey,
            value: enabled,
            activeTrackColor: brand,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SplashSoundCard extends StatelessWidget {
  const _SplashSoundCard({
    required this.enabled,
    required this.isArabic,
    required this.onChanged,
  });

  final bool enabled;
  final bool isArabic;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              enabled ? Icons.music_note_rounded : Icons.volume_off_rounded,
              color: brand,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? 'صوت شاشة البداية' : 'Splash screen sound',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isArabic
                      ? 'نغمة البيت الدافي صباحاً والبيانو مساءً'
                      : 'Morning home chime & evening piano',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: mutedInkOf(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            key: const Key('splash-sound-switch'),
            value: enabled,
            activeTrackColor: brand,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
