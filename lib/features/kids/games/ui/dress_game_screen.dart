import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/motion.dart';
import '../../../profiles/data/profile.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../data/dress_game.dart';
import 'kids_play_frame.dart';

const _wideWidth = 600.0;
const _maxWidth = 840.0;
const _trayHeight = 112.0;

/// Realistic cartoon dress-up toy with Boy / Girl switcher and custom-fitted
/// painted clothes that hug the doll's body naturally.
class DressGameScreen extends ConsumerStatefulWidget {
  const DressGameScreen({super.key});

  @override
  ConsumerState<DressGameScreen> createState() => _DressGameScreenState();
}

class _DressGameScreenState extends ConsumerState<DressGameScreen>
    with SingleTickerProviderStateMixin {
  var _outfit = const DollOutfit();
  late bool _isBoy;
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  @override
  void initState() {
    super.initState();
    final kid = ref.read(profilesProvider)[ProfileId.kid];
    _isBoy = kid?.kidGender == KidGender.boy;
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _tap(DressPiece piece) {
    HapticFeedback.selectionClick();
    setState(() => _outfit = _outfit.toggle(piece));
    if (!reduceMotion(context)) _pop.forward(from: 0);
  }

  void _setGender(bool boy) {
    if (_isBoy == boy) return;
    HapticFeedback.selectionClick();
    setState(() => _isBoy = boy);
    if (!reduceMotion(context)) _pop.forward(from: 0);
  }

  void _reset() {
    HapticFeedback.lightImpact();
    setState(() => _outfit = const DollOutfit());
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final hasAny =
        _outfit.hatId != null ||
        _outfit.shirtId != null ||
        _outfit.shoesId != null ||
        _outfit.colorId != null;

    final genderBar = _GenderToggle(
      isBoy: _isBoy,
      girlLabel: copy.t('بنت', 'Girl'),
      boyLabel: copy.t('ولد', 'Boy'),
      resetLabel: hasAny ? copy.t('تبديل', 'Reset') : null,
      onSelect: _setGender,
      onReset: hasAny ? _reset : null,
    );

    return KidsPlayFrame(
      title: copy.t('البس الدمية', 'Dress up'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _wideWidth;
          final width = constraints.maxWidth > _maxWidth
              ? _maxWidth
              : constraints.maxWidth;
          final board = wide
              ? _WideDress(
                  outfit: _outfit,
                  isBoy: _isBoy,
                  pop: _pop,
                  accent: accent,
                  genderBar: genderBar,
                  labelFor: (piece) => piece.label(copy.isArabic),
                  onTap: _tap,
                )
              : _PhoneDress(
                  outfit: _outfit,
                  isBoy: _isBoy,
                  pop: _pop,
                  accent: accent,
                  genderBar: genderBar,
                  maxHeight: constraints.maxHeight,
                  labelFor: (piece) => piece.label(copy.isArabic),
                  onTap: _tap,
                );
          return Center(
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: board,
            ),
          );
        },
      ),
    );
  }
}

class _GenderToggle extends StatelessWidget {
  const _GenderToggle({
    required this.isBoy,
    required this.girlLabel,
    required this.boyLabel,
    required this.resetLabel,
    required this.onSelect,
    required this.onReset,
  });

  final bool isBoy;
  final String girlLabel;
  final String boyLabel;
  final String? resetLabel;
  final ValueChanged<bool> onSelect;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(99),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14243047),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _GenderPill(
                  emoji: '👧',
                  label: girlLabel,
                  selected: !isBoy,
                  color: const Color(0xFFE45C8A),
                  onTap: () => onSelect(false),
                ),
                const SizedBox(width: 4),
                _GenderPill(
                  emoji: '👦',
                  label: boyLabel,
                  selected: isBoy,
                  color: const Color(0xFF4B8FE8),
                  onTap: () => onSelect(true),
                ),
              ],
            ),
          ),
          if (resetLabel != null && onReset != null) ...[
            const SizedBox(width: 8),
            Pressable(
              onTap: onReset,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14243047),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 16,
                      color: Color(0xFF6B6475),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      resetLabel!,
                      style: const TextStyle(
                        color: Color(0xFF6B6475),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GenderPill extends StatelessWidget {
  const _GenderPill({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF5E5868),
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhoneDress extends StatelessWidget {
  const _PhoneDress({
    required this.outfit,
    required this.isBoy,
    required this.pop,
    required this.accent,
    required this.genderBar,
    required this.maxHeight,
    required this.labelFor,
    required this.onTap,
  });

  final DollOutfit outfit;
  final bool isBoy;
  final Animation<double> pop;
  final Color accent;
  final Widget genderBar;
  final double maxHeight;
  final String Function(DressPiece piece) labelFor;
  final ValueChanged<DressPiece> onTap;

  @override
  Widget build(BuildContext context) {
    final tray = maxHeight >= 480 ? _trayHeight : 88.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 6),
      child: Column(
        children: [
          genderBar,
          Expanded(
            child: _DollStage(outfit: outfit, isBoy: isBoy, pop: pop),
          ),
          // Docked Wardrobe Tray
          Container(
            height: tray + 12,
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18243047),
                  blurRadius: 20,
                  offset: Offset(0, -6),
                ),
              ],
            ),
            child: ListView.separated(
              primary: false,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              itemCount: dressCatalog.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final piece = dressCatalog[index];
                return _PieceButton(
                  piece: piece,
                  width: 96,
                  height: tray - 8,
                  wearing: outfit.wearing(piece.id),
                  accent: accent,
                  label: labelFor(piece),
                  onTap: () => onTap(piece),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WideDress extends StatelessWidget {
  const _WideDress({
    required this.outfit,
    required this.isBoy,
    required this.pop,
    required this.accent,
    required this.genderBar,
    required this.labelFor,
    required this.onTap,
  });

  final DollOutfit outfit;
  final bool isBoy;
  final Animation<double> pop;
  final Color accent;
  final Widget genderBar;
  final String Function(DressPiece piece) labelFor;
  final ValueChanged<DressPiece> onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        children: [
          genderBar,
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _DollStage(outfit: outfit, isBoy: isBoy, pop: pop),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 300,
                  child: KidsStage(
                    padding: const EdgeInsets.all(12),
                    child: GridView.builder(
                      primary: false,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.9,
                          ),
                      itemCount: dressCatalog.length,
                      itemBuilder: (context, index) {
                        final piece = dressCatalog[index];
                        return _PieceButton(
                          piece: piece,
                          width: 92,
                          height: 92,
                          wearing: outfit.wearing(piece.id),
                          accent: accent,
                          label: labelFor(piece),
                          onTap: () => onTap(piece),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DollStage extends StatelessWidget {
  const _DollStage({
    required this.outfit,
    required this.isBoy,
    required this.pop,
  });

  final DollOutfit outfit;
  final bool isBoy;
  final Animation<double> pop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final w = constraints.maxWidth;
        final dollH = math.min(h * 0.9, w * 1.18).clamp(180.0, 400.0);
        final dollW = dollH * 0.78;
        return Center(
          child: AnimatedBuilder(
            animation: pop,
            builder: (context, child) {
              final s = 1.0 + math.sin(pop.value * math.pi) * 0.06;
              return Transform.scale(scale: s, child: child);
            },
            child: SizedBox(
              width: dollW,
              height: dollH,
              child: CustomPaint(
                painter: _RealisticDollPainter(outfit: outfit, isBoy: isBoy),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Handcrafted cute cartoon doll (Boy or Girl) with real fitted clothes painted
/// directly onto the body anatomy.
class _RealisticDollPainter extends CustomPainter {
  const _RealisticDollPainter({required this.outfit, required this.isBoy});

  final DollOutfit outfit;
  final bool isBoy;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    final skin = const Color(0xFFFFD6BA);
    final skinShade = const Color(0xFFF0B896);
    final hair = isBoy ? const Color(0xFF4E342E) : const Color(0xFF5D3A29);
    final hairLight = const Color(0xFF795548);

    final colorArg = outfit.worn(DressSlot.color)?.argb;
    final primaryColor = colorArg != null
        ? Color(colorArg)
        : (isBoy ? const Color(0xFF4B8FE8) : const Color(0xFFF06292));
    final primaryDark =
        Color.lerp(primaryColor, const Color(0xFF1A1025), 0.24) ?? primaryColor;
    final primaryLight =
        Color.lerp(primaryColor, Colors.white, 0.35) ?? primaryColor;

    // 1. Cozy studio floor rug + soft shadow
    final footY = h * 0.89;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, footY + h * 0.03),
        width: w * 0.76,
        height: h * 0.11,
      ),
      Paint()
        ..color = primaryColor.withValues(alpha: 0.14),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, footY + h * 0.015),
        width: w * 0.44,
        height: h * 0.045,
      ),
      Paint()..color = const Color(0x26243047),
    );

    // 2. Back hair (for Girl — flowing behind head/shoulders)
    final headCy = h * 0.31;
    final headR = w * 0.235;
    if (!isBoy) {
      // Cute side pigtails/buns
      for (final side in const [-1.0, 1.0]) {
        final bunC = Offset(cx + side * headR * 1.04, headCy - headR * 0.18);
        canvas.drawCircle(bunC, headR * 0.42, Paint()..color = hair);
        canvas.drawCircle(
          bunC + Offset(-side * 2, -3),
          headR * 0.22,
          Paint()..color = hairLight.withValues(alpha: 0.45),
        );
        // Hair tie ribbon matching primary color
        canvas.drawCircle(
          Offset(cx + side * headR * 0.86, headCy - headR * 0.2),
          headR * 0.14,
          Paint()..color = primaryColor,
        );
      }
      // Flowing back hair volume
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, headCy + headR * 0.32),
            width: headR * 2.18,
            height: headR * 1.55,
          ),
          Radius.circular(headR * 0.75),
        ),
        Paint()..color = hair,
      );
    }

    // 3. Legs & Feet
    final legTop = h * 0.68;
    final legBot = footY;
    final legW = w * 0.125;
    for (final side in const [-1.0, 1.0]) {
      final lx = cx + side * w * 0.11;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(lx - legW / 2, legTop, lx + legW / 2, legBot),
          Radius.circular(legW * 0.48),
        ),
        Paint()..color = skin,
      );
      // Soft knee shading
      canvas.drawCircle(
        Offset(lx, (legTop + legBot) * 0.52),
        legW * 0.28,
        Paint()..color = skinShade.withValues(alpha: 0.35),
      );
    }

    // 4. Connected Arms (angled gently outward, connected to shoulders!)
    final shoulderY = h * 0.49;
    final armW = w * 0.105;
    final armLen = h * 0.21;
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(cx + side * w * 0.19, shoulderY);
      canvas.rotate(side * -0.26);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-armW / 2, 0, armW, armLen),
          Radius.circular(armW * 0.5),
        ),
        Paint()..color = skin,
      );
      // Cute hand palm
      canvas.drawCircle(
        Offset(0, armLen),
        armW * 0.54,
        Paint()..color = skin,
      );
      canvas.restore();
    }

    // 5. Base Torso & Default Modest Outfit (or Selected Fitted Outfit)
    final torsoRect = Rect.fromCenter(
      center: Offset(cx, h * 0.59),
      width: w * 0.38,
      height: h * 0.25,
    );
    // Cute base shorts/pants so legs look naturally dressed
    final pantsColor = isBoy
        ? const Color(0xFF395B8A)
        : Color.lerp(primaryDark, const Color(0xFF3A2D4A), 0.25)!;
    if (outfit.shirtId != 'shirt-dress') {
      final pantsTop = h * 0.65;
      final pantsH = outfit.shirtId == 'shirt-hoodie' ? h * 0.17 : h * 0.11;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - w * 0.195, pantsTop, w * 0.39, h * 0.065),
          const Radius.circular(10),
        ),
        Paint()..color = pantsColor,
      );
      for (final side in const [-1.0, 1.0]) {
        final lx = cx + side * w * 0.11;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              lx - legW * 0.64,
              pantsTop + h * 0.02,
              legW * 1.28,
              pantsH,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = pantsColor,
        );
      }
    }

    // Draw fitted outfit top/dress!
    _paintOutfit(
      canvas,
      size,
      torsoRect,
      primaryColor,
      primaryDark,
      primaryLight,
      shoulderY,
      armW,
    );

    // 6. Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.455),
          width: w * 0.12,
          height: h * 0.07,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = skinShade,
    );

    // 7. Ears
    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(cx + side * headR * 0.96, headCy + headR * 0.08),
        headR * 0.18,
        Paint()..color = skin,
      );
      canvas.drawCircle(
        Offset(cx + side * headR * 0.96, headCy + headR * 0.08),
        headR * 0.09,
        Paint()..color = skinShade.withValues(alpha: 0.5),
      );
    }

    // 8. Head & Expressive Cartoon Face
    canvas.drawCircle(
      Offset(cx, headCy),
      headR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.3),
          radius: 0.95,
          colors: [const Color(0xFFFFE4D0), skin, skinShade],
          stops: const [0, 0.72, 1],
        ).createShader(Rect.fromCircle(center: Offset(cx, headCy), radius: headR)),
    );

    // Front Hair (distinct Boy vs Girl)
    if (isBoy) {
      final boyHair = Path()
        ..moveTo(cx - headR * 0.98, headCy - headR * 0.05)
        ..quadraticBezierTo(
          cx - headR * 1.04,
          headCy - headR * 1.15,
          cx,
          headCy - headR * 1.06,
        )
        ..quadraticBezierTo(
          cx + headR * 1.04,
          headCy - headR * 1.15,
          cx + headR * 0.98,
          headCy - headR * 0.05,
        )
        ..quadraticBezierTo(
          cx + headR * 0.72,
          headCy - headR * 0.56,
          cx + headR * 0.34,
          headCy - headR * 0.42,
        )
        ..quadraticBezierTo(
          cx + headR * 0.08,
          headCy - headR * 0.72,
          cx - headR * 0.28,
          headCy - headR * 0.42,
        )
        ..quadraticBezierTo(
          cx - headR * 0.7,
          headCy - headR * 0.62,
          cx - headR * 0.98,
          headCy - headR * 0.05,
        )
        ..close();
      canvas.drawPath(boyHair, Paint()..color = hair);
    } else {
      final girlBangs = Path()
        ..moveTo(cx - headR * 1.01, headCy - headR * 0.02)
        ..quadraticBezierTo(
          cx - headR * 1.04,
          headCy - headR * 1.16,
          cx,
          headCy - headR * 1.08,
        )
        ..quadraticBezierTo(
          cx + headR * 1.04,
          headCy - headR * 1.16,
          cx + headR * 1.01,
          headCy - headR * 0.02,
        )
        ..quadraticBezierTo(
          cx + headR * 0.55,
          headCy - headR * 0.45,
          cx,
          headCy - headR * 0.56,
        )
        ..quadraticBezierTo(
          cx - headR * 0.55,
          headCy - headR * 0.45,
          cx - headR * 1.01,
          headCy - headR * 0.02,
        )
        ..close();
      canvas.drawPath(girlBangs, Paint()..color = hair);
    }

    // Rosy cheeks
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + side * headR * 0.48, headCy + headR * 0.22),
          width: headR * 0.28,
          height: headR * 0.16,
        ),
        Paint()..color = const Color(0x55FF7AA2),
      );
    }

    // Glossy cartoon eyes with sparkles
    for (final side in const [-1.0, 1.0]) {
      final ex = cx + side * headR * 0.34;
      final ey = headCy + headR * 0.05;
      canvas.drawCircle(
        Offset(ex, ey),
        headR * 0.125,
        Paint()..color = const Color(0xFF2B2338),
      );
      canvas.drawCircle(
        Offset(ex - headR * 0.04, ey - headR * 0.04),
        headR * 0.045,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(ex + headR * 0.035, ey + headR * 0.04),
        headR * 0.022,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
      // Eyelashes for girl / cute eyebrows for boy
      if (!isBoy) {
        canvas.drawLine(
          Offset(ex + side * headR * 0.1, ey - headR * 0.08),
          Offset(ex + side * headR * 0.18, ey - headR * 0.15),
          Paint()
            ..color = const Color(0xFF2B2338)
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawLine(
          Offset(ex - headR * 0.1, ey - headR * 0.21),
          Offset(ex + headR * 0.1, ey - headR * 0.22),
          Paint()
            ..color = hair
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Happy smile
    final smile = Path()
      ..moveTo(cx - headR * 0.24, headCy + headR * 0.32)
      ..quadraticBezierTo(
        cx,
        headCy + headR * 0.54,
        cx + headR * 0.24,
        headCy + headR * 0.32,
      );
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFFD95B7A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // 9. Fitted Shoes on BOTH feet!
    _paintShoes(canvas, size, cx, legBot, legW, primaryColor, primaryDark);

    // 10. Fitted Hat / Headwear on top of the head!
    _paintHat(canvas, cx, headCy, headR, primaryColor, primaryDark);
  }

  void _paintOutfit(
    Canvas canvas,
    Size size,
    Rect torso,
    Color c,
    Color cDark,
    Color cLight,
    double shoulderY,
    double armW,
  ) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final id = outfit.shirtId;

    void sleeves(Color sleeveColor, {double len = 0.095}) {
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(cx + side * w * 0.185, shoulderY - 2);
        canvas.rotate(side * -0.26);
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

    if (id == 'shirt-dress') {
      sleeves(cLight, len: 0.085);
      // Flared A-line princess dress
      final dress = Path()
        ..moveTo(torso.left + 4, torso.top)
        ..lineTo(torso.right - 4, torso.top)
        ..lineTo(cx + w * 0.31, h * 0.79)
        ..quadraticBezierTo(cx, h * 0.83, cx - w * 0.31, h * 0.79)
        ..close();
      canvas.drawPath(
        dress,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cLight, c, cDark],
          ).createShader(Rect.fromLTWH(cx - w * 0.31, torso.top, w * 0.62, h * 0.36)),
      );
      // Waist ribbon sash
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, h * 0.61),
            width: w * 0.38,
            height: 9,
          ),
          const Radius.circular(5),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.88),
      );
      // Cute pleated skirt lines
      final pleat = Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..strokeWidth = 2;
      for (final dx in const [-0.14, 0.0, 0.14]) {
        canvas.drawLine(
          Offset(cx + w * dx * 0.7, h * 0.63),
          Offset(cx + w * dx * 1.3, h * 0.79),
          pleat,
        );
      }
      return;
    }

    if (id == 'shirt-hoodie') {
      sleeves(c, len: 0.17);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          torso.inflate(3),
          const Radius.circular(18),
        ),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cLight, c],
          ).createShader(torso),
      );
      // Front kangaroo pocket
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, torso.bottom - 14),
            width: torso.width * 0.62,
            height: 18,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = cDark.withValues(alpha: 0.32),
      );
      // Hood drawstrings
      final stringP = Paint()
        ..color = Colors.white
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(cx - 7, torso.top + 4),
        Offset(cx - 7, torso.top + 22),
        stringP,
      );
      canvas.drawLine(
        Offset(cx + 7, torso.top + 4),
        Offset(cx + 7, torso.top + 22),
        stringP,
      );
      return;
    }

    if (id == 'shirt-blouse') {
      sleeves(c, len: 0.13);
      canvas.drawRRect(
        RRect.fromRectAndRadius(torso, const Radius.circular(18)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cLight, c],
          ).createShader(torso),
      );
      // Cute white Peter-Pan collar
      for (final side in const [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx + side * 12, torso.top + 6),
            width: 22,
            height: 11,
          ),
          Paint()..color = Colors.white,
        );
      }
      // Buttons down the front
      for (var i = 0; i < 3; i++) {
        canvas.drawCircle(
          Offset(cx, torso.top + 20 + i * 14.0),
          3.2,
          Paint()..color = Colors.white,
        );
      }
      return;
    }

    // Default or 'shirt-tee': fitted crew-neck T-shirt
    sleeves(c, len: 0.095);
    canvas.drawRRect(
      RRect.fromRectAndRadius(torso, const Radius.circular(18)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cLight, c],
        ).createShader(torso),
    );
    // Crew-neck collar trim
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, torso.top + 2), width: 28, height: 14),
      0,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Cute chest emblem when wearing T-shirt
    if (id == 'shirt-tee') {
      canvas.drawCircle(
        Offset(cx, torso.center.dy - 2),
        11,
        Paint()..color = Colors.white.withValues(alpha: 0.88),
      );
      canvas.drawCircle(
        Offset(cx, torso.center.dy - 2),
        6,
        Paint()..color = const Color(0xFFFFCA28),
      );
    }
  }

  void _paintShoes(
    Canvas canvas,
    Size size,
    double cx,
    double legBot,
    double legW,
    Color c,
    Color cDark,
  ) {
    final id = outfit.shoesId;
    final w = size.width;
    for (final side in const [-1.0, 1.0]) {
      final fx = cx + side * w * 0.11;
      if (id == null) {
        // Cozy white socks when barefoot
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx + side * 3, legBot - 2),
              width: legW * 1.25,
              height: 14,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = Colors.white,
        );
        continue;
      }

      if (id == 'shoes-boot') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(
              fx - legW * 0.65,
              legBot - 28,
              fx + legW * 0.65,
              legBot + 4,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFF794A2A),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx + side * 4, legBot + 1),
              width: legW * 1.5,
              height: 13,
            ),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFF5D361C),
        );
      } else if (id == 'shoes-sneaker') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx + side * 4, legBot - 1),
              width: legW * 1.55,
              height: 16,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = c,
        );
        // White rubber sole
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx + side * 4, legBot + 5),
              width: legW * 1.6,
              height: 5,
            ),
            const Radius.circular(4),
          ),
          Paint()..color = Colors.white,
        );
      } else if (id == 'shoes-sandal') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx + side * 3, legBot + 4),
              width: legW * 1.45,
              height: 7,
            ),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFD99A5B),
        );
        canvas.drawLine(
          Offset(fx - legW * 0.45, legBot - 2),
          Offset(fx + legW * 0.55, legBot - 2),
          Paint()
            ..color = c
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      } else {
        // Party Mary-Jane / princess shoe ('shoes-heel')
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx + side * 4, legBot),
              width: legW * 1.5,
              height: 15,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = cDark,
        );
        canvas.drawCircle(
          Offset(fx + side * 6, legBot - 3),
          3.2,
          Paint()..color = const Color(0xFFFFD54F),
        );
      }
    }
  }

  void _paintHat(
    Canvas canvas,
    double cx,
    double headCy,
    double headR,
    Color c,
    Color cDark,
  ) {
    final id = outfit.hatId;
    if (id == null) return;
    final topY = headCy - headR * 0.96;

    if (id == 'hat-crown') {
      final crown = Path()
        ..moveTo(cx - headR * 0.55, topY + 6)
        ..lineTo(cx - headR * 0.65, topY - headR * 0.48)
        ..lineTo(cx - headR * 0.25, topY - headR * 0.16)
        ..lineTo(cx, topY - headR * 0.62)
        ..lineTo(cx + headR * 0.25, topY - headR * 0.16)
        ..lineTo(cx + headR * 0.65, topY - headR * 0.48)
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
      // Jewels
      canvas.drawCircle(
        Offset(cx, topY - headR * 0.14),
        4.5,
        Paint()..color = const Color(0xFFE91E63),
      );
      canvas.drawCircle(
        Offset(cx - headR * 0.34, topY - headR * 0.08),
        3.5,
        Paint()..color = const Color(0xFF00BCD4),
      );
      canvas.drawCircle(
        Offset(cx + headR * 0.34, topY - headR * 0.08),
        3.5,
        Paint()..color = const Color(0xFF4CAF50),
      );
      return;
    }

    if (id == 'hat-bow') {
      for (final side in const [-1.0, 1.0]) {
        final wing = Path()
          ..moveTo(cx, topY + 2)
          ..quadraticBezierTo(
            cx + side * headR * 0.68,
            topY - headR * 0.45,
            cx + side * headR * 0.56,
            topY + headR * 0.12,
          )
          ..close();
        canvas.drawPath(wing, Paint()..color = const Color(0xFFE91E63));
      }
      canvas.drawCircle(
        Offset(cx, topY + 1),
        headR * 0.16,
        Paint()..color = const Color(0xFFC2185B),
      );
      return;
    }

    if (id == 'hat-cap') {
      // Baseball cap dome + curved visor
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, topY + headR * 0.16),
          width: headR * 1.92,
          height: headR * 1.15,
        ),
        math.pi,
        math.pi,
        true,
        Paint()..color = c,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + headR * 0.38, topY + headR * 0.16),
          width: headR * 1.35,
          height: headR * 0.28,
        ),
        Paint()..color = cDark,
      );
      canvas.drawCircle(
        Offset(cx, topY - headR * 0.42),
        4,
        Paint()..color = Colors.white,
      );
      return;
    }

    // 'hat-top': Dapper velvet top hat
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, topY - headR * 0.34),
          width: headR * 1.12,
          height: headR * 0.85,
        ),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF2D2738),
    );
    // Satin band
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, topY - headR * 0.04),
        width: headR * 1.12,
        height: 11,
      ),
      Paint()..color = c,
    );
    // Brim
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, topY + 6),
          width: headR * 1.72,
          height: 12,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF221D2B),
    );
  }

  @override
  bool shouldRepaint(covariant _RealisticDollPainter old) =>
      old.outfit.hatId != outfit.hatId ||
      old.outfit.shirtId != outfit.shirtId ||
      old.outfit.shoesId != outfit.shoesId ||
      old.outfit.colorId != outfit.colorId ||
      old.isBoy != isBoy;
}

class _PieceButton extends StatelessWidget {
  const _PieceButton({
    required this.piece,
    required this.width,
    required this.height,
    required this.wearing,
    required this.accent,
    required this.label,
    required this.onTap,
  });

  final DressPiece piece;
  final double width;
  final double height;
  final bool wearing;
  final Color accent;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final argb = piece.argb;
    return Semantics(
      button: true,
      selected: wearing,
      label: label,
      child: Pressable(
        key: ValueKey('dress-${piece.id}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 180),
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: wearing
                ? accent.withValues(alpha: 0.14)
                : const Color(0xFFFAF7F2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: wearing ? accent : const Color(0xFFE8E2D9),
              width: wearing ? 2.5 : 1.5,
            ),
            boxShadow: wearing
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.25),
                      blurRadius: 0,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (argb != null)
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(argb),
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: Color(argb).withValues(alpha: 0.4),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                )
              else
                EmojiIcon(piece.emoji, size: 34),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: wearing ? accent : const Color(0xFF243047),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
