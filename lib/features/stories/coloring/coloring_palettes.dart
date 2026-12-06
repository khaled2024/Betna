import 'dart:ui' show Color;

import 'coloring_models.dart';

/// Built-in palettes. Colors match the on-screen palette where possible.
const coloringPalettes = <ColorPalette>[
  ColorPalette(
    id: 'classic',
    name: 'كلاسيكي',
    colors: [
      Color(0xFFE23B3B), Color(0xFFFF4F93), Color(0xFFFF8A1E), Color(0xFFFFD23F),
      Color(0xFF7CB342), Color(0xFF3CB44B), Color(0xFF2BB5A0), Color(0xFF29B6F6),
      Color(0xFF3A7BD5), Color(0xFF7A5AF8), Color(0xFFC68642), Color(0xFFFFFFFF),
      Color(0xFFD0D0D0), Color(0xFF7A7A7A), Color(0xFF2C2C2C),
    ],
  ),
  ColorPalette(
    id: 'pastel',
    name: 'باستيل ناعم',
    colors: [
      Color(0xFFF8C9C9), Color(0xFFFDE2EE), Color(0xFFFFE0C2), Color(0xFFFFF3C4),
      Color(0xFFE7F8C8), Color(0xFFD4F5E2), Color(0xFFD5F7F2), Color(0xFFD7F3FF),
      Color(0xFFD6E6FA), Color(0xFFE6DEFB), Color(0xFFF6E3D4), Color(0xFFF3E0C8),
    ],
  ),
  ColorPalette(
    id: 'nature',
    name: 'طبيعة',
    colors: [
      Color(0xFF3E6B12), Color(0xFF7CB342), Color(0xFFB6E36A), Color(0xFFC68642),
      Color(0xFF8A5A3A), Color(0xFFA67C52), Color(0xFF29B6F6), Color(0xFF0277BD),
      Color(0xFFFFD23F), Color(0xFFD35400), Color(0xFF8A5A3A), Color(0xFF5D3A1A),
    ],
  ),
  ColorPalette(
    id: 'crayon',
    name: 'ألوان شمعية',
    colors: [
      Color(0xFFE23B3B), Color(0xFFD35400), Color(0xFFE09A00), Color(0xFF7CB342),
      Color(0xFF0E6E60), Color(0xFF0277BD), Color(0xFF1A3F86), Color(0xFF4527A0),
      Color(0xFFC2185B), Color(0xFFC68642), Color(0xFF2C2C2C), Color(0xFFFFFFFF),
    ],
  ),
  // Color-blind safe (Okabe–Ito) — distinguishable for protanopia/deuteranopia/tritanopia.
  ColorPalette(
    id: 'colorblind_safe',
    name: 'آمنة لعمى الألوان',
    colorBlindSafe: true,
    colors: [
      Color(0xFF000000), Color(0xFFE69F00), Color(0xFF56B4E9), Color(0xFF009E73),
      Color(0xFFF0E442), Color(0xFF0072B2), Color(0xFFD55E00), Color(0xFFCC79A7),
      Color(0xFFFFFFFF),
    ],
  ),
];
