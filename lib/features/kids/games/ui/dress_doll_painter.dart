import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/dress_game.dart';

/// High-craft studio fashion doll painter with 6 studio backdrops, 6 hairstyles,
/// 10 tailored outfits, 6 bottoms, 7 footwear styles, 5 eyewear styles,
/// 7 accessories/props, 10 headwear items, and skin/hair customization.
class RealisticDollPainter extends CustomPainter {
  const RealisticDollPainter({
    required this.outfit,
    required this.isBoy,
    required this.skinColor,
    required this.hairColor,
  });

  final DollOutfit outfit;
  final bool isBoy;
  final Color skinColor;
  final Color hairColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    final skin = skinColor;
    final skinLight = Color.lerp(skin, Colors.white, 0.28)!;
    final skinShade = Color.lerp(skin, const Color(0xFF7B4428), 0.22)!;
    final hair = hairColor;
    final hairLight = Color.lerp(hair, Colors.white, 0.28)!;
    final hairDark = Color.lerp(hair, Colors.black, 0.26)!;

    final colorArg = outfit.worn(DressSlot.color)?.argb;
    final primary = colorArg != null
        ? Color(colorArg)
        : (isBoy ? const Color(0xFF4B8FE8) : const Color(0xFFEC5B8E));
    final primaryDark =
        Color.lerp(primary, const Color(0xFF1A1025), 0.28) ?? primary;
    final primaryLight =
        Color.lerp(primary, Colors.white, 0.34) ?? primary;

    final footY = h * 0.87;
    final headCy = h * 0.30;
    final headR = math.min(w * 0.215, h * 0.165);
    final shoulderY = h * 0.47;
    final legTop = h * 0.65;
    final legW = w * 0.115;
    final armW = w * 0.095;
    final armLen = h * 0.195;
    final effectiveHair =
        outfit.hairId ?? (isBoy ? 'hair-short' : 'hair-buns');

    // 1. Studio Backdrop Scene
    _paintScene(canvas, size, primary, footY);

    // 2. Back Accessories (Fairy Wings, Superhero Cape, Backpack)
    _paintBackAccessory(canvas, size, cx, shoulderY, primary, primaryDark, primaryLight);

    // 3. Back Hair Layer
    _paintBackHair(canvas, cx, headCy, headR, effectiveHair, hair, hairLight, hairDark, primary);

    // 4. Legs & Soft Knee Shading
    for (final side in const [-1.0, 1.0]) {
      final lx = cx + side * w * 0.10;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(lx - legW / 2, legTop, lx + legW / 2, footY),
          Radius.circular(legW * 0.48),
        ),
        Paint()..color = skin,
      );
      canvas.drawCircle(
        Offset(lx, (legTop + footY) * 0.50),
        legW * 0.26,
        Paint()..color = skinShade.withValues(alpha: 0.30),
      );
    }

    // 5. Connected Arms
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(cx + side * w * 0.175, shoulderY);
      canvas.rotate(side * -0.25);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-armW / 2, 0, armW, armLen),
          Radius.circular(armW * 0.5),
        ),
        Paint()..color = skin,
      );
      canvas.drawCircle(Offset(0, armLen), armW * 0.54, Paint()..color = skin);
      canvas.restore();
    }

    // 6. Bottoms (Pants / Skirts — skipped when wearing a full dress)
    if (!outfit.isFullDress) {
      _paintBottom(
        canvas,
        size,
        cx,
        legTop,
        footY,
        legW,
        primary,
        primaryDark,
        primaryLight,
      );
    }

    // 7. Tailored Outfit Top / Dress
    final torsoRect = Rect.fromCenter(
      center: Offset(cx, h * 0.57),
      width: w * 0.35,
      height: h * 0.23,
    );
    _paintOutfit(
      canvas,
      size,
      torsoRect,
      primary,
      primaryDark,
      primaryLight,
      shoulderY,
      armW,
    );

    // 8. Front Hand Props (Handbag / Magic Wand)
    _paintHandProp(canvas, size, cx, shoulderY, armLen, primary, primaryDark);

    // 9. Neck & Neck Accessories (Scarf / Pearl Necklace)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.44),
          width: w * 0.11,
          height: h * 0.065,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = skinShade,
    );
    _paintNeckAccessory(canvas, size, cx, torsoRect.top, primary, primaryDark);

    // 10. Ears
    for (final side in const [-1.0, 1.0]) {
      final ec = Offset(cx + side * headR * 0.96, headCy + headR * 0.08);
      canvas.drawCircle(ec, headR * 0.17, Paint()..color = skin);
      canvas.drawCircle(
        ec,
        headR * 0.085,
        Paint()..color = skinShade.withValues(alpha: 0.45),
      );
    }

    // 11. Volumetric Head & Expressive Face
    canvas.drawCircle(
      Offset(cx, headCy),
      headR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.30),
          radius: 0.96,
          colors: [skinLight, skin, skinShade],
          stops: const [0.0, 0.70, 1.0],
        ).createShader(Rect.fromCircle(center: Offset(cx, headCy), radius: headR)),
    );

    // 12. Front Hair / Bangs
    _paintFrontHair(canvas, cx, headCy, headR, effectiveHair, hair, hairLight);

    // 13. Rosy Cheeks, Glossy Eyes & Warm Smile
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + side * headR * 0.48, headCy + headR * 0.22),
          width: headR * 0.28,
          height: headR * 0.15,
        ),
        Paint()..color = const Color(0x4DFF7AA2),
      );
    }
    for (final side in const [-1.0, 1.0]) {
      final ex = cx + side * headR * 0.34;
      final ey = headCy + headR * 0.05;
      canvas.drawCircle(
        Offset(ex, ey),
        headR * 0.125,
        Paint()..color = const Color(0xFF282036),
      );
      canvas.drawCircle(
        Offset(ex - headR * 0.04, ey - headR * 0.04),
        headR * 0.045,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(ex + headR * 0.035, ey + headR * 0.04),
        headR * 0.022,
        Paint()..color = Colors.white.withValues(alpha: 0.78),
      );
      if (!isBoy) {
        canvas.drawLine(
          Offset(ex + side * headR * 0.10, ey - headR * 0.08),
          Offset(ex + side * headR * 0.18, ey - headR * 0.15),
          Paint()
            ..color = const Color(0xFF282036)
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawLine(
          Offset(ex - headR * 0.10, ey - headR * 0.21),
          Offset(ex + headR * 0.10, ey - headR * 0.22),
          Paint()
            ..color = hairDark
            ..strokeWidth = 2.1
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Subtle nose + happy smile
    canvas.drawCircle(
      Offset(cx, headCy + headR * 0.18),
      headR * 0.032,
      Paint()..color = skinShade.withValues(alpha: 0.55),
    );
    final smile = Path()
      ..moveTo(cx - headR * 0.23, headCy + headR * 0.32)
      ..quadraticBezierTo(
        cx,
        headCy + headR * 0.52,
        cx + headR * 0.23,
        headCy + headR * 0.32,
      );
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFFD95B7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // 14. Glasses
    _paintGlasses(canvas, cx, headCy, headR, primary, primaryDark);

    // 15. Footwear on both feet
    _paintShoes(canvas, size, cx, footY, legW, primary, primaryDark, primaryLight);

    // 16. Headwear / Space Helmet
    _paintHat(canvas, cx, headCy, headR, primary, primaryDark, primaryLight);
  }

  // -------------------------------------------------------------------------
  // BACKDROP SCENES (6)
  // -------------------------------------------------------------------------
  void _paintScene(Canvas canvas, Size s, Color primary, double footY) {
    final w = s.width;
    final h = s.height;
    final cx = w * 0.5;
    final scene = outfit.sceneId ?? 'scene-studio';

    if (scene == 'scene-palace') {
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF6ECFF), Color(0xFFE7D3FF), Color(0xFFD9B8FF)],
          ).createShader(Offset.zero & s),
      );
      // Royal arch silhouette
      final arch = Path()
        ..moveTo(w * 0.14, h * 0.84)
        ..lineTo(w * 0.14, h * 0.28)
        ..quadraticBezierTo(cx, h * 0.02, w * 0.86, h * 0.28)
        ..lineTo(w * 0.86, h * 0.84)
        ..close();
      canvas.drawPath(
        arch,
        Paint()..color = Colors.white.withValues(alpha: 0.42),
      );
      canvas.drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = const Color(0xFFE6B84C).withValues(alpha: 0.65),
      );
      // Velvet royal carpet
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.28, h * 0.80)
          ..lineTo(w * 0.72, h * 0.80)
          ..lineTo(w * 0.90, h)
          ..lineTo(w * 0.10, h)
          ..close(),
        Paint()..color = const Color(0xFFC23B6B).withValues(alpha: 0.72),
      );
    } else if (scene == 'scene-park') {
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9AD4FA), Color(0xFFDDF3FF)],
          ).createShader(Offset.zero & s),
      );
      // Warm sun
      canvas.drawCircle(
        Offset(w * 0.82, h * 0.14),
        w * 0.11,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFFF59D), Color(0xFFFFCA28)],
          ).createShader(
            Rect.fromCircle(center: Offset(w * 0.82, h * 0.14), radius: w * 0.11),
          ),
      );
      // Soft cloud
      for (final o in [
        Offset(w * 0.20, h * 0.16),
        Offset(w * 0.28, h * 0.14),
        Offset(w * 0.35, h * 0.17),
      ]) {
        canvas.drawCircle(o, w * 0.065, Paint()..color = Colors.white.withValues(alpha: 0.88));
      }
      // Rolling meadow
      canvas.drawPath(
        Path()
          ..moveTo(0, h * 0.76)
          ..quadraticBezierTo(cx, h * 0.68, w, h * 0.76)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7ED281), Color(0xFF4CA858)],
          ).createShader(Rect.fromLTWH(0, h * 0.70, w, h * 0.30)),
      );
      // Tiny spring flowers
      for (final f in const [Offset(0.16, 0.86), Offset(0.84, 0.84), Offset(0.24, 0.93), Offset(0.76, 0.92)]) {
        canvas.drawCircle(Offset(w * f.dx, h * f.dy), 5, Paint()..color = const Color(0xFFFF80AB));
        canvas.drawCircle(Offset(w * f.dx, h * f.dy), 2.2, Paint()..color = const Color(0xFFFFEB3B));
      }
    } else if (scene == 'scene-beach') {
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7BC8F6), Color(0xFFFFE7BA)],
          ).createShader(Offset.zero & s),
      );
      canvas.drawCircle(
        Offset(w * 0.20, h * 0.16),
        w * 0.10,
        Paint()..color = const Color(0xFFFFD54F),
      );
      // Turquoise ocean
      canvas.drawRect(
        Rect.fromLTRB(0, h * 0.56, w, h * 0.78),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2FA8CC), Color(0xFF6AD5E6)],
          ).createShader(Rect.fromLTRB(0, h * 0.56, w, h * 0.78)),
      );
      // Golden sand
      canvas.drawPath(
        Path()
          ..moveTo(0, h * 0.76)
          ..quadraticBezierTo(cx, h * 0.71, w, h * 0.76)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()..color = const Color(0xFFF6D79A),
      );
    } else if (scene == 'scene-space') {
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF101736), Color(0xFF24235A), Color(0xFF3A2B6E)],
          ).createShader(Offset.zero & s),
      );
      // Twinkling stars
      final star = Paint()..color = const Color(0xFFFFF6C7);
      for (final p in const [
        Offset(0.12, 0.12), Offset(0.28, 0.08), Offset(0.76, 0.14),
        Offset(0.88, 0.26), Offset(0.14, 0.42), Offset(0.85, 0.54),
        Offset(0.20, 0.68), Offset(0.80, 0.72),
      ]) {
        canvas.drawCircle(Offset(w * p.dx, h * p.dy), 2.2, star);
      }
      // Ringed planet
      final pc = Offset(w * 0.80, h * 0.18);
      canvas.drawCircle(pc, w * 0.075, Paint()..color = const Color(0xFFE7B668));
      canvas.drawOval(
        Rect.fromCenter(center: pc, width: w * 0.24, height: w * 0.06),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = const Color(0xFFFFE4A3).withValues(alpha: 0.75),
      );
      // Lunar ground
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, h * 0.96), width: w * 1.2, height: h * 0.30),
        Paint()..color = const Color(0xFF4A4E74),
      );
    } else if (scene == 'scene-runway') {
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF281942), Color(0xFF47276E), Color(0xFF2B1845)],
          ).createShader(Offset.zero & s),
      );
      // Dual runway spotlights
      for (final sx in const [0.18, 0.82]) {
        final beam = Path()
          ..moveTo(w * sx, 0)
          ..lineTo(cx - w * 0.24, h * 0.92)
          ..lineTo(cx + w * 0.24, h * 0.92)
          ..close();
        canvas.drawPath(
          beam,
          Paint()..color = const Color(0xFFFFE599).withValues(alpha: 0.11),
        );
      }
      // Glittering catwalk
      canvas.drawPath(
        Path()
          ..moveTo(w * 0.24, h * 0.80)
          ..lineTo(w * 0.76, h * 0.80)
          ..lineTo(w * 0.96, h)
          ..lineTo(w * 0.04, h)
          ..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [primary.withValues(alpha: 0.55), const Color(0xFF1A102C)],
          ).createShader(Rect.fromLTWH(0, h * 0.80, w, h * 0.20)),
      );
    } else {
      // Default Boutique Studio backdrop
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 0.95,
            colors: [
              Colors.white.withValues(alpha: 0.95),
              primary.withValues(alpha: 0.10),
              primary.withValues(alpha: 0.18),
            ],
          ).createShader(Offset.zero & s),
      );
      // Soft studio rug
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, footY + h * 0.03),
          width: w * 0.72,
          height: h * 0.10,
        ),
        Paint()..color = primary.withValues(alpha: 0.14),
      );
    }

    // Grounded soft shadow beneath doll's feet
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, footY + h * 0.014),
        width: w * 0.42,
        height: h * 0.042,
      ),
      Paint()..color = const Color(0x2E1C1629),
    );
  }

  // -------------------------------------------------------------------------
  // BACK ACCESSORIES
  // -------------------------------------------------------------------------
  void _paintBackAccessory(
    Canvas canvas,
    Size s,
    double cx,
    double shoulderY,
    Color c,
    Color cDark,
    Color cLight,
  ) {
    final acc = outfit.accessoryId;
    final w = s.width;
    final h = s.height;

    if (acc == 'acc-wings') {
      for (final side in const [-1.0, 1.0]) {
        final upper = Path()
          ..moveTo(cx, shoulderY + h * 0.05)
          ..cubicTo(
            cx + side * w * 0.28,
            shoulderY - h * 0.12,
            cx + side * w * 0.46,
            shoulderY - h * 0.02,
            cx + side * w * 0.36,
            shoulderY + h * 0.11,
          )
          ..quadraticBezierTo(cx + side * w * 0.20, shoulderY + h * 0.12, cx, shoulderY + h * 0.08)
          ..close();
        final lower = Path()
          ..moveTo(cx, shoulderY + h * 0.08)
          ..cubicTo(
            cx + side * w * 0.34,
            shoulderY + h * 0.09,
            cx + side * w * 0.36,
            shoulderY + h * 0.24,
            cx + side * w * 0.18,
            shoulderY + h * 0.23,
          )
          ..quadraticBezierTo(cx + side * w * 0.08, shoulderY + h * 0.18, cx, shoulderY + h * 0.10)
          ..close();
        final wingPaint = Paint()
          ..shader = LinearGradient(
            colors: [cLight.withValues(alpha: 0.85), c.withValues(alpha: 0.72)],
          ).createShader(Rect.fromCenter(center: Offset(cx, shoulderY + h * 0.08), width: w * 0.9, height: h * 0.35));
        canvas.drawPath(upper, wingPaint);
        canvas.drawPath(lower, wingPaint);
        final rim = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = Colors.white.withValues(alpha: 0.85);
        canvas.drawPath(upper, rim);
        canvas.drawPath(lower, rim);
        canvas.drawCircle(
          Offset(cx + side * w * 0.28, shoulderY + h * 0.02),
          w * 0.026,
          Paint()..color = Colors.white.withValues(alpha: 0.75),
        );
      }
      return;
    }

    if (acc == 'acc-cape') {
      final cape = Path()
        ..moveTo(cx - w * 0.17, shoulderY - 2)
        ..lineTo(cx + w * 0.17, shoulderY - 2)
        ..quadraticBezierTo(cx + w * 0.34, h * 0.68, cx + w * 0.32, h * 0.83)
        ..quadraticBezierTo(cx, h * 0.88, cx - w * 0.32, h * 0.83)
        ..quadraticBezierTo(cx - w * 0.34, h * 0.68, cx - w * 0.17, shoulderY - 2)
        ..close();
      canvas.drawPath(
        cape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c, cDark],
          ).createShader(Rect.fromLTWH(cx - w * 0.34, shoulderY, w * 0.68, h * 0.42)),
      );
      canvas.drawPath(
        cape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.8),
      );
      return;
    }

    if (acc == 'acc-backpack') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, shoulderY + h * 0.10), width: w * 0.48, height: h * 0.22),
          const Radius.circular(20),
        ),
        Paint()..color = cDark,
      );
    }
  }

  // -------------------------------------------------------------------------
  // HAIRSTYLES (6)
  // -------------------------------------------------------------------------
  void _paintBackHair(
    Canvas canvas,
    double cx,
    double headCy,
    double headR,
    String style,
    Color hair,
    Color hairLight,
    Color hairDark,
    Color primary,
  ) {
    if (style == 'hair-buns') {
      for (final side in const [-1.0, 1.0]) {
        final bunC = Offset(cx + side * headR * 1.02, headCy - headR * 0.20);
        canvas.drawCircle(bunC, headR * 0.42, Paint()..color = hair);
        canvas.drawCircle(
          bunC + Offset(-side * 2, -3),
          headR * 0.20,
          Paint()..color = hairLight.withValues(alpha: 0.45),
        );
        canvas.drawCircle(
          Offset(cx + side * headR * 0.84, headCy - headR * 0.20),
          headR * 0.13,
          Paint()..color = primary,
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, headCy + headR * 0.30),
            width: headR * 2.14,
            height: headR * 1.50,
          ),
          Radius.circular(headR * 0.72),
        ),
        Paint()..color = hair,
      );
    } else if (style == 'hair-long') {
      final flow = Path()
        ..moveTo(cx - headR * 1.08, headCy - headR * 0.10)
        ..cubicTo(
          cx - headR * 1.22,
          headCy + headR * 0.75,
          cx - headR * 1.15,
          headCy + headR * 1.65,
          cx - headR * 0.78,
          headCy + headR * 1.95,
        )
        ..quadraticBezierTo(cx, headCy + headR * 2.15, cx + headR * 0.78, headCy + headR * 1.95)
        ..cubicTo(
          cx + headR * 1.15,
          headCy + headR * 1.65,
          cx + headR * 1.22,
          headCy + headR * 0.75,
          cx + headR * 1.08,
          headCy - headR * 0.10,
        )
        ..close();
      canvas.drawPath(
        flow,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [hair, hairDark],
          ).createShader(Rect.fromLTWH(cx - headR * 1.3, headCy, headR * 2.6, headR * 2.2)),
      );
    } else if (style == 'hair-curly') {
      for (var i = 0; i < 10; i++) {
        final a = (i / 10) * math.pi * 1.35 - math.pi * 0.18;
        final puff = Offset(
          cx + math.cos(a) * headR * 1.12,
          headCy - math.sin(a) * headR * 0.92 + headR * 0.18,
        );
        canvas.drawCircle(puff, headR * 0.44, Paint()..color = hair);
        canvas.drawCircle(
          puff + const Offset(-3, -4),
          headR * 0.18,
          Paint()..color = hairLight.withValues(alpha: 0.35),
        );
      }
      canvas.drawCircle(Offset(cx, headCy + headR * 0.18), headR * 1.15, Paint()..color = hair);
    } else if (style == 'hair-braids') {
      for (final side in const [-1.0, 1.0]) {
        for (var k = 0; k < 4; k++) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(
                cx + side * (headR * 0.96 + k * 2.5),
                headCy + headR * (0.35 + k * 0.36),
              ),
              width: headR * 0.36,
              height: headR * 0.42,
            ),
            Paint()..color = k.isEven ? hair : hairDark,
          );
        }
        // Ribbon tie at braid bottom
        canvas.drawCircle(
          Offset(cx + side * (headR * 0.96 + 8), headCy + headR * 1.62),
          headR * 0.14,
          Paint()..color = primary,
        );
      }
    }
  }

  void _paintFrontHair(
    Canvas canvas,
    double cx,
    double headCy,
    double headR,
    String style,
    Color hair,
    Color hairLight,
  ) {
    if (style == 'hair-spiky') {
      final spiky = Path()
        ..moveTo(cx - headR * 0.98, headCy - headR * 0.04)
        ..lineTo(cx - headR * 1.05, headCy - headR * 0.72)
        ..lineTo(cx - headR * 0.58, headCy - headR * 0.95)
        ..lineTo(cx - headR * 0.42, headCy - headR * 1.32)
        ..lineTo(cx - headR * 0.08, headCy - headR * 1.02)
        ..lineTo(cx + headR * 0.18, headCy - headR * 1.34)
        ..lineTo(cx + headR * 0.44, headCy - headR * 0.98)
        ..lineTo(cx + headR * 0.88, headCy - headR * 1.12)
        ..lineTo(cx + headR * 0.98, headCy - headR * 0.04)
        ..quadraticBezierTo(cx + headR * 0.45, headCy - headR * 0.56, cx, headCy - headR * 0.46)
        ..quadraticBezierTo(cx - headR * 0.45, headCy - headR * 0.56, cx - headR * 0.98, headCy - headR * 0.04)
        ..close();
      canvas.drawPath(spiky, Paint()..color = hair);
      return;
    }

    if (style == 'hair-short') {
      final shortHair = Path()
        ..moveTo(cx - headR * 0.98, headCy - headR * 0.05)
        ..quadraticBezierTo(cx - headR * 1.04, headCy - headR * 1.14, cx, headCy - headR * 1.06)
        ..quadraticBezierTo(cx + headR * 1.04, headCy - headR * 1.14, cx + headR * 0.98, headCy - headR * 0.05)
        ..quadraticBezierTo(cx + headR * 0.70, headCy - headR * 0.55, cx + headR * 0.34, headCy - headR * 0.42)
        ..quadraticBezierTo(cx + headR * 0.08, headCy - headR * 0.70, cx - headR * 0.28, headCy - headR * 0.42)
        ..quadraticBezierTo(cx - headR * 0.70, headCy - headR * 0.60, cx - headR * 0.98, headCy - headR * 0.05)
        ..close();
      canvas.drawPath(shortHair, Paint()..color = hair);
      return;
    }

    // Soft curved bangs for long / buns / curly / braids
    final bangs = Path()
      ..moveTo(cx - headR * 1.01, headCy - headR * 0.02)
      ..quadraticBezierTo(cx - headR * 1.04, headCy - headR * 1.16, cx, headCy - headR * 1.08)
      ..quadraticBezierTo(cx + headR * 1.04, headCy - headR * 1.16, cx + headR * 1.01, headCy - headR * 0.02)
      ..quadraticBezierTo(cx + headR * 0.55, headCy - headR * 0.46, cx, headCy - headR * 0.56)
      ..quadraticBezierTo(cx - headR * 0.55, headCy - headR * 0.46, cx - headR * 1.01, headCy - headR * 0.02)
      ..close();
    canvas.drawPath(bangs, Paint()..color = hair);
    // Glossy hair highlight arc
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, headCy), radius: headR * 0.76),
      -2.3,
      1.1,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..color = hairLight.withValues(alpha: 0.45),
    );
  }

  // -------------------------------------------------------------------------
  // BOTTOMS — SKIRTS & PANTS (6)
  // -------------------------------------------------------------------------
  void _paintBottom(
    Canvas canvas,
    Size s,
    double cx,
    double legTop,
    double footY,
    double legW,
    Color c,
    Color cDark,
    Color cLight,
  ) {
    final w = s.width;
    final h = s.height;
    final id = outfit.bottomId;
    final waistY = legTop - h * 0.02;

    if (id == 'bottom-tutu') {
      // Fluffy multi-layered tulle tutu
      for (var layer = 0; layer < 2; layer++) {
        final yBot = legTop + h * (0.145 - layer * 0.025);
        final spread = w * (0.29 - layer * 0.03);
        final tutu = Path()
          ..moveTo(cx - w * 0.175, waistY)
          ..lineTo(cx + w * 0.175, waistY)
          ..lineTo(cx + spread, yBot);
        for (var k = 4; k >= 0; k--) {
          final x1 = cx - spread + (spread * 2) * (k / 5);
          final x2 = cx - spread + (spread * 2) * ((k + 1) / 5);
          tutu.quadraticBezierTo((x1 + x2) / 2, yBot + 10, x1, yBot);
        }
        tutu.close();
        canvas.drawPath(
          tutu,
          Paint()..color = layer == 0 ? c : cLight.withValues(alpha: 0.85),
        );
      }
      return;
    }

    if (id == 'bottom-pleated') {
      final skirt = Path()
        ..moveTo(cx - w * 0.175, waistY)
        ..lineTo(cx + w * 0.175, waistY)
        ..lineTo(cx + w * 0.25, legTop + h * 0.14)
        ..quadraticBezierTo(cx, legTop + h * 0.16, cx - w * 0.25, legTop + h * 0.14)
        ..close();
      canvas.drawPath(skirt, Paint()..color = cDark);
      final pleat = Paint()
        ..color = Colors.white.withValues(alpha: 0.26)
        ..strokeWidth = 1.8;
      for (final dx in const [-0.12, -0.04, 0.04, 0.12]) {
        canvas.drawLine(
          Offset(cx + w * dx * 0.8, waistY + 4),
          Offset(cx + w * dx * 1.4, legTop + h * 0.14),
          pleat,
        );
      }
      return;
    }

    final isLong = id == 'bottom-jeans' ||
        id == 'bottom-joggers' ||
        id == 'bottom-striped' ||
        outfit.shirtId == 'shirt-overall' ||
        outfit.shirtId == 'shirt-suit';
    final pantsColor = switch (id) {
      'bottom-jeans' => const Color(0xFF3A6094),
      'bottom-joggers' => const Color(0xFF3E4654),
      'bottom-striped' => cDark,
      'bottom-shorts' => cDark,
      _ => outfit.shirtId == 'shirt-suit'
          ? const Color(0xFF252938)
          : isBoy
          ? const Color(0xFF3A6094)
          : Color.lerp(cDark, const Color(0xFF3A2D4A), 0.25)!,
    };

    final pantsH = isLong ? (footY - waistY - 4) : h * 0.115;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.18, waistY, w * 0.36, h * 0.06),
        const Radius.circular(10),
      ),
      Paint()..color = pantsColor,
    );
    for (final side in const [-1.0, 1.0]) {
      final lx = cx + side * w * 0.10;
      final legRect = Rect.fromLTWH(
        lx - legW * 0.64,
        waistY + h * 0.02,
        legW * 1.28,
        pantsH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(legRect, const Radius.circular(8)),
        Paint()..color = pantsColor,
      );
      if (id == 'bottom-joggers') {
        canvas.drawLine(
          Offset(lx + side * legW * 0.45, legRect.top + 6),
          Offset(lx + side * legW * 0.45, legRect.bottom - 6),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.78)
            ..strokeWidth = 2.6,
        );
      } else if (id == 'bottom-striped') {
        final stripe = Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..strokeWidth = 3.0;
        for (var y = legRect.top + 10; y < legRect.bottom - 6; y += 11) {
          canvas.drawLine(Offset(legRect.left + 2, y), Offset(legRect.right - 2, y), stripe);
        }
      }
    }
  }

  // -------------------------------------------------------------------------
  // TOPS & FULL DRESSES (10)
  // -------------------------------------------------------------------------
  void _paintOutfit(
    Canvas canvas,
    Size s,
    Rect torso,
    Color c,
    Color cDark,
    Color cLight,
    double shoulderY,
    double armW,
  ) {
    final w = s.width;
    final h = s.height;
    final cx = w * 0.5;
    final id = outfit.shirtId;

    void sleeves(Color sleeveColor, {double len = 0.09}) {
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(cx + side * w * 0.172, shoulderY - 2);
        canvas.rotate(side * -0.25);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(-armW * 0.62, 0, armW * 1.24, h * len),
            topLeft: const Radius.circular(10),
            topRight: const Radius.circular(10),
            bottomLeft: const Radius.circular(6),
            bottomRight: const Radius.circular(6),
          ),
          Paint()..color = sleeveColor,
        );
        canvas.restore();
      }
    }

    if (id == 'shirt-ballgown') {
      // Puffed royal sleeves
      for (final side in const [-1.0, 1.0]) {
        canvas.drawCircle(
          Offset(cx + side * w * 0.19, shoulderY + 6),
          armW * 0.85,
          Paint()..color = cLight,
        );
      }
      // Grand multi-tier ballgown skirt
      final skirt = Path()
        ..moveTo(torso.left + 6, torso.top)
        ..lineTo(torso.right - 6, torso.top)
        ..cubicTo(cx + w * 0.24, h * 0.64, cx + w * 0.38, h * 0.72, cx + w * 0.37, h * 0.83)
        ..quadraticBezierTo(cx, h * 0.89, cx - w * 0.37, h * 0.83)
        ..cubicTo(cx - w * 0.38, h * 0.72, cx - w * 0.24, h * 0.64, torso.left + 6, torso.top)
        ..close();
      canvas.drawPath(
        skirt,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cLight, c, cDark],
          ).createShader(Rect.fromLTWH(cx - w * 0.38, torso.top, w * 0.76, h * 0.42)),
      );
      // Gold waist sash & glittering dress sparkles
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.59), width: w * 0.35, height: 8),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFFFFD54F),
      );
      final dot = Paint()..color = Colors.white.withValues(alpha: 0.72);
      for (final sp in const [
        Offset(-0.18, 0.72), Offset(0.0, 0.75), Offset(0.18, 0.72),
        Offset(-0.10, 0.80), Offset(0.11, 0.80),
      ]) {
        canvas.drawCircle(Offset(cx + w * sp.dx, h * sp.dy), 3.0, dot);
      }
      return;
    }

    if (id == 'shirt-dress') {
      sleeves(cLight, len: 0.08);
      final dress = Path()
        ..moveTo(torso.left + 4, torso.top)
        ..lineTo(torso.right - 4, torso.top)
        ..lineTo(cx + w * 0.29, h * 0.78)
        ..quadraticBezierTo(cx, h * 0.82, cx - w * 0.29, h * 0.78)
        ..close();
      canvas.drawPath(
        dress,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cLight, c, cDark],
          ).createShader(Rect.fromLTWH(cx - w * 0.30, torso.top, w * 0.60, h * 0.36)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.59), width: w * 0.36, height: 8),
          const Radius.circular(5),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.90),
      );
      return;
    }

    if (id == 'shirt-doctor') {
      sleeves(Colors.white, len: 0.16);
      // Inner teal scrub + crisp white lab coat
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso.inflate(3), const Radius.circular(16)),
        Paint()..color = const Color(0xFFF8FAFC),
      );
      // Inner V-neck teal scrub
      canvas.drawPath(
        Path()
          ..moveTo(cx - 12, torso.top)
          ..lineTo(cx + 12, torso.top)
          ..lineTo(cx, torso.top + 26)
          ..close(),
        Paint()..color = c,
      );
      // Stethoscope around neck
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, torso.top + 10), width: 32, height: 28),
        0.1,
        math.pi - 0.2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = const Color(0xFF334155),
      );
      canvas.drawCircle(
        Offset(cx + 14, torso.top + 28),
        5.5,
        Paint()..color = const Color(0xFF94A3B8),
      );
      // Red medical cross pocket badge
      final px = cx - torso.width * 0.24;
      final py = torso.center.dy + 2;
      final cross = Paint()..color = const Color(0xFFDC3E4A);
      canvas.drawRect(Rect.fromCenter(center: Offset(px, py), width: 10, height: 3.5), cross);
      canvas.drawRect(Rect.fromCenter(center: Offset(px, py), width: 3.5, height: 10), cross);
      return;
    }

    if (id == 'shirt-suit') {
      sleeves(const Color(0xFF252938), len: 0.16);
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso.inflate(2), const Radius.circular(14)),
        Paint()..color = const Color(0xFF252938),
      );
      // Crisp white shirt triangle
      canvas.drawPath(
        Path()
          ..moveTo(cx - 14, torso.top)
          ..lineTo(cx + 14, torso.top)
          ..lineTo(cx, torso.top + 36)
          ..close(),
        Paint()..color = Colors.white,
      );
      // Colored bowtie
      for (final side in const [-1.0, 1.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(cx, torso.top + 9)
            ..lineTo(cx + side * 12, torso.top + 3)
            ..lineTo(cx + side * 12, torso.top + 15)
            ..close(),
          Paint()..color = c,
        );
      }
      canvas.drawCircle(Offset(cx, torso.top + 9), 3.2, Paint()..color = cDark);
      return;
    }

    if (id == 'shirt-jacket') {
      sleeves(c, len: 0.16);
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso.inflate(3), const Radius.circular(16)),
        Paint()..color = c,
      );
      // White inner tee strip
      canvas.drawRect(
        Rect.fromCenter(center: torso.center, width: torso.width * 0.34, height: torso.height),
        Paint()..color = Colors.white,
      );
      // Jacket zipper & lapels
      final zip = Paint()
        ..color = cDark
        ..strokeWidth = 2.0;
      canvas.drawLine(Offset(cx - torso.width * 0.17, torso.top), Offset(cx - torso.width * 0.17, torso.bottom), zip);
      canvas.drawLine(Offset(cx + torso.width * 0.17, torso.top), Offset(cx + torso.width * 0.17, torso.bottom), zip);
      return;
    }

    if (id == 'shirt-jersey') {
      sleeves(c, len: 0.095);
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso, const Radius.circular(16)),
        Paint()..color = c,
      );
      // Sporty white chest stripes
      canvas.drawRect(
        Rect.fromLTWH(torso.left + 8, torso.top + 2, 8, torso.height - 4),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
      canvas.drawRect(
        Rect.fromLTWH(torso.right - 16, torso.top + 2, 8, torso.height - 4),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
      // Bold #10 jersey number
      final tp = TextPainter(
        text: const TextSpan(
          text: '10',
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, torso.center.dy - tp.height / 2));
      return;
    }

    if (id == 'shirt-overall') {
      sleeves(cLight, len: 0.095);
      // Striped base tee
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso, const Radius.circular(16)),
        Paint()..color = cLight,
      );
      // Denim overalls bib + straps + gold buttons
      const denim = Color(0xFF3A6094);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(torso.left + 6, torso.top + 18, torso.width - 12, torso.height - 14),
          const Radius.circular(10),
        ),
        Paint()..color = denim,
      );
      for (final side in const [-1.0, 1.0]) {
        canvas.drawRect(
          Rect.fromLTWH(cx + side * torso.width * 0.25 - 4, torso.top, 8, 22),
          Paint()..color = denim,
        );
        canvas.drawCircle(
          Offset(cx + side * torso.width * 0.25, torso.top + 22),
          3.4,
          Paint()..color = const Color(0xFFFFD54F),
        );
      }
      return;
    }

    if (id == 'shirt-hoodie') {
      sleeves(c, len: 0.16);
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso.inflate(3), const Radius.circular(18)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cLight, c],
          ).createShader(torso),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, torso.bottom - 14), width: torso.width * 0.62, height: 17),
          const Radius.circular(8),
        ),
        Paint()..color = cDark.withValues(alpha: 0.32),
      );
      final str = Paint()
        ..color = Colors.white
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - 7, torso.top + 4), Offset(cx - 7, torso.top + 21), str);
      canvas.drawLine(Offset(cx + 7, torso.top + 4), Offset(cx + 7, torso.top + 21), str);
      return;
    }

    if (id == 'shirt-blouse') {
      sleeves(c, len: 0.125);
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso, const Radius.circular(18)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cLight, c],
          ).createShader(torso),
      );
      for (final side in const [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx + side * 11, torso.top + 6), width: 20, height: 10),
          Paint()..color = Colors.white,
        );
      }
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(Offset(cx, torso.top + 19 + i * 13.0), 3.0, Paint()..color = Colors.white);
      }
      return;
    }

    // Default or 'shirt-tee': fitted crew-neck star tee
    sleeves(c, len: 0.092);
    canvas.drawRRect(
      RRect.fromRectAndRadius(torso, const Radius.circular(18)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cLight, c],
        ).createShader(torso),
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, torso.top + 2), width: 26, height: 13),
      0,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );
    if (id == 'shirt-tee') {
      _drawStar(canvas, Offset(cx, torso.center.dy - 1), 11, Paint()..color = const Color(0xFFFFD54F));
    }
  }

  // -------------------------------------------------------------------------
  // HAND PROPS & NECK ACCESSORIES
  // -------------------------------------------------------------------------
  void _paintHandProp(
    Canvas canvas,
    Size s,
    double cx,
    double shoulderY,
    double armLen,
    Color c,
    Color cDark,
  ) {
    final acc = outfit.accessoryId;
    final w = s.width;
    final handX = cx + w * 0.24;
    final handY = shoulderY + armLen * 0.96;

    if (acc == 'acc-bag') {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(handX, handY + 6), width: 20, height: 18),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = cDark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(handX, handY + 20), width: 32, height: 24),
          const Radius.circular(8),
        ),
        Paint()..color = c,
      );
      canvas.drawCircle(Offset(handX, handY + 17), 3.2, Paint()..color = const Color(0xFFFFD54F));
    } else if (acc == 'acc-wand') {
      final tip = Offset(handX + 22, handY - 38);
      canvas.drawLine(
        Offset(handX - 4, handY + 6),
        tip,
        Paint()
          ..color = const Color(0xFFE6B84C)
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );
      _drawStar(canvas, tip, 14, Paint()..color = const Color(0xFFFFE066));
      _drawStar(canvas, tip, 7, Paint()..color = Colors.white);
    }
  }

  void _paintNeckAccessory(
    Canvas canvas,
    Size s,
    double cx,
    double neckY,
    Color c,
    Color cDark,
  ) {
    final acc = outfit.accessoryId;
    if (acc == 'acc-necklace') {
      for (var i = -3; i <= 3; i++) {
        final angle = i * 0.32;
        canvas.drawCircle(
          Offset(cx + math.sin(angle) * 20, neckY + 4 + math.cos(angle) * 6),
          3.4,
          Paint()..color = const Color(0xFFFFFBF2),
        );
      }
    } else if (acc == 'acc-scarf') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, neckY + 2), width: s.width * 0.24, height: 14),
          const Radius.circular(8),
        ),
        Paint()..color = cDark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 8, neckY + 5, 13, 34),
          const Radius.circular(6),
        ),
        Paint()..color = c,
      );
    }
  }

  // -------------------------------------------------------------------------
  // GLASSES (5)
  // -------------------------------------------------------------------------
  void _paintGlasses(
    Canvas canvas,
    double cx,
    double headCy,
    double headR,
    Color c,
    Color cDark,
  ) {
    final id = outfit.glassesId;
    if (id == null) return;
    final ey = headCy + headR * 0.05;
    final dx = headR * 0.34;
    final r = headR * 0.25;

    final bridge = Paint()
      ..color = id == 'glasses-sun' ? const Color(0xFF1F1B24) : cDark
      ..strokeWidth = 2.6;
    canvas.drawLine(Offset(cx - dx + r * 0.85, ey), Offset(cx + dx - r * 0.85, ey), bridge);

    for (final side in const [-1.0, 1.0]) {
      final center = Offset(cx + side * dx, ey);
      if (id == 'glasses-sun') {
        final lens = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: r * 2.1, height: r * 1.5),
          const Radius.circular(8),
        );
        canvas.drawRRect(lens, Paint()..color = const Color(0xDD1E202B));
        canvas.drawRRect(
          lens,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = const Color(0xFF11131A),
        );
      } else if (id == 'glasses-heart') {
        final heart = Path()
          ..moveTo(center.dx, center.dy + r * 0.85)
          ..cubicTo(center.dx - r * 1.3, center.dy + r * 0.1, center.dx - r * 1.1, center.dy - r * 1.0, center.dx, center.dy - r * 0.25)
          ..cubicTo(center.dx + r * 1.1, center.dy - r * 1.0, center.dx + r * 1.3, center.dy + r * 0.1, center.dx, center.dy + r * 0.85)
          ..close();
        canvas.drawPath(heart, Paint()..color = const Color(0x66FF5E99));
        canvas.drawPath(
          heart,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = const Color(0xFFE91E63),
        );
      } else if (id == 'glasses-star') {
        _drawStar(canvas, center, r * 1.15, Paint()..color = const Color(0x66FFD54F));
        _drawStar(
          canvas,
          center,
          r * 1.15,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = const Color(0xFFF59E0B),
        );
      } else if (id == 'glasses-cat') {
        final cat = Path()
          ..moveTo(center.dx - side * r * 0.9, center.dy - r * 0.4)
          ..lineTo(center.dx + side * r * 1.25, center.dy - r * 0.85)
          ..quadraticBezierTo(center.dx + side * r * 1.05, center.dy + r * 0.8, center.dx, center.dy + r * 0.72)
          ..quadraticBezierTo(center.dx - side * r * 0.95, center.dy + r * 0.65, center.dx - side * r * 0.9, center.dy - r * 0.4)
          ..close();
        canvas.drawPath(cat, Paint()..color = c.withValues(alpha: 0.25));
        canvas.drawPath(
          cat,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..color = cDark,
        );
      } else {
        // 'glasses-round'
        canvas.drawCircle(center, r, Paint()..color = Colors.white.withValues(alpha: 0.22));
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = const Color(0xFF3E344B),
        );
      }
    }
  }

  // -------------------------------------------------------------------------
  // FOOTWEAR (7)
  // -------------------------------------------------------------------------
  void _paintShoes(
    Canvas canvas,
    Size s,
    double cx,
    double footY,
    double legW,
    Color c,
    Color cDark,
    Color cLight,
  ) {
    final id = outfit.shoesId;
    final w = s.width;
    for (final side in const [-1.0, 1.0]) {
      final fx = cx + side * w * 0.10;
      if (id == null) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 2, footY - 2), width: legW * 1.22, height: 13),
            const Radius.circular(8),
          ),
          Paint()..color = Colors.white,
        );
        continue;
      }

      if (id == 'shoes-boot' || id == 'shoes-rain') {
        final bootCol = id == 'shoes-rain' ? c : const Color(0xFF794A2A);
        final soleCol = id == 'shoes-rain' ? cDark : const Color(0xFF5D361C);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(fx - legW * 0.64, footY - 26, fx + legW * 0.64, footY + 4),
            const Radius.circular(8),
          ),
          Paint()..color = bootCol,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 4, footY + 1), width: legW * 1.48, height: 12),
            const Radius.circular(7),
          ),
          Paint()..color = soleCol,
        );
      } else if (id == 'shoes-sneaker') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 4, footY - 1), width: legW * 1.52, height: 15),
            const Radius.circular(8),
          ),
          Paint()..color = c,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 4, footY + 5), width: legW * 1.56, height: 5),
            const Radius.circular(4),
          ),
          Paint()..color = Colors.white,
        );
      } else if (id == 'shoes-sandal') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 3, footY + 4), width: legW * 1.42, height: 7),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFD99A5B),
        );
        canvas.drawLine(
          Offset(fx - legW * 0.42, footY - 2),
          Offset(fx + legW * 0.52, footY - 2),
          Paint()
            ..color = c
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      } else if (id == 'shoes-ballet') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 3, footY + 1), width: legW * 1.45, height: 12),
            const Radius.circular(8),
          ),
          Paint()..color = cLight,
        );
        final ribbon = Paint()
          ..color = c
          ..strokeWidth = 2.0;
        canvas.drawLine(Offset(fx - legW * 0.4, footY - 5), Offset(fx + legW * 0.4, footY - 14), ribbon);
        canvas.drawLine(Offset(fx + legW * 0.4, footY - 5), Offset(fx - legW * 0.4, footY - 14), ribbon);
      } else if (id == 'shoes-loafer') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 4, footY), width: legW * 1.52, height: 14),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFF2B2428),
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(fx + side * 4, footY - 2), width: 10, height: 3),
          Paint()..color = const Color(0xFFE6B84C),
        );
      } else {
        // 'shoes-heel' party shoe
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(fx + side * 4, footY), width: legW * 1.48, height: 14),
            const Radius.circular(8),
          ),
          Paint()..color = cDark,
        );
        canvas.drawCircle(Offset(fx + side * 6, footY - 3), 3.0, Paint()..color = const Color(0xFFFFD54F));
      }
    }
  }

  // -------------------------------------------------------------------------
  // HEADWEAR (10)
  // -------------------------------------------------------------------------
  void _paintHat(
    Canvas canvas,
    double cx,
    double headCy,
    double headR,
    Color c,
    Color cDark,
    Color cLight,
  ) {
    final id = outfit.hatId;
    if (id == null) return;
    final topY = headCy - headR * 0.96;

    if (id == 'hat-astro') {
      // Translucent spherical glass space helmet around head
      final r = headR * 1.28;
      canvas.drawCircle(
        Offset(cx, headCy),
        r,
        Paint()..color = const Color(0x2890E0EF),
      );
      canvas.drawCircle(
        Offset(cx, headCy),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
          ..color = const Color(0xFFE2E8F0),
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, headCy), radius: r * 0.84),
        -2.4,
        1.0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.72),
      );
      return;
    }

    if (id == 'hat-crown') {
      final crown = Path()
        ..moveTo(cx - headR * 0.55, topY + 6)
        ..lineTo(cx - headR * 0.65, topY - headR * 0.46)
        ..lineTo(cx - headR * 0.25, topY - headR * 0.16)
        ..lineTo(cx, topY - headR * 0.60)
        ..lineTo(cx + headR * 0.25, topY - headR * 0.16)
        ..lineTo(cx + headR * 0.65, topY - headR * 0.46)
        ..lineTo(cx + headR * 0.55, topY + 6)
        ..close();
      canvas.drawPath(
        crown,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE57F), Color(0xFFFFB300)],
          ).createShader(Rect.fromLTWH(cx - headR, topY - headR, headR * 2, headR)),
      );
      canvas.drawCircle(Offset(cx, topY - headR * 0.14), 4.2, Paint()..color = const Color(0xFFE91E63));
      canvas.drawCircle(Offset(cx - headR * 0.34, topY - headR * 0.08), 3.2, Paint()..color = const Color(0xFF00BCD4));
      canvas.drawCircle(Offset(cx + headR * 0.34, topY - headR * 0.08), 3.2, Paint()..color = const Color(0xFF4CAF50));
      return;
    }

    if (id == 'hat-tiara') {
      final arc = Path()
        ..moveTo(cx - headR * 0.56, topY + 6)
        ..quadraticBezierTo(cx, topY - headR * 0.46, cx + headR * 0.56, topY + 6);
      canvas.drawPath(
        arc,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..color = const Color(0xFFE2E8F0),
      );
      canvas.drawCircle(Offset(cx, topY - headR * 0.24), 6.0, Paint()..color = const Color(0xFF64D2FF));
      canvas.drawCircle(Offset(cx - headR * 0.28, topY - headR * 0.08), 3.5, Paint()..color = cLight);
      canvas.drawCircle(Offset(cx + headR * 0.28, topY - headR * 0.08), 3.5, Paint()..color = cLight);
      return;
    }

    if (id == 'hat-bow') {
      for (final side in const [-1.0, 1.0]) {
        final wing = Path()
          ..moveTo(cx, topY + 2)
          ..quadraticBezierTo(
            cx + side * headR * 0.68,
            topY - headR * 0.44,
            cx + side * headR * 0.56,
            topY + headR * 0.12,
          )
          ..close();
        canvas.drawPath(wing, Paint()..color = c);
      }
      canvas.drawCircle(Offset(cx, topY + 1), headR * 0.15, Paint()..color = cDark);
      return;
    }

    if (id == 'hat-cap') {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, topY + headR * 0.16), width: headR * 1.92, height: headR * 1.12),
        math.pi,
        math.pi,
        true,
        Paint()..color = c,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx + headR * 0.36, topY + headR * 0.16), width: headR * 1.32, height: headR * 0.26),
        Paint()..color = cDark,
      );
      canvas.drawCircle(Offset(cx, topY - headR * 0.40), 3.8, Paint()..color = Colors.white);
      return;
    }

    if (id == 'hat-beret') {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - headR * 0.08, topY - headR * 0.06), width: headR * 1.88, height: headR * 0.72),
        Paint()..color = c,
      );
      canvas.drawLine(
        Offset(cx, topY - headR * 0.42),
        Offset(cx + 4, topY - headR * 0.54),
        Paint()
          ..color = cDark
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    if (id == 'hat-beanie') {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, topY + headR * 0.20), width: headR * 1.90, height: headR * 1.25),
        math.pi,
        math.pi,
        true,
        Paint()..color = c,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, topY + headR * 0.18), width: headR * 1.96, height: 14),
          const Radius.circular(8),
        ),
        Paint()..color = cDark,
      );
      canvas.drawCircle(Offset(cx, topY - headR * 0.46), headR * 0.22, Paint()..color = Colors.white);
      return;
    }

    if (id == 'hat-sunhat') {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, topY + 8), width: headR * 2.55, height: headR * 0.50),
        Paint()..color = const Color(0xFFF3D59B),
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, topY + 6), width: headR * 1.48, height: headR * 0.92),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFFE7C27D),
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, topY + 2), width: headR * 1.42, height: 9),
        Paint()..color = c,
      );
      return;
    }

    if (id == 'hat-chef') {
      for (final o in [
        Offset(cx - headR * 0.42, topY - headR * 0.36),
        Offset(cx, topY - headR * 0.48),
        Offset(cx + headR * 0.42, topY - headR * 0.36),
      ]) {
        canvas.drawCircle(o, headR * 0.36, Paint()..color = Colors.white);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, topY - headR * 0.04), width: headR * 1.22, height: headR * 0.34),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFF1F5F9),
      );
      return;
    }

    // 'hat-top': Dapper velvet top hat
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, topY - headR * 0.34), width: headR * 1.12, height: headR * 0.84),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF2D2738),
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, topY - headR * 0.04), width: headR * 1.12, height: 10),
      Paint()..color = c,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, topY + 6), width: headR * 1.72, height: 11),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF221D2B),
    );
  }

  void _drawStar(Canvas canvas, Offset center, double r, Paint paint) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rad = (i * math.pi / 5) - math.pi / 2;
      final dist = i.isEven ? r : r * 0.44;
      final pt = center + Offset(math.cos(rad) * dist, math.sin(rad) * dist);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant RealisticDollPainter old) =>
      old.outfit.hatId != outfit.hatId ||
      old.outfit.shirtId != outfit.shirtId ||
      old.outfit.bottomId != outfit.bottomId ||
      old.outfit.shoesId != outfit.shoesId ||
      old.outfit.glassesId != outfit.glassesId ||
      old.outfit.accessoryId != outfit.accessoryId ||
      old.outfit.hairId != outfit.hairId ||
      old.outfit.colorId != outfit.colorId ||
      old.outfit.sceneId != outfit.sceneId ||
      old.isBoy != isBoy ||
      old.skinColor != skinColor ||
      old.hairColor != hairColor;
}
