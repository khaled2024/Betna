import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Fallback kid pink — prefer [kidAccentProvider] / [Profile.accent] for live color.
const kidColor = Color(0xFFFF6F9C);

/// Soft rose — feminine persona brand.
const feminineAccent = Color(0xFFE45C8A);
const feminineSoft = Color(0xFFFFE1EA);
const feminineGradient = [feminineAccent, Color(0xFFFF8FB4)];

/// Calm sky blue — masculine persona brand.
const masculineAccent = Color(0xFF4B8FE8);
const masculineSoft = Color(0xFFDDEBFF);
const masculineGradient = [masculineAccent, Color(0xFF7EB6F5)];

/// Default / fallback brand (feminine). Prefer [brandOf] so the color follows settings.
const momColor = feminineAccent;

/// Live brand accent from the current [ThemeData].
Color brandOf(BuildContext context) => Theme.of(context).colorScheme.primary;

List<Color> brandGradientOf(BuildContext context) {
  final accent = brandOf(context);
  final soft = Color.lerp(accent, Colors.white, isDarkOf(context) ? 0.22 : 0.28) ?? accent;
  return [accent, soft];
}

bool isDarkOf(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

/// Warm "rice paper" page background (light fallback). Prefer [pageBgOf].
const groupedBackground = Color(0xFFF7F5F2);

/// Main text color (light fallback). Prefer [inkOf].
const ink = Color(0xFF1F1B24);

/// Secondary text (light fallback). Prefer [mutedInkOf].
const mutedInk = Color(0xFF5E5868);

/// Fresh green for "done" and success states.
const successColor = Color(0xFF15803D);

/// Amber for "needs attention"; system orange is too light on white.
const warningColor = Color(0xFFB45309);

/// Red for destructive actions and errors.
const dangerColor = Color(0xFFDC2626);

/// Warm terracotta for food accents, matching the pot in the app icon.
const foodColor = Color(0xFFC2532A);

/// Hairline border for white cards on the paper background (light fallback).
const hairline = Color(0xFFECE8E3);

/// One corner radius for cards across the app.
const cardRadius = 22.0;

/// Clay-style lift (light fallback). Prefer [softShadowOf].
const softShadow = [
  BoxShadow(color: Color(0x142A1E3C), blurRadius: 24, offset: Offset(0, 10)),
  BoxShadow(color: Color(0x0A2A1E3C), blurRadius: 4, offset: Offset(0, 1)),
];

/// App surface / text tokens that switch with light and dark themes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.page,
    required this.card,
    required this.ink,
    required this.muted,
    required this.hairline,
    required this.chip,
    required this.shadow,
    required this.success,
    required this.warning,
    required this.danger,
    required this.food,
  });

  final Color page;
  final Color card;
  final Color ink;
  final Color muted;
  final Color hairline;
  final Color chip;
  final List<BoxShadow> shadow;
  final Color success;
  final Color warning;
  final Color danger;
  final Color food;

  /// Warm rice-paper day theme.
  static const light = AppPalette(
    page: Color(0xFFF7F5F2),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF1F1B24),
    muted: Color(0xFF5E5868),
    hairline: Color(0xFFECE8E3),
    chip: Color(0xFFFFFFFF),
    shadow: softShadow,
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    danger: Color(0xFFDC2626),
    food: Color(0xFFC2532A),
  );

  /// Warm charcoal night — soft plum undertone, not cold blue-grey.
  static const dark = AppPalette(
    page: Color(0xFF121015),
    card: Color(0xFF1E1A24),
    ink: Color(0xFFF3EEF6),
    muted: Color(0xFFA89EB3),
    hairline: Color(0xFF322C3A),
    chip: Color(0xFF26212C),
    shadow: [
      BoxShadow(color: Color(0x66000000), blurRadius: 28, offset: Offset(0, 12)),
      BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1)),
    ],
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    food: Color(0xFFE07A52),
  );

  @override
  AppPalette copyWith({
    Color? page,
    Color? card,
    Color? ink,
    Color? muted,
    Color? hairline,
    Color? chip,
    List<BoxShadow>? shadow,
    Color? success,
    Color? warning,
    Color? danger,
    Color? food,
  }) {
    return AppPalette(
      page: page ?? this.page,
      card: card ?? this.card,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      hairline: hairline ?? this.hairline,
      chip: chip ?? this.chip,
      shadow: shadow ?? this.shadow,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      food: food ?? this.food,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      page: Color.lerp(page, other.page, t)!,
      card: Color.lerp(card, other.card, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      chip: Color.lerp(chip, other.chip, t)!,
      shadow: t < 0.5 ? shadow : other.shadow,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      food: Color.lerp(food, other.food, t)!,
    );
  }
}

AppPalette paletteOf(BuildContext context) =>
    Theme.of(context).extension<AppPalette>() ?? AppPalette.light;

Color pageBgOf(BuildContext context) => paletteOf(context).page;
Color cardColorOf(BuildContext context) => paletteOf(context).card;
Color inkOf(BuildContext context) => paletteOf(context).ink;
Color mutedInkOf(BuildContext context) => paletteOf(context).muted;
Color hairlineOf(BuildContext context) => paletteOf(context).hairline;
Color chipColorOf(BuildContext context) => paletteOf(context).chip;
Color successOf(BuildContext context) => paletteOf(context).success;
Color warningOf(BuildContext context) => paletteOf(context).warning;
Color dangerOf(BuildContext context) => paletteOf(context).danger;
Color foodOf(BuildContext context) => paletteOf(context).food;
List<BoxShadow> softShadowOf(BuildContext context) => paletteOf(context).shadow;

BoxDecoration cardDecorationOf(BuildContext context) => BoxDecoration(
      color: cardColorOf(context),
      borderRadius: const BorderRadius.all(Radius.circular(cardRadius)),
      boxShadow: softShadowOf(context),
      border: isDarkOf(context) ? Border.all(color: hairlineOf(context)) : null,
    );

BoxDecoration sectionDecorationOf(BuildContext context) => BoxDecoration(
      color: cardColorOf(context),
      borderRadius: const BorderRadius.all(Radius.circular(cardRadius)),
      boxShadow: softShadowOf(context),
      border: isDarkOf(context) ? Border.all(color: hairlineOf(context)) : null,
    );

/// Legacy aliases — prefer the `*Of(context)` helpers above.
const sectionDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
  boxShadow: softShadow,
);

const cardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
  boxShadow: softShadow,
);

/// Icon sizes, so icons don't drift between 20, 22, 24 and 28 across screens.
abstract final class IconSizes {
  static const double sm = 18;
  static const double md = 24;
  static const double lg = 32;
}

/// Minimum tap area (iOS 44pt).
const minTapSize = 44.0;

const appFont = 'Tajawal';

Color _accentForBrightness(Color accent, Brightness brightness) {
  if (brightness == Brightness.light) return accent;
  // Lift brand accents slightly so they stay vivid on charcoal.
  return Color.lerp(accent, Colors.white, 0.12) ?? accent;
}

CupertinoTextThemeData _cupertinoTextFor(Color accent, AppPalette palette) => CupertinoTextThemeData(
      primaryColor: accent,
      textStyle: TextStyle(fontFamily: appFont, fontSize: 17, color: palette.ink),
      actionTextStyle: TextStyle(fontFamily: appFont, fontSize: 17, color: accent),
      navTitleTextStyle: TextStyle(fontFamily: appFont, fontSize: 17, fontWeight: FontWeight.w700, color: palette.ink),
      navLargeTitleTextStyle:
          TextStyle(fontFamily: appFont, fontSize: 34, fontWeight: FontWeight.w800, color: palette.ink),
      navActionTextStyle: TextStyle(fontFamily: appFont, fontSize: 17, color: accent),
      tabLabelTextStyle: const TextStyle(fontFamily: appFont, fontSize: 10, fontWeight: FontWeight.w500),
      pickerTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 18,
        height: 1.0,
        leadingDistribution: TextLeadingDistribution.even,
        color: palette.ink,
        decoration: TextDecoration.none,
      ),
      dateTimePickerTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 18,
        height: 1.0,
        leadingDistribution: TextLeadingDistribution.even,
        color: palette.ink,
        decoration: TextDecoration.none,
      ),
    );

ThemeData buildTheme({Color accent = feminineAccent, Brightness brightness = Brightness.light}) {
  final palette = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  final brand = _accentForBrightness(accent, brightness);
  final baseScheme = ColorScheme.fromSeed(
    seedColor: brand,
    primary: brand,
    brightness: brightness,
    surface: palette.page,
  );
  final scheme = baseScheme.copyWith(
    onSurface: palette.ink,
    onSurfaceVariant: palette.muted,
    surfaceContainerLowest: palette.page,
    surfaceContainerLow: palette.chip,
    surfaceContainer: palette.card,
    surfaceContainerHigh: palette.card,
    outline: palette.hairline,
    outlineVariant: palette.hairline,
    error: palette.danger,
  );

  final baseText = brightness == Brightness.dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: appFont,
    // iOS behaviour everywhere: swipe-back pages, bouncing scroll, Cupertino adaptive widgets.
    platform: TargetPlatform.iOS,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.page,
    canvasColor: palette.page,
    cardColor: palette.card,
    dividerColor: palette.hairline,
    textTheme: baseText.apply(bodyColor: palette.ink, displayColor: palette.ink, fontFamily: appFont),
    splashFactory: NoSplash.splashFactory,
    highlightColor: palette.ink.withValues(alpha: brightness == Brightness.dark ? 0.08 : 0.04),
    extensions: [palette],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      },
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: brand,
      scaffoldBackgroundColor: palette.page,
      barBackgroundColor: palette.page.withValues(alpha: 0.92),
      textTheme: _cupertinoTextFor(brand, palette),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      backgroundColor: palette.page,
      surfaceTintColor: Colors.transparent,
      foregroundColor: palette.ink,
      titleTextStyle: TextStyle(fontFamily: appFont, fontSize: 17, fontWeight: FontWeight.w700, color: palette.ink),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: palette.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: brand,
      foregroundColor: Colors.white,
      elevation: 0,
      highlightElevation: 0,
      shape: const StadiumBorder(),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
      backgroundColor: palette.chip,
      selectedColor: brand.withValues(alpha: 0.22),
      labelStyle: TextStyle(color: palette.ink, fontFamily: appFont),
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.card,
      hintStyle: TextStyle(color: palette.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: palette.card,
      modalBarrierColor: Colors.black.withValues(
        alpha: brightness == Brightness.dark ? 0.54 : 0.36,
      ),
      dragHandleColor: palette.muted.withValues(alpha: 0.28),
      dragHandleSize: const Size(40, 4.5),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      barrierColor: Colors.black.withValues(
        alpha: brightness == Brightness.dark ? 0.54 : 0.36,
      ),
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: palette.ink,
      ),
      contentTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: palette.muted,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(
          color: brightness == Brightness.dark
              ? palette.hairline
              : brand.withValues(alpha: 0.14),
          width: 1.2,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: palette.card,
      contentTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: palette.ink,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(
          color: brand.withValues(
            alpha: brightness == Brightness.dark ? 0.34 : 0.22,
          ),
          width: 1.25,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: palette.muted,
      textColor: palette.ink,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return brand;
        return palette.muted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return brand.withValues(alpha: 0.35);
        return palette.hairline;
      }),
    ),
  );
}

ThemeData buildLightTheme({Color accent = feminineAccent}) =>
    buildTheme(accent: accent, brightness: Brightness.light);

ThemeData buildDarkTheme({Color accent = feminineAccent}) =>
    buildTheme(accent: accent, brightness: Brightness.dark);
