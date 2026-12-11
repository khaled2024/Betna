import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'color_by_numbers_models.dart';

Path _poly(Size s, List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx * s.width, pts.first.dy * s.height);
  for (var i = 1; i < pts.length; i++) {
    p.lineTo(pts[i].dx * s.width, pts[i].dy * s.height);
  }
  p.close();
  return p;
}

final List<NumberScene> moreRealisticScenes = [
  // =========================================================================
  // 7. OCEAN DOLPHIN & CORAL REEF
  // =========================================================================
  NumberScene(
    id: 'dolphin',
    titleAr: 'الدولفين في المحيط 🐬',
    titleEn: 'Ocean Dolphin 🐬',
    categoryAr: 'بحار',
    categoryEn: 'Ocean',
    palette: const {
      1: Color(0xFF4FB6D6), // Sunlit Surface Water
      2: Color(0xFF1A6A94), // Deep Ocean Blue
      3: Color(0xFFE3C896), // Warm Sandy Seabed
      4: Color(0xFF2E856E), // Ocean Seaweed & Kelp
      5: Color(0xFFE06B58), // Branching Reef Coral
      6: Color(0xFF4A7B9D), // Bottlenose Dolphin Slate-Blue Back
      7: Color(0xFFDCE8F0), // Silvery-White Dolphin Belly
    },
    regions: [
      NumberRegion(
        id: 'water_top',
        number: 1,
        labelPos: const Offset(0.18, 0.14),
        shade: RegionShade.water,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.42),
      ),
      NumberRegion(
        id: 'water_deep',
        number: 2,
        labelPos: const Offset(0.16, 0.56),
        shade: RegionShade.water,
        buildPath: (s) => fullRectPath(s, top: 0.36, bottom: 0.86),
      ),
      NumberRegion(
        id: 'seabed',
        number: 3,
        labelPos: const Offset(0.50, 0.92),
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.84)
          ..quadraticBezierTo(s.width * 0.30, s.height * 0.78, s.width * 0.62, s.height * 0.84)
          ..quadraticBezierTo(s.width * 0.84, s.height * 0.88, s.width, s.height * 0.81)
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close(),
      ),
      // Sea Kelp Left
      NumberRegion(
        id: 'kelp_l',
        number: 4,
        labelPos: const Offset(0.11, 0.74),
        shade: RegionShade.foliage,
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.08, s.height * 0.87)
          ..cubicTo(s.width * 0.03, s.height * 0.76, s.width * 0.15, s.height * 0.68, s.width * 0.09, s.height * 0.56)
          ..cubicTo(s.width * 0.16, s.height * 0.64, s.width * 0.19, s.height * 0.76, s.width * 0.15, s.height * 0.87)
          ..close(),
      ),
      // Reef Coral Right
      NumberRegion(
        id: 'coral_r',
        number: 5,
        labelPos: const Offset(0.84, 0.77),
        labelScale: 0.82,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.76, s.height * 0.86)
          ..cubicTo(s.width * 0.70, s.height * 0.74, s.width * 0.76, s.height * 0.64, s.width * 0.82, s.height * 0.68)
          ..cubicTo(s.width * 0.84, s.height * 0.60, s.width * 0.94, s.height * 0.62, s.width * 0.92, s.height * 0.74)
          ..cubicTo(s.width * 0.97, s.height * 0.76, s.width * 0.95, s.height * 0.85, s.width * 0.89, s.height * 0.86)
          ..close(),
      ),
      // Coral Accent Left
      NumberRegion(
        id: 'coral_l',
        number: 5,
        labelPos: const Offset(0.24, 0.83),
        labelScale: 0.75,
        buildPath: (s) => ovalPath(s, 0.24, 0.83, 0.14, 0.10),
      ),
      // Dolphin Dorsal Fin
      NumberRegion(
        id: 'dorsal',
        number: 6,
        labelPos: const Offset(0.55, 0.25),
        labelScale: 0.76,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.45, s.height * 0.32)
          ..quadraticBezierTo(s.width * 0.55, s.height * 0.17, s.width * 0.62, s.height * 0.21)
          ..quadraticBezierTo(s.width * 0.57, s.height * 0.29, s.width * 0.59, s.height * 0.35)
          ..close(),
      ),
      // Dolphin Tail Flukes
      NumberRegion(
        id: 'tail_flukes',
        number: 6,
        labelPos: const Offset(0.83, 0.51),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.75, s.height * 0.52)
          ..cubicTo(s.width * 0.82, s.height * 0.42, s.width * 0.92, s.height * 0.40, s.width * 0.93, s.height * 0.47)
          ..quadraticBezierTo(s.width * 0.87, s.height * 0.52, s.width * 0.85, s.height * 0.55)
          ..quadraticBezierTo(s.width * 0.92, s.height * 0.62, s.width * 0.86, s.height * 0.67)
          ..cubicTo(s.width * 0.79, s.height * 0.65, s.width * 0.75, s.height * 0.58, s.width * 0.75, s.height * 0.52)
          ..close(),
      ),
      // Main Arching Dolphin Body (Slate-Blue Back & Rostrum)
      NumberRegion(
        id: 'dolphin_back',
        number: 6,
        labelPos: const Offset(0.49, 0.38),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.13, s.height * 0.51)
          ..quadraticBezierTo(s.width * 0.18, s.height * 0.46, s.width * 0.24, s.height * 0.45)
          ..cubicTo(s.width * 0.29, s.height * 0.31, s.width * 0.48, s.height * 0.26, s.width * 0.63, s.height * 0.36)
          ..cubicTo(s.width * 0.72, s.height * 0.42, s.width * 0.77, s.height * 0.48, s.width * 0.78, s.height * 0.56)
          ..cubicTo(s.width * 0.68, s.height * 0.56, s.width * 0.56, s.height * 0.48, s.width * 0.44, s.height * 0.48)
          ..cubicTo(s.width * 0.31, s.height * 0.48, s.width * 0.22, s.height * 0.54, s.width * 0.13, s.height * 0.53)
          ..close(),
      ),
      // Silvery-White Dolphin Underbelly
      NumberRegion(
        id: 'dolphin_belly',
        number: 7,
        labelPos: const Offset(0.45, 0.53),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.19, s.height * 0.53)
          ..cubicTo(s.width * 0.30, s.height * 0.47, s.width * 0.54, s.height * 0.45, s.width * 0.74, s.height * 0.56)
          ..cubicTo(s.width * 0.62, s.height * 0.61, s.width * 0.48, s.height * 0.58, s.width * 0.36, s.height * 0.59)
          ..cubicTo(s.width * 0.27, s.height * 0.59, s.width * 0.21, s.height * 0.57, s.width * 0.19, s.height * 0.53)
          ..close(),
      ),
      // Pectoral Flipper
      NumberRegion(
        id: 'flipper',
        number: 6,
        labelPos: const Offset(0.42, 0.63),
        labelScale: 0.74,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.36, s.height * 0.55)
          ..cubicTo(s.width * 0.39, s.height * 0.65, s.width * 0.46, s.height * 0.71, s.width * 0.50, s.height * 0.68)
          ..cubicTo(s.width * 0.48, s.height * 0.62, s.width * 0.45, s.height * 0.56, s.width * 0.44, s.height * 0.54)
          ..close(),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Sunbeams piercing ocean surface
      final beam = Paint()..color = Colors.white.withValues(alpha: 0.12);
      for (final x in const [0.22, 0.48, 0.74]) {
        canvas.drawPath(
          _poly(s, [
            Offset(x, 0.0),
            Offset(x + 0.08, 0.0),
            Offset(x - 0.05, 0.45),
            Offset(x - 0.12, 0.45),
          ]),
          beam,
        );
      }

      // Realistic dolphin eye & gentle rostrum mouthline
      drawRealisticEye(
        canvas,
        Offset(s.width * 0.275, s.height * 0.465),
        s.width * 0.017,
        irisColor: const Color(0xFF2B4154),
      );
      canvas.drawPath(
        Path()
          ..moveTo(s.width * 0.14, s.height * 0.52)
          ..quadraticBezierTo(s.width * 0.20, s.height * 0.525, s.width * 0.25, s.height * 0.505),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF1F2D3A),
      );

      // Rising underwater bubbles
      final bubbleStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.75);
      final bubbleFill = Paint()..color = Colors.white.withValues(alpha: 0.20);
      for (final b in const [
        (0.20, 0.34, 0.015),
        (0.24, 0.27, 0.011),
        (0.21, 0.20, 0.018),
        (0.68, 0.28, 0.014),
        (0.72, 0.21, 0.010),
      ]) {
        final c = Offset(s.width * b.$1, s.height * b.$2);
        final r = s.width * b.$3;
        canvas.drawCircle(c, r, bubbleFill);
        canvas.drawCircle(c, r, bubbleStroke);
      }

      drawWaterRipples(canvas, s, topY: 0.06, bottomY: 0.28, count: 6, opacity: 0.26);
    },
  ),

  // =========================================================================
  // 8. SCARLET MACAW PARROT (TROPICAL WILDLIFE)
  // =========================================================================
  NumberScene(
    id: 'parrot',
    titleAr: 'ببغاء الماكاو الاستوائي 🦜',
    titleEn: 'Scarlet Macaw 🦜',
    categoryAr: 'طيور',
    categoryEn: 'Birds',
    palette: const {
      1: Color(0xFF9AC798), // Soft Tropical Canopy Mist
      2: Color(0xFF2D6A4F), // Deep Jungle Leaves
      3: Color(0xFF7B4F2C), // Textured Perch Branch
      4: Color(0xFFD63230), // Scarlet Red Head, Chest & Tail
      5: Color(0xFFF4BF3A), // Golden Yellow Wing Coverts
      6: Color(0xFF2563B4), // Cobalt Blue Flight Feathers
      7: Color(0xFFF6EFE2), // Facial Patch & Ivory Upper Beak
      8: Color(0xFF2E2A2B), // Lower Beak & Talons
    },
    regions: [
      NumberRegion(
        id: 'bg',
        number: 1,
        labelPos: const Offset(0.16, 0.16),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s),
      ),
      // Tropical Jungle Leaves framing corners
      NumberRegion(
        id: 'leaf_tl',
        number: 2,
        labelPos: const Offset(0.16, 0.34),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.24)
          ..quadraticBezierTo(s.width * 0.20, s.height * 0.22, s.width * 0.30, s.height * 0.42)
          ..quadraticBezierTo(s.width * 0.12, s.height * 0.44, 0, s.height * 0.36)
          ..close(),
      ),
      NumberRegion(
        id: 'leaf_tr',
        number: 2,
        labelPos: const Offset(0.84, 0.18),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(s.width, s.height * 0.08)
          ..quadraticBezierTo(s.width * 0.78, s.height * 0.10, s.width * 0.68, s.height * 0.28)
          ..quadraticBezierTo(s.width * 0.86, s.height * 0.30, s.width, s.height * 0.22)
          ..close(),
      ),
      NumberRegion(
        id: 'leaf_br',
        number: 2,
        labelPos: const Offset(0.84, 0.72),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(s.width, s.height * 0.64)
          ..quadraticBezierTo(s.width * 0.76, s.height * 0.62, s.width * 0.68, s.height * 0.80)
          ..quadraticBezierTo(s.width * 0.86, s.height * 0.84, s.width, s.height * 0.78)
          ..close(),
      ),
      // Wooden Perch Branch
      NumberRegion(
        id: 'branch',
        number: 3,
        labelPos: const Offset(0.18, 0.74),
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.75)
          ..quadraticBezierTo(s.width * 0.46, s.height * 0.67, s.width, s.height * 0.63)
          ..lineTo(s.width, s.height * 0.70)
          ..quadraticBezierTo(s.width * 0.46, s.height * 0.74, 0, s.height * 0.82)
          ..close(),
      ),
      // Long Flowing Tail Plumes (Scarlet + Cobalt)
      NumberRegion(
        id: 'tail_blue',
        number: 6,
        labelPos: const Offset(0.65, 0.84),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.55, s.height * 0.66)
          ..quadraticBezierTo(s.width * 0.66, s.height * 0.80, s.width * 0.74, s.height * 0.96)
          ..lineTo(s.width * 0.64, s.height * 0.97)
          ..quadraticBezierTo(s.width * 0.56, s.height * 0.82, s.width * 0.48, s.height * 0.69)
          ..close(),
      ),
      NumberRegion(
        id: 'tail_red',
        number: 4,
        labelPos: const Offset(0.55, 0.86),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.46, s.height * 0.68)
          ..quadraticBezierTo(s.width * 0.54, s.height * 0.83, s.width * 0.62, s.height * 0.97)
          ..lineTo(s.width * 0.50, s.height * 0.97)
          ..quadraticBezierTo(s.width * 0.44, s.height * 0.84, s.width * 0.40, s.height * 0.70)
          ..close(),
      ),
      // Scarlet Head, Neck & Chest
      NumberRegion(
        id: 'head_chest',
        number: 4,
        labelPos: const Offset(0.39, 0.46),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.36, s.height * 0.25)
          ..cubicTo(s.width * 0.36, s.height * 0.12, s.width * 0.56, s.height * 0.12, s.width * 0.59, s.height * 0.26)
          ..cubicTo(s.width * 0.64, s.height * 0.40, s.width * 0.62, s.height * 0.60, s.width * 0.48, s.height * 0.68)
          ..cubicTo(s.width * 0.34, s.height * 0.68, s.width * 0.29, s.height * 0.52, s.width * 0.35, s.height * 0.36)
          ..close(),
      ),
      // Macaw White Bare Facial Patch
      NumberRegion(
        id: 'face_patch',
        number: 7,
        labelPos: const Offset(0.45, 0.24),
        labelScale: 0.74,
        buildPath: (s) => ovalPath(s, 0.44, 0.24, 0.13, 0.11),
      ),
      // Hooked Ivory Upper Beak
      NumberRegion(
        id: 'beak_upper',
        number: 7,
        labelPos: const Offset(0.33, 0.25),
        labelScale: 0.72,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.38, s.height * 0.20)
          ..cubicTo(s.width * 0.26, s.height * 0.20, s.width * 0.24, s.height * 0.31, s.width * 0.29, s.height * 0.36)
          ..quadraticBezierTo(s.width * 0.31, s.height * 0.29, s.width * 0.38, s.height * 0.28)
          ..close(),
      ),
      // Dark Lower Mandible
      NumberRegion(
        id: 'beak_lower',
        number: 8,
        labelPos: const Offset(0.34, 0.30),
        labelScale: 0.65,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.38, s.height * 0.28)
          ..lineTo(s.width * 0.31, s.height * 0.29)
          ..quadraticBezierTo(s.width * 0.31, s.height * 0.35, s.width * 0.37, s.height * 0.33)
          ..close(),
      ),
      // Scarlet Upper Wing Shoulder
      NumberRegion(
        id: 'wing_top',
        number: 4,
        labelPos: const Offset(0.55, 0.40),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.47, s.height * 0.35)
          ..cubicTo(s.width * 0.58, s.height * 0.33, s.width * 0.65, s.height * 0.40, s.width * 0.64, s.height * 0.48)
          ..quadraticBezierTo(s.width * 0.55, s.height * 0.48, s.width * 0.46, s.height * 0.44)
          ..close(),
      ),
      // Golden Yellow Mid-Wing Band
      NumberRegion(
        id: 'wing_mid',
        number: 5,
        labelPos: const Offset(0.55, 0.51),
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.46, s.height * 0.44)
          ..quadraticBezierTo(s.width * 0.56, s.height * 0.47, s.width * 0.64, s.height * 0.48)
          ..cubicTo(s.width * 0.66, s.height * 0.55, s.width * 0.63, s.height * 0.60, s.width * 0.58, s.height * 0.61)
          ..quadraticBezierTo(s.width * 0.50, s.height * 0.58, s.width * 0.46, s.height * 0.44)
          ..close(),
      ),
      // Cobalt Blue Lower Flight Feathers
      NumberRegion(
        id: 'wing_low',
        number: 6,
        labelPos: const Offset(0.57, 0.66),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.49, s.height * 0.55)
          ..quadraticBezierTo(s.width * 0.57, s.height * 0.60, s.width * 0.64, s.height * 0.58)
          ..cubicTo(s.width * 0.67, s.height * 0.69, s.width * 0.64, s.height * 0.76, s.width * 0.58, s.height * 0.77)
          ..quadraticBezierTo(s.width * 0.51, s.height * 0.70, s.width * 0.49, s.height * 0.55)
          ..close(),
      ),
      // Gripping Talons on Branch
      NumberRegion(
        id: 'talons',
        number: 8,
        labelPos: const Offset(0.41, 0.70),
        labelScale: 0.66,
        buildPath: (s) => ovalPath(s, 0.41, 0.70, 0.11, 0.06),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Realistic parrot eye inside facial patch
      drawRealisticEye(
        canvas,
        Offset(s.width * 0.44, s.height * 0.235),
        s.width * 0.018,
        irisColor: const Color(0xFFE6B800),
      );
      // Feather barbs on blue & yellow wings
      final feather = Paint()
        ..color = const Color(0xFF1A2232).withValues(alpha: 0.30)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 4; i++) {
        canvas.drawLine(
          Offset(s.width * (0.51 + i * 0.03), s.height * (0.58 + i * 0.01)),
          Offset(s.width * (0.56 + i * 0.024), s.height * (0.72 + i * 0.01)),
          feather,
        );
      }
      // Bark grain on perch branch
      final bark = Paint()
        ..color = const Color(0xFF3E2412).withValues(alpha: 0.34)
        ..strokeWidth = 1.4;
      canvas.drawLine(Offset(s.width * 0.06, s.height * 0.77), Offset(s.width * 0.26, s.height * 0.74), bark);
      canvas.drawLine(Offset(s.width * 0.74, s.height * 0.68), Offset(s.width * 0.94, s.height * 0.66), bark);

      // Leaf veins
      drawLeafVeins(canvas, Offset(s.width * 0.02, s.height * 0.30), Offset(s.width * 0.27, s.height * 0.40));
      drawLeafVeins(canvas, Offset(s.width * 0.98, s.height * 0.15), Offset(s.width * 0.71, s.height * 0.26));
      drawLeafVeins(canvas, Offset(s.width * 0.98, s.height * 0.71), Offset(s.width * 0.71, s.height * 0.78));
    },
  ),

  // =========================================================================
  // 9. TULIP BOUQUET IN GLAZED CERAMIC VASE (STILL LIFE)
  // =========================================================================
  NumberScene(
    id: 'tulips',
    titleAr: 'باقة ورد التوليب 🌷',
    titleEn: 'Tulip Bouquet 🌷',
    categoryAr: 'زهور',
    categoryEn: 'Botanical',
    palette: const {
      1: Color(0xFFF6EFE6), // Soft Sunlit Studio Wall
      2: Color(0xFFD2A77C), // Natural Oak Tabletop
      3: Color(0xFF2B7A8A), // Glazed Teal Ceramic Vase
      4: Color(0xFF1D5461), // Vase Rim & Base Accent
      5: Color(0xFF3B7D44), // Botanical Tulip Stems & Leaves
      6: Color(0xFFD1344E), // Deep Crimson Center Tulip
      7: Color(0xFFF07188), // Coral-Rose Left Tulip
      8: Color(0xFFF2B632), // Golden Amber Right Tulip
    },
    regions: [
      NumberRegion(
        id: 'wall',
        number: 1,
        labelPos: const Offset(0.14, 0.14),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.78),
      ),
      NumberRegion(
        id: 'table',
        number: 2,
        labelPos: const Offset(0.16, 0.89),
        buildPath: (s) => fullRectPath(s, top: 0.76, bottom: 1.0),
      ),
      // Broad Sweeping Tulip Leaves
      NumberRegion(
        id: 'leaf_left',
        number: 5,
        labelPos: const Offset(0.28, 0.50),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.43, s.height * 0.62)
          ..cubicTo(s.width * 0.28, s.height * 0.58, s.width * 0.14, s.height * 0.50, s.width * 0.14, s.height * 0.37)
          ..cubicTo(s.width * 0.24, s.height * 0.42, s.width * 0.36, s.height * 0.50, s.width * 0.46, s.height * 0.59)
          ..close(),
      ),
      NumberRegion(
        id: 'leaf_right',
        number: 5,
        labelPos: const Offset(0.72, 0.50),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.57, s.height * 0.62)
          ..cubicTo(s.width * 0.72, s.height * 0.58, s.width * 0.86, s.height * 0.50, s.width * 0.86, s.height * 0.37)
          ..cubicTo(s.width * 0.76, s.height * 0.42, s.width * 0.64, s.height * 0.50, s.width * 0.54, s.height * 0.59)
          ..close(),
      ),
      // Stems Bundle
      NumberRegion(
        id: 'stems',
        number: 5,
        labelPos: const Offset(0.50, 0.49),
        shade: RegionShade.foliage,
        labelScale: 0.78,
        buildPath: (s) => _poly(s, const [
          Offset(0.37, 0.38),
          Offset(0.63, 0.38),
          Offset(0.55, 0.60),
          Offset(0.45, 0.60),
        ]),
      ),
      // Left Coral-Rose Tulip Cup
      NumberRegion(
        id: 'tulip_l_outer',
        number: 7,
        labelPos: const Offset(0.28, 0.30),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.34, s.height * 0.41)
          ..cubicTo(s.width * 0.18, s.height * 0.38, s.width * 0.17, s.height * 0.21, s.width * 0.25, s.height * 0.17)
          ..quadraticBezierTo(s.width * 0.31, s.height * 0.22, s.width * 0.33, s.height * 0.26)
          ..quadraticBezierTo(s.width * 0.37, s.height * 0.20, s.width * 0.41, s.height * 0.21)
          ..cubicTo(s.width * 0.44, s.height * 0.31, s.width * 0.40, s.height * 0.40, s.width * 0.34, s.height * 0.41)
          ..close(),
      ),
      // Right Golden Amber Tulip Cup
      NumberRegion(
        id: 'tulip_r_outer',
        number: 8,
        labelPos: const Offset(0.72, 0.30),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.66, s.height * 0.41)
          ..cubicTo(s.width * 0.82, s.height * 0.38, s.width * 0.83, s.height * 0.21, s.width * 0.75, s.height * 0.17)
          ..quadraticBezierTo(s.width * 0.69, s.height * 0.22, s.width * 0.67, s.height * 0.26)
          ..quadraticBezierTo(s.width * 0.63, s.height * 0.20, s.width * 0.59, s.height * 0.21)
          ..cubicTo(s.width * 0.56, s.height * 0.31, s.width * 0.60, s.height * 0.40, s.width * 0.66, s.height * 0.41)
          ..close(),
      ),
      // Tall Center Crimson Tulip (Inner + Outer Cup)
      NumberRegion(
        id: 'tulip_c_inner',
        number: 6,
        labelPos: const Offset(0.50, 0.20),
        labelScale: 0.72,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.43, s.height * 0.27)
          ..quadraticBezierTo(s.width * 0.50, s.height * 0.08, s.width * 0.57, s.height * 0.27)
          ..close(),
      ),
      NumberRegion(
        id: 'tulip_c_cup',
        number: 6,
        labelPos: const Offset(0.50, 0.29),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.50, s.height * 0.39)
          ..cubicTo(s.width * 0.35, s.height * 0.37, s.width * 0.36, s.height * 0.18, s.width * 0.44, s.height * 0.16)
          ..quadraticBezierTo(s.width * 0.50, s.height * 0.25, s.width * 0.56, s.height * 0.16)
          ..cubicTo(s.width * 0.64, s.height * 0.18, s.width * 0.65, s.height * 0.37, s.width * 0.50, s.height * 0.39)
          ..close(),
      ),
      // Ceramic Vase Rim Collar
      NumberRegion(
        id: 'vase_rim',
        number: 4,
        labelPos: const Offset(0.50, 0.58),
        shade: RegionShade.metallic,
        labelScale: 0.74,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(s.width * 0.50, s.height * 0.58), width: s.width * 0.26, height: s.height * 0.06),
              const Radius.circular(14),
            ),
          ),
      ),
      // Glazed Ceramic Vase Body
      NumberRegion(
        id: 'vase_body',
        number: 3,
        labelPos: const Offset(0.50, 0.73),
        shade: RegionShade.metallic,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.40, s.height * 0.61)
          ..lineTo(s.width * 0.60, s.height * 0.61)
          ..cubicTo(s.width * 0.72, s.height * 0.70, s.width * 0.68, s.height * 0.84, s.width * 0.60, s.height * 0.88)
          ..lineTo(s.width * 0.40, s.height * 0.88)
          ..cubicTo(s.width * 0.32, s.height * 0.84, s.width * 0.28, s.height * 0.70, s.width * 0.40, s.height * 0.61)
          ..close(),
      ),
      // Ceramic Vase Foot
      NumberRegion(
        id: 'vase_base',
        number: 4,
        labelPos: const Offset(0.50, 0.90),
        labelScale: 0.7,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(s.width * 0.50, s.height * 0.90), width: s.width * 0.24, height: s.height * 0.045),
              const Radius.circular(10),
            ),
          ),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Soft table cast shadow beneath ceramic vase
      canvas.drawOval(
        Rect.fromCenter(center: Offset(s.width * 0.53, s.height * 0.925), width: s.width * 0.34, height: s.height * 0.036),
        Paint()..color = const Color(0xFF3E2918).withValues(alpha: 0.22),
      );
      // Glossy vertical ceramic glaze highlight
      canvas.drawPath(
        Path()
          ..moveTo(s.width * 0.39, s.height * 0.66)
          ..quadraticBezierTo(s.width * 0.35, s.height * 0.74, s.width * 0.41, s.height * 0.83),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.42),
      );
      // Leaf veins
      drawLeafVeins(canvas, Offset(s.width * 0.42, s.height * 0.59), Offset(s.width * 0.17, s.height * 0.41));
      drawLeafVeins(canvas, Offset(s.width * 0.58, s.height * 0.59), Offset(s.width * 0.83, s.height * 0.41));
      // Delicate petal crease curves
      final crease = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF4A1822).withValues(alpha: 0.28);
      canvas.drawLine(Offset(s.width * 0.50, s.height * 0.22), Offset(s.width * 0.50, s.height * 0.38), crease);
      canvas.drawLine(Offset(s.width * 0.31, s.height * 0.25), Offset(s.width * 0.34, s.height * 0.40), crease);
      canvas.drawLine(Offset(s.width * 0.69, s.height * 0.25), Offset(s.width * 0.66, s.height * 0.40), crease);
    },
  ),

  // =========================================================================
  // 10. CLASSIC STEAM LOCOMOTIVE ON STONE VIADUCT
  // =========================================================================
  NumberScene(
    id: 'train',
    titleAr: 'القطار البخاري في الوادي 🚂',
    titleEn: 'Classic Steam Train 🚂',
    categoryAr: 'مركبات',
    categoryEn: 'Vehicles',
    palette: const {
      1: Color(0xFF72B0DE), // Crisp Morning Sky
      2: Color(0xFFF3F6F8), // Billowing Steam Puffs
      3: Color(0xFF568B4C), // Rolling Valley Hills
      4: Color(0xFFB5A48B), // Arched Stone Viaduct
      5: Color(0xFF2D343B), // Cast Iron Boiler & Smokestack
      6: Color(0xFFC43B35), // Classic Crimson Cab & Wheels
      7: Color(0xFFDDA83F), // Polished Brass Dome & Trim
      8: Color(0xFF8CD3EE), // Engineer Cab Glass
    },
    regions: [
      NumberRegion(
        id: 'sky',
        number: 1,
        labelPos: const Offset(0.14, 0.14),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s, top: 0, bottom: 0.64),
      ),
      // Billowing Steam Clouds
      NumberRegion(
        id: 'steam_1',
        number: 2,
        labelPos: const Offset(0.33, 0.21),
        labelScale: 0.8,
        buildPath: (s) => realisticCloudPath(s, 0.33, 0.21, 0.26, 0.12),
      ),
      NumberRegion(
        id: 'steam_2',
        number: 2,
        labelPos: const Offset(0.62, 0.15),
        labelScale: 0.85,
        buildPath: (s) => realisticCloudPath(s, 0.62, 0.15, 0.36, 0.15),
      ),
      // Rolling Valley Hills
      NumberRegion(
        id: 'hills',
        number: 3,
        labelPos: const Offset(0.12, 0.62),
        shade: RegionShade.foliage,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.56)
          ..quadraticBezierTo(s.width * 0.25, s.height * 0.46, s.width * 0.52, s.height * 0.55)
          ..quadraticBezierTo(s.width * 0.78, s.height * 0.48, s.width, s.height * 0.56)
          ..lineTo(s.width, s.height * 0.84)
          ..lineTo(0, s.height * 0.84)
          ..close(),
      ),
      // Stone Viaduct Bridge
      NumberRegion(
        id: 'viaduct',
        number: 4,
        labelPos: const Offset(0.50, 0.89),
        buildPath: (s) => fullRectPath(s, top: 0.78, bottom: 1.0),
      ),
      // Smokestack
      NumberRegion(
        id: 'smokestack',
        number: 5,
        labelPos: const Offset(0.24, 0.38),
        shade: RegionShade.metallic,
        labelScale: 0.76,
        buildPath: (s) => _poly(s, const [
          Offset(0.19, 0.31),
          Offset(0.29, 0.31),
          Offset(0.27, 0.48),
          Offset(0.21, 0.48),
        ]),
      ),
      // Brass Steam Dome
      NumberRegion(
        id: 'brass_dome',
        number: 7,
        labelPos: const Offset(0.43, 0.43),
        shade: RegionShade.metallic,
        labelScale: 0.75,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.37, s.height * 0.47)
          ..cubicTo(s.width * 0.37, s.height * 0.37, s.width * 0.49, s.height * 0.37, s.width * 0.49, s.height * 0.47)
          ..close(),
      ),
      // Cast Iron Boiler Cylinder
      NumberRegion(
        id: 'boiler',
        number: 5,
        labelPos: const Offset(0.36, 0.56),
        shade: RegionShade.metallic,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s.width * 0.17, s.height * 0.46, s.width * 0.42, s.height * 0.21),
              const Radius.circular(14),
            ),
          ),
      ),
      // Front Cowcatcher
      NumberRegion(
        id: 'cowcatcher',
        number: 7,
        labelPos: const Offset(0.13, 0.71),
        shade: RegionShade.metallic,
        labelScale: 0.72,
        buildPath: (s) => _poly(s, const [
          Offset(0.17, 0.64),
          Offset(0.17, 0.76),
          Offset(0.06, 0.76),
        ]),
      ),
      // Crimson Engineer Cab
      NumberRegion(
        id: 'cab',
        number: 6,
        labelPos: const Offset(0.72, 0.61),
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s.width * 0.58, s.height * 0.36, s.width * 0.28, s.height * 0.31),
              const Radius.circular(8),
            ),
          ),
      ),
      // Cab Roof Overhang
      NumberRegion(
        id: 'cab_roof',
        number: 5,
        labelPos: const Offset(0.72, 0.35),
        labelScale: 0.7,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s.width * 0.55, s.height * 0.325, s.width * 0.34, s.height * 0.05),
              const Radius.circular(8),
            ),
          ),
      ),
      // Engineer Cab Window
      NumberRegion(
        id: 'cab_window',
        number: 8,
        labelPos: const Offset(0.72, 0.47),
        shade: RegionShade.metallic,
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s.width * 0.64, s.height * 0.41, s.width * 0.16, s.height * 0.13),
              const Radius.circular(6),
            ),
          ),
      ),
      // Underframe Chassis Bar
      NumberRegion(
        id: 'chassis',
        number: 5,
        labelPos: const Offset(0.38, 0.70),
        labelScale: 0.72,
        buildPath: (s) => Path()
          ..addRect(Rect.fromLTWH(s.width * 0.17, s.height * 0.67, s.width * 0.70, s.height * 0.06)),
      ),
      // Three Crimson Spoked Drive Wheels
      NumberRegion(
        id: 'wheel_1',
        number: 6,
        labelPos: const Offset(0.28, 0.74),
        labelScale: 0.74,
        buildPath: (s) => circlePath(s, 0.28, 0.74, 0.068),
      ),
      NumberRegion(
        id: 'wheel_2',
        number: 6,
        labelPos: const Offset(0.49, 0.73),
        labelScale: 0.8,
        buildPath: (s) => circlePath(s, 0.49, 0.73, 0.082),
      ),
      NumberRegion(
        id: 'wheel_3',
        number: 6,
        labelPos: const Offset(0.72, 0.73),
        labelScale: 0.8,
        buildPath: (s) => circlePath(s, 0.72, 0.73, 0.082),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      // Brass boiler bands
      final brass = Paint()
        ..color = const Color(0xFFDDA83F)
        ..strokeWidth = 2.6;
      for (final bx in const [0.30, 0.44]) {
        canvas.drawLine(Offset(s.width * bx, s.height * 0.46), Offset(s.width * bx, s.height * 0.67), brass);
      }

      // Steel connecting rod across drive wheels & wheel spokes
      final steel = Paint()
        ..color = const Color(0xFFDCE3EA)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      for (final w in const [(0.28, 0.74, 0.068), (0.49, 0.73, 0.082), (0.72, 0.73, 0.082)]) {
        final wc = Offset(s.width * w.$1, s.height * w.$2);
        final wr = s.width * w.$3 * 0.72;
        for (var a = 0; a < 6; a++) {
          final rad = a * math.pi / 3;
          canvas.drawLine(
            wc + Offset(math.cos(rad) * wr, math.sin(rad) * wr),
            wc - Offset(math.cos(rad) * wr, math.sin(rad) * wr),
            Paint()
              ..color = const Color(0xFF2B1C1C).withValues(alpha: 0.45)
              ..strokeWidth = 1.4,
          );
        }
        canvas.drawCircle(wc, s.width * 0.018, Paint()..color = const Color(0xFFDCE3EA));
      }
      canvas.drawLine(Offset(s.width * 0.28, s.height * 0.755), Offset(s.width * 0.72, s.height * 0.755), steel);

      // Viaduct arches & stone courses
      final arch = Paint()..color = const Color(0xFF5D5346).withValues(alpha: 0.42);
      for (final ax in const [0.18, 0.50, 0.82]) {
        canvas.drawPath(
          Path()
            ..moveTo(s.width * (ax - 0.10), s.height)
            ..lineTo(s.width * (ax - 0.10), s.height * 0.90)
            ..quadraticBezierTo(s.width * ax, s.height * 0.81, s.width * (ax + 0.10), s.height * 0.90)
            ..lineTo(s.width * (ax + 0.10), s.height)
            ..close(),
          arch,
        );
      }
      // Railway track line
      canvas.drawLine(
        Offset(0, s.height * 0.81),
        Offset(s.width, s.height * 0.81),
        Paint()
          ..color = const Color(0xFF3A3530)
          ..strokeWidth = 3.0,
      );
    },
  ),

  // =========================================================================
  // 11. GREAT HORNED OWL UNDER THE FULL MOON (NOCTURNAL WILDLIFE)
  // =========================================================================
  NumberScene(
    id: 'owl',
    titleAr: 'بومة الليل تحت القمر 🦉',
    titleEn: 'Moonlit Night Owl 🦉',
    categoryAr: 'حيوانات',
    categoryEn: 'Wildlife',
    palette: const {
      1: Color(0xFF1B2B4B), // Deep Starry Midnight Sky
      2: Color(0xFFF6E7B4), // Luminous Full Moon
      3: Color(0xFF593A28), // Gnarled Oak Branch
      4: Color(0xFFC06332), // Autumn Russet Oak Leaves
      5: Color(0xFF6B4832), // Rich Chestnut Owl Head & Back
      6: Color(0xFF9C724E), // Warm Tawny Folded Wings
      7: Color(0xFFEEDCC3), // Soft Cream Facial Discs & Breast
      8: Color(0xFFE09F2D), // Curved Golden Beak & Talons
    },
    regions: [
      NumberRegion(
        id: 'night_sky',
        number: 1,
        labelPos: const Offset(0.16, 0.18),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s),
      ),
      NumberRegion(
        id: 'moon',
        number: 2,
        labelPos: const Offset(0.80, 0.20),
        shade: RegionShade.glow,
        buildPath: (s) => circlePath(s, 0.80, 0.20, 0.13),
      ),
      // Gnarled Oak Branch
      NumberRegion(
        id: 'branch',
        number: 3,
        labelPos: const Offset(0.16, 0.82),
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.82)
          ..quadraticBezierTo(s.width * 0.45, s.height * 0.74, s.width, s.height * 0.78)
          ..lineTo(s.width, s.height * 0.87)
          ..quadraticBezierTo(s.width * 0.45, s.height * 0.83, 0, s.height * 0.90)
          ..close(),
      ),
      // Autumn Oak Leaves
      NumberRegion(
        id: 'leaf_l',
        number: 4,
        labelPos: const Offset(0.16, 0.68),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.22, s.height * 0.79)
          ..quadraticBezierTo(s.width * 0.06, s.height * 0.72, s.width * 0.08, s.height * 0.59)
          ..quadraticBezierTo(s.width * 0.24, s.height * 0.62, s.width * 0.22, s.height * 0.79)
          ..close(),
      ),
      NumberRegion(
        id: 'leaf_r',
        number: 4,
        labelPos: const Offset(0.84, 0.69),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.78, s.height * 0.77)
          ..quadraticBezierTo(s.width * 0.94, s.height * 0.72, s.width * 0.92, s.height * 0.60)
          ..quadraticBezierTo(s.width * 0.76, s.height * 0.62, s.width * 0.78, s.height * 0.77)
          ..close(),
      ),
      // Owl Tail below branch
      NumberRegion(
        id: 'owl_tail',
        number: 5,
        labelPos: const Offset(0.50, 0.90),
        labelScale: 0.78,
        buildPath: (s) => _poly(s, const [
          Offset(0.41, 0.83),
          Offset(0.59, 0.83),
          Offset(0.55, 0.96),
          Offset(0.45, 0.96),
        ]),
      ),
      // Owl Head & Feathered Ear Tufts
      NumberRegion(
        id: 'owl_head',
        number: 5,
        labelPos: const Offset(0.50, 0.27),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.34, s.height * 0.36)
          ..lineTo(s.width * 0.31, s.height * 0.19)
          ..lineTo(s.width * 0.42, s.height * 0.24)
          ..quadraticBezierTo(s.width * 0.50, s.height * 0.21, s.width * 0.58, s.height * 0.24)
          ..lineTo(s.width * 0.69, s.height * 0.19)
          ..lineTo(s.width * 0.66, s.height * 0.36)
          ..cubicTo(s.width * 0.68, s.height * 0.48, s.width * 0.32, s.height * 0.48, s.width * 0.34, s.height * 0.36)
          ..close(),
      ),
      // Folded Tawny Wings (Left & Right)
      NumberRegion(
        id: 'wing_l',
        number: 6,
        labelPos: const Offset(0.32, 0.61),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.38, s.height * 0.45)
          ..cubicTo(s.width * 0.24, s.height * 0.50, s.width * 0.22, s.height * 0.70, s.width * 0.33, s.height * 0.79)
          ..quadraticBezierTo(s.width * 0.40, s.height * 0.70, s.width * 0.40, s.height * 0.50)
          ..close(),
      ),
      NumberRegion(
        id: 'wing_r',
        number: 6,
        labelPos: const Offset(0.68, 0.61),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.62, s.height * 0.45)
          ..cubicTo(s.width * 0.76, s.height * 0.50, s.width * 0.78, s.height * 0.70, s.width * 0.67, s.height * 0.79)
          ..quadraticBezierTo(s.width * 0.60, s.height * 0.70, s.width * 0.60, s.height * 0.50)
          ..close(),
      ),
      // Cream Speckled Breast
      NumberRegion(
        id: 'breast',
        number: 7,
        labelPos: const Offset(0.50, 0.61),
        buildPath: (s) => ovalPath(s, 0.50, 0.62, 0.28, 0.34),
      ),
      // Facial Discs
      NumberRegion(
        id: 'disc_l',
        number: 7,
        labelPos: const Offset(0.41, 0.37),
        labelScale: 0.76,
        buildPath: (s) => circlePath(s, 0.42, 0.37, 0.08),
      ),
      NumberRegion(
        id: 'disc_r',
        number: 7,
        labelPos: const Offset(0.59, 0.37),
        labelScale: 0.76,
        buildPath: (s) => circlePath(s, 0.58, 0.37, 0.08),
      ),
      // Curved Golden Beak
      NumberRegion(
        id: 'beak',
        number: 8,
        labelPos: const Offset(0.50, 0.43),
        labelScale: 0.7,
        buildPath: (s) => _poly(s, const [
          Offset(0.47, 0.40),
          Offset(0.53, 0.40),
          Offset(0.50, 0.48),
        ]),
      ),
      // Gripping Talons
      NumberRegion(
        id: 'talon_l',
        number: 8,
        labelPos: const Offset(0.42, 0.78),
        labelScale: 0.66,
        buildPath: (s) => ovalPath(s, 0.42, 0.78, 0.09, 0.055),
      ),
      NumberRegion(
        id: 'talon_r',
        number: 8,
        labelPos: const Offset(0.58, 0.78),
        labelScale: 0.66,
        buildPath: (s) => ovalPath(s, 0.58, 0.78, 0.09, 0.055),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      drawStarfield(
        canvas,
        s,
        points: const [
          Offset(0.10, 0.10),
          Offset(0.24, 0.08),
          Offset(0.50, 0.09),
          Offset(0.14, 0.34),
          Offset(0.88, 0.42),
          Offset(0.22, 0.48),
          Offset(0.82, 0.50),
        ],
      );
      // Soft craters on the full moon
      final crater = Paint()..color = const Color(0xFFD5BE82).withValues(alpha: 0.45);
      canvas.drawCircle(Offset(s.width * 0.77, s.height * 0.17), s.width * 0.025, crater);
      canvas.drawCircle(Offset(s.width * 0.84, s.height * 0.23), s.width * 0.018, crater);
      canvas.drawCircle(Offset(s.width * 0.79, s.height * 0.25), s.width * 0.012, crater);

      // Large luminous amber owl eyes
      drawRealisticEye(
        canvas,
        Offset(s.width * 0.425, s.height * 0.365),
        s.width * 0.032,
        irisColor: const Color(0xFFE89B1C),
      );
      drawRealisticEye(
        canvas,
        Offset(s.width * 0.575, s.height * 0.365),
        s.width * 0.032,
        irisColor: const Color(0xFFE89B1C),
      );

      // Feathered chevron speckles on owl breast
      final speck = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF6B4832).withValues(alpha: 0.48);
      for (final row in const [
        (0.54, [0.44, 0.50, 0.56]),
        (0.60, [0.42, 0.48, 0.54, 0.58]),
        (0.66, [0.45, 0.51, 0.56]),
        (0.71, [0.48, 0.53]),
      ]) {
        for (final x in row.$2) {
          final p = Path()
            ..moveTo(s.width * (x - 0.016), s.height * row.$1)
            ..quadraticBezierTo(s.width * x, s.height * (row.$1 + 0.022), s.width * (x + 0.016), s.height * row.$1);
          canvas.drawPath(p, speck);
        }
      }
      drawLeafVeins(canvas, Offset(s.width * 0.20, s.height * 0.76), Offset(s.width * 0.10, s.height * 0.62));
      drawLeafVeins(canvas, Offset(s.width * 0.80, s.height * 0.75), Offset(s.width * 0.90, s.height * 0.63));
    },
  ),

  // =========================================================================
  // 12. SPACE EXPLORATION ROCKET & RINGED SATURN (COSMOS)
  // =========================================================================
  NumberScene(
    id: 'space',
    titleAr: 'سفينة الفضاء والكواكب 🚀',
    titleEn: 'Space Exploration 🚀',
    categoryAr: 'فضاء',
    categoryEn: 'Space',
    palette: const {
      1: Color(0xFF131B36), // Deep Cosmic Night Sky
      2: Color(0xFF4A3478), // Distant Violet Nebula Cloud
      3: Color(0xFFE2B66A), // Ringed Saturn & Golden Rings
      4: Color(0xFF2B76B8), // Blue Earth Horizon & Viewport
      5: Color(0xFF449456), // Earth Continents
      6: Color(0xFFEDF2F7), // Ceramic Spacecraft Hull
      7: Color(0xFFD63B3B), // Aerodynamic Nose Cone & Fins
      8: Color(0xFFF59E2D), // Ignited Rocket Thruster Flame
    },
    regions: [
      NumberRegion(
        id: 'cosmos',
        number: 1,
        labelPos: const Offset(0.14, 0.14),
        shade: RegionShade.sky,
        buildPath: (s) => fullRectPath(s),
      ),
      // Cosmic Nebula Swirl
      NumberRegion(
        id: 'nebula',
        number: 2,
        labelPos: const Offset(0.18, 0.44),
        shade: RegionShade.glow,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.28)
          ..cubicTo(s.width * 0.24, s.height * 0.22, s.width * 0.36, s.height * 0.42, s.width * 0.22, s.height * 0.60)
          ..cubicTo(s.width * 0.12, s.height * 0.68, 0, s.height * 0.62, 0, s.height * 0.50)
          ..close(),
      ),
      // Ringed Planet Saturn
      NumberRegion(
        id: 'saturn_planet',
        number: 3,
        labelPos: const Offset(0.80, 0.22),
        buildPath: (s) => circlePath(s, 0.80, 0.22, 0.088),
      ),
      NumberRegion(
        id: 'saturn_ring',
        number: 8,
        labelPos: const Offset(0.92, 0.27),
        shade: RegionShade.metallic,
        labelScale: 0.7,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.65, s.height * 0.17)
          ..quadraticBezierTo(s.width * 0.80, s.height * 0.24, s.width * 0.95, s.height * 0.27)
          ..quadraticBezierTo(s.width * 0.80, s.height * 0.31, s.width * 0.65, s.height * 0.22)
          ..close(),
      ),
      // Curved Earth Horizon at bottom
      NumberRegion(
        id: 'earth_ocean',
        number: 4,
        labelPos: const Offset(0.20, 0.90),
        shade: RegionShade.water,
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.86)
          ..quadraticBezierTo(s.width * 0.50, s.height * 0.72, s.width, s.height * 0.86)
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close(),
      ),
      NumberRegion(
        id: 'earth_land',
        number: 5,
        labelPos: const Offset(0.78, 0.91),
        shade: RegionShade.foliage,
        labelScale: 0.8,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.64, s.height * 0.84)
          ..quadraticBezierTo(s.width * 0.78, s.height * 0.80, s.width * 0.92, s.height * 0.88)
          ..lineTo(s.width * 0.88, s.height)
          ..lineTo(s.width * 0.62, s.height)
          ..close(),
      ),
      // Thruster Exhaust Flame
      NumberRegion(
        id: 'flame',
        number: 8,
        labelPos: const Offset(0.49, 0.78),
        shade: RegionShade.glow,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.42, s.height * 0.68)
          ..lineTo(s.width * 0.56, s.height * 0.68)
          ..quadraticBezierTo(s.width * 0.58, s.height * 0.80, s.width * 0.49, s.height * 0.90)
          ..quadraticBezierTo(s.width * 0.40, s.height * 0.80, s.width * 0.42, s.height * 0.68)
          ..close(),
      ),
      // Aerodynamic Side Fins
      NumberRegion(
        id: 'fin_l',
        number: 7,
        labelPos: const Offset(0.32, 0.62),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.39, s.height * 0.50)
          ..quadraticBezierTo(s.width * 0.27, s.height * 0.58, s.width * 0.27, s.height * 0.70)
          ..lineTo(s.width * 0.39, s.height * 0.65)
          ..close(),
      ),
      NumberRegion(
        id: 'fin_r',
        number: 7,
        labelPos: const Offset(0.66, 0.62),
        labelScale: 0.78,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.59, s.height * 0.50)
          ..quadraticBezierTo(s.width * 0.71, s.height * 0.58, s.width * 0.71, s.height * 0.70)
          ..lineTo(s.width * 0.59, s.height * 0.65)
          ..close(),
      ),
      // Spacecraft White Ceramic Hull
      NumberRegion(
        id: 'hull',
        number: 6,
        labelPos: const Offset(0.49, 0.54),
        shade: RegionShade.metallic,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.41, s.height * 0.29)
          ..lineTo(s.width * 0.57, s.height * 0.29)
          ..cubicTo(s.width * 0.61, s.height * 0.42, s.width * 0.61, s.height * 0.58, s.width * 0.57, s.height * 0.68)
          ..lineTo(s.width * 0.41, s.height * 0.68)
          ..cubicTo(s.width * 0.37, s.height * 0.58, s.width * 0.37, s.height * 0.42, s.width * 0.41, s.height * 0.29)
          ..close(),
      ),
      // Aerodynamic Crimson Nose Cone
      NumberRegion(
        id: 'nose_cone',
        number: 7,
        labelPos: const Offset(0.49, 0.22),
        shade: RegionShade.metallic,
        labelScale: 0.82,
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.49, s.height * 0.10)
          ..quadraticBezierTo(s.width * 0.55, s.height * 0.18, s.width * 0.57, s.height * 0.29)
          ..lineTo(s.width * 0.41, s.height * 0.29)
          ..quadraticBezierTo(s.width * 0.43, s.height * 0.18, s.width * 0.49, s.height * 0.10)
          ..close(),
      ),
      // Spacecraft Circular Viewport
      NumberRegion(
        id: 'viewport',
        number: 4,
        labelPos: const Offset(0.49, 0.41),
        shade: RegionShade.metallic,
        labelScale: 0.78,
        buildPath: (s) => circlePath(s, 0.49, 0.41, 0.056),
      ),
    ],
    drawDetails: (canvas, s, filled) {
      drawStarfield(
        canvas,
        s,
        points: const [
          Offset(0.08, 0.10),
          Offset(0.24, 0.16),
          Offset(0.35, 0.08),
          Offset(0.62, 0.10),
          Offset(0.86, 0.44),
          Offset(0.76, 0.56),
          Offset(0.24, 0.72),
          Offset(0.88, 0.70),
          Offset(0.12, 0.66),
        ],
      );
      // Viewport metallic frame & glass glint
      final vc = Offset(s.width * 0.49, s.height * 0.41);
      canvas.drawCircle(
        vc,
        s.width * 0.056,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..color = const Color(0xFF475569),
      );
      canvas.drawArc(
        Rect.fromCircle(center: vc, radius: s.width * 0.036),
        -2.4,
        1.1,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.75),
      );
      // Hull panel seams & engine nozzle
      final seam = Paint()
        ..color = const Color(0xFF334155).withValues(alpha: 0.35)
        ..strokeWidth = 1.4;
      canvas.drawLine(Offset(s.width * 0.39, s.height * 0.58), Offset(s.width * 0.59, s.height * 0.58), seam);
      canvas.drawLine(Offset(s.width * 0.49, s.height * 0.49), Offset(s.width * 0.49, s.height * 0.68), seam);

      // Glowing inner flame core
      canvas.drawPath(
        Path()
          ..moveTo(s.width * 0.45, s.height * 0.69)
          ..lineTo(s.width * 0.53, s.height * 0.69)
          ..quadraticBezierTo(s.width * 0.52, s.height * 0.78, s.width * 0.49, s.height * 0.83)
          ..quadraticBezierTo(s.width * 0.46, s.height * 0.78, s.width * 0.45, s.height * 0.69)
          ..close(),
        Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.75),
      );
    },
  ),
];
