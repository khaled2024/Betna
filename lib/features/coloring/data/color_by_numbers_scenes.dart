import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'color_by_numbers_models.dart';
import 'color_by_numbers_scenes_more.dart';

export 'color_by_numbers_models.dart';

/// Full collection of 12 realistic Color-by-Numbers illustrations.
final List<NumberScene> colorByNumbersScenes = [
  ..._coreRealisticScenes,
  ...moreRealisticScenes,
];

Path _polygon(Size s, List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx * s.width, pts.first.dy * s.height);
  for (var i = 1; i < pts.length; i++) {
    p.lineTo(pts[i].dx * s.width, pts[i].dy * s.height);
  }
  p.close();
  return p;
}

Path _pineTreePath(Size s, double cx, double topY, double w, double h) {
  final x = s.width * cx;
  final y = s.height * topY;
  final rw = s.width * w;
  final rh = s.height * h;
  return Path()
    ..moveTo(x, y)
    ..lineTo(x + rw * 0.28, y + rh * 0.34)
    ..lineTo(x + rw * 0.14, y + rh * 0.32)
    ..lineTo(x + rw * 0.40, y + rh * 0.66)
    ..lineTo(x + rw * 0.22, y + rh * 0.64)
    ..lineTo(x + rw * 0.50, y + rh)
    ..lineTo(x - rw * 0.50, y + rh)
    ..lineTo(x - rw * 0.22, y + rh * 0.64)
    ..lineTo(x - rw * 0.40, y + rh * 0.66)
    ..lineTo(x - rw * 0.14, y + rh * 0.32)
    ..lineTo(x - rw * 0.28, y + rh * 0.34)
    ..close();
}

final List<NumberScene> _coreRealisticScenes = [
  // =========================================================================
  // 1. GOLDEN LION ON THE SAVANNA
  // =========================================================================
  NumberScene(
    id: 'lion',
    titleAr: 'الأسد الذهبي 🦁',
    titleEn: 'Golden Lion 🦁',
    categoryAr: 'حيوانات',
    categoryEn: 'Wildlife',
    palette: const {
      1: Color(0xFFF4A261), // Warm Savanna Sunset Sky
      2: Color(0xFFFFD166), // Golden Sun
      3: Color(0xFF9C7A3C), // Savanna Hills & Grass
      4: Color(0xFF6B3A1E), // Deep Chestnut Outer Mane
      5: Color(0xFFA85B27), // Warm Russet Inner Mane
      6: Color(0xFFE0A44B), // Golden Tawny Fur
      7: Color(0xFFF6DFBA), // Soft Cream Muzzle & Chest
      8: Color(0xFF3E2723), // Dark Nose & Ear Tips
    },
    regions: [
      NumberRegion(
        id: 'sky',
        number: 1,
        labelPos: const Offset(0.18, 0.14),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.68),
      ),
      NumberRegion(
        id: 'sun',
        number: 2,
        labelPos: const Offset(0.83, 0.17),
        shade: RegionShade.glow,
        buildPath: (s) => circlePath(s, 0.83, 0.17, 0.10),
      ),
      NumberRegion(
        id: 'savanna_bg',
        number: 3,
        labelPos: const Offset(0.14, 0.78),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.64)
          ..quadraticBezierTo(s.width * 0.25, s.height * 0.58, s.width * 0.52, s.height * 0.63)
          ..quadraticBezierTo(s.width * 0.78, s.height * 0.68, s.width, s.height * 0.61)
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close(),
      ),
      // Lion shoulders / chest base
      NumberRegion(
        id: 'shoulders',
        number: 6,
        labelPos: const Offset(0.24, 0.90),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.15, s.height)
          ..cubicTo(s.width * 0.18, s.height * 0.78, s.width * 0.30, s.height * 0.72, s.width * 0.50, s.height * 0.72)
          ..cubicTo(s.width * 0.70, s.height * 0.72, s.width * 0.82, s.height * 0.78, s.width * 0.85, s.height)
          ..close(),
      ),
      NumberRegion(
        id: 'chest_fur',
        number: 7,
        labelPos: const Offset(0.50, 0.91),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.37, s.height)
          ..quadraticBezierTo(s.width * 0.42, s.height * 0.78, s.width * 0.50, s.height * 0.76)
          ..quadraticBezierTo(s.width * 0.58, s.height * 0.78, s.width * 0.63, s.height)
          ..close(),
      ),
      // Flowing outer dark mane
      NumberRegion(
        id: 'mane_outer',
        number: 4,
        labelPos: const Offset(0.20, 0.45),
        buildPath: (s) {
          final c = Offset(s.width * 0.50, s.height * 0.48);
          final p = Path();
          const lobes = 14;
          for (var i = 0; i < lobes; i++) {
            final a0 = (i * 2 * math.pi / lobes) - math.pi / 2;
            final aMid = ((i + 0.5) * 2 * math.pi / lobes) - math.pi / 2;
            final a1 = ((i + 1) * 2 * math.pi / lobes) - math.pi / 2;
            final rx = s.width * 0.35;
            final ry = s.height * 0.35;
            final p0 = Offset(c.dx + math.cos(a0) * rx * 0.88, c.dy + math.sin(a0) * ry * 0.88);
            final tip = Offset(c.dx + math.cos(aMid) * rx * 1.04, c.dy + math.sin(aMid) * ry * 1.06);
            final p1 = Offset(c.dx + math.cos(a1) * rx * 0.88, c.dy + math.sin(a1) * ry * 0.88);
            if (i == 0) p.moveTo(p0.dx, p0.dy);
            p.quadraticBezierTo(tip.dx, tip.dy, p1.dx, p1.dy);
          }
          p.close();
          return p;
        },
      ),
      // Inner russet mane ring
      NumberRegion(
        id: 'mane_inner',
        number: 5,
        labelPos: const Offset(0.74, 0.46),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.50, s.height * 0.19)
          ..cubicTo(s.width * 0.70, s.height * 0.19, s.width * 0.80, s.height * 0.34, s.width * 0.79, s.height * 0.52)
          ..cubicTo(s.width * 0.78, s.height * 0.69, s.width * 0.65, s.height * 0.79, s.width * 0.50, s.height * 0.79)
          ..cubicTo(s.width * 0.35, s.height * 0.79, s.width * 0.22, s.height * 0.69, s.width * 0.21, s.height * 0.52)
          ..cubicTo(s.width * 0.20, s.height * 0.34, s.width * 0.30, s.height * 0.19, s.width * 0.50, s.height * 0.19)
          ..close(),
      ),
      // Rounded Ears
      NumberRegion(
        id: 'ear_l',
        number: 6,
        labelPos: const Offset(0.285, 0.245),
        labelScale: 0.8,
        buildPath: (s) => ovalPath(s, 0.32, 0.27, 0.11, 0.11),
      ),
      NumberRegion(
        id: 'ear_r',
        number: 6,
        labelPos: const Offset(0.715, 0.245),
        labelScale: 0.8,
        buildPath: (s) => ovalPath(s, 0.68, 0.27, 0.11, 0.11),
      ),
      NumberRegion(
        id: 'ear_in_l',
        number: 8,
        labelPos: const Offset(0.33, 0.28),
        labelScale: 0.7,
        buildPath: (s) => ovalPath(s, 0.33, 0.28, 0.055, 0.055),
      ),
      NumberRegion(
        id: 'ear_in_r',
        number: 8,
        labelPos: const Offset(0.67, 0.28),
        labelScale: 0.7,
        buildPath: (s) => ovalPath(s, 0.67, 0.28, 0.055, 0.055),
      ),
      // Sculpted Lion Face
      NumberRegion(
        id: 'face',
        number: 6,
        labelPos: const Offset(0.50, 0.37),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.50, s.height * 0.27)
          ..cubicTo(s.width * 0.64, s.height * 0.27, s.width * 0.71, s.height * 0.38, s.width * 0.69, s.height * 0.52)
          ..cubicTo(s.width * 0.68, s.height * 0.64, s.width * 0.60, s.height * 0.70, s.width * 0.50, s.height * 0.70)
          ..cubicTo(s.width * 0.40, s.height * 0.70, s.width * 0.32, s.height * 0.64, s.width * 0.31, s.height * 0.52)
          ..cubicTo(s.width * 0.29, s.height * 0.38, s.width * 0.36, s.height * 0.27, s.width * 0.50, s.height * 0.27)
          ..close(),
      ),
      // Snout bridge
      NumberRegion(
        id: 'snout',
        number: 7,
        labelPos: const Offset(0.50, 0.61),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.44, s.height * 0.49)
          ..lineTo(s.width * 0.56, s.height * 0.49)
          ..cubicTo(s.width * 0.63, s.height * 0.53, s.width * 0.63, s.height * 0.64, s.width * 0.56, s.height * 0.67)
          ..quadraticBezierTo(s.width * 0.50, s.height * 0.70, s.width * 0.44, s.height * 0.67)
          ..cubicTo(s.width * 0.37, s.height * 0.64, s.width * 0.37, s.height * 0.53, s.width * 0.44, s.height * 0.49)
          ..close(),
      ),
      // Wide feline triangular nose
      NumberRegion(
        id: 'nose',
        number: 8,
        labelPos: const Offset(0.50, 0.53),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.44, s.height * 0.50)
          ..quadraticBezierTo(s.width * 0.50, s.height * 0.48, s.width * 0.56, s.height * 0.50)
          ..cubicTo(s.width * 0.57, s.height * 0.54, s.width * 0.53, s.height * 0.57, s.width * 0.50, s.height * 0.57)
          ..cubicTo(s.width * 0.47, s.height * 0.57, s.width * 0.43, s.height * 0.54, s.width * 0.44, s.height * 0.50)
          ..close(),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Realistic amber lion eyes
      drawRealisticEye(
        canvas,
        Offset(s.width * 0.41, s.height * 0.44),
        s.width * 0.029,
        irisColor: const Color(0xFFD68910),
      );
      drawRealisticEye(
        canvas,
        Offset(s.width * 0.59, s.height * 0.44),
        s.width * 0.029,
        irisColor: const Color(0xFFD68910),
      );

      // Feline brow ridge + mouth philtrum
      final ink = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2B1C14);
      canvas.drawLine(
        Offset(s.width * 0.50, s.height * 0.57),
        Offset(s.width * 0.50, s.height * 0.625),
        ink,
      );
      final mouth = Path()
        ..moveTo(s.width * 0.43, s.height * 0.635)
        ..quadraticBezierTo(s.width * 0.47, s.height * 0.655, s.width * 0.50, s.height * 0.625)
        ..quadraticBezierTo(s.width * 0.53, s.height * 0.655, s.width * 0.57, s.height * 0.635);
      canvas.drawPath(mouth, ink);

      // Whisker dots & fine whiskers
      final whisker = Paint()
        ..color = const Color(0xFF3E2723).withValues(alpha: 0.65)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      for (final side in const [-1.0, 1.0]) {
        for (var i = 0; i < 3; i++) {
          final start = Offset(s.width * (0.50 + side * 0.085), s.height * (0.585 + i * 0.018));
          final end = Offset(s.width * (0.50 + side * 0.21), s.height * (0.57 + i * 0.026));
          canvas.drawLine(start, end, whisker);
        }
      }

      // Subtle flowing mane hair strokes
      final maneStroke = Paint()
        ..color = const Color(0xFF2B180E).withValues(alpha: 0.26)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      final center = Offset(s.width * 0.50, s.height * 0.48);
      for (var i = 0; i < 20; i++) {
        final a = i * 2 * math.pi / 20;
        final p1 = center + Offset(math.cos(a) * s.width * 0.23, math.sin(a) * s.height * 0.24);
        final p2 = center + Offset(math.cos(a) * s.width * 0.31, math.sin(a) * s.height * 0.32);
        canvas.drawLine(p1, p2, maneStroke);
      }

      // Distant savanna acacia tree silhouette on left horizon
      final acacia = Paint()
        ..color = const Color(0xFF4A3520).withValues(alpha: 0.55)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(s.width * 0.09, s.height * 0.63),
        Offset(s.width * 0.09, s.height * 0.55),
        acacia,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(s.width * 0.09, s.height * 0.545), width: s.width * 0.13, height: s.height * 0.032),
        Paint()..color = const Color(0xFF4A3520).withValues(alpha: 0.55),
      );
    },
  ),

  // =========================================================================
  // 2. MOSQUE AT DAWN (REALISTIC ISLAMIC ARCHITECTURE)
  // =========================================================================
  NumberScene(
    id: 'mosque',
    titleAr: 'المسجد وقت الفجر 🕌',
    titleEn: 'Mosque at Dawn 🕌',
    categoryAr: 'معالم',
    categoryEn: 'Landmarks',
    palette: const {
      1: Color(0xFF264073), // Deep Dawn Indigo Sky
      2: Color(0xFFE8986B), // Warm Sunrise Horizon
      3: Color(0xFFE5B53B), // Burnished Gold Domes
      4: Color(0xFFF3ECE0), // Warm Limestone Walls
      5: Color(0xFF2B8A88), // Turquoise Tile Arch & Accents
      6: Color(0xFF8C532E), // Carved Cedar Wood Door
      7: Color(0xFF3E7C4A), // Palm Foliage & Courtyard Garden
      8: Color(0xFFD5C7B2), // Marble Courtyard Steps
    },
    regions: [
      NumberRegion(
        id: 'sky_top',
        number: 1,
        labelPos: const Offset(0.50, 0.12),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.45),
      ),
      NumberRegion(
        id: 'sky_dawn',
        number: 2,
        labelPos: const Offset(0.27, 0.36),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0.30, bottom: 0.78),
      ),
      // Crescent Moon
      NumberRegion(
        id: 'crescent',
        number: 3,
        labelPos: const Offset(0.80, 0.17),
        shade: RegionShade.glow,
        labelScale: 0.75,
        buildPath: (s) {
          final outer = Path()
            ..addOval(Rect.fromCircle(center: Offset(s.width * 0.84, s.height * 0.14), radius: s.width * 0.068));
          final inner = Path()
            ..addOval(Rect.fromCircle(center: Offset(s.width * 0.87, s.height * 0.12), radius: s.width * 0.056));
          return Path.combine(PathOperation.difference, outer, inner);
        },
      ),
      // Left & Right Minarets
      NumberRegion(
        id: 'minaret_l',
        number: 4,
        labelPos: const Offset(0.15, 0.48),
        labelScale: 0.85,
        buildPath: (s) => Path()
          ..addRect(Rect.fromLTRB(s.width * 0.115, s.height * 0.28, s.width * 0.185, s.height * 0.78)),
      ),
      NumberRegion(
        id: 'minaret_cap_l',
        number: 3,
        labelPos: const Offset(0.15, 0.23),
        shade: RegionShade.metallic,
        labelScale: 0.75,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.11, s.height * 0.28)
          ..quadraticBezierTo(s.width * 0.15, s.height * 0.16, s.width * 0.19, s.height * 0.28)
          ..close(),
      ),
      NumberRegion(
        id: 'minaret_r',
        number: 4,
        labelPos: const Offset(0.85, 0.48),
        labelScale: 0.85,
        buildPath: (s) => Path()
          ..addRect(Rect.fromLTRB(s.width * 0.815, s.height * 0.28, s.width * 0.885, s.height * 0.78)),
      ),
      NumberRegion(
        id: 'minaret_cap_r',
        number: 3,
        labelPos: const Offset(0.85, 0.23),
        shade: RegionShade.metallic,
        labelScale: 0.75,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.81, s.height * 0.28)
          ..quadraticBezierTo(s.width * 0.85, s.height * 0.16, s.width * 0.89, s.height * 0.28)
          ..close(),
      ),
      // Flanking Domes
      NumberRegion(
        id: 'dome_l',
        number: 5,
        labelPos: const Offset(0.28, 0.50),
        shade: RegionShade.metallic,
        labelScale: 0.85,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.20, s.height * 0.56)
          ..cubicTo(s.width * 0.20, s.height * 0.42, s.width * 0.36, s.height * 0.42, s.width * 0.36, s.height * 0.56)
          ..close(),
      ),
      NumberRegion(
        id: 'dome_r',
        number: 5,
        labelPos: const Offset(0.72, 0.50),
        shade: RegionShade.metallic,
        labelScale: 0.85,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.64, s.height * 0.56)
          ..cubicTo(s.width * 0.64, s.height * 0.42, s.width * 0.80, s.height * 0.42, s.width * 0.80, s.height * 0.56)
          ..close(),
      ),
      // Grand Central Golden Dome
      NumberRegion(
        id: 'main_dome',
        number: 3,
        labelPos: const Offset(0.50, 0.42),
        shade: RegionShade.metallic,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.32, s.height * 0.56)
          ..cubicTo(s.width * 0.30, s.height * 0.34, s.width * 0.44, s.height * 0.28, s.width * 0.50, s.height * 0.25)
          ..cubicTo(s.width * 0.56, s.height * 0.28, s.width * 0.70, s.height * 0.34, s.width * 0.68, s.height * 0.56)
          ..close(),
      ),
      // Main Limestone Facade
      NumberRegion(
        id: 'facade',
        number: 4,
        labelPos: const Offset(0.32, 0.66),
        buildPath: (s) => Path()
          ..addRect(Rect.fromLTRB(s.width * 0.19, s.height * 0.56, s.width * 0.81, s.height * 0.82)),
      ),
      // Central Arch Frame (Turquoise Mosaic)
      NumberRegion(
        id: 'arch_frame',
        number: 5,
        labelPos: const Offset(0.50, 0.61),
        labelScale: 0.85,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.40, s.height * 0.82)
          ..lineTo(s.width * 0.40, s.height * 0.66)
          ..quadraticBezierTo(s.width * 0.40, s.height * 0.57, s.width * 0.50, s.height * 0.57)
          ..quadraticBezierTo(s.width * 0.60, s.height * 0.57, s.width * 0.60, s.height * 0.66)
          ..lineTo(s.width * 0.60, s.height * 0.82)
          ..close(),
      ),
      // Arched Wooden Entrance Door
      NumberRegion(
        id: 'door',
        number: 6,
        labelPos: const Offset(0.50, 0.73),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.44, s.height * 0.82)
          ..lineTo(s.width * 0.44, s.height * 0.70)
          ..quadraticBezierTo(s.width * 0.44, s.height * 0.63, s.width * 0.50, s.height * 0.63)
          ..quadraticBezierTo(s.width * 0.56, s.height * 0.63, s.width * 0.56, s.height * 0.70)
          ..lineTo(s.width * 0.56, s.height * 0.82)
          ..close(),
      ),
      // Side Arched Windows
      NumberRegion(
        id: 'win_l',
        number: 5,
        labelPos: const Offset(0.28, 0.74),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.24, s.height * 0.79)
          ..lineTo(s.width * 0.24, s.height * 0.71)
          ..quadraticBezierTo(s.width * 0.28, s.height * 0.65, s.width * 0.32, s.height * 0.71)
          ..lineTo(s.width * 0.32, s.height * 0.79)
          ..close(),
      ),
      NumberRegion(
        id: 'win_r',
        number: 5,
        labelPos: const Offset(0.72, 0.74),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.68, s.height * 0.79)
          ..lineTo(s.width * 0.68, s.height * 0.71)
          ..quadraticBezierTo(s.width * 0.72, s.height * 0.65, s.width * 0.76, s.height * 0.71)
          ..lineTo(s.width * 0.76, s.height * 0.79)
          ..close(),
      ),
      // Garden Hedge Left & Right
      NumberRegion(
        id: 'garden_l',
        number: 7,
        labelPos: const Offset(0.08, 0.84),
        shade: RegionShade.foliage,
        labelScale: 0.85,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.76)
          ..quadraticBezierTo(s.width * 0.14, s.height * 0.73, s.width * 0.19, s.height * 0.82)
          ..lineTo(s.width * 0.19, s.height)
          ..lineTo(0, s.height)
          ..close(),
      ),
      NumberRegion(
        id: 'garden_r',
        number: 7,
        labelPos: const Offset(0.92, 0.84),
        shade: RegionShade.foliage,
        labelScale: 0.85,
        buildPath: (s) => Path()
          ..moveTo(s.width, s.height * 0.76)
          ..quadraticBezierTo(s.width * 0.86, s.height * 0.73, s.width * 0.81, s.height * 0.82)
          ..lineTo(s.width * 0.81, s.height)
          ..lineTo(s.width, s.height)
          ..close(),
      ),
      // Marble Courtyard & Steps
      NumberRegion(
        id: 'courtyard',
        number: 8,
        labelPos: const Offset(0.50, 0.91),
        buildPath: (s) => Path()
          ..addRect(Rect.fromLTRB(s.width * 0.19, s.height * 0.82, s.width * 0.81, s.height)),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Twinkling dawn stars
      drawStarfield(
        canvas,
        s,
        points: const [
          Offset(0.10, 0.08),
          Offset(0.26, 0.14),
          Offset(0.41, 0.07),
          Offset(0.62, 0.11),
          Offset(0.72, 0.06),
          Offset(0.32, 0.21),
          Offset(0.66, 0.21),
        ],
      );

      // Dome ribs & finials
      final goldInk = Paint()
        ..color = const Color(0xFF4A3312).withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      for (final dx in const [-0.08, -0.04, 0.0, 0.04, 0.08]) {
        final rib = Path()
          ..moveTo(s.width * 0.50, s.height * 0.25)
          ..quadraticBezierTo(
            s.width * (0.50 + dx * 1.5),
            s.height * 0.39,
            s.width * (0.50 + dx * 1.6),
            s.height * 0.56,
          );
        canvas.drawPath(rib, goldInk);
      }
      // Finials on main dome & minarets
      final finial = Paint()
        ..color = const Color(0xFF3A2710)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      for (final pt in [
        Offset(s.width * 0.50, s.height * 0.25),
        Offset(s.width * 0.15, s.height * 0.21),
        Offset(s.width * 0.85, s.height * 0.21),
      ]) {
        canvas.drawLine(pt, pt - Offset(0, s.height * 0.045), finial);
        canvas.drawCircle(pt - Offset(0, s.height * 0.025), 2.8, Paint()..color = const Color(0xFFE5B53B));
      }

      // Minaret balconies
      final balcony = Paint()
        ..color = const Color(0xFF5D4632)
        ..strokeWidth = 2.2;
      for (final mx in const [0.15, 0.85]) {
        for (final my in const [0.35, 0.48]) {
          canvas.drawLine(
            Offset(s.width * (mx - 0.048), s.height * my),
            Offset(s.width * (mx + 0.048), s.height * my),
            balcony,
          );
        }
      }

      // Courtyard step lines & carved door center seam
      final stepLine = Paint()
        ..color = const Color(0xFF5A4E3F).withValues(alpha: 0.35)
        ..strokeWidth = 1.4;
      for (final sy in const [0.87, 0.93]) {
        canvas.drawLine(
          Offset(s.width * 0.26, s.height * sy),
          Offset(s.width * 0.74, s.height * sy),
          stepLine,
        );
      }
      canvas.drawLine(
        Offset(s.width * 0.50, s.height * 0.63),
        Offset(s.width * 0.50, s.height * 0.82),
        stepLine,
      );
    },
  ),

  // =========================================================================
  // 3. ALPINE LAKE & STORYBOOK COTTAGE (REALISTIC LANDSCAPE)
  // =========================================================================
  NumberScene(
    id: 'cottage',
    titleAr: 'كوخ الجبل والبحيرة 🏡',
    titleEn: 'Alpine Cottage & Lake 🏡',
    categoryAr: 'طبيعة',
    categoryEn: 'Nature',
    palette: const {
      1: Color(0xFF63A4DA), // Crisp Alpine Sky
      2: Color(0xFF758CA8), // Distant Slate Mountains
      3: Color(0xFFF2F6FA), // Mountain Snow Caps & Clouds
      4: Color(0xFF4F8A47), // Rolling Alpine Meadow
      5: Color(0xFF28593A), // Deep Evergreen Pines
      6: Color(0xFFB84A39), // Terracotta Shingle Roof
      7: Color(0xFFEBD9B8), // Warm Timber & Plaster Wall
      8: Color(0xFF3982B8), // Clear Alpine Lake
    },
    regions: [
      NumberRegion(
        id: 'sky',
        number: 1,
        labelPos: const Offset(0.50, 0.11),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.56),
      ),
      NumberRegion(
        id: 'cloud_l',
        number: 3,
        labelPos: const Offset(0.20, 0.14),
        labelScale: 0.8,
        buildPath: (s) => realisticCloudPath(s, 0.20, 0.14, 0.26, 0.10),
      ),
      // Distant Mountain Range
      NumberRegion(
        id: 'mtn_left',
        number: 2,
        labelPos: const Offset(0.18, 0.36),
        buildPath: (s) => _polygon(s, const [
          Offset(0.0, 0.54),
          Offset(0.24, 0.20),
          Offset(0.50, 0.54),
        ]),
      ),
      NumberRegion(
        id: 'mtn_right',
        number: 2,
        labelPos: const Offset(0.76, 0.34),
        buildPath: (s) => _polygon(s, const [
          Offset(0.42, 0.54),
          Offset(0.72, 0.16),
          Offset(1.0, 0.50),
          Offset(1.0, 0.56),
        ]),
      ),
      // Snow Caps
      NumberRegion(
        id: 'snow_l',
        number: 3,
        labelPos: const Offset(0.24, 0.27),
        labelScale: 0.78,
        buildPath: (s) => _polygon(s, const [
          Offset(0.24, 0.20),
          Offset(0.32, 0.31),
          Offset(0.27, 0.29),
          Offset(0.24, 0.32),
          Offset(0.19, 0.29),
          Offset(0.16, 0.31),
        ]),
      ),
      NumberRegion(
        id: 'snow_r',
        number: 3,
        labelPos: const Offset(0.72, 0.23),
        labelScale: 0.78,
        buildPath: (s) => _polygon(s, const [
          Offset(0.72, 0.16),
          Offset(0.81, 0.28),
          Offset(0.76, 0.26),
          Offset(0.72, 0.29),
          Offset(0.67, 0.26),
          Offset(0.62, 0.28),
        ]),
      ),
      // Rolling Meadow Hills
      NumberRegion(
        id: 'meadow',
        number: 4,
        labelPos: const Offset(0.18, 0.72),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.52)
          ..quadraticBezierTo(s.width * 0.28, s.height * 0.46, s.width * 0.56, s.height * 0.54)
          ..quadraticBezierTo(s.width * 0.80, s.height * 0.48, s.width, s.height * 0.54)
          ..lineTo(s.width, s.height * 0.80)
          ..lineTo(0, s.height * 0.80)
          ..close(),
      ),
      // Evergreen Pine Trees
      NumberRegion(
        id: 'pine_l',
        number: 5,
        labelPos: const Offset(0.12, 0.55),
        shade: RegionShade.foliage,
        labelScale: 0.8,
        buildPath: (s) => _pineTreePath(s, 0.12, 0.38, 0.18, 0.28),
      ),
      NumberRegion(
        id: 'pine_r1',
        number: 5,
        labelPos: const Offset(0.82, 0.53),
        shade: RegionShade.foliage,
        labelScale: 0.8,
        buildPath: (s) => _pineTreePath(s, 0.82, 0.35, 0.20, 0.32),
      ),
      NumberRegion(
        id: 'pine_r2',
        number: 5,
        labelPos: const Offset(0.93, 0.60),
        shade: RegionShade.foliage,
        labelScale: 0.72,
        buildPath: (s) => _pineTreePath(s, 0.93, 0.46, 0.16, 0.24),
      ),
      // Alpine Lake
      NumberRegion(
        id: 'lake',
        number: 8,
        labelPos: const Offset(0.50, 0.89),
        shade: RegionShade.water,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.78)
          ..quadraticBezierTo(s.width * 0.32, s.height * 0.73, s.width * 0.62, s.height * 0.78)
          ..quadraticBezierTo(s.width * 0.84, s.height * 0.82, s.width, s.height * 0.76)
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close(),
      ),
      // Chimney
      NumberRegion(
        id: 'chimney',
        number: 2,
        labelPos: const Offset(0.60, 0.43),
        labelScale: 0.75,
        buildPath: (s) => Path()
          ..addRect(Rect.fromLTWH(s.width * 0.57, s.height * 0.37, s.width * 0.065, s.height * 0.14)),
      ),
      // Steep Pitched Roof
      NumberRegion(
        id: 'roof',
        number: 6,
        labelPos: const Offset(0.47, 0.47),
        buildPath: (s) => _polygon(s, const [
          Offset(0.22, 0.56),
          Offset(0.47, 0.37),
          Offset(0.72, 0.56),
        ]),
      ),
      // Cottage Plaster & Timber Wall
      NumberRegion(
        id: 'wall',
        number: 7,
        labelPos: const Offset(0.47, 0.61),
        buildPath: (s) => Path()
          ..addRect(Rect.fromLTWH(s.width * 0.27, s.height * 0.56, s.width * 0.40, s.height * 0.21)),
      ),
      // Arched Wooden Door
      NumberRegion(
        id: 'door',
        number: 6,
        labelPos: const Offset(0.37, 0.71),
        labelScale: 0.82,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.32, s.height * 0.77)
          ..lineTo(s.width * 0.32, s.height * 0.67)
          ..quadraticBezierTo(s.width * 0.37, s.height * 0.62, s.width * 0.42, s.height * 0.67)
          ..lineTo(s.width * 0.42, s.height * 0.77)
          ..close(),
      ),
      // Paned Window
      NumberRegion(
        id: 'window',
        number: 1,
        labelPos: const Offset(0.56, 0.67),
        shade: RegionShade.metallic,
        labelScale: 0.82,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s.width * 0.50, s.height * 0.62, s.width * 0.12, s.height * 0.10),
              const Radius.circular(6),
            ),
          ),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Mountain ridge shadow lines
      final ridge = Paint()
        ..color = const Color(0xFF1F2B3D).withValues(alpha: 0.25)
        ..strokeWidth = 1.6;
      canvas.drawLine(Offset(s.width * 0.24, s.height * 0.20), Offset(s.width * 0.29, s.height * 0.49), ridge);
      canvas.drawLine(Offset(s.width * 0.72, s.height * 0.16), Offset(s.width * 0.66, s.height * 0.48), ridge);

      // Roof shingle courses
      final shingle = Paint()
        ..color = const Color(0xFF4A1912).withValues(alpha: 0.30)
        ..strokeWidth = 1.3;
      for (var i = 1; i <= 3; i++) {
        final t = i / 4.0;
        final y = s.height * (0.37 + 0.19 * t);
        final halfW = s.width * 0.25 * t;
        canvas.drawLine(
          Offset(s.width * 0.47 - halfW + 4, y),
          Offset(s.width * 0.47 + halfW - 4, y),
          shingle,
        );
      }

      // Window muntin crossbars
      final frame = Paint()
        ..color = const Color(0xFF2E241E)
        ..strokeWidth = 2.0;
      canvas.drawLine(Offset(s.width * 0.56, s.height * 0.62), Offset(s.width * 0.56, s.height * 0.72), frame);
      canvas.drawLine(Offset(s.width * 0.50, s.height * 0.67), Offset(s.width * 0.62, s.height * 0.67), frame);

      // Soft chimney smoke wisps
      final smoke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF6B7785).withValues(alpha: 0.40);
      final wisp = Path()
        ..moveTo(s.width * 0.60, s.height * 0.36)
        ..cubicTo(s.width * 0.58, s.height * 0.31, s.width * 0.64, s.height * 0.28, s.width * 0.62, s.height * 0.23);
      canvas.drawPath(wisp, smoke);

      // Lake shimmer ripples
      drawWaterRipples(canvas, s, topY: 0.80, bottomY: 0.96, count: 10);
    },
  ),

  // =========================================================================
  // 4. SUNSET SAILBOAT ON OCEAN WAVES (REALISTIC SEASCAPE)
  // =========================================================================
  NumberScene(
    id: 'boat',
    titleAr: 'مركب شراعي عند الغروب ⛵',
    titleEn: 'Sunset Sailboat ⛵',
    categoryAr: 'بحار',
    categoryEn: 'Ocean',
    palette: const {
      1: Color(0xFFEA7B52), // Warm Coral Sunset Sky
      2: Color(0xFFFFCA57), // Golden Horizon & Setting Sun
      3: Color(0xFF4A6382), // Distant Coastal Cliffs
      4: Color(0xFF1F6F96), // Deep Ocean Water
      5: Color(0xFFF7F2E7), // Sunlit Canvas Mainsail
      6: Color(0xFFC83E3B), // Crimson Jib Sail & Stripe
      7: Color(0xFF6D3E24), // Mahogany Timber Hull
    },
    regions: [
      NumberRegion(
        id: 'sky_top',
        number: 1,
        labelPos: const Offset(0.22, 0.16),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.42),
      ),
      NumberRegion(
        id: 'sky_low',
        number: 2,
        labelPos: const Offset(0.18, 0.44),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0.34, bottom: 0.64),
      ),
      NumberRegion(
        id: 'sun',
        number: 2,
        labelPos: const Offset(0.80, 0.44),
        shade: RegionShade.glow,
        buildPath: (s) => circlePath(s, 0.80, 0.46, 0.11),
      ),
      NumberRegion(
        id: 'island',
        number: 3,
        labelPos: const Offset(0.14, 0.58),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.63)
          ..quadraticBezierTo(s.width * 0.12, s.height * 0.51, s.width * 0.28, s.height * 0.57)
          ..quadraticBezierTo(s.width * 0.38, s.height * 0.60, s.width * 0.46, s.height * 0.63)
          ..close(),
      ),
      NumberRegion(
        id: 'ocean',
        number: 4,
        labelPos: const Offset(0.18, 0.86),
        shade: RegionShade.water,
        buildPath: (s) => fullRectPath(s, top: 0.62, bottom: 1.0),
      ),
      // Golden sun reflection column on water
      NumberRegion(
        id: 'sun_reflection',
        number: 2,
        labelPos: const Offset(0.80, 0.82),
        shade: RegionShade.glow,
        buildPath: (s) => _polygon(s, const [
          Offset(0.73, 0.63),
          Offset(0.87, 0.63),
          Offset(0.95, 1.0),
          Offset(0.65, 1.0),
        ]),
      ),
      // Tall Curved Mainsail
      NumberRegion(
        id: 'mainsail',
        number: 5,
        labelPos: const Offset(0.36, 0.46),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.48, s.height * 0.13)
          ..cubicTo(s.width * 0.29, s.height * 0.26, s.width * 0.21, s.height * 0.46, s.width * 0.21, s.height * 0.61)
          ..quadraticBezierTo(s.width * 0.35, s.height * 0.59, s.width * 0.48, s.height * 0.61)
          ..close(),
      ),
      // Crimson Racing Jib Sail
      NumberRegion(
        id: 'jib_sail',
        number: 6,
        labelPos: const Offset(0.60, 0.48),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.51, s.height * 0.19)
          ..cubicTo(s.width * 0.66, s.height * 0.33, s.width * 0.74, s.height * 0.49, s.width * 0.76, s.height * 0.61)
          ..quadraticBezierTo(s.width * 0.63, s.height * 0.59, s.width * 0.51, s.height * 0.61)
          ..close(),
      ),
      // Cabin Deckhouse
      NumberRegion(
        id: 'cabin',
        number: 5,
        labelPos: const Offset(0.47, 0.65),
        labelScale: 0.75,
        buildPath: (s) => _polygon(s, const [
          Offset(0.33, 0.68),
          Offset(0.38, 0.625),
          Offset(0.58, 0.625),
          Offset(0.62, 0.68),
        ]),
      ),
      // Hull Trim Stripe
      NumberRegion(
        id: 'hull_stripe',
        number: 6,
        labelPos: const Offset(0.49, 0.70),
        labelScale: 0.72,
        buildPath: (s) => _polygon(s, const [
          Offset(0.18, 0.67),
          Offset(0.80, 0.665),
          Offset(0.77, 0.715),
          Offset(0.21, 0.72),
        ]),
      ),
      // Deep Mahogany Boat Hull
      NumberRegion(
        id: 'hull',
        number: 7,
        labelPos: const Offset(0.49, 0.76),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.21, s.height * 0.72)
          ..lineTo(s.width * 0.77, s.height * 0.715)
          ..cubicTo(s.width * 0.73, s.height * 0.80, s.width * 0.64, s.height * 0.82, s.width * 0.49, s.height * 0.82)
          ..cubicTo(s.width * 0.34, s.height * 0.82, s.width * 0.25, s.height * 0.79, s.width * 0.21, s.height * 0.72)
          ..close(),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Mast, boom & stays
      final spar = Paint()
        ..color = const Color(0xFF2B1D16)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(s.width * 0.495, s.height * 0.11), Offset(s.width * 0.495, s.height * 0.66), spar);
      canvas.drawLine(Offset(s.width * 0.21, s.height * 0.61), Offset(s.width * 0.495, s.height * 0.61), spar);

      // Subtle sail batten seams
      final seam = Paint()
        ..color = const Color(0xFF423A32).withValues(alpha: 0.28)
        ..strokeWidth = 1.2;
      for (final y in const [0.34, 0.46, 0.54]) {
        canvas.drawLine(Offset(s.width * (0.48 - (y - 0.14) * 0.6), s.height * y), Offset(s.width * 0.48, s.height * y), seam);
      }

      // Portholes on cabin
      for (final px in const [0.43, 0.51]) {
        canvas.drawCircle(
          Offset(s.width * px, s.height * 0.653),
          s.width * 0.014,
          Paint()..color = const Color(0xFF2C4A63),
        );
      }

      // Distant soaring seagulls
      final gull = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3A2824).withValues(alpha: 0.72);
      for (final g in const [Offset(0.18, 0.25), Offset(0.28, 0.20), Offset(0.70, 0.22)]) {
        final gx = g.dx * s.width;
        final gy = g.dy * s.height;
        final gp = Path()
          ..moveTo(gx - 12, gy + 2)
          ..quadraticBezierTo(gx - 6, gy - 5, gx, gy + 1)
          ..quadraticBezierTo(gx + 6, gy - 5, gx + 12, gy + 2);
        canvas.drawPath(gp, gull);
      }

      // Ocean waves & golden sunset shimmer
      drawWaterRipples(canvas, s, topY: 0.66, bottomY: 0.96, color: const Color(0xFFFFF3C4), opacity: 0.38, count: 14);
    },
  ),

  // =========================================================================
  // 5. COMMERCIAL AIRLINER ABOVE THE CLOUDS (REALISTIC AVIATION)
  // =========================================================================
  NumberScene(
    id: 'plane',
    titleAr: 'طائرة فوق السحاب ✈️',
    titleEn: 'Airliner in the Clouds ✈️',
    categoryAr: 'مركبات',
    categoryEn: 'Vehicles',
    palette: const {
      1: Color(0xFF3A82C4), // High-Altitude Cobalt Sky
      2: Color(0xFF8CC4EC), // Soft Horizon Atmosphere
      3: Color(0xFFF4F7FA), // Sunlit Cumulus Clouds & Fuselage
      4: Color(0xFF1F4E8C), // Airline Navy Tail & Belly
      5: Color(0xFFC83737), // Aviation Crimson Stripe
      6: Color(0xFFB4C0CC), // Brushed Aluminum Wings & Turbine
      7: Color(0xFF283B4F), // Tinted Cockpit Glass
    },
    regions: [
      NumberRegion(
        id: 'sky_high',
        number: 1,
        labelPos: const Offset(0.22, 0.14),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.60),
      ),
      NumberRegion(
        id: 'sky_horizon',
        number: 2,
        labelPos: const Offset(0.14, 0.72),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0.56, bottom: 1.0),
      ),
      NumberRegion(
        id: 'cloud_top',
        number: 3,
        labelPos: const Offset(0.76, 0.16),
        buildPath: (s) => realisticCloudPath(s, 0.76, 0.16, 0.34, 0.14),
      ),
      NumberRegion(
        id: 'cloud_bottom',
        number: 3,
        labelPos: const Offset(0.68, 0.88),
        buildPath: (s) => realisticCloudPath(s, 0.66, 0.88, 0.58, 0.22),
      ),
      // Far Wing
      NumberRegion(
        id: 'wing_far',
        number: 6,
        labelPos: const Offset(0.45, 0.40),
        shade: RegionShade.metallic,
        labelScale: 0.78,
        buildPath: (s) => _polygon(s, const [
          Offset(0.36, 0.45),
          Offset(0.48, 0.34),
          Offset(0.56, 0.35),
          Offset(0.50, 0.46),
        ]),
      ),
      // Swept Vertical Tail Fin
      NumberRegion(
        id: 'tail_fin',
        number: 4,
        labelPos: const Offset(0.77, 0.33),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.66, s.height * 0.47)
          ..lineTo(s.width * 0.79, s.height * 0.23)
          ..lineTo(s.width * 0.88, s.height * 0.24)
          ..lineTo(s.width * 0.82, s.height * 0.49)
          ..close(),
      ),
      // Horizontal Tail Stabilizer
      NumberRegion(
        id: 'tail_stab',
        number: 6,
        labelPos: const Offset(0.86, 0.49),
        shade: RegionShade.metallic,
        labelScale: 0.72,
        buildPath: (s) => _polygon(s, const [
          Offset(0.78, 0.47),
          Offset(0.93, 0.45),
          Offset(0.91, 0.51),
          Offset(0.76, 0.52),
        ]),
      ),
      // Sleek Fuselage Upper Body
      NumberRegion(
        id: 'fuselage_top',
        number: 3,
        labelPos: const Offset(0.51, 0.49),
        shade: RegionShade.metallic,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.12, s.height * 0.56)
          ..cubicTo(s.width * 0.14, s.height * 0.46, s.width * 0.28, s.height * 0.43, s.width * 0.44, s.height * 0.44)
          ..lineTo(s.width * 0.84, s.height * 0.47)
          ..lineTo(s.width * 0.82, s.height * 0.54)
          ..lineTo(s.width * 0.12, s.height * 0.57)
          ..close(),
      ),
      // Airline Livery Crimson Cheatline
      NumberRegion(
        id: 'livery_stripe',
        number: 5,
        labelPos: const Offset(0.67, 0.545),
        labelScale: 0.7,
        buildPath: (s) => _polygon(s, const [
          Offset(0.14, 0.565),
          Offset(0.82, 0.53),
          Offset(0.80, 0.565),
          Offset(0.16, 0.595),
        ]),
      ),
      // Fuselage Underbelly
      NumberRegion(
        id: 'fuselage_belly',
        number: 4,
        labelPos: const Offset(0.32, 0.61),
        labelScale: 0.82,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.16, s.height * 0.595)
          ..lineTo(s.width * 0.80, s.height * 0.565)
          ..quadraticBezierTo(s.width * 0.56, s.height * 0.64, s.width * 0.28, s.height * 0.64)
          ..quadraticBezierTo(s.width * 0.18, s.height * 0.64, s.width * 0.16, s.height * 0.595)
          ..close(),
      ),
      // Tinted Cockpit Glass
      NumberRegion(
        id: 'cockpit',
        number: 7,
        labelPos: const Offset(0.24, 0.50),
        shade: RegionShade.metallic,
        labelScale: 0.72,
        buildPath: (s) => _polygon(s, const [
          Offset(0.18, 0.51),
          Offset(0.24, 0.47),
          Offset(0.30, 0.475),
          Offset(0.29, 0.515),
        ]),
      ),
      // Swept Main Near Wing
      NumberRegion(
        id: 'wing_main',
        number: 6,
        labelPos: const Offset(0.55, 0.67),
        shade: RegionShade.metallic,
        buildPath: (s) => _polygon(s, const [
          Offset(0.41, 0.58),
          Offset(0.57, 0.57),
          Offset(0.74, 0.74),
          Offset(0.65, 0.76),
        ]),
      ),
      // Underwing Jet Engine Nacelle
      NumberRegion(
        id: 'turbine',
        number: 7,
        labelPos: const Offset(0.46, 0.67),
        shade: RegionShade.metallic,
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(s.width * 0.46, s.height * 0.67),
                width: s.width * 0.13,
                height: s.height * 0.08,
              ),
              const Radius.circular(18),
            ),
          ),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Row of realistic oval passenger cabin windows
      final winPaint = Paint()..color = const Color(0xFF283B4F);
      for (var i = 0; i < 10; i++) {
        final wx = s.width * (0.34 + i * 0.042);
        final wy = s.height * (0.505 - i * 0.0012);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(wx, wy), width: s.width * 0.020, height: s.height * 0.026),
            const Radius.circular(4),
          ),
          winPaint,
        );
      }
      // Cockpit divider struts
      final strut = Paint()
        ..color = const Color(0xFFEAF0F6)
        ..strokeWidth = 1.4;
      canvas.drawLine(Offset(s.width * 0.24, s.height * 0.472), Offset(s.width * 0.24, s.height * 0.514), strut);

      // Engine intake fan ring
      canvas.drawOval(
        Rect.fromCenter(center: Offset(s.width * 0.405, s.height * 0.67), width: s.width * 0.026, height: s.height * 0.068),
        Paint()..color = const Color(0xFF151C24),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(s.width * 0.405, s.height * 0.67), width: s.width * 0.026, height: s.height * 0.068),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xFFDDE5EE),
      );

      // Winglet tip & contrail shimmer
      final contrail = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(s.width * 0.84, s.height * 0.53), Offset(s.width * 0.98, s.height * 0.51), contrail);
    },
  ),

  // =========================================================================
  // 6. MONARCH BUTTERFLY ON A BLOOMING ROSE (REALISTIC BOTANICAL)
  // =========================================================================
  NumberScene(
    id: 'butterfly',
    titleAr: 'فراشة الملك على زهرة 🦋',
    titleEn: 'Monarch Butterfly 🦋',
    categoryAr: 'طبيعة',
    categoryEn: 'Nature',
    palette: const {
      1: Color(0xFFD6EBC8), // Soft Sunlit Garden Bokeh
      2: Color(0xFF232024), // Deep Velvet Wing Border & Body
      3: Color(0xFFEB7A24), // Rich Monarch Burnt Orange
      4: Color(0xFFF6B442), // Golden Amber Lower Wings
      5: Color(0xFFD84A6A), // Rose Blossom Petals
      6: Color(0xFFECC94B), // Golden Flower Stamen Center
      7: Color(0xFF3E7B42), // Botanical Veined Leaves
    },
    regions: [
      NumberRegion(
        id: 'bg',
        number: 1,
        labelPos: const Offset(0.14, 0.14),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s),
      ),
      // Botanical Leaves at base
      NumberRegion(
        id: 'leaf_l',
        number: 7,
        labelPos: const Offset(0.20, 0.88),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.06, s.height * 0.92)
          ..quadraticBezierTo(s.width * 0.22, s.height * 0.76, s.width * 0.40, s.height * 0.88)
          ..quadraticBezierTo(s.width * 0.24, s.height * 0.98, s.width * 0.06, s.height * 0.92)
          ..close(),
      ),
      NumberRegion(
        id: 'leaf_r',
        number: 7,
        labelPos: const Offset(0.80, 0.88),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.94, s.height * 0.92)
          ..quadraticBezierTo(s.width * 0.78, s.height * 0.76, s.width * 0.60, s.height * 0.88)
          ..quadraticBezierTo(s.width * 0.76, s.height * 0.98, s.width * 0.94, s.height * 0.92)
          ..close(),
      ),
      // Blooming Rose Flower under butterfly
      NumberRegion(
        id: 'petal_l',
        number: 5,
        labelPos: const Offset(0.36, 0.84),
        labelScale: 0.82,
        buildPath: (s) => ovalPath(s, 0.37, 0.85, 0.18, 0.14),
      ),
      NumberRegion(
        id: 'petal_r',
        number: 5,
        labelPos: const Offset(0.64, 0.84),
        labelScale: 0.82,
        buildPath: (s) => ovalPath(s, 0.63, 0.85, 0.18, 0.14),
      ),
      NumberRegion(
        id: 'petal_b',
        number: 5,
        labelPos: const Offset(0.50, 0.91),
        labelScale: 0.82,
        buildPath: (s) => ovalPath(s, 0.50, 0.90, 0.20, 0.14),
      ),
      NumberRegion(
        id: 'flower_core',
        number: 6,
        labelPos: const Offset(0.50, 0.83),
        shade: RegionShade.glow,
        labelScale: 0.75,
        buildPath: (s) => circlePath(s, 0.50, 0.83, 0.065),
      ),
      // Outer Velvet Black Forewing Borders
      NumberRegion(
        id: 'fore_border_l',
        number: 2,
        labelPos: const Offset(0.14, 0.30),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.47, s.height * 0.42)
          ..cubicTo(s.width * 0.30, s.height * 0.12, s.width * 0.06, s.height * 0.18, s.width * 0.10, s.height * 0.40)
          ..cubicTo(s.width * 0.13, s.height * 0.54, s.width * 0.32, s.height * 0.54, s.width * 0.47, s.height * 0.49)
          ..close(),
      ),
      NumberRegion(
        id: 'fore_border_r',
        number: 2,
        labelPos: const Offset(0.86, 0.30),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.53, s.height * 0.42)
          ..cubicTo(s.width * 0.70, s.height * 0.12, s.width * 0.94, s.height * 0.18, s.width * 0.90, s.height * 0.40)
          ..cubicTo(s.width * 0.87, s.height * 0.54, s.width * 0.68, s.height * 0.54, s.width * 0.53, s.height * 0.49)
          ..close(),
      ),
      // Inner Monarch Orange Forewing Panels
      NumberRegion(
        id: 'fore_orange_l',
        number: 3,
        labelPos: const Offset(0.28, 0.39),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.46, s.height * 0.44)
          ..cubicTo(s.width * 0.33, s.height * 0.22, s.width * 0.16, s.height * 0.28, s.width * 0.19, s.height * 0.42)
          ..cubicTo(s.width * 0.21, s.height * 0.50, s.width * 0.35, s.height * 0.50, s.width * 0.46, s.height * 0.48)
          ..close(),
      ),
      NumberRegion(
        id: 'fore_orange_r',
        number: 3,
        labelPos: const Offset(0.72, 0.39),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.54, s.height * 0.44)
          ..cubicTo(s.width * 0.67, s.height * 0.22, s.width * 0.84, s.height * 0.28, s.width * 0.81, s.height * 0.42)
          ..cubicTo(s.width * 0.79, s.height * 0.50, s.width * 0.65, s.height * 0.50, s.width * 0.54, s.height * 0.48)
          ..close(),
      ),
      // Outer Velvet Black Hindwing Borders
      NumberRegion(
        id: 'hind_border_l',
        number: 2,
        labelPos: const Offset(0.21, 0.66),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.47, s.height * 0.50)
          ..cubicTo(s.width * 0.22, s.height * 0.50, s.width * 0.13, s.height * 0.68, s.width * 0.26, s.height * 0.74)
          ..cubicTo(s.width * 0.38, s.height * 0.79, s.width * 0.46, s.height * 0.68, s.width * 0.47, s.height * 0.56)
          ..close(),
      ),
      NumberRegion(
        id: 'hind_border_r',
        number: 2,
        labelPos: const Offset(0.79, 0.66),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.53, s.height * 0.50)
          ..cubicTo(s.width * 0.78, s.height * 0.50, s.width * 0.87, s.height * 0.68, s.width * 0.74, s.height * 0.74)
          ..cubicTo(s.width * 0.62, s.height * 0.79, s.width * 0.54, s.height * 0.68, s.width * 0.53, s.height * 0.56)
          ..close(),
      ),
      // Inner Amber Hindwings
      NumberRegion(
        id: 'hind_amber_l',
        number: 4,
        labelPos: const Offset(0.34, 0.62),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.46, s.height * 0.52)
          ..cubicTo(s.width * 0.29, s.height * 0.53, s.width * 0.23, s.height * 0.65, s.width * 0.31, s.height * 0.69)
          ..cubicTo(s.width * 0.39, s.height * 0.72, s.width * 0.45, s.height * 0.64, s.width * 0.46, s.height * 0.56)
          ..close(),
      ),
      NumberRegion(
        id: 'hind_amber_r',
        number: 4,
        labelPos: const Offset(0.66, 0.62),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.54, s.height * 0.52)
          ..cubicTo(s.width * 0.71, s.height * 0.53, s.width * 0.77, s.height * 0.65, s.width * 0.69, s.height * 0.69)
          ..cubicTo(s.width * 0.61, s.height * 0.72, s.width * 0.55, s.height * 0.64, s.width * 0.54, s.height * 0.56)
          ..close(),
      ),
      // Segmented Thorax & Abdomen
      NumberRegion(
        id: 'body',
        number: 2,
        labelPos: const Offset(0.50, 0.52),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.50),
                width: s.width * 0.068,
                height: s.height * 0.33,
              ),
              const Radius.circular(24),
            ),
          ),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Delicate Monarch black wing veins
      final vein = Paint()
        ..color = const Color(0xFF1F1C20)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      for (final side in const [-1.0, 1.0]) {
        // Forewing veins
        canvas.drawLine(
          Offset(s.width * (0.50 + side * 0.04), s.height * 0.44),
          Offset(s.width * (0.50 + side * 0.30), s.height * 0.29),
          vein,
        );
        canvas.drawLine(
          Offset(s.width * (0.50 + side * 0.04), s.height * 0.46),
          Offset(s.width * (0.50 + side * 0.32), s.height * 0.41),
          vein,
        );
        // Hindwing veins
        canvas.drawLine(
          Offset(s.width * (0.50 + side * 0.04), s.height * 0.55),
          Offset(s.width * (0.50 + side * 0.22), s.height * 0.66),
          vein,
        );
        // Authentic white marginal wing dots
        final dot = Paint()..color = Colors.white.withValues(alpha: 0.90);
        for (final p in const [
          Offset(0.37, 0.26),
          Offset(0.39, 0.34),
          Offset(0.37, 0.43),
          Offset(0.28, 0.70),
          Offset(0.20, 0.73),
        ]) {
          canvas.drawCircle(
            Offset(s.width * (0.50 + side * p.dx), s.height * p.dy),
            2.6,
            dot,
          );
        }
      }

      // Delicate clubbed antennae
      final ant = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF1F1C20);
      for (final side in const [-1.0, 1.0]) {
        final ap = Path()
          ..moveTo(s.width * (0.50 + side * 0.015), s.height * 0.34)
          ..quadraticBezierTo(
            s.width * (0.50 + side * 0.06),
            s.height * 0.22,
            s.width * (0.50 + side * 0.11),
            s.height * 0.19,
          );
        canvas.drawPath(ap, ant);
        canvas.drawCircle(
          Offset(s.width * (0.50 + side * 0.11), s.height * 0.19),
          3.2,
          Paint()..color = const Color(0xFF1F1C20),
        );
      }

      // Leaf veins
      drawLeafVeins(canvas, Offset(s.width * 0.36, s.height * 0.89), Offset(s.width * 0.10, s.height * 0.91));
      drawLeafVeins(canvas, Offset(s.width * 0.64, s.height * 0.89), Offset(s.width * 0.90, s.height * 0.91));
    },
  ),
];
