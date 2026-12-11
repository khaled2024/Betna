import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/wudu_step.dart';

/// Animated custom-painted cartoon illustration for each Wudu step, with
/// flowing water droplets and sparkling splashes.
class WuduIllustration extends StatefulWidget {
  const WuduIllustration({
    super.key,
    required this.step,
    this.splashTrigger = 0,
  });

  final WuduStep step;
  final int splashTrigger;

  @override
  State<WuduIllustration> createState() => _WuduIllustrationState();
}

class _WuduIllustrationState extends State<WuduIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _loop,
      builder: (_, _) => CustomPaint(
        painter: _WuduArtPainter(
          step: widget.step,
          t: _loop.value,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _WuduArtPainter extends CustomPainter {
  const _WuduArtPainter({required this.step, required this.t});

  final WuduStep step;
  final double t;

  static const _skin = Color(0xFFFFD6BA);
  static const _skinShade = Color(0xFFF0B896);
  static const _water = Color(0xFF38BDF8);
  static const _waterLight = Color(0xFFBAE6FD);
  static const _hair = Color(0xFF5D3A29);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.52;
    final r = math.min(size.width, size.height) * 0.42;

    // Soft glowing circular halo backdrop
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white,
            step.wash,
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = step.accent.withValues(alpha: 0.2),
    );

    switch (step.art) {
      case WuduArtKind.bismillah:
        _drawSparkleHeart(canvas, cx, cy, r);
      case WuduArtKind.hands:
        _drawTapAndHands(canvas, cx, cy, r);
      case WuduArtKind.mouth:
        _drawFaceFocus(canvas, cx, cy, r, focusMouth: true);
      case WuduArtKind.nose:
        _drawFaceFocus(canvas, cx, cy, r, focusNose: true);
      case WuduArtKind.face:
        _drawFaceFocus(canvas, cx, cy, r, fullFaceSplash: true);
      case WuduArtKind.arms:
        _drawArms(canvas, cx, cy, r);
      case WuduArtKind.head:
        _drawFaceFocus(canvas, cx, cy, r, focusHead: true);
      case WuduArtKind.ears:
        _drawFaceFocus(canvas, cx, cy, r, focusEars: true);
      case WuduArtKind.feet:
        _drawFeet(canvas, cx, cy, r);
      case WuduArtKind.dua:
        _drawMosqueAndHands(canvas, cx, cy, r);
    }

    // Floating animated water droplets around the scene
    if (step.art != WuduArtKind.bismillah && step.art != WuduArtKind.dua) {
      _drawFloatingDrops(canvas, cx, cy, r);
    }
  }

  void _drawWaterDrop(Canvas canvas, Offset c, double s, {Color color = _water}) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx + s * 0.85, c.dy + s * 0.15, c.dx, c.dy + s * 0.72)
      ..quadraticBezierTo(c.dx - s * 0.85, c.dy + s * 0.15, c.dx, c.dy - s)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawCircle(
      Offset(c.dx - s * 0.18, c.dy + s * 0.1),
      s * 0.18,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  void _drawFloatingDrops(Canvas canvas, double cx, double cy, double r) {
    final offsets = [
      Offset(-r * 0.65, -r * 0.35),
      Offset(r * 0.68, -r * 0.25),
      Offset(-r * 0.58, r * 0.35),
      Offset(r * 0.62, r * 0.3),
    ];
    for (var i = 0; i < offsets.length; i++) {
      final bob = math.sin((t + i * 0.25) * math.pi * 2) * 5;
      _drawWaterDrop(
        canvas,
        Offset(cx, cy) + offsets[i] + Offset(0, bob),
        i.isEven ? 9 : 7,
        color: i.isEven ? _water : _waterLight,
      );
    }
  }

  void _drawSparkleHeart(Canvas canvas, double cx, double cy, double r) {
    final bob = math.sin(t * math.pi * 2) * 5;
    // Glowing golden-aqua crescent & sparkles
    final center = Offset(cx, cy + bob);
    canvas.drawCircle(
      center,
      r * 0.45,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.45)),
    );
    _drawWaterDrop(canvas, center + Offset(0, -4), r * 0.26, color: Colors.white);
    // Golden sparkles
    for (var i = 0; i < 6; i++) {
      final a = (i / 6) * math.pi * 2 + t * math.pi * 0.5;
      final pt = Offset(cx, cy) + Offset(math.cos(a) * r * 0.68, math.sin(a) * r * 0.68);
      canvas.drawCircle(
        pt,
        4.5,
        Paint()..color = const Color(0xFFFFCA28).withValues(alpha: 0.85),
      );
    }
  }

  void _drawTapAndHands(Canvas canvas, double cx, double cy, double r) {
    // Silver faucet at top
    final tapY = cy - r * 0.58;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - r * 0.08, tapY - 12, r * 0.55, 16),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF94A3B8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 8, tapY - 4, 16, 20),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    // Animated flowing water stream
    final streamH = r * 0.55;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 5, tapY + 14, 10, streamH),
        const Radius.circular(5),
      ),
      Paint()..color = _water.withValues(alpha: 0.65),
    );
    // Falling droplets inside stream
    final dropY = tapY + 18 + (t * streamH * 0.85);
    _drawWaterDrop(canvas, Offset(cx, dropY), 8);

    // Two cupped cute hands washing under the stream
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(cx + side * r * 0.24, cy + r * 0.24);
      canvas.rotate(side * -0.35);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 0.42, height: r * 0.28),
          Radius.circular(r * 0.14),
        ),
        Paint()..color = _skin,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 0.42, height: r * 0.28),
          Radius.circular(r * 0.14),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _skinShade,
      );
      canvas.restore();
    }
    // Splash bubbles
    for (final dx in const [-18.0, 0.0, 18.0]) {
      final s = 4.5 + math.sin((t * 2 + dx) * math.pi) * 2;
      canvas.drawCircle(
        Offset(cx + dx, cy + r * 0.12),
        s.abs().clamp(2.0, 7.0),
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
  }

  void _drawFaceFocus(
    Canvas canvas,
    double cx,
    double cy,
    double r, {
    bool focusMouth = false,
    bool focusNose = false,
    bool fullFaceSplash = false,
    bool focusHead = false,
    bool focusEars = false,
  }) {
    final headR = r * 0.52;
    // Ears
    for (final side in const [-1.0, 1.0]) {
      final earC = Offset(cx + side * headR * 0.96, cy + headR * 0.05);
      canvas.drawCircle(earC, headR * 0.2, Paint()..color = _skin);
      if (focusEars) {
        final pulse = 1 + math.sin(t * math.pi * 2) * 0.14;
        canvas.drawCircle(
          earC,
          headR * 0.3 * pulse,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = _water,
        );
      }
    }

    // Face circle
    canvas.drawCircle(Offset(cx, cy), headR, Paint()..color = _skin);

    // Cute hair cap
    final hair = Path()
      ..moveTo(cx - headR * 0.98, cy - headR * 0.1)
      ..quadraticBezierTo(cx - headR, cy - headR * 1.15, cx, cy - headR * 1.05)
      ..quadraticBezierTo(cx + headR, cy - headR * 1.15, cx + headR * 0.98, cy - headR * 0.1)
      ..quadraticBezierTo(cx + headR * 0.4, cy - headR * 0.55, cx, cy - headR * 0.52)
      ..quadraticBezierTo(cx - headR * 0.4, cy - headR * 0.55, cx - headR * 0.98, cy - headR * 0.1)
      ..close();
    canvas.drawPath(hair, Paint()..color = _hair);

    // Eyes
    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(cx + side * headR * 0.34, cy),
        headR * 0.11,
        Paint()..color = const Color(0xFF243047),
      );
      canvas.drawCircle(
        Offset(cx + side * headR * 0.34 - 2, cy - 2),
        headR * 0.04,
        Paint()..color = Colors.white,
      );
    }

    // Cheeks
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + side * headR * 0.48, cy + headR * 0.2),
          width: headR * 0.26,
          height: headR * 0.14,
        ),
        Paint()..color = const Color(0x44FF7AA2),
      );
    }

    // Nose
    canvas.drawCircle(
      Offset(cx, cy + headR * 0.16),
      headR * 0.06,
      Paint()..color = _skinShade,
    );

    // Smile
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, cy + headR * 0.3),
        width: headR * 0.42,
        height: headR * 0.26,
      ),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = const Color(0xFFD95B7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    final pulse = 1 + math.sin(t * math.pi * 2) * 0.12;
    if (focusMouth) {
      final mc = Offset(cx, cy + headR * 0.4);
      canvas.drawCircle(
        mc,
        headR * 0.28 * pulse,
        Paint()..color = _water.withValues(alpha: 0.25),
      );
      _drawWaterDrop(canvas, mc + Offset(headR * 0.32, 6), 10);
    }
    if (focusNose) {
      final nc = Offset(cx, cy + headR * 0.16);
      canvas.drawCircle(
        nc,
        headR * 0.25 * pulse,
        Paint()..color = _water.withValues(alpha: 0.28),
      );
      _drawWaterDrop(canvas, nc + Offset(0, 18), 9);
    }
    if (fullFaceSplash) {
      canvas.drawCircle(
        Offset(cx, cy),
        headR * 1.12 * (0.96 + math.sin(t * math.pi * 2) * 0.04),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = _water.withValues(alpha: 0.65),
      );
      _drawWaterDrop(canvas, Offset(cx - headR * 0.7, cy - headR * 0.65), 10);
      _drawWaterDrop(canvas, Offset(cx + headR * 0.72, cy - headR * 0.58), 10);
    }
    if (focusHead) {
      // Curved wet wipe arc over the top of the head
      final arcRect = Rect.fromCenter(
        center: Offset(cx, cy - headR * 0.08),
        width: headR * 2.25,
        height: headR * 2.25,
      );
      canvas.drawArc(
        arcRect,
        math.pi * 1.18,
        math.pi * 0.64,
        false,
        Paint()
          ..color = _water
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
      final swipeX = cx + math.sin(t * math.pi * 2) * headR * 0.55;
      _drawWaterDrop(canvas, Offset(swipeX, cy - headR * 1.12), 10);
    }
  }

  void _drawArms(Canvas canvas, double cx, double cy, double r) {
    // Stylized forearm + hand with flowing water waves
    final armRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy + 8), width: r * 1.15, height: r * 0.34),
      Radius.circular(r * 0.17),
    );
    canvas.drawRRect(armRect, Paint()..color = _skin);
    canvas.drawRRect(
      armRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = _skinShade,
    );
    // Water wave sliding from wrist to elbow
    final waveX = cx - r * 0.45 + (t * r * 0.9);
    _drawWaterDrop(canvas, Offset(waveX, cy - r * 0.25), 11);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(waveX, cy + 8), width: 22, height: r * 0.38),
        const Radius.circular(12),
      ),
      Paint()..color = _water.withValues(alpha: 0.35),
    );
  }

  void _drawFeet(Canvas canvas, double cx, double cy, double r) {
    for (final side in const [-1.0, 1.0]) {
      final fx = cx + side * r * 0.28;
      // Ankle + cute cartoon foot
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(fx, cy - 6), width: r * 0.24, height: r * 0.52),
          Radius.circular(r * 0.12),
        ),
        Paint()..color = _skin,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx + side * 6, cy + r * 0.22),
          width: r * 0.38,
          height: r * 0.22,
        ),
        Paint()..color = _skin,
      );
    }
    // Sparkling water puddle under feet
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + r * 0.34),
        width: r * 1.15,
        height: r * 0.22,
      ),
      Paint()..color = _water.withValues(alpha: 0.32),
    );
  }

  void _drawMosqueAndHands(Canvas canvas, double cx, double cy, double r) {
    final domeColor = const Color(0xFF2FA86E);
    // Cute mosque dome silhouette
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, cy + r * 0.18),
        width: r * 0.92,
        height: r * 0.88,
      ),
      math.pi,
      math.pi,
      true,
      Paint()..color = domeColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy + r * 0.32),
          width: r * 1.02,
          height: r * 0.3,
        ),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF1F7A54),
    );
    // Golden crescent on top of dome
    final crescentC = Offset(cx, cy - r * 0.36 + math.sin(t * math.pi * 2) * 3);
    canvas.drawCircle(crescentC, 11, Paint()..color = const Color(0xFFFFCA28));
    canvas.drawCircle(
      crescentC + const Offset(4, -2),
      9,
      Paint()..color = step.wash,
    );
  }

  @override
  bool shouldRepaint(covariant _WuduArtPainter old) =>
      old.t != t || old.step.id != step.id;
}
