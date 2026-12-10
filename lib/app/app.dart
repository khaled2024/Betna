import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/home_screen_widget.dart';
import '../features/profiles/ui/profiles_screen.dart';
import '../features/settings/logic/app_language_provider.dart';
import '../features/settings/logic/app_persona_provider.dart';
import '../features/settings/logic/app_theme_mode_provider.dart';
import 'splash_screen.dart';
import 'theme.dart';

class HomeApp extends ConsumerWidget {
  const HomeApp({super.key, this.showSplash = true});

  final bool showSplash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final persona = ref.watch(appPersonaProvider);
    final language = ref.watch(appLanguageProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    ref.listen(appLanguageProvider, (_, _) {
      unawaited(HomeScreenWidget.sync().catchError((_) {}));
    });
    ref.listen(appPersonaProvider, (_, _) {
      unawaited(HomeScreenWidget.sync().catchError((_) {}));
    });
    final light = buildLightTheme(accent: persona.accent);
    final dark = buildDarkTheme(accent: persona.accent);

    return MaterialApp(
      title: language.isArabic ? 'بيتنا' : 'Our Home',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: themeMode.material,
      locale: language.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final brightness = Theme.of(context).brightness;
        final overlay = brightness == Brightness.dark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: AppPalette.dark.page,
                systemNavigationBarIconBrightness: Brightness.light,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: AppPalette.light.page,
                systemNavigationBarIconBrightness: Brightness.dark,
              );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: MediaQuery(
            data: media.copyWith(supportsShowingSystemContextMenu: false),
            child: AnimatedTheme(
              data: Theme.of(context),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              child: Directionality(
                textDirection: language.textDirection,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
      home: showSplash ? const SplashScreen() : const ProfilesScreen(),
    );
  }
}
