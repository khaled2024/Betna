import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/motion.dart';

/// Distinct visual atmosphere for each kids game so every game feels like
/// its own crafted App-Store world instead of sharing one plain background.
enum GameWorld {
  sky,
  safari,
  candy,
  orchard,
  ocean,
  arcade,
  meadow,
  lab,
  crescent,
  royal,
  boutique,
}

extension GameWorldStyle on GameWorld {
  List<Color> gradient(bool dark) {
    if (dark) {
      return switch (this) {
        GameWorld.sky => const [Color(0xFF12101B), Color(0xFF181526), Color(0xFF131D22)],
        GameWorld.safari => const [Color(0xFF1E1612), Color(0xFF2B1E16), Color(0xFF1A1713)],
        GameWorld.candy => const [Color(0xFF1E1324), Color(0xFF281833), Color(0xFF1B162B)],
        GameWorld.orchard => const [Color(0xFF141E17), Color(0xFF1B291F), Color(0xFF131A16)],
        GameWorld.ocean => const [Color(0xFF0C1A2B), Color(0xFF102840), Color(0xFF0B1C2E)],
        GameWorld.arcade => const [Color(0xFF141026), Color(0xFF20183E), Color(0xFF12162E)],
        GameWorld.meadow => const [Color(0xFF121F16), Color(0xFF1A2D1E), Color(0xFF132018)],
        GameWorld.lab => const [Color(0xFF111924), Color(0xFF192434), Color(0xFF121A26)],
        GameWorld.crescent => const [Color(0xFF0F1B29), Color(0xFF15293A), Color(0xFF11202E)],
        GameWorld.royal => const [Color(0xFF1E1428), Color(0xFF2B1C38), Color(0xFF181422)],
        GameWorld.boutique => const [Color(0xFF221424), Color(0xFF2B1A2D), Color(0xFF1A1422)],
      };
    }
    return switch (this) {
      GameWorld.sky => const [Color(0xFFE4F4FF), Color(0xFFF3FAFF), Color(0xFFEAF6EE)],
      GameWorld.safari => const [Color(0xFFFFF3DC), Color(0xFFFFF8EB), Color(0xFFF6E7CC)],
      GameWorld.candy => const [Color(0xFFFFECF5), Color(0xFFF8F0FF), Color(0xFFEAF6FF)],
      GameWorld.orchard => const [Color(0xFFFFF6E4), Color(0xFFF4FBE9), Color(0xFFE1F5E0)],
      GameWorld.ocean => const [Color(0xFFD6F2FF), Color(0xFFE9FAFF), Color(0xFFCDEEF8)],
      GameWorld.arcade => const [Color(0xFFECE6FF), Color(0xFFF5F1FF), Color(0xFFE4F0FF)],
      GameWorld.meadow => const [Color(0xFFDFF4FF), Color(0xFFF2FCEB), Color(0xFFD7F2D4)],
      GameWorld.lab => const [Color(0xFFEAF3FF), Color(0xFFF5F9FF), Color(0xFFE5F4F2)],
      GameWorld.crescent => const [Color(0xFFE4F5F4), Color(0xFFF6FAF8), Color(0xFFFFF6E3)],
      GameWorld.royal => const [Color(0xFFF4ECFF), Color(0xFFFFF5EB), Color(0xFFFCE9F2)],
      GameWorld.boutique => const [Color(0xFFFFEDF4), Color(0xFFFBF3FF), Color(0xFFFFF6EC)],
    };
  }

  Color accentTint(bool dark) => switch (this) {
    GameWorld.sky => const Color(0xFF42A5F5),
    GameWorld.safari => const Color(0xFFE68A2E),
    GameWorld.candy => const Color(0xFFEC5B8E),
    GameWorld.orchard => const Color(0xFF43A047),
    GameWorld.ocean => const Color(0xFF0EA5E9),
    GameWorld.arcade => const Color(0xFF7C3AED),
    GameWorld.meadow => const Color(0xFF2E9E5B),
    GameWorld.lab => const Color(0xFF2563EB),
    GameWorld.crescent => const Color(0xFF0D9488),
    GameWorld.royal => const Color(0xFFD97706),
    GameWorld.boutique => const Color(0xFFE45C8A),
  };
}

/// Fast GPU-friendly themed world backdrop (uses RadialGradient, zero slow blur passes).
class GameWorldBackdrop extends StatelessWidget {
  const GameWorldBackdrop({
    super.key,
    required this.world,
    required this.dark,
  });

  final GameWorld world;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _GameWorldBackdropPainter(world: world, dark: dark),
      ),
    );
  }
}

class _GameWorldBackdropPainter extends CustomPainter {
  const _GameWorldBackdropPainter({required this.world, required this.dark});

  final GameWorld world;
  final bool dark;

  void _glowOrb(Canvas canvas, Offset c, double r, Color color, double alpha) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tint = world.accentTint(dark);

    // Ambient corner radial glow
    _glowOrb(canvas, Offset(w * 0.88, h * 0.08), 120, tint, dark ? 0.24 : 0.22);
    _glowOrb(
      canvas,
      Offset(w * 0.10, h * 0.78),
      130,
      Color.lerp(tint, const Color(0xFFFFB703), 0.45)!,
      dark ? 0.16 : 0.15,
    );

    if (world == GameWorld.ocean) {
      // Soft underwater bubbles & rolling ocean waves
      final bubbleStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = (dark ? Colors.white : const Color(0xFF0EA5E9))
            .withValues(alpha: dark ? 0.16 : 0.22);
      for (final b in const [
        (0.14, 0.22, 16.0),
        (0.84, 0.26, 20.0),
        (0.22, 0.54, 10.0),
        (0.88, 0.60, 13.0),
        (0.12, 0.76, 12.0),
      ]) {
        canvas.drawCircle(Offset(w * b.$1, h * b.$2), b.$3, bubbleStroke);
      }
      final wave = Path()
        ..moveTo(0, h)
        ..lineTo(0, h * 0.88)
        ..quadraticBezierTo(w * 0.25, h * 0.83, w * 0.50, h * 0.88)
        ..quadraticBezierTo(w * 0.75, h * 0.93, w, h * 0.87)
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        wave,
        Paint()..color = const Color(0xFF0EA5E9).withValues(alpha: dark ? 0.14 : 0.12),
      );
      return;
    }

    if (world == GameWorld.safari) {
      // Warm savanna dunes at bottom
      final dune = Path()
        ..moveTo(0, h)
        ..lineTo(0, h * 0.88)
        ..quadraticBezierTo(w * 0.35, h * 0.81, w * 0.70, h * 0.89)
        ..quadraticBezierTo(w * 0.88, h * 0.93, w, h * 0.86)
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        dune,
        Paint()..color = const Color(0xFFE09F3E).withValues(alpha: dark ? 0.14 : 0.16),
      );
      return;
    }

    if (world == GameWorld.candy || world == GameWorld.boutique) {
      // Soft floating pastel bokeh confetti dots
      const dots = [
        (0.12, 0.18, 14.0, Color(0xFFFF7EB3)),
        (0.86, 0.22, 18.0, Color(0xFFA78BFA)),
        (0.18, 0.64, 12.0, Color(0xFFFBBF24)),
        (0.84, 0.72, 16.0, Color(0xFF60A5FA)),
        (0.50, 0.12, 10.0, Color(0xFF34D399)),
      ];
      for (final d in dots) {
        canvas.drawCircle(
          Offset(w * d.$1, h * d.$2),
          d.$3,
          Paint()..color = d.$4.withValues(alpha: dark ? 0.14 : 0.18),
        );
      }
      return;
    }

    if (world == GameWorld.arcade || world == GameWorld.lab) {
      // Subtle geometric dot matrix grid
      final dotP = Paint()
        ..color = tint.withValues(alpha: dark ? 0.14 : 0.10);
      const step = 36.0;
      for (var y = 60.0; y < h - 40; y += step) {
        for (var x = 24.0; x < w - 20; x += step) {
          canvas.drawCircle(Offset(x, y), 1.6, dotP);
        }
      }
      return;
    }

    if (world == GameWorld.crescent || world == GameWorld.royal) {
      // Gentle geometric stars
      final starP = Paint()
        ..color = const Color(0xFFE5B53B).withValues(alpha: dark ? 0.24 : 0.28);
      for (final p in const [
        Offset(0.14, 0.16),
        Offset(0.84, 0.18),
        Offset(0.20, 0.42),
        Offset(0.86, 0.56),
        Offset(0.12, 0.72),
      ]) {
        canvas.drawCircle(Offset(w * p.dx, h * p.dy), 3.2, starP);
      }
      return;
    }

    // Meadow / Orchard / Sky rolling sunlit hills
    final hill1 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.88)
      ..quadraticBezierTo(w * 0.30, h * 0.82, w * 0.65, h * 0.90)
      ..quadraticBezierTo(w * 0.86, h * 0.94, w, h * 0.86)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hill1,
      Paint()..color = const Color(0xFF4CAF50).withValues(alpha: dark ? 0.14 : 0.16),
    );
    final hill2 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.93)
      ..quadraticBezierTo(w * 0.52, h * 0.87, w, h * 0.94)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hill2,
      Paint()..color = const Color(0xFF2E7D32).withValues(alpha: dark ? 0.16 : 0.15),
    );
  }

  @override
  bool shouldRepaint(covariant _GameWorldBackdropPainter old) =>
      old.world != world || old.dark != dark;
}

/// Visual state for a tactile 3D arcade tile.
enum ArcadeTileState { idle, correct, wrong, selected }

/// Professional 3D glossy game button with physical bottom lip, top highlight,
/// automatic shake on wrong tap, and emerald/gold glow on right tap.
class ArcadeTile3D extends StatefulWidget {
  const ArcadeTile3D({
    super.key,
    required this.child,
    required this.onTap,
    this.accent = const Color(0xFF4B8FE8),
    this.state = ArcadeTileState.idle,
    this.radius = 26,
    this.padding = const EdgeInsets.all(10),
    this.tintSurface,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color accent;
  final ArcadeTileState state;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? tintSurface;

  @override
  State<ArcadeTile3D> createState() => _ArcadeTile3DState();
}

class _ArcadeTile3DState extends State<ArcadeTile3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );

  @override
  void didUpdateWidget(covariant ArcadeTile3D old) {
    super.didUpdateWidget(old);
    if (widget.state == ArcadeTileState.wrong &&
        old.state != ArcadeTileState.wrong &&
        !reduceMotion(context)) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final isCorrect = widget.state == ArcadeTileState.correct;
    final isWrong = widget.state == ArcadeTileState.wrong;
    final isSelected = widget.state == ArcadeTileState.selected;

    final activeColor = isCorrect
        ? const Color(0xFF22C55E)
        : isWrong
        ? const Color(0xFFEF4444)
        : widget.accent;

    final baseSurface = widget.tintSurface ??
        (dark ? const Color(0xFF252034) : Colors.white);
    final topColor = isCorrect
        ? (dark ? const Color(0xFF1D3A29) : const Color(0xFFECFDF5))
        : isWrong
        ? (dark ? const Color(0xFF3A1E24) : const Color(0xFFFEF2F2))
        : isSelected
        ? Color.lerp(baseSurface, activeColor, dark ? 0.25 : 0.14)!
        : Color.lerp(baseSurface, Colors.white, dark ? 0.06 : 0.45)!;
    final botColor = isCorrect
        ? (dark ? const Color(0xFF172E21) : const Color(0xFFD1FAE5))
        : isWrong
        ? (dark ? const Color(0xFF2D161B) : const Color(0xFFFEE2E2))
        : Color.lerp(baseSurface, activeColor, dark ? 0.12 : 0.07)!;

    final borderCol = isCorrect || isWrong || isSelected
        ? activeColor
        : (dark
              ? activeColor.withValues(alpha: 0.34)
              : activeColor.withValues(alpha: 0.28));
    final lipCol = Color.lerp(
      borderCol,
      dark ? Colors.black : const Color(0xFF2B213A),
      dark ? 0.55 : 0.22,
    )!;

    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final dx = math.sin(_shake.value * math.pi * 4) * 7 * (1 - _shake.value);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Pressable(
        onTap: widget.onTap,
        scale: 0.94,
        child: AnimatedContainer(
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 180),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topColor, botColor],
            ),
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(
              color: borderCol,
              width: isCorrect || isWrong || isSelected ? 2.8 : 2.0,
            ),
            boxShadow: [
              // Crisp physical 3D toy bottom edge
              BoxShadow(
                color: lipCol.withValues(alpha: dark ? 0.65 : 0.35),
                blurRadius: 0,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: (isCorrect || isWrong ? activeColor : const Color(0xFF241A38))
                    .withValues(alpha: isCorrect || isWrong ? 0.28 : 0.12),
                blurRadius: isCorrect || isWrong ? 18 : 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}

/// Modern floating frosted prompt banner with icon badge (Light & Dark aware).
class ArcadePromptPill extends StatelessWidget {
  const ArcadePromptPill({
    super.key,
    required this.text,
    this.emoji,
    this.accent = const Color(0xFF4B8FE8),
  });

  final String text;
  final String? emoji;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: dark
              ? const Color(0xDD241F32)
              : Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: accent.withValues(alpha: dark ? 0.38 : 0.25),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.26 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(
                text,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: appFont,
                  color: inkOf(context),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact streak / combo flame pill shown in arcade HUD when streak >= 2.
class ArcadeStreakBadge extends StatelessWidget {
  const ArcadeStreakBadge({super.key, required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    if (streak < 2) return const SizedBox.shrink();
    return AnimatedScale(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      scale: 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF9800), Color(0xFFFF5722)],
          ),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF5722).withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 3),
            Text(
              '×$streak',
              style: const TextStyle(
                fontFamily: appFont,
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
