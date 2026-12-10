import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../stories/ui/coloring_studio_widgets.dart';
import '../gallery/kid_art_store.dart';
import '../logic/stars_provider.dart';

void openColorByNumbers(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ColorByNumbersScreen()),
  );
}

const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

String _numLabel(int n, {required bool arabic}) {
  if (!arabic) return '$n';
  return '$n'
      .split('')
      .map((c) => _arabicDigits[int.tryParse(c) ?? 0])
      .join();
}

// ------------------------------------------------------------ vector helpers

/// Fluffy multi-bump cartoon cloud centered at (cx, cy) with width w, height h.
Path _cloudPath(Size s, double cx, double cy, double w, double h) {
  final x = s.width * cx;
  final y = s.height * cy;
  final rw = s.width * w;
  final rh = s.height * h;
  return Path()
    ..moveTo(x - rw * 0.36, y + rh * 0.38)
    ..cubicTo(
      x - rw * 0.56,
      y + rh * 0.38,
      x - rw * 0.56,
      y - rh * 0.14,
      x - rw * 0.30,
      y - rh * 0.16,
    )
    ..cubicTo(
      x - rw * 0.24,
      y - rh * 0.52,
      x + rw * 0.18,
      y - rh * 0.54,
      x + rw * 0.24,
      y - rh * 0.18,
    )
    ..cubicTo(
      x + rw * 0.54,
      y - rh * 0.20,
      x + rw * 0.56,
      y + rh * 0.38,
      x + rw * 0.32,
      y + rh * 0.38,
    )
    ..close();
}

/// 8-pointed curved cartoon sun rays around (cx, cy).
Path _sunRaysPath(Size s, double cx, double cy, double innerR, double outerR) {
  final c = Offset(s.width * cx, s.height * cy);
  final ir = s.width * innerR;
  final or = s.width * outerR;
  final p = Path();
  const count = 8;
  for (var i = 0; i < count; i++) {
    final a1 = (i * 2 * math.pi / count) - 0.24;
    final aMid = i * 2 * math.pi / count;
    final a2 = (i * 2 * math.pi / count) + 0.24;
    final p1 = Offset(c.dx + math.cos(a1) * ir, c.dy + math.sin(a1) * ir);
    final tip = Offset(c.dx + math.cos(aMid) * or, c.dy + math.sin(aMid) * or);
    final p2 = Offset(c.dx + math.cos(a2) * ir, c.dy + math.sin(a2) * ir);
    if (i == 0) {
      p.moveTo(p1.dx, p1.dy);
    } else {
      p.lineTo(p1.dx, p1.dy);
    }
    p.quadraticBezierTo(tip.dx, tip.dy, p2.dx, p2.dy);
  }
  p.close();
  return p;
}

/// Draws a cute kawaii cartoon face (glossy eyes + rosy cheeks + happy smile).
void _drawCuteFace(
  Canvas canvas,
  Offset center,
  double scale, {
  bool eyelashes = false,
}) {
  final eyeDx = 14 * scale;
  final eyeDy = -3 * scale;
  final eyeR = 4.6 * scale;

  final dark = Paint()..color = const Color(0xFF231F20);
  final white = Paint()..color = Colors.white;
  final cheek = Paint()..color = const Color(0xFFFF8FA3).withValues(alpha: 0.55);

  // Rosy cheeks
  canvas.drawOval(
    Rect.fromCenter(
      center: center + Offset(-eyeDx * 1.25, 4 * scale),
      width: 9 * scale,
      height: 5.5 * scale,
    ),
    cheek,
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: center + Offset(eyeDx * 1.25, 4 * scale),
      width: 9 * scale,
      height: 5.5 * scale,
    ),
    cheek,
  );

  // Eyes + glossy catchlights
  for (final sign in const [-1.0, 1.0]) {
    final ec = center + Offset(sign * eyeDx, eyeDy);
    canvas.drawCircle(ec, eyeR, dark);
    canvas.drawCircle(ec + Offset(-1.5 * scale, -1.5 * scale), eyeR * 0.36, white);
    if (eyelashes) {
      final lashPaint = Paint()
        ..color = const Color(0xFF231F20)
        ..strokeWidth = 2.0 * scale
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        ec + Offset(sign * eyeR * 0.7, -eyeR * 0.6),
        ec + Offset(sign * eyeR * 1.45, -eyeR * 1.1),
        lashPaint,
      );
    }
  }

  // Happy smile arc
  final smile = Path()
    ..moveTo(center.dx - 7 * scale, center.dy + 5 * scale)
    ..quadraticBezierTo(
      center.dx,
      center.dy + 13 * scale,
      center.dx + 7 * scale,
      center.dy + 5 * scale,
    );
  canvas.drawPath(
    smile,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * scale
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF231F20),
  );
}

class _NumberRegion {
  const _NumberRegion({
    required this.id,
    required this.number,
    required this.labelPos,
    required this.buildPath,
  });

  final String id;
  final int number;
  final Offset labelPos;
  final Path Function(Size s) buildPath;
}

class _NumberScene {
  const _NumberScene({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.palette,
    required this.regions,
    required this.drawDetails,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final Map<int, Color> palette;
  final List<_NumberRegion> regions;

  /// Cute non-interactive line-art details (eyes, smiles, waves, antennae) drawn on top.
  final void Function(Canvas canvas, Size s) drawDetails;
}

final _scenes = <_NumberScene>[
  // =========================================================================
  // SCENE 1: Happy Cartoon Airplane + Smiling Sun + Fluffy Clouds
  // =========================================================================
  _NumberScene(
    id: 'plane',
    titleAr: 'طيارة سعيدة ✈️',
    titleEn: 'Happy Plane ✈️',
    palette: const {
      1: Color(0xFF64B5F6), // Soft Sky Blue (Clouds)
      2: Color(0xFFFF8A3D), // Warm Orange (Plane Body)
      3: Color(0xFFFFCA28), // Sunny Yellow (Sun & Wings)
      4: Color(0xFF4DD0E1), // Aqua Glass (Windows & Cockpit)
      5: Color(0xFF455A64), // Dark Slate (Wheels)
      6: Color(0xFFE53935), // Bright Red (Tail & Nose Stripe)
    },
    regions: [
      // Fluffy clouds
      _NumberRegion(
        id: 'cloud1',
        number: 1,
        labelPos: const Offset(0.22, 0.19),
        buildPath: (s) => _cloudPath(s, 0.22, 0.19, 0.30, 0.15),
      ),
      _NumberRegion(
        id: 'cloud2',
        number: 1,
        labelPos: const Offset(0.55, 0.24),
        buildPath: (s) => _cloudPath(s, 0.55, 0.24, 0.20, 0.11),
      ),
      _NumberRegion(
        id: 'cloud3',
        number: 1,
        labelPos: const Offset(0.76, 0.85),
        buildPath: (s) => _cloudPath(s, 0.76, 0.85, 0.34, 0.16),
      ),
      // Smiling Sun rays + face disc
      _NumberRegion(
        id: 'sun_rays',
        number: 3,
        labelPos: const Offset(0.84, 0.12),
        buildPath: (s) => _sunRaysPath(s, 0.82, 0.22, 0.10, 0.16),
      ),
      _NumberRegion(
        id: 'sun_core',
        number: 3,
        labelPos: const Offset(0.82, 0.22),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.82, s.height * 0.22),
              radius: s.width * 0.10,
            ),
          ),
      ),
      // Back wing
      _NumberRegion(
        id: 'wing_back',
        number: 3,
        labelPos: const Offset(0.24, 0.55),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.33, s.height * 0.53)
          ..quadraticBezierTo(
            s.width * 0.12,
            s.height * 0.48,
            s.width * 0.12,
            s.height * 0.57,
          )
          ..quadraticBezierTo(
            s.width * 0.14,
            s.height * 0.64,
            s.width * 0.33,
            s.height * 0.61,
          )
          ..close(),
      ),
      // Swept Tail Fin
      _NumberRegion(
        id: 'tail_fin',
        number: 6,
        labelPos: const Offset(0.75, 0.43),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.65, s.height * 0.51)
          ..cubicTo(
            s.width * 0.72,
            s.height * 0.35,
            s.width * 0.84,
            s.height * 0.33,
            s.width * 0.85,
            s.height * 0.46,
          )
          ..quadraticBezierTo(
            s.width * 0.84,
            s.height * 0.55,
            s.width * 0.74,
            s.height * 0.56,
          )
          ..close(),
      ),
      // Curved Aerodynamic Airplane Body
      _NumberRegion(
        id: 'body',
        number: 2,
        labelPos: const Offset(0.50, 0.64),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.20, s.height * 0.57)
          ..cubicTo(
            s.width * 0.18,
            s.height * 0.39,
            s.width * 0.50,
            s.height * 0.37,
            s.width * 0.78,
            s.height * 0.51,
          )
          ..cubicTo(
            s.width * 0.88,
            s.height * 0.55,
            s.width * 0.85,
            s.height * 0.66,
            s.width * 0.68,
            s.height * 0.69,
          )
          ..cubicTo(
            s.width * 0.44,
            s.height * 0.74,
            s.width * 0.20,
            s.height * 0.71,
            s.width * 0.20,
            s.height * 0.57,
          )
          ..close(),
      ),
      // Cockpit Windshield
      _NumberRegion(
        id: 'cockpit',
        number: 4,
        labelPos: const Offset(0.41, 0.46),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.32, s.height * 0.50)
          ..cubicTo(
            s.width * 0.34,
            s.height * 0.41,
            s.width * 0.48,
            s.height * 0.41,
            s.width * 0.50,
            s.height * 0.50,
          )
          ..quadraticBezierTo(
            s.width * 0.41,
            s.height * 0.52,
            s.width * 0.32,
            s.height * 0.50,
          )
          ..close(),
      ),
      // 3 Porthole Windows
      _NumberRegion(
        id: 'win1',
        number: 4,
        labelPos: const Offset(0.55, 0.53),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.55, s.height * 0.53),
              radius: s.width * 0.046,
            ),
          ),
      ),
      _NumberRegion(
        id: 'win2',
        number: 4,
        labelPos: const Offset(0.66, 0.55),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.66, s.height * 0.55),
              radius: s.width * 0.044,
            ),
          ),
      ),
      // Front Swept Wing
      _NumberRegion(
        id: 'wing_front',
        number: 3,
        labelPos: const Offset(0.60, 0.67),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.48, s.height * 0.64)
          ..quadraticBezierTo(
            s.width * 0.66,
            s.height * 0.60,
            s.width * 0.77,
            s.height * 0.68,
          )
          ..quadraticBezierTo(
            s.width * 0.64,
            s.height * 0.76,
            s.width * 0.47,
            s.height * 0.70,
          )
          ..close(),
      ),
      // Landing Wheels
      _NumberRegion(
        id: 'wheel1',
        number: 5,
        labelPos: const Offset(0.32, 0.74),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.32, s.height * 0.74),
              radius: s.width * 0.062,
            ),
          ),
      ),
      _NumberRegion(
        id: 'wheel2',
        number: 5,
        labelPos: const Offset(0.54, 0.76),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.54, s.height * 0.76),
              radius: s.width * 0.062,
            ),
          ),
      ),
    ],
    drawDetails: (canvas, s) {
      // Cute face on the airplane nose
      _drawCuteFace(
        canvas,
        Offset(s.width * 0.32, s.height * 0.59),
        s.width / 340,
        eyelashes: true,
      );
      // Cute face on the smiling sun
      _drawCuteFace(
        canvas,
        Offset(s.width * 0.82, s.height * 0.22),
        s.width / 460,
      );
      // Wheel hubcaps
      final hub = Paint()..color = Colors.white;
      canvas.drawCircle(
        Offset(s.width * 0.32, s.height * 0.74),
        s.width * 0.022,
        hub,
      );
      canvas.drawCircle(
        Offset(s.width * 0.54, s.height * 0.76),
        s.width * 0.022,
        hub,
      );
    },
  ),

  // =========================================================================
  // SCENE 2: Cute Butterfly & Blooming Flower
  // =========================================================================
  _NumberScene(
    id: 'butterfly',
    titleAr: 'فراشة جميلة 🦋',
    titleEn: 'Pretty Butterfly 🦋',
    palette: const {
      1: Color(0xFFEC407A), // Hot Pink (Upper Wings)
      2: Color(0xFFAB47BC), // Purple (Lower Wings)
      3: Color(0xFFFFCA28), // Sunny Yellow (Wing Spots & Body)
      4: Color(0xFF29B6F6), // Sky Blue (Inner Spots)
      5: Color(0xFF43A047), // Leaf Green (Flower Leaves)
      6: Color(0xFFFF7043), // Coral (Flower Petals)
    },
    regions: [
      // Left Upper Wing
      _NumberRegion(
        id: 'wing_ul',
        number: 1,
        labelPos: const Offset(0.28, 0.36),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.46, s.height * 0.48)
          ..cubicTo(
            s.width * 0.24,
            s.height * 0.16,
            s.width * 0.08,
            s.height * 0.30,
            s.width * 0.14,
            s.height * 0.48,
          )
          ..cubicTo(
            s.width * 0.18,
            s.height * 0.58,
            s.width * 0.34,
            s.height * 0.56,
            s.width * 0.46,
            s.height * 0.52,
          )
          ..close(),
      ),
      // Right Upper Wing
      _NumberRegion(
        id: 'wing_ur',
        number: 1,
        labelPos: const Offset(0.72, 0.36),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.54, s.height * 0.48)
          ..cubicTo(
            s.width * 0.76,
            s.height * 0.16,
            s.width * 0.92,
            s.height * 0.30,
            s.width * 0.86,
            s.height * 0.48,
          )
          ..cubicTo(
            s.width * 0.82,
            s.height * 0.58,
            s.width * 0.66,
            s.height * 0.56,
            s.width * 0.54,
            s.height * 0.52,
          )
          ..close(),
      ),
      // Left Lower Wing
      _NumberRegion(
        id: 'wing_ll',
        number: 2,
        labelPos: const Offset(0.32, 0.66),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.46, s.height * 0.54)
          ..cubicTo(
            s.width * 0.22,
            s.height * 0.54,
            s.width * 0.16,
            s.height * 0.74,
            s.width * 0.30,
            s.height * 0.77,
          )
          ..cubicTo(
            s.width * 0.42,
            s.height * 0.79,
            s.width * 0.46,
            s.height * 0.68,
            s.width * 0.47,
            s.height * 0.58,
          )
          ..close(),
      ),
      // Right Lower Wing
      _NumberRegion(
        id: 'wing_lr',
        number: 2,
        labelPos: const Offset(0.68, 0.66),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.54, s.height * 0.54)
          ..cubicTo(
            s.width * 0.78,
            s.height * 0.54,
            s.width * 0.84,
            s.height * 0.74,
            s.width * 0.70,
            s.height * 0.77,
          )
          ..cubicTo(
            s.width * 0.58,
            s.height * 0.79,
            s.width * 0.54,
            s.height * 0.68,
            s.width * 0.53,
            s.height * 0.58,
          )
          ..close(),
      ),
      // Decorative Wing Spots
      _NumberRegion(
        id: 'spot_l',
        number: 3,
        labelPos: const Offset(0.24, 0.42),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.24, s.height * 0.42),
              radius: s.width * 0.062,
            ),
          ),
      ),
      _NumberRegion(
        id: 'spot_r',
        number: 3,
        labelPos: const Offset(0.76, 0.42),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.76, s.height * 0.42),
              radius: s.width * 0.062,
            ),
          ),
      ),
      _NumberRegion(
        id: 'spot_ll',
        number: 4,
        labelPos: const Offset(0.32, 0.67),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.32, s.height * 0.67),
              radius: s.width * 0.048,
            ),
          ),
      ),
      _NumberRegion(
        id: 'spot_lr',
        number: 4,
        labelPos: const Offset(0.68, 0.67),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.68, s.height * 0.67),
              radius: s.width * 0.048,
            ),
          ),
      ),
      // Butterfly Body + Head
      _NumberRegion(
        id: 'body',
        number: 3,
        labelPos: const Offset(0.50, 0.58),
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset(s.width * 0.50, s.height * 0.56),
                width: s.width * 0.11,
                height: s.height * 0.34,
              ),
              const Radius.circular(36),
            ),
          ),
      ),
      _NumberRegion(
        id: 'head',
        number: 6,
        labelPos: const Offset(0.50, 0.33),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.50, s.height * 0.33),
              radius: s.width * 0.085,
            ),
          ),
      ),
      // Cute corner leaves
      _NumberRegion(
        id: 'leaf_l',
        number: 5,
        labelPos: const Offset(0.20, 0.88),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.08, s.height * 0.90)
          ..quadraticBezierTo(
            s.width * 0.22,
            s.height * 0.78,
            s.width * 0.34,
            s.height * 0.90,
          )
          ..quadraticBezierTo(
            s.width * 0.20,
            s.height * 0.96,
            s.width * 0.08,
            s.height * 0.90,
          )
          ..close(),
      ),
      _NumberRegion(
        id: 'leaf_r',
        number: 5,
        labelPos: const Offset(0.80, 0.88),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.92, s.height * 0.90)
          ..quadraticBezierTo(
            s.width * 0.78,
            s.height * 0.78,
            s.width * 0.66,
            s.height * 0.90,
          )
          ..quadraticBezierTo(
            s.width * 0.80,
            s.height * 0.96,
            s.width * 0.92,
            s.height * 0.90,
          )
          ..close(),
      ),
    ],
    drawDetails: (canvas, s) {
      // Curly antennae
      final antPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF231F20);
      final leftAnt = Path()
        ..moveTo(s.width * 0.46, s.height * 0.25)
        ..quadraticBezierTo(
          s.width * 0.38,
          s.height * 0.14,
          s.width * 0.34,
          s.height * 0.18,
        );
      final rightAnt = Path()
        ..moveTo(s.width * 0.54, s.height * 0.25)
        ..quadraticBezierTo(
          s.width * 0.62,
          s.height * 0.14,
          s.width * 0.66,
          s.height * 0.18,
        );
      canvas.drawPath(leftAnt, antPaint);
      canvas.drawPath(rightAnt, antPaint);
      canvas.drawCircle(
        Offset(s.width * 0.34, s.height * 0.18),
        4.5,
        Paint()..color = const Color(0xFFEC407A),
      );
      canvas.drawCircle(
        Offset(s.width * 0.66, s.height * 0.18),
        4.5,
        Paint()..color = const Color(0xFFEC407A),
      );

      // Cute smiling face on butterfly head
      _drawCuteFace(
        canvas,
        Offset(s.width * 0.50, s.height * 0.33),
        s.width / 460,
        eyelashes: true,
      );
    },
  ),

  // =========================================================================
  // SCENE 3: Sailboat on Ocean Waves + Smiling Sun + Clouds
  // =========================================================================
  _NumberScene(
    id: 'boat',
    titleAr: 'مركب في البحر ⛵',
    titleEn: 'Sailboat at Sea ⛵',
    palette: const {
      1: Color(0xFF29B6F6), // Ocean Waves
      2: Color(0xFF8D5524), // Wooden Hull
      3: Color(0xFFE53935), // Big Red Sail
      4: Color(0xFFFFCA28), // Yellow Sail & Sun
      5: Color(0xFF64B5F6), // Soft Clouds & Portholes
      6: Color(0xFF2E9E47), // Top Flag
    },
    regions: [
      _NumberRegion(
        id: 'cloud',
        number: 5,
        labelPos: const Offset(0.24, 0.18),
        buildPath: (s) => _cloudPath(s, 0.24, 0.18, 0.30, 0.14),
      ),
      _NumberRegion(
        id: 'sun_rays',
        number: 4,
        labelPos: const Offset(0.84, 0.12),
        buildPath: (s) => _sunRaysPath(s, 0.80, 0.20, 0.09, 0.14),
      ),
      _NumberRegion(
        id: 'sun',
        number: 4,
        labelPos: const Offset(0.80, 0.20),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.80, s.height * 0.20),
              radius: s.width * 0.09,
            ),
          ),
      ),
      // Top waving flag
      _NumberRegion(
        id: 'flag',
        number: 6,
        labelPos: const Offset(0.57, 0.20),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.50, s.height * 0.15)
          ..quadraticBezierTo(
            s.width * 0.60,
            s.height * 0.14,
            s.width * 0.66,
            s.height * 0.20,
          )
          ..quadraticBezierTo(
            s.width * 0.58,
            s.height * 0.25,
            s.width * 0.50,
            s.height * 0.24,
          )
          ..close(),
      ),
      // Big billowing left sail
      _NumberRegion(
        id: 'sail_left',
        number: 3,
        labelPos: const Offset(0.36, 0.47),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.48, s.height * 0.25)
          ..cubicTo(
            s.width * 0.24,
            s.height * 0.34,
            s.width * 0.18,
            s.height * 0.52,
            s.width * 0.22,
            s.height * 0.60,
          )
          ..quadraticBezierTo(
            s.width * 0.36,
            s.height * 0.58,
            s.width * 0.48,
            s.height * 0.60,
          )
          ..close(),
      ),
      // Billowing right sail
      _NumberRegion(
        id: 'sail_right',
        number: 4,
        labelPos: const Offset(0.62, 0.48),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.52, s.height * 0.28)
          ..cubicTo(
            s.width * 0.72,
            s.height * 0.38,
            s.width * 0.78,
            s.height * 0.52,
            s.width * 0.75,
            s.height * 0.60,
          )
          ..quadraticBezierTo(
            s.width * 0.64,
            s.height * 0.58,
            s.width * 0.52,
            s.height * 0.60,
          )
          ..close(),
      ),
      // Curved Wooden Boat Hull
      _NumberRegion(
        id: 'hull',
        number: 2,
        labelPos: const Offset(0.50, 0.70),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.16, s.height * 0.63)
          ..quadraticBezierTo(
            s.width * 0.50,
            s.height * 0.66,
            s.width * 0.84,
            s.height * 0.63,
          )
          ..cubicTo(
            s.width * 0.80,
            s.height * 0.78,
            s.width * 0.70,
            s.height * 0.82,
            s.width * 0.50,
            s.height * 0.82,
          )
          ..cubicTo(
            s.width * 0.30,
            s.height * 0.82,
            s.width * 0.20,
            s.height * 0.78,
            s.width * 0.16,
            s.height * 0.63,
          )
          ..close(),
      ),
      // Hull Portholes
      _NumberRegion(
        id: 'port1',
        number: 5,
        labelPos: const Offset(0.36, 0.72),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.36, s.height * 0.72),
              radius: s.width * 0.044,
            ),
          ),
      ),
      _NumberRegion(
        id: 'port2',
        number: 5,
        labelPos: const Offset(0.64, 0.72),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.64, s.height * 0.72),
              radius: s.width * 0.044,
            ),
          ),
      ),
      // Scalloped Ocean Waves
      _NumberRegion(
        id: 'waves',
        number: 1,
        labelPos: const Offset(0.50, 0.88),
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.80)
          ..quadraticBezierTo(
            s.width * 0.125,
            s.height * 0.74,
            s.width * 0.25,
            s.height * 0.80,
          )
          ..quadraticBezierTo(
            s.width * 0.375,
            s.height * 0.74,
            s.width * 0.50,
            s.height * 0.80,
          )
          ..quadraticBezierTo(
            s.width * 0.625,
            s.height * 0.74,
            s.width * 0.75,
            s.height * 0.80,
          )
          ..quadraticBezierTo(
            s.width * 0.875,
            s.height * 0.74,
            s.width,
            s.height * 0.80,
          )
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close(),
      ),
    ],
    drawDetails: (canvas, s) {
      // Mast pole
      canvas.drawLine(
        Offset(s.width * 0.50, s.height * 0.15),
        Offset(s.width * 0.50, s.height * 0.64),
        Paint()
          ..color = const Color(0xFF4E2A0E)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
      _drawCuteFace(
        canvas,
        Offset(s.width * 0.80, s.height * 0.20),
        s.width / 500,
      );
    },
  ),

  // =========================================================================
  // SCENE 4: Storybook Cottage + Puffy Tree + Smiling Sun
  // =========================================================================
  _NumberScene(
    id: 'cottage',
    titleAr: 'بيت وحديقة 🏡',
    titleEn: 'Storybook Cottage 🏡',
    palette: const {
      1: Color(0xFFE53935), // Red Roof
      2: Color(0xFFFFE082), // Warm Cottage Wall
      3: Color(0xFF8D5524), // Door & Tree Trunk
      4: Color(0xFF42A5F5), // Blue Windows
      5: Color(0xFF43A047), // Puffy Tree & Rolling Hills
      6: Color(0xFFFFA726), // Smiling Sun & Chimney
    },
    regions: [
      _NumberRegion(
        id: 'sun_rays',
        number: 6,
        labelPos: const Offset(0.14, 0.11),
        buildPath: (s) => _sunRaysPath(s, 0.18, 0.18, 0.085, 0.135),
      ),
      _NumberRegion(
        id: 'sun',
        number: 6,
        labelPos: const Offset(0.18, 0.18),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.18, s.height * 0.18),
              radius: s.width * 0.085,
            ),
          ),
      ),
      // Rolling green hills
      _NumberRegion(
        id: 'hills',
        number: 5,
        labelPos: const Offset(0.50, 0.90),
        buildPath: (s) => Path()
          ..moveTo(0, s.height * 0.80)
          ..quadraticBezierTo(
            s.width * 0.30,
            s.height * 0.73,
            s.width * 0.55,
            s.height * 0.80,
          )
          ..quadraticBezierTo(
            s.width * 0.80,
            s.height * 0.74,
            s.width,
            s.height * 0.80,
          )
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close(),
      ),
      // Chimney
      _NumberRegion(
        id: 'chimney',
        number: 6,
        labelPos: const Offset(0.57, 0.27),
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                s.width * 0.53,
                s.height * 0.21,
                s.width * 0.08,
                s.height * 0.16,
              ),
              const Radius.circular(6),
            ),
          ),
      ),
      // Curved Cottage Roof
      _NumberRegion(
        id: 'roof',
        number: 1,
        labelPos: const Offset(0.41, 0.36),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.12, s.height * 0.46)
          ..quadraticBezierTo(
            s.width * 0.26,
            s.height * 0.32,
            s.width * 0.41,
            s.height * 0.22,
          )
          ..quadraticBezierTo(
            s.width * 0.56,
            s.height * 0.32,
            s.width * 0.70,
            s.height * 0.46,
          )
          ..close(),
      ),
      // Cottage Wall
      _NumberRegion(
        id: 'wall',
        number: 2,
        labelPos: const Offset(0.41, 0.56),
        buildPath: (s) => Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                s.width * 0.18,
                s.height * 0.46,
                s.width * 0.46,
                s.height * 0.34,
              ),
              const Radius.circular(14),
            ),
          ),
      ),
      // Arched Wooden Door
      _NumberRegion(
        id: 'door',
        number: 3,
        labelPos: const Offset(0.31, 0.70),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.24, s.height * 0.80)
          ..lineTo(s.width * 0.24, s.height * 0.65)
          ..arcToPoint(
            Offset(s.width * 0.38, s.height * 0.65),
            radius: Radius.circular(s.width * 0.07),
          )
          ..lineTo(s.width * 0.38, s.height * 0.80)
          ..close(),
      ),
      // Round Cottage Window
      _NumberRegion(
        id: 'window',
        number: 4,
        labelPos: const Offset(0.52, 0.61),
        buildPath: (s) => Path()
          ..addOval(
            Rect.fromCircle(
              center: Offset(s.width * 0.52, s.height * 0.61),
              radius: s.width * 0.075,
            ),
          ),
      ),
      // Tree Trunk
      _NumberRegion(
        id: 'trunk',
        number: 3,
        labelPos: const Offset(0.82, 0.69),
        buildPath: (s) => Path()
          ..moveTo(s.width * 0.79, s.height * 0.56)
          ..lineTo(s.width * 0.85, s.height * 0.56)
          ..quadraticBezierTo(
            s.width * 0.86,
            s.height * 0.74,
            s.width * 0.88,
            s.height * 0.80,
          )
          ..lineTo(s.width * 0.76, s.height * 0.80)
          ..quadraticBezierTo(
            s.width * 0.78,
            s.height * 0.74,
            s.width * 0.79,
            s.height * 0.56,
          )
          ..close(),
      ),
      // Puffy Cloud-Shaped Tree Canopy
      _NumberRegion(
        id: 'canopy',
        number: 5,
        labelPos: const Offset(0.82, 0.45),
        buildPath: (s) => _cloudPath(s, 0.82, 0.46, 0.30, 0.24),
      ),
    ],
    drawDetails: (canvas, s) {
      // Window crossbars
      final bar = Paint()
        ..color = const Color(0xFF231F20)
        ..strokeWidth = 2.6;
      final wc = Offset(s.width * 0.52, s.height * 0.61);
      final wr = s.width * 0.075;
      canvas.drawLine(wc - Offset(wr, 0), wc + Offset(wr, 0), bar);
      canvas.drawLine(wc - Offset(0, wr), wc + Offset(0, wr), bar);

      // Door knob
      canvas.drawCircle(
        Offset(s.width * 0.35, s.height * 0.71),
        3.5,
        Paint()..color = const Color(0xFFFFD54F),
      );

      // Smiling sun face
      _drawCuteFace(
        canvas,
        Offset(s.width * 0.18, s.height * 0.18),
        s.width / 520,
      );
    },
  ),
];

/// Interactive Color-by-Numbers game with storybook Bézier art & Arabic numerals.
class ColorByNumbersScreen extends ConsumerStatefulWidget {
  const ColorByNumbersScreen({super.key});

  @override
  ConsumerState<ColorByNumbersScreen> createState() =>
      _ColorByNumbersScreenState();
}

class _ColorByNumbersScreenState extends ConsumerState<ColorByNumbersScreen> {
  int _sceneIndex = 0;
  int _selectedNumber = 1;
  final Set<String> _filled = {};
  String? _hintRegionId;
  final _artKey = GlobalKey();

  Future<void> _saveToFridge(AppCopy copy) async {
    await WidgetsBinding.instance.endOfFrame;
    final png = await captureBoundaryPng(_artKey);
    if (png == null) return;
    try {
      await ref.read(kidArtProvider.notifier).save(
            png: png,
            key: 'numbers_${_scene.id}',
            title: copy.t(_scene.titleAr, _scene.titleEn),
            source: KidArtSource.numbers,
          );
    } catch (_) {}
  }

  _NumberScene get _scene => _scenes[_sceneIndex];

  void _switchScene(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _sceneIndex = (_sceneIndex + delta) % _scenes.length;
      if (_sceneIndex < 0) _sceneIndex += _scenes.length;
      _filled.clear();
      _selectedNumber = _scene.palette.keys.first;
      _hintRegionId = null;
    });
  }

  void _showHint() {
    HapticFeedback.selectionClick();
    final target = _scene.regions
        .where((r) => !_filled.contains(r.id) && r.number == _selectedNumber)
        .firstOrNull;
    if (target != null) {
      setState(() => _hintRegionId = target.id);
      return;
    }
    final anyLeft = _scene.regions
        .where((r) => !_filled.contains(r.id))
        .firstOrNull;
    if (anyLeft != null) {
      setState(() {
        _selectedNumber = anyLeft.number;
        _hintRegionId = anyLeft.id;
      });
    }
  }

  Future<void> _onTapCanvas(Offset pos, Size size) async {
    final copy = ref.read(appCopyProvider);
    for (final r in _scene.regions.reversed) {
      final path = r.buildPath(size);
      if (!path.contains(pos)) continue;
      if (_filled.contains(r.id)) return;

      if (r.number == _selectedNumber) {
        HapticFeedback.mediumImpact();
        setState(() {
          _filled.add(r.id);
          if (_hintRegionId == r.id) _hintRegionId = null;
        });

        final moreOfCurrent = _scene.regions.any(
          (x) => x.number == _selectedNumber && !_filled.contains(x.id),
        );
        if (!moreOfCurrent) {
          final nextLeft = _scene.regions
              .where((x) => !_filled.contains(x.id))
              .firstOrNull;
          if (nextLeft != null) {
            setState(() => _selectedNumber = nextLeft.number);
          }
        }

        if (_filled.length == _scene.regions.length) {
          HapticFeedback.heavyImpact();
          await _saveToFridge(copy);
          try {
            await ref
                .read(starsProvider.notifier)
                .give(copy.t('لوّن بالأرقام 🔢', 'Color by Numbers 🔢'));
          } catch (_) {}
          if (!mounted) return;
          showAppToast(
            context,
            copy.t(
              'برافو يا فنان! كسبت نجمة وأكل لصاحبك 🎉⭐',
              'Awesome artist! You earned a star + pet treat 🎉⭐',
            ),
            icon: AppIcons.sparkle,
            celebrate: true,
          );
        }
      } else {
        HapticFeedback.lightImpact();
        showAppToast(
          context,
          copy.t(
            'اختار لون رقم ${_numLabel(r.number, arabic: true)} الأول 🎨',
            'Pick color #${r.number} first 🎨',
          ),
        );
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final scene = _scene;
    final doneCount = _filled.length;
    final total = scene.regions.length;

    return Scaffold(
      body: DoodleStudioBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: Row(
                  children: [
                    _RoundBadgeBtn(
                      icon: AppIcons.back,
                      color: const Color(0xFF7CB342),
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.t('لوّن بالأرقام', 'Color by Numbers'),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF4A3418),
                            ),
                          ),
                          Text(
                            '${ar ? scene.titleAr : scene.titleEn} • $doneCount/$total',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF7B6B56),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _RoundBadgeBtn(
                      icon: Icons.search_rounded,
                      color: const Color(0xFFFFB703),
                      onTap: _showHint,
                    ),
                    const SizedBox(width: 8),
                    _RoundBadgeBtn(
                      icon: Icons.arrow_back_rounded,
                      color: const Color(0xFF42A5F5),
                      onTap: () => _switchScene(-1),
                    ),
                    const SizedBox(width: 6),
                    _RoundBadgeBtn(
                      icon: Icons.arrow_forward_rounded,
                      color: const Color(0xFF42A5F5),
                      onTap: () => _switchScene(1),
                    ),
                  ],
                ),
              ),

              // Numbered Interactive Storybook Canvas
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final side = constraints.biggest.shortestSide;
                      final canvasSize = Size(side, side);
                      return Center(
                        child: Container(
                          width: canvasSize.width,
                          height: canvasSize.height,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white, width: 6),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1E2A1E3C),
                                blurRadius: 24,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: GestureDetector(
                              onTapDown: (d) =>
                                  _onTapCanvas(d.localPosition, canvasSize),
                              child: RepaintBoundary(
                                key: _artKey,
                                child: CustomPaint(
                                size: canvasSize,
                                painter: _ColorByNumberPainter(
                                  scene: scene,
                                  filled: _filled,
                                  selectedNumber: _selectedNumber,
                                  hintRegionId: _hintRegionId,
                                  arabic: ar,
                                ),
                              ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Numbered Color Palette Dock
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x182A1E3C),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final entry in scene.palette.entries)
                      _NumberColorDot(
                        number: _numLabel(entry.key, arabic: ar),
                        color: entry.value,
                        selected: _selectedNumber == entry.key,
                        completed: scene.regions
                            .where((r) => r.number == entry.key)
                            .every((r) => _filled.contains(r.id)),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selectedNumber = entry.key;
                            _hintRegionId = null;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorByNumberPainter extends CustomPainter {
  const _ColorByNumberPainter({
    required this.scene,
    required this.filled,
    required this.selectedNumber,
    required this.hintRegionId,
    required this.arabic,
  });

  final _NumberScene scene;
  final Set<String> filled;
  final int selectedNumber;
  final String? hintRegionId;
  final bool arabic;

  @override
  void paint(Canvas canvas, Size size) {
    for (final r in scene.regions) {
      final path = r.buildPath(size);
      final isFilled = filled.contains(r.id);
      final isHint = hintRegionId == r.id;
      final isCurrentNum = !isFilled && r.number == selectedNumber;

      if (isFilled) {
        canvas.drawPath(
          path,
          Paint()..color = scene.palette[r.number] ?? Colors.blue,
        );
      } else {
        canvas.drawPath(
          path,
          Paint()
            ..color = isHint
                ? (scene.palette[r.number] ?? Colors.amber).withValues(
                    alpha: 0.35,
                  )
                : isCurrentNum
                ? const Color(0xFFF3F6FF)
                : Colors.white,
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHint ? 4.5 : 3.2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = isHint
              ? (scene.palette[r.number] ?? Colors.orange)
              : const Color(0xFF231F20),
      );

      if (!isFilled) {
        final tp = TextPainter(
          text: TextSpan(
            text: _numLabel(r.number, arabic: arabic),
            style: TextStyle(
              color: isCurrentNum
                  ? (scene.palette[r.number] ?? const Color(0xFF231F20))
                  : const Color(0xFF555555),
              fontSize: isCurrentNum ? 21 : 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            r.labelPos.dx * size.width - tp.width / 2,
            r.labelPos.dy * size.height - tp.height / 2,
          ),
        );
      }
    }

    // Draw cute storybook facial expressions & line details cleanly on top!
    scene.drawDetails(canvas, size);
  }

  @override
  bool shouldRepaint(covariant _ColorByNumberPainter old) => true;
}

class _NumberColorDot extends StatelessWidget {
  const _NumberColorDot({
    required this.number,
    required this.color,
    required this.selected,
    required this.completed,
    required this.onTap,
  });

  final String number;
  final Color color;
  final bool selected;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        scale: selected ? 1.15 : 1.0,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? const Color(0xFF2B2440) : Colors.white,
              width: selected ? 3.2 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: selected ? 0.45 : 0.25),
                blurRadius: selected ? 14 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: completed
              ? const Icon(Icons.check_rounded, color: Colors.white, size: 24)
              : Text(
                  number,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
        ),
      ),
    );
  }
}

class _RoundBadgeBtn extends StatelessWidget {
  const _RoundBadgeBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.22)!, color],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 21),
      ),
    );
  }
}
