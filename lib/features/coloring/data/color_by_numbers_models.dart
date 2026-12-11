import 'package:flutter/material.dart';

/// Material shading style used when a region is filled, giving realistic depth.
enum RegionShade {
  volumetric,
  sky,
  water,
  metallic,
  glow,
  foliage,
  flat,
}

/// One tappable numbered region inside a [NumberScene].
class NumberRegion {
  const NumberRegion({
    required this.id,
    required this.number,
    required this.labelPos,
    required this.buildPath,
    this.shade = RegionShade.volumetric,
    this.labelScale = 1.0,
  });

  final String id;
  final int number;
  final Offset labelPos;
  final Path Function(Size s) buildPath;
  final RegionShade shade;
  final double labelScale;
}

/// Complete realistic Color-by-Numbers artwork.
class NumberScene {
  const NumberScene({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.categoryAr,
    required this.categoryEn,
    required this.palette,
    required this.regions,
    required this.drawDetails,
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String categoryAr;
  final String categoryEn;
  final Map<int, Color> palette;
  final List<NumberRegion> regions;

  /// Fine-art realistic details (eyes, feathers, water reflections, leaf veins,
  /// architectural arches, fur strokes) drawn cleanly over the colored regions.
  final void Function(Canvas canvas, Size s, Set<String> filled) drawDetails;

  static final Map<String, List<Path>> _pathCache = {};

  /// Returns cached Bézier paths for this scene at [size], avoiding rebuilding
  /// 12–20 complex paths on every paint frame or canvas tap.
  List<Path> cachedPathsFor(Size size) {
    final key = '${id}_${size.width.round()}x${size.height.round()}';
    return _pathCache.putIfAbsent(key, () {
      if (_pathCache.length > 48) _pathCache.clear();
      return [for (final r in regions) r.buildPath(size)];
    });
  }
}

// ---------------------------------------------------------------------------
// Realistic geometry & fine-art detail helpers
// ---------------------------------------------------------------------------

/// Naturalistic layered cumulus cloud path.
Path realisticCloudPath(Size s, double cx, double cy, double w, double h) {
  final x = s.width * cx;
  final y = s.height * cy;
  final rw = s.width * w;
  final rh = s.height * h;
  return Path()
    ..moveTo(x - rw * 0.46, y + rh * 0.34)
    ..cubicTo(
      x - rw * 0.54,
      y + rh * 0.10,
      x - rw * 0.42,
      y - rh * 0.16,
      x - rw * 0.24,
      y - rh * 0.14,
    )
    ..cubicTo(
      x - rw * 0.18,
      y - rh * 0.50,
      x + rw * 0.12,
      y - rh * 0.54,
      x + rw * 0.20,
      y - rh * 0.20,
    )
    ..cubicTo(
      x + rw * 0.34,
      y - rh * 0.32,
      x + rw * 0.52,
      y - rh * 0.10,
      x + rw * 0.48,
      y + rh * 0.18,
    )
    ..cubicTo(
      x + rw * 0.48,
      y + rh * 0.34,
      x + rw * 0.36,
      y + rh * 0.36,
      x + rw * 0.24,
      y + rh * 0.36,
    )
    ..lineTo(x - rw * 0.36, y + rh * 0.36)
    ..quadraticBezierTo(x - rw * 0.46, y + rh * 0.36, x - rw * 0.46, y + rh * 0.34)
    ..close();
}

/// Full-canvas rectangle helper.
Path fullRectPath(Size s, {double top = 0.0, double bottom = 1.0}) {
  return Path()
    ..addRect(
      Rect.fromLTRB(0, s.height * top, s.width, s.height * bottom),
    );
}

/// Circle path in normalized coordinates.
Path circlePath(Size s, double cx, double cy, double radiusFraction) {
  return Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(s.width * cx, s.height * cy),
        radius: s.width * radiusFraction,
      ),
    );
}

/// Oval path in normalized coordinates.
Path ovalPath(Size s, double cx, double cy, double wFraction, double hFraction) {
  return Path()
    ..addOval(
      Rect.fromCenter(
        center: Offset(s.width * cx, s.height * cy),
        width: s.width * wFraction,
        height: s.height * hFraction,
      ),
    );
}

/// Draws a realistic animal eye with eyelid contour, iris gradient, pupil, and specular glint.
void drawRealisticEye(
  Canvas canvas,
  Offset center,
  double radius, {
  Color irisColor = const Color(0xFFD9822B),
  bool slitPupil = false,
}) {
  // Subtle eye socket shadow
  canvas.drawOval(
    Rect.fromCenter(center: center, width: radius * 2.5, height: radius * 1.9),
    Paint()..color = const Color(0xFF1F1814).withValues(alpha: 0.22),
  );

  // Almond sclera
  final eyeRect = Rect.fromCenter(
    center: center,
    width: radius * 2.2,
    height: radius * 1.55,
  );
  canvas.drawOval(eyeRect, Paint()..color = const Color(0xFFFAF6EE));

  // Iris with radial warmth
  final irisRect = Rect.fromCircle(center: center, radius: radius * 0.78);
  canvas.drawOval(
    irisRect,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.25),
        colors: [
          Color.lerp(irisColor, Colors.white, 0.25)!,
          irisColor,
          Color.lerp(irisColor, Colors.black, 0.35)!,
        ],
      ).createShader(irisRect),
  );

  // Pupil
  if (slitPupil) {
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: radius * 0.34,
        height: radius * 1.1,
      ),
      Paint()..color = const Color(0xFF121010),
    );
  } else {
    canvas.drawCircle(
      center,
      radius * 0.42,
      Paint()..color = const Color(0xFF121010),
    );
  }

  // Dual specular catchlights
  canvas.drawCircle(
    center + Offset(-radius * 0.28, -radius * 0.26),
    radius * 0.22,
    Paint()..color = Colors.white.withValues(alpha: 0.92),
  );
  canvas.drawCircle(
    center + Offset(radius * 0.22, radius * 0.20),
    radius * 0.10,
    Paint()..color = Colors.white.withValues(alpha: 0.55),
  );

  // Upper eyelid contour
  canvas.drawOval(
    eyeRect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (radius * 0.18).clamp(1.2, 2.4)
      ..color = const Color(0xFF231B16),
  );
}

/// Draws realistic horizontal shimmer ripples on water.
void drawWaterRipples(
  Canvas canvas,
  Size s, {
  required double topY,
  required double bottomY,
  Color color = Colors.white,
  double opacity = 0.32,
  int count = 12,
}) {
  final p = Paint()
    ..color = color.withValues(alpha: opacity)
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  for (var i = 0; i < count; i++) {
    final t = (i + 0.5) / count;
    final y = s.height * (topY + (bottomY - topY) * t);
    final phase = (i * 0.37) % 1.0;
    final x1 = s.width * (0.08 + phase * 0.65);
    final len = s.width * (0.08 + (1 - t) * 0.08 + (i % 3) * 0.03);
    p.strokeWidth = 1.2 + t * 1.1;
    canvas.drawLine(Offset(x1, y), Offset((x1 + len).clamp(0, s.width * 0.94), y), p);
  }
}

/// Draws delicate leaf central midrib and side veins.
void drawLeafVeins(
  Canvas canvas,
  Offset base,
  Offset tip, {
  Color color = const Color(0xFF1E3A24),
  double opacity = 0.38,
  int pairs = 3,
}) {
  final paint = Paint()
    ..color = color.withValues(alpha: opacity)
    ..strokeWidth = 1.3
    ..strokeCap = StrokeCap.round;

  canvas.drawLine(base, tip, paint);
  final dir = tip - base;
  final len = dir.distance;
  if (len < 6) return;
  final ux = dir.dx / len;
  final uy = dir.dy / len;
  final px = -uy;
  final py = ux;

  for (var i = 1; i <= pairs; i++) {
    final f = i / (pairs + 1);
    final o = base + dir * f;
    final veinLen = len * 0.16 * (1 - (f - 0.5).abs());
    canvas.drawLine(
      o,
      o + Offset(ux * veinLen * 0.7 + px * veinLen, uy * veinLen * 0.7 + py * veinLen),
      paint,
    );
    canvas.drawLine(
      o,
      o + Offset(ux * veinLen * 0.7 - px * veinLen, uy * veinLen * 0.7 - py * veinLen),
      paint,
    );
  }
}

/// Draws scattered soft stars in a night/space sky.
void drawStarfield(
  Canvas canvas,
  Size s, {
  required List<Offset> points,
  Color color = const Color(0xFFFFF8E1),
}) {
  final dot = Paint()..color = color;
  for (var i = 0; i < points.length; i++) {
    final pt = Offset(points[i].dx * s.width, points[i].dy * s.height);
    final r = i % 3 == 0 ? 2.2 : (i % 2 == 0 ? 1.5 : 1.1);
    dot.color = color.withValues(alpha: i % 3 == 0 ? 0.9 : 0.6);
    canvas.drawCircle(pt, r, dot);
    if (i % 4 == 0) {
      final cross = Paint()
        ..color = color.withValues(alpha: 0.45)
        ..strokeWidth = 1.0;
      canvas.drawLine(pt - Offset(r * 2.4, 0), pt + Offset(r * 2.4, 0), cross);
      canvas.drawLine(pt - Offset(0, r * 2.4), pt + Offset(0, r * 2.4), cross);
    }
  }
}

/// Draws realistic volumetric shading inside a clipped region path.
void paintShadedRegion(
  Canvas canvas,
  Path path,
  Color baseColor,
  RegionShade shade,
) {
  final bounds = path.getBounds();
  if (bounds.isEmpty || shade == RegionShade.flat) {
    canvas.drawPath(path, Paint()..color = baseColor);
    return;
  }

  final Shader shader = switch (shade) {
    RegionShade.sky => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(baseColor, const Color(0xFF1A2952), 0.14)!,
        baseColor,
        Color.lerp(baseColor, const Color(0xFFFFF4DC), 0.24)!,
      ],
    ).createShader(bounds),
    RegionShade.water => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(baseColor, const Color(0xFFE0F7FA), 0.22)!,
        baseColor,
        Color.lerp(baseColor, const Color(0xFF0A2239), 0.28)!,
      ],
    ).createShader(bounds),
    RegionShade.metallic => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0.0, 0.35, 0.62, 1.0],
      colors: [
        Color.lerp(baseColor, Colors.white, 0.38)!,
        baseColor,
        Color.lerp(baseColor, Colors.white, 0.18)!,
        Color.lerp(baseColor, const Color(0xFF1B1E28), 0.30)!,
      ],
    ).createShader(bounds),
    RegionShade.glow => RadialGradient(
      center: const Alignment(-0.15, -0.15),
      radius: 0.85,
      colors: [
        Color.lerp(baseColor, const Color(0xFFFFFDE7), 0.48)!,
        baseColor,
        Color.lerp(baseColor, const Color(0xFFE65100), 0.18)!,
      ],
    ).createShader(bounds),
    RegionShade.foliage => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(baseColor, const Color(0xFFE8F5A2), 0.24)!,
        baseColor,
        Color.lerp(baseColor, const Color(0xFF0E2F1C), 0.28)!,
      ],
    ).createShader(bounds),
    RegionShade.volumetric => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(baseColor, const Color(0xFFFFFAF0), 0.22)!,
        baseColor,
        Color.lerp(baseColor, const Color(0xFF1D1824), 0.22)!,
      ],
    ).createShader(bounds),
    RegionShade.flat => LinearGradient(
      colors: [baseColor, baseColor],
    ).createShader(bounds),
  };

  canvas.drawPath(path, Paint()..shader = shader);

  // Subtle top-left rim light & bottom-right depth inner edge for tactile realism
  if (shade == RegionShade.volumetric ||
      shade == RegionShade.metallic ||
      shade == RegionShade.foliage) {
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(
      path.shift(const Offset(1.5, 1.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white.withValues(alpha: 0.22),
    );
    canvas.drawPath(
      path.shift(const Offset(-1.5, -1.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.black.withValues(alpha: 0.14),
    );
    canvas.restore();
  }
}
