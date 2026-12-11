import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme.dart';

/// A color family with 5 rich shades (from pastel light to deep dark).
class CrayonFamily {
  const CrayonFamily({required this.main, required this.shades});

  final Color main;
  final List<Color> shades;
}

/// 16 full color families x 7 shades = 112 rich shades for kids coloring.
const kidCrayonFamilies = <CrayonFamily>[
  // 1. Classic Red
  CrayonFamily(
    main: Color(0xFFE53935),
    shades: [
      Color(0xFFFFEBEE),
      Color(0xFFFFCDD2),
      Color(0xFFEF9A9A),
      Color(0xFFEF5350),
      Color(0xFFE53935),
      Color(0xFFC62828),
      Color(0xFF7F0000),
    ],
  ),
  // 2. Coral & Salmon
  CrayonFamily(
    main: Color(0xFFFF5A5F),
    shades: [
      Color(0xFFFFEAE8),
      Color(0xFFFFCFC9),
      Color(0xFFFFA69E),
      Color(0xFFFF7B72),
      Color(0xFFFF5A5F),
      Color(0xFFD93848),
      Color(0xFF9E1F2E),
    ],
  ),
  // 3. Hot Pink & Magenta
  CrayonFamily(
    main: Color(0xFFEC407A),
    shades: [
      Color(0xFFFCE4EC),
      Color(0xFFF8BBD0),
      Color(0xFFF48FB1),
      Color(0xFFF06292),
      Color(0xFFEC407A),
      Color(0xFFC2185B),
      Color(0xFF880E4F),
    ],
  ),
  // 4. Peach & Apricot
  CrayonFamily(
    main: Color(0xFFFF9E6D),
    shades: [
      Color(0xFFFFF3EB),
      Color(0xFFFFE0CC),
      Color(0xFFFFC9A8),
      Color(0xFFFFB085),
      Color(0xFFFF9E6D),
      Color(0xFFE07342),
      Color(0xFFA84A1E),
    ],
  ),
  // 5. Vibrant Orange
  CrayonFamily(
    main: Color(0xFFFF8A1E),
    shades: [
      Color(0xFFFFF3E0),
      Color(0xFFFFE0B2),
      Color(0xFFFFCC80),
      Color(0xFFFFA726),
      Color(0xFFFF8A1E),
      Color(0xFFE65100),
      Color(0xFFA63400),
    ],
  ),
  // 6. Gold & Amber
  CrayonFamily(
    main: Color(0xFFFFB300),
    shades: [
      Color(0xFFFFF8E1),
      Color(0xFFFFECB3),
      Color(0xFFFFE082),
      Color(0xFFFFCA28),
      Color(0xFFFFB300),
      Color(0xFFFF8F00),
      Color(0xFFB26200),
    ],
  ),
  // 7. Sunny Yellow
  CrayonFamily(
    main: Color(0xFFFDD835),
    shades: [
      Color(0xFFFFFDE7),
      Color(0xFFFFF9C4),
      Color(0xFFFFF59D),
      Color(0xFFFFEE58),
      Color(0xFFFDD835),
      Color(0xFFF9A825),
      Color(0xFFC48B00),
    ],
  ),
  // 8. Lime & Spring Green
  CrayonFamily(
    main: Color(0xFF8BC34A),
    shades: [
      Color(0xFFF1F8E9),
      Color(0xFFDCEDC8),
      Color(0xFFC5E1A5),
      Color(0xFFAED581),
      Color(0xFF8BC34A),
      Color(0xFF689F38),
      Color(0xFF33691E),
    ],
  ),
  // 9. Emerald & Leaf Green
  CrayonFamily(
    main: Color(0xFF2E9E47),
    shades: [
      Color(0xFFE8F5E9),
      Color(0xFFC8E6C9),
      Color(0xFFA5D6A7),
      Color(0xFF66BB6A),
      Color(0xFF2E9E47),
      Color(0xFF1B7A32),
      Color(0xFF0E4A1C),
    ],
  ),
  // 10. Mint & Turquoise
  CrayonFamily(
    main: Color(0xFF26A69A),
    shades: [
      Color(0xFFE0F2F1),
      Color(0xFFB2DFDB),
      Color(0xFF80CBC4),
      Color(0xFF4DB6AC),
      Color(0xFF26A69A),
      Color(0xFF00796B),
      Color(0xFF004D40),
    ],
  ),
  // 11. Cyan & Sky Blue
  CrayonFamily(
    main: Color(0xFF29B6F6),
    shades: [
      Color(0xFFE1F5FE),
      Color(0xFFB3E5FC),
      Color(0xFF81D4FA),
      Color(0xFF4FC3F7),
      Color(0xFF29B6F6),
      Color(0xFF0288D1),
      Color(0xFF01579B),
    ],
  ),
  // 12. Royal & Navy Blue
  CrayonFamily(
    main: Color(0xFF2979FF),
    shades: [
      Color(0xFFE3F2FD),
      Color(0xFFBBDEFB),
      Color(0xFF90CAF9),
      Color(0xFF42A5F5),
      Color(0xFF2979FF),
      Color(0xFF1565C0),
      Color(0xFF0D2B6B),
    ],
  ),
  // 13. Indigo & Deep Violet
  CrayonFamily(
    main: Color(0xFF5C6BC0),
    shades: [
      Color(0xFFE8EAF6),
      Color(0xFFC5CAE9),
      Color(0xFF9FA8DA),
      Color(0xFF7986CB),
      Color(0xFF5C6BC0),
      Color(0xFF3949AB),
      Color(0xFF1A237E),
    ],
  ),
  // 14. Lavender & Purple
  CrayonFamily(
    main: Color(0xFF8E24AA),
    shades: [
      Color(0xFFF3E5F5),
      Color(0xFFE1BEE7),
      Color(0xFFCE93D8),
      Color(0xFFBA68C8),
      Color(0xFF8E24AA),
      Color(0xFF6A1B9A),
      Color(0xFF3B0E5C),
    ],
  ),
  // 15. Skin Tones & Browns
  CrayonFamily(
    main: Color(0xFF8D5524),
    shades: [
      Color(0xFFFFF1E4),
      Color(0xFFFFDEC2),
      Color(0xFFF0C4A0),
      Color(0xFFD99A6C),
      Color(0xFFB37447),
      Color(0xFF8D5524),
      Color(0xFF4E2A0E),
    ],
  ),
  // 16. White, Grays & Black
  CrayonFamily(
    main: Color(0xFF2C2C2C),
    shades: [
      Color(0xFFFFFFFF),
      Color(0xFFEEEEEE),
      Color(0xFFBDBDBD),
      Color(0xFF8A8A8A),
      Color(0xFF5A5A5A),
      Color(0xFF2C2C2C),
      Color(0xFF0E0E0E),
    ],
  ),
];

/// Playful stamps a child can place onto any canvas.
const kidColoringStamps = <String>['❤️', '⭐', '🌸', '🌙', '🦋', '👑'];

/// Soft illustrated doodle studio wallpaper (sun, moon, stars, hearts, dots).
class DoodleStudioBackdrop extends StatelessWidget {
  const DoodleStudioBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [
                  Color(0xFF14111D),
                  Color(0xFF1B1628),
                  Color(0xFF141926),
                ]
              : const [
                  Color(0xFFFFF6EA),
                  Color(0xFFFFF1F6),
                  Color(0xFFF3F8FF),
                ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(painter: _DoodleBackdropPainter(dark: dark)),
          ),
          child,
        ],
      ),
    );
  }
}

class _DoodleBackdropPainter extends CustomPainter {
  const _DoodleBackdropPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fade = dark ? 0.55 : 1.0;

    final sunPaint = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.42 * fade);
    final sunCenter = Offset(w * 0.08, h * 0.08);
    canvas.drawCircle(sunCenter, 22, sunPaint);
    final rayPaint = Paint()
      ..color = const Color(0xFFFFB74D).withValues(alpha: 0.45 * fade)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        sunCenter + Offset(math.cos(a) * 28, math.sin(a) * 28),
        sunCenter + Offset(math.cos(a) * 38, math.sin(a) * 38),
        rayPaint,
      );
    }

    final moonPaint = Paint()
      ..color = const Color(0xFFFFCA28).withValues(alpha: dark ? 0.42 : 0.36);
    final moonPath = Path.combine(
      PathOperation.difference,
      Path()
        ..addOval(
          Rect.fromCircle(center: Offset(w * 0.92, h * 0.16), radius: 22),
        ),
      Path()
        ..addOval(
          Rect.fromCircle(center: Offset(w * 0.90, h * 0.145), radius: 18),
        ),
    );
    canvas.drawPath(moonPath, moonPaint);

    final dots = [
      (0.14, 0.25, const Color(0xFF4DD0E1), 7.0),
      (0.88, 0.36, const Color(0xFFFF8A80), 8.0),
      (0.06, 0.52, const Color(0xFFB39DDB), 9.0),
      (0.93, 0.62, const Color(0xFF81C784), 8.0),
      (0.10, 0.78, const Color(0xFFFFB74D), 10.0),
      (0.90, 0.82, const Color(0xFFF48FB1), 9.0),
    ];
    for (final (dx, dy, col, r) in dots) {
      canvas.drawCircle(
        Offset(w * dx, h * dy),
        r,
        Paint()..color = col.withValues(alpha: 0.32 * fade),
      );
    }

    _drawStar(
      canvas,
      Offset(w * 0.09, h * 0.38),
      13,
      const Color(0xFFFFCA28).withValues(alpha: 0.45 * fade),
    );
    _drawStar(
      canvas,
      Offset(w * 0.92, h * 0.48),
      12,
      const Color(0xFF7E57C2).withValues(alpha: 0.35 * fade),
    );
  }

  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(c.dx + math.cos(a) * radius, c.dy + math.sin(a) * radius);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DoodleBackdropPainter oldDelegate) =>
      oldDelegate.dark != dark;
}

/// 2-tier Crayon Palette:
/// Top row shows all 5 shades (light -> dark) of the selected color family.
/// Bottom row shows 10 vibrant custom-painted crayons that pop smoothly up.
class CrayonPaletteBar extends StatelessWidget {
  const CrayonPaletteBar({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final Color selected;
  final ValueChanged<Color> onSelect;

  int _activeFamilyIndex() {
    final argb = selected.toARGB32();
    for (var i = 0; i < kidCrayonFamilies.length; i++) {
      final fam = kidCrayonFamilies[i];
      if (fam.main.toARGB32() == argb ||
          fam.shades.any((s) => s.toARGB32() == argb)) {
        return i;
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final activeFamIdx = _activeFamilyIndex();
    final activeFamily = kidCrayonFamilies[activeFamIdx];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 7 Shades Strip for the selected color family
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: activeFamily.shades.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final shade = activeFamily.shades[idx];
              final isSel = shade.toARGB32() == selected.toARGB32();
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(shade);
                },
                child: Center(
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 160),
                    scale: isSel ? 1.16 : 1.0,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: shade,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSel
                              ? const Color(0xFF2B2440)
                              : (shade.toARGB32() == 0xFFFFFFFF
                                    ? const Color(0xFFD0D0D0)
                                    : Colors.white),
                          width: isSel ? 2.6 : 1.6,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),

        // 10 Family Crayons Row (uses Transform.translate — never negative margin!)
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: kidCrayonFamilies.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final family = kidCrayonFamilies[i];
              final active = i == activeFamIdx;
              final displayColor = active ? selected : family.main;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(family.main);
                },
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: active ? 0.0 : 12.0),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  builder: (context, dy, child) => Transform.translate(
                    offset: Offset(0, dy),
                    child: child,
                  ),
                  child: SizedBox(
                    width: 34,
                    height: 68,
                    child: CustomPaint(
                      painter: _CrayonPainter(
                        color: displayColor,
                        selected: active,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CrayonPainter extends CustomPainter {
  const _CrayonPainter({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final isWhite = color.toARGB32() == 0xFFFFFFFF;

    final woodPath = Path()
      ..moveTo(w * 0.5, 2)
      ..lineTo(w * 0.86, 20)
      ..lineTo(w * 0.14, 20)
      ..close();
    canvas.drawPath(woodPath, Paint()..color = const Color(0xFFF3D5B5));

    final tipPath = Path()
      ..moveTo(w * 0.5, 2)
      ..lineTo(w * 0.66, 10)
      ..lineTo(w * 0.34, 10)
      ..close();
    canvas.drawPath(
      tipPath,
      Paint()..color = isWhite ? const Color(0xFFD8D8D8) : color,
    );

    final bodyRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.14, 19, w * 0.72, h - 19),
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
    );
    canvas.drawRRect(bodyRect, Paint()..color = color);

    canvas.drawRect(
      Rect.fromLTWH(w * 0.22, 20, w * 0.16, h - 20),
      Paint()..color = Colors.white.withValues(alpha: isWhite ? 0.0 : 0.28),
    );

    canvas.drawRect(
      Rect.fromLTWH(w * 0.14, 30, w * 0.72, 6),
      Paint()..color = Colors.black.withValues(alpha: isWhite ? 0.14 : 0.18),
    );

    if (isWhite || selected) {
      final outline = Path()
        ..moveTo(w * 0.5, 2)
        ..lineTo(w * 0.86, 20)
        ..lineTo(w * 0.86, h)
        ..lineTo(w * 0.14, h)
        ..lineTo(w * 0.14, 20)
        ..close();
      canvas.drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 2.4 : 1.1
          ..color = selected
              ? const Color(0xFF2B2440)
              : const Color(0xFFCCCCCC),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CrayonPainter old) =>
      old.color != color || old.selected != selected;
}
