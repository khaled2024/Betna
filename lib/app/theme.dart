import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Fallback kid coral-rose — prefer [kidAccentProvider] / [Profile.accent] for live color.
const kidColor = Color(0xFFE07A8C);

/// Warm dusty coral-rose — feminine persona brand (Direction B Tactile Playful).
const feminineAccent = Color(0xFFD96B7F);
const feminineSoft = Color(0xFFFBEAE8);
const feminineGradient = [feminineAccent, Color(0xFFEA93A2)];

/// Calm tactile sky blue — masculine persona brand.
const masculineAccent = Color(0xFF4B8EC9);
const masculineSoft = Color(0xFFE7F3FD);
const masculineGradient = [masculineAccent, Color(0xFF7CB2E0)];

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

/// Warm soft cream page background (light fallback). Prefer [pageBgOf].
const groupedBackground = Color(0xFFFCF8F0);

/// Warm espresso-charcoal text color (light fallback). Prefer [inkOf].
const ink = Color(0xFF2D2620);

/// Warm muted taupe secondary text (light fallback). Prefer [mutedInkOf].
const mutedInk = Color(0xFF786E65);

/// Tactile mint green for "done" and success states.
const successColor = Color(0xFF2F8F5B);

/// Warm butter-honey amber for "needs attention".
const warningColor = Color(0xFFC4861C);

/// Warm coral red for destructive actions and errors.
const dangerColor = Color(0xFFD44E4A);

/// Warm peach-terracotta for food accents.
const foodColor = Color(0xFFC76B3E);

/// Warm sand outline border for tactile cards (light fallback).
const hairline = Color(0xFFE4DDD2);

/// Tactile 3D bottom ledge color for neutral cards (light fallback).
const tactileRim = Color(0xFFD4CBBF);

/// Tactile corner radius for cards across the app.
const cardRadius = 20.0;

/// Tactile 3D bottom-ledge lift (light fallback). Prefer [softShadowOf].
const softShadow = [
  BoxShadow(color: Color(0xFFD4CBBF), blurRadius: 0, offset: Offset(0, 3.5)),
  BoxShadow(color: Color(0x0A2D2620), blurRadius: 10, offset: Offset(0, 6)),
];

/// Direction B signature tactile surface: crisp border + solid 3D bottom rim.
BoxDecoration tactileDecoration({
  required Color fill,
  required Color border,
  Color? rim,
  double radius = cardRadius,
  double borderWidth = 1.4,
  double rimHeight = 3.5,
  bool dark = false,
}) {
  final ledge = rim ?? Color.lerp(border, Colors.black, dark ? 0.35 : 0.14)!;
  return BoxDecoration(
    color: fill,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border, width: borderWidth),
    boxShadow: [
      BoxShadow(color: ledge, blurRadius: 0, offset: Offset(0, rimHeight)),
      BoxShadow(
        color: Colors.black.withValues(alpha: dark ? 0.24 : 0.04),
        blurRadius: 10,
        offset: Offset(0, rimHeight + 3),
      ),
    ],
  );
}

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

  /// Warm cream day theme — tactile, cozy, and easy on the eyes (Direction B).
  static const light = AppPalette(
    page: Color(0xFFFCF8F0),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF2D2620),
    muted: Color(0xFF786E65),
    hairline: Color(0xFFE4DDD2),
    chip: Color(0xFFF5EFE4),
    shadow: softShadow,
    success: Color(0xFF2F8F5B),
    warning: Color(0xFFC4861C),
    danger: Color(0xFFD44E4A),
    food: Color(0xFFC76B3E),
  );

  /// Warm cocoa-charcoal night — soft tactile depth for evening use.
  static const dark = AppPalette(
    page: Color(0xFF18161B),
    card: Color(0xFF232028),
    ink: Color(0xFFF5F1EB),
    muted: Color(0xFFA9A099),
    hairline: Color(0xFF393442),
    chip: Color(0xFF2B2732),
    shadow: [
      BoxShadow(color: Color(0xFF0E0C10), blurRadius: 0, offset: Offset(0, 3.5)),
      BoxShadow(color: Color(0x38000000), blurRadius: 12, offset: Offset(0, 6)),
    ],
    success: Color(0xFF56C58A),
    warning: Color(0xFFF0B954),
    danger: Color(0xFFEB7672),
    food: Color(0xFFE2885C),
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
      border: Border.all(color: hairlineOf(context), width: 1.4),
    );

/// Clean decoration for [CupertinoListSection.insetGrouped] (no outer shadow,
/// since CupertinoListSection clips its bounds and would cut off a 3D rim).
BoxDecoration sectionDecorationOf(BuildContext context) => BoxDecoration(
      color: cardColorOf(context),
      borderRadius: const BorderRadius.all(Radius.circular(cardRadius)),
      border: Border.all(color: hairlineOf(context), width: 1.4),
    );

/// Legacy aliases — prefer the `*Of(context)` helpers above.
const sectionDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
  border: Border.fromBorderSide(BorderSide(color: hairline, width: 1.4)),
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
        alpha: brightness == Brightness.dark ? 0.48 : 0.26,
      ),
      dragHandleColor: palette.muted.withValues(alpha: 0.24),
      dragHandleSize: const Size(36, 4),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      barrierColor: Colors.black.withValues(
        alpha: brightness == Brightness.dark ? 0.48 : 0.26,
      ),
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: palette.ink,
      ),
      contentTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: palette.muted,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: palette.hairline, width: 1),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: palette.card,
      contentTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: palette.ink,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.hairline, width: 1),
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
