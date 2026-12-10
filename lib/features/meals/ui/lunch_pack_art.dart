import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Four corners of the lunch box. Start/end follow the current text direction.
enum LunchCorner {
  veg,
  fruit,
  protein,
  carb;

  bool get isTop => this == veg || this == fruit;
  bool get isStart => this == veg || this == protein;

  String label(bool arabic) => switch (this) {
    veg => arabic ? 'خضار' : 'Veg',
    fruit => arabic ? 'فاكهة' : 'Fruit',
    protein => arabic ? 'بروتين' : 'Protein',
    carb => arabic ? 'نشويات' : 'Carbs',
  };

  Color well(bool dark) {
    final light = switch (this) {
      veg => const Color(0xFFE3F6EA),
      fruit => const Color(0xFFFFE4EC),
      protein => const Color(0xFFFFF4D4),
      carb => const Color(0xFFFFE8D4),
    };
    if (!dark) return light;
    return Color.alphaBlend(
      light.withValues(alpha: 0.18),
      const Color(0xFF2C2622),
    );
  }

  Color ink(bool dark) {
    final light = switch (this) {
      veg => const Color(0xFF1E7F52),
      fruit => const Color(0xFFC93D6B),
      protein => const Color(0xFF9A6E00),
      carb => const Color(0xFFC2532A),
    };
    if (!dark) return light;
    return Color.lerp(light, Colors.white, 0.38) ?? light;
  }

  List<PackFood> get foods => [
    for (final food in PackFood.values)
      if (food.corner == this && !food.isExtra) food,
  ];

  List<PackFood> get extras => [
    for (final food in PackFood.values)
      if (food.corner == this && food.isExtra) food,
  ];
}

const packSectionCap = 4;

enum PackFood {
  carrot,
  cucumber,
  tomato,
  apple,
  grapes,
  banana,
  cheese,
  egg,
  chicken,
  bread,
  pasta,
  rice,
  pepper,
  broccoli,
  corn,
  lettuce,
  strawberry,
  orange,
  watermelon,
  mango,
  yogurt,
  tuna,
  labneh,
  meatball,
  potato,
  cracker,
  oats,
  pita,
  cherry,
  arugula,
  tangerine,
  guava,
  pear,
  dates,
  omelette,
  cottage,
  triangle,
  cheddar,
  pane,
  luncheon,
  sausage,
  foul,
  falafel,
  peanut,
  nuts,
  baladi,
  fino,
  toast,
  pastry,
  croissant,
  qurs,
  manakish,
  rusk,
  kahk;

  LunchCorner get corner => switch (this) {
    carrot ||
    cucumber ||
    tomato ||
    pepper ||
    broccoli ||
    corn ||
    lettuce ||
    cherry ||
    arugula => LunchCorner.veg,
    apple ||
    grapes ||
    banana ||
    strawberry ||
    orange ||
    watermelon ||
    mango ||
    tangerine ||
    guava ||
    pear ||
    dates => LunchCorner.fruit,
    cheese ||
    egg ||
    chicken ||
    yogurt ||
    tuna ||
    labneh ||
    meatball ||
    omelette ||
    cottage ||
    triangle ||
    cheddar ||
    pane ||
    luncheon ||
    sausage ||
    foul ||
    falafel ||
    peanut ||
    nuts => LunchCorner.protein,
    bread ||
    pasta ||
    rice ||
    potato ||
    cracker ||
    oats ||
    pita ||
    baladi ||
    fino ||
    toast ||
    pastry ||
    croissant ||
    qurs ||
    manakish ||
    rusk ||
    kahk => LunchCorner.carb,
  };

  bool get isExtra => index > PackFood.rice.index;

  Color get dye => switch (this) {
    pepper => const Color(0xFFD94B4B),
    broccoli => const Color(0xFF2F8F4E),
    corn => const Color(0xFFF2C14E),
    lettuce => const Color(0xFF8BC34A),
    strawberry => const Color(0xFFE23B4A),
    orange => const Color(0xFFF5A623),
    watermelon => const Color(0xFFEF5D78),
    mango => const Color(0xFFFFB703),
    yogurt => const Color(0xFFF6F1E6),
    tuna => const Color(0xFFD9896A),
    labneh => const Color(0xFFF7F4EE),
    meatball => const Color(0xFF8C4A32),
    potato => const Color(0xFFE6C37A),
    cracker => const Color(0xFFE7C48A),
    oats => const Color(0xFFD7B56D),
    pita => const Color(0xFFE8C08A),
    cherry => const Color(0xFFE24B4B),
    arugula => const Color(0xFF3E8F45),
    tangerine => const Color(0xFFF39A2E),
    guava => const Color(0xFFD4DE7C),
    pear => const Color(0xFFD6E07A),
    dates => const Color(0xFF8A4B2F),
    omelette => const Color(0xFFF6D56A),
    cottage => const Color(0xFFF4F7FB),
    triangle => const Color(0xFFFFF3C4),
    cheddar => const Color(0xFFF0B429),
    pane => const Color(0xFFE7B56A),
    luncheon => const Color(0xFFE7A0A8),
    sausage => const Color(0xFFD47A62),
    foul => const Color(0xFFC4A15A),
    falafel => const Color(0xFFC47A3A),
    peanut => const Color(0xFFD9A15A),
    nuts => const Color(0xFFC48A4A),
    baladi => const Color(0xFFD8B07A),
    fino => const Color(0xFFF3E2C4),
    toast => const Color(0xFFE7C9A0),
    pastry => const Color(0xFFF0D7A2),
    croissant => const Color(0xFFE8C48A),
    qurs => const Color(0xFFE6C07A),
    manakish => const Color(0xFFE8D2A0),
    rusk => const Color(0xFFE7D3A8),
    kahk => const Color(0xFFF0D9A6),
    _ => const Color(0xFFCCCCCC),
  };

  /// 0 circle, 1 leaf, 2 floret, 3 cob, 4 wedge, 5 bowl, 6 bar.
  int get mark => switch (this) {
    broccoli => 2,
    corn || oats => 3,
    watermelon || mango => 4,
    yogurt || labneh || cottage || foul || peanut => 5,
    tuna ||
    cracker ||
    pita ||
    fino ||
    toast ||
    rusk ||
    pane ||
    luncheon ||
    sausage ||
    dates => 6,
    arugula || lettuce => 1,
    croissant || pear || triangle => 4,
    _ => 0,
  };

  /// Column inside the corner, from the start side.
  int get slot => switch (this) {
    carrot || apple || cheese || bread => 0,
    cucumber || grapes || egg || pasta => 1,
    tomato || banana || chicken || rice => 2,
    _ => 0,
  };

  String title(bool arabic) => switch (this) {
    carrot => arabic ? 'جزر' : 'Carrot',
    cucumber => arabic ? 'خيار' : 'Cucumber',
    tomato => arabic ? 'طماطم' : 'Tomato',
    apple => arabic ? 'تفاح' : 'Apple',
    grapes => arabic ? 'عنب' : 'Grapes',
    banana => arabic ? 'موز' : 'Banana',
    cheese => arabic ? 'جبنة' : 'Cheese',
    egg => arabic ? 'بيض' : 'Egg',
    chicken => arabic ? 'فراخ' : 'Chicken',
    bread => arabic ? 'عيش' : 'Bread',
    pasta => arabic ? 'مكرونة' : 'Pasta',
    rice => arabic ? 'أرز' : 'Rice',
    pepper => arabic ? 'فلفل' : 'Pepper',
    broccoli => arabic ? 'بروكلي' : 'Broccoli',
    corn => arabic ? 'ذرة' : 'Corn',
    lettuce => arabic ? 'خس' : 'Lettuce',
    strawberry => arabic ? 'فراولة' : 'Strawberry',
    orange => arabic ? 'برتقال' : 'Orange',
    watermelon => arabic ? 'بطيخ' : 'Watermelon',
    mango => arabic ? 'مانجا' : 'Mango',
    yogurt => arabic ? 'زبادي' : 'Yogurt',
    tuna => arabic ? 'تونة' : 'Tuna',
    labneh => arabic ? 'لبنة' : 'Labneh',
    meatball => arabic ? 'كفتة' : 'Meatball',
    potato => arabic ? 'بطاطس' : 'Potato',
    cracker => arabic ? 'بسكويت' : 'Cracker',
    oats => arabic ? 'شوفان' : 'Oats',
    pita => arabic ? 'عيش شامي' : 'Pita',
    cherry => arabic ? 'طماطم شيري' : 'Cherry tomato',
    arugula => arabic ? 'جرجير' : 'Arugula',
    tangerine => arabic ? 'يوسفي' : 'Tangerine',
    guava => arabic ? 'جوافة' : 'Guava',
    pear => arabic ? 'كمثرى' : 'Pear',
    dates => arabic ? 'بلح' : 'Dates',
    omelette => arabic ? 'أومليت' : 'Omelette',
    cottage => arabic ? 'جبنة قريش' : 'Cottage cheese',
    triangle => arabic ? 'جبنة مثلثات' : 'Triangle cheese',
    cheddar => arabic ? 'شيدر' : 'Cheddar',
    pane => arabic ? 'بانيه' : 'Chicken tenders',
    luncheon => arabic ? 'لانشون' : 'Luncheon',
    sausage => arabic ? 'سوسيس' : 'Sausage',
    foul => arabic ? 'فول' : 'Fava beans',
    falafel => arabic ? 'طعمية' : 'Falafel',
    peanut => arabic ? 'زبدة فول' : 'Peanut butter',
    nuts => arabic ? 'مكسرات' : 'Nuts',
    baladi => arabic ? 'عيش بلدي' : 'Baladi bread',
    fino => arabic ? 'فينو' : 'Fino bread',
    toast => arabic ? 'توست' : 'Toast',
    pastry => arabic ? 'باتيه' : 'Pastry',
    croissant => arabic ? 'كرواسون' : 'Croissant',
    qurs => arabic ? 'قرص' : 'Soft flatbread',
    manakish => arabic ? 'مناقيش' : 'Manakish',
    rusk => arabic ? 'بقسماط' : 'Rusk',
    kahk => arabic ? 'كحك' : 'Kahk',
  };
}

class PieceSpec {
  const PieceSpec({
    required this.packed,
    required this.spread,
    required this.slot,
    this.packedAngle = 0,
    this.slotAngle = 0,
    this.scale = 1,
  });

  final Offset packed;
  final Offset spread;
  final Offset slot;
  final double packedAngle;
  final double slotAngle;
  final double scale;
}

class BentoLayout {
  const BentoLayout(this.size, this.rtl);

  final Size size;
  final bool rtl;

  static const side = 4.0;
  static const topInset = 4.0;
  static const bottomInset = 12.0;
  static const radius = 24.0;
  static const frame = 10.0;
  static const wellRadius = 14.0;
  static const lidAngle = 1.68;

  Offset get stage => Offset(size.width / 2, size.height / 2);

  Rect get shellRect => Rect.fromLTWH(
    side,
    topInset,
    math.max(0, size.width - side * 2),
    math.max(0, size.height - topInset - bottomInset),
  );

  RRect get shell => RRect.fromRectAndRadius(
    shellRect,
    const Radius.circular(radius),
  );

  Rect well(LunchCorner corner) {
    final inner = shellRect.deflate(frame);
    final w = (inner.width - frame) / 2;
    final h = (inner.height - frame) / 2;
    final onLeft = corner.isStart == !rtl;
    final x = onLeft ? inner.left : inner.left + w + frame;
    final y = corner.isTop ? inner.top : inner.top + h + frame;
    return Rect.fromLTWH(x, y, w, h);
  }

  /// Where [food] sits. Pass the foods currently in the box so a single
  /// ingredient fills its corner, and more ingredients share it in order.
  Rect slot(PackFood food, [Iterable<PackFood>? present]) {
    final home = well(food.corner);
    const pad = 8.0;
    const label = 22.0;
    final body = Rect.fromLTWH(
      home.left + pad,
      home.top + label,
      home.width - pad * 2,
      math.max(16, home.height - label - pad),
    );
    final mates = [
      for (final item in PackFood.values)
        if (item.corner == food.corner &&
            (present ?? food.corner.foods).contains(item))
          item,
    ];
    final count = math.max(1, mates.length);
    final index = mates.indexOf(food);
    final place = index < 0 ? 0 : index;
    const gap = 4.0;
    final col = (body.width - gap * (count - 1)) / count;
    final visual = rtl ? count - 1 - place : place;
    return Rect.fromLTWH(
      body.left + visual * (col + gap),
      body.top,
      col,
      body.height,
    );
  }

  Offset point(Rect rect, Offset norm) => Offset(
    rect.left + rect.width * norm.dx,
    rect.top + rect.height * norm.dy,
  );

}

class BentoPainter extends CustomPainter {
  const BentoPainter({
    required this.layout,
    required this.packed,
    required this.dark,
    this.incoming,
    this.stamp = 0,
    this.reveal = 1,
  });

  final BentoLayout layout;
  final List<PackFood> packed;
  final bool dark;
  final PackFood? incoming;
  final int stamp;
  final double reveal;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = layout.shell;
    final wall = shell.shift(const Offset(0, 6));
    canvas.drawRRect(
      wall.shift(const Offset(0, 5)),
      Paint()
        ..color = const Color(0x22000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawRRect(
      wall,
      Paint()..color = dark ? const Color(0xFF241E1A) : const Color(0xFFE4C9B2),
    );
    canvas.drawRRect(
      shell,
      Paint()..color = dark ? const Color(0xFF2E2926) : const Color(0xFFFFF8F3),
    );
    canvas.save();
    canvas.clipRRect(shell);
    canvas.drawRect(
      Rect.fromLTWH(shell.left, shell.top, shell.width, 22),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(shell.left, shell.top),
          Offset(shell.left, shell.top + 22),
          [
            Colors.white.withValues(alpha: dark ? 0.08 : 0.7),
            Colors.white.withValues(alpha: 0),
          ],
        ),
    );
    canvas.restore();
    final hingeW = 20.0;
    final hingeGap = 12.0;
    final hingeLeft = shell.center.dx - hingeW - hingeGap / 2;
    for (final dx in [hingeLeft, hingeLeft + hingeW + hingeGap]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(dx, shell.top - 6, hingeW, 10),
          const Radius.circular(4),
        ),
        Paint()..color = dark ? const Color(0xFF6A5344) : const Color(0xFFC4A484),
      );
    }

    canvas.save();
    canvas.clipRRect(shell);
    for (final corner in LunchCorner.values) {
      final rect = layout.well(corner);
      final r = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(BentoLayout.wellRadius),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..color = dark ? const Color(0xFF3A332E) : const Color(0xFFFFFCF9),
      );
      canvas.drawRRect(
        r,
        Paint()..color = corner.well(dark).withValues(alpha: dark ? 0.34 : 0.4),
      );
      canvas.save();
      canvas.clipRRect(r);
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, 16),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(rect.left, rect.top),
            Offset(rect.left, rect.top + 16),
            [const Color(0x24000000), const Color(0x00000000)],
          ),
      );
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.bottom - 18, rect.width, 18),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(rect.left, rect.bottom - 18),
            Offset(rect.left, rect.bottom),
            [const Color(0x00000000), const Color(0x28000000)],
          ),
      );
      canvas.restore();
    }
    final present = [
      ...packed,
      if (incoming != null && !packed.contains(incoming)) incoming!,
    ];
    for (final food in packed) {
      final shown = _foodReveal(packed.indexOf(food), packed.length, reveal);
      if (shown <= 0.02) continue;
      final slot = layout.slot(food, present);
      final center = slot.center;
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(
          layout.well(food.corner),
          const Radius.circular(BentoLayout.wellRadius),
        ),
      );
      canvas.translate(center.dx, center.dy + (1 - shown) * 22);
      canvas.scale(shown);
      canvas.translate(-center.dx, -center.dy);
      FoodArt.paint(canvas, food, layout, 1, moving: false, present: present);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BentoPainter old) =>
      old.dark != dark ||
      old.stamp != stamp ||
      old.layout.size != layout.size ||
      old.layout.rtl != layout.rtl ||
      old.incoming != incoming ||
      old.reveal != reveal ||
      !_sameFoods(old.packed, packed);
}

double _foodReveal(int index, int count, double reveal) {
  if (reveal >= 0.999) return 1;
  final start = count <= 1 ? 0.0 : index * 0.12;
  final span = count <= 1 ? 1.0 : 0.62;
  final local = ((reveal - start) / span).clamp(0.0, 1.0);
  return Curves.easeOutBack.transform(local).clamp(0.0, 1.15);
}

class LidPainter extends CustomPainter {
  const LidPainter({required this.dark, this.name = ''});

  final bool dark;
  final String name;

  @override
  void paint(Canvas canvas, Size size) {
    final face = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(BentoLayout.radius),
    );
    canvas.drawRRect(
      face,
      Paint()..color = dark ? const Color(0xFF3A322C) : const Color(0xFFFFF6EF),
    );
    canvas.save();
    canvas.clipRRect(face);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.38),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height * 0.38),
          [
            Colors.white.withValues(alpha: dark ? 0.12 : 0.9),
            Colors.white.withValues(alpha: 0),
          ],
        ),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 22, size.width, 22),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, size.height - 22),
          Offset(0, size.height),
          [
            const Color(0x00000000),
            dark ? const Color(0x33000000) : const Color(0x14000000),
          ],
        ),
    );
    canvas.restore();
    canvas.drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = dark ? const Color(0xFF6B5344) : const Color(0xFFE4CBB6),
    );
    final knob = Offset(size.width / 2, size.height - 18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: knob + const Offset(0, 5),
          width: 34,
          height: 8,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFB88B62),
    );
    canvas.drawCircle(knob, 11, Paint()..color = const Color(0xFFC9A27C));
    canvas.drawCircle(
      knob + const Offset(-3, -3),
      4,
      Paint()..color = const Color(0xFFFFEBD4),
    );
    _engraveName(canvas, size);
  }

  void _engraveName(Canvas canvas, Size size) {
    final text = name.trim();
    if (text.isEmpty) return;
    final ink = dark ? const Color(0xFFF3D7B8) : const Color(0xFF8D4E2B);
    final gold = dark ? const Color(0xFFD7B089) : const Color(0xFFC4894F);
    final fontSize = (size.width * 0.105).clamp(32.0, 48.0);
    TextPainter line(Color color) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'ArefRuqaa',
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.05,
        ),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.width * 0.72);
    final painter = line(ink);
    final highlight = line(Colors.white.withValues(alpha: dark ? 0.2 : 0.9));
    final center = Offset(size.width / 2, size.height * 0.42);
    final span = math.max(painter.width + 36, 120.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: span + 28,
          height: painter.height + 8,
        ),
        const Radius.circular(40),
      ),
      Paint()..color = gold.withValues(alpha: dark ? 0.14 : 0.09),
    );
    _flourish(canvas, Offset(center.dx, center.dy - painter.height / 2 - 6), span, gold);
    _flourish(
      canvas,
      Offset(center.dx, center.dy + painter.height / 2 + 4),
      span * 0.72,
      gold,
      down: true,
    );
    highlight.paint(
      canvas,
      Offset(center.dx - highlight.width / 2, center.dy - highlight.height / 2 + 1.6),
    );
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  void _flourish(Canvas canvas, Offset c, double width, Color color, {bool down = false}) {
    final dir = down ? 1.0 : -1.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = color;
    final path = Path()
      ..moveTo(c.dx - width / 2, c.dy)
      ..quadraticBezierTo(c.dx - width * 0.22, c.dy + dir * 8, c.dx - 8, c.dy)
      ..moveTo(c.dx + 8, c.dy)
      ..quadraticBezierTo(c.dx + width * 0.22, c.dy + dir * 8, c.dx + width / 2, c.dy);
    canvas.drawPath(path, paint);
    final fill = Paint()..color = color;
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      canvas.drawCircle(
        c + Offset(math.cos(angle) * 4.4, math.sin(angle) * 4.4),
        1.65,
        fill,
      );
    }
    canvas.drawCircle(c, 2.2, Paint()..color = const Color(0xFFFFF8F1));
    canvas.drawCircle(c, 1.25, fill);
  }

  @override
  bool shouldRepaint(covariant LidPainter old) =>
      old.dark != dark || old.name != name;
}

class FlightPainter extends CustomPainter {
  const FlightPainter({
    required this.food,
    required this.layout,
    required this.t,
    required this.already,
    this.stamp = 0,
  });

  final PackFood food;
  final BentoLayout layout;
  final double t;
  final List<PackFood> already;
  final int stamp;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRRect(layout.shell);
    FoodArt.paint(
      canvas,
      food,
      layout,
      t,
      moving: true,
      present: [...already, food],
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FlightPainter old) =>
      old.t != t ||
      old.food != food ||
      old.stamp != stamp ||
      old.layout.size != layout.size ||
      !_sameFoods(old.already, already);
}

class PackIconPainter extends CustomPainter {
  const PackIconPainter(this.food, {this.stamp = 0});

  final PackFood food;
  final int stamp;

  @override
  void paint(Canvas canvas, Size size) {
    final photo = FoodArt.sprites[food];
    if (photo != null) {
      _drawSprite(
        canvas,
        photo,
        size.center(Offset.zero),
        size.shortestSide * 0.92,
      );
      return;
    }
    final c = size.center(Offset.zero);
    final s = size.shortestSide;
    switch (food) {
      case PackFood.carrot:
        _carrotStick(canvas, c, s * 0.34);
      case PackFood.cucumber:
        _cucumberSlice(canvas, c, s * 0.7);
      case PackFood.tomato:
        _wholeTomato(canvas, c, s * 0.3);
      case PackFood.apple:
        _wholeApple(canvas, c, s * 0.3);
      case PackFood.grapes:
        _wholeGrapes(canvas, c, s * 0.24);
      case PackFood.banana:
        _bananaSlice(canvas, c, s * 0.72);
      case PackFood.cheese:
        _cheeseCube(canvas, c, s * 0.58, 0);
      case PackFood.egg:
        _wholeEgg(canvas, c, s * 0.3);
      case PackFood.chicken:
        _wholeChicken(canvas, c, s * 0.22);
      case PackFood.bread:
        _breadSlice(canvas, c, s * 0.52);
      case PackFood.pasta:
        _penne(canvas, c, s * 0.4, 0.35);
      case PackFood.rice:
        _wholeRice(canvas, c, s * 0.3);
      default:
        _mark(canvas, food, c, s * 0.46);
    }
  }

  @override
  bool shouldRepaint(covariant PackIconPainter old) =>
      old.food != food || old.stamp != stamp;
}

abstract final class FoodArt {
  static final Map<PackFood, ui.Image> sprites = {};
  static int stamp = 0;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    for (final food in PackFood.values) {
      try {
        final data = await rootBundle.load(
          'assets/lunch_pack/${food.name}.png',
        );
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
        );
        final frame = await codec.getNextFrame();
        sprites[food] = frame.image;
      } catch (_) {}
    }
    if (sprites.isNotEmpty) stamp++;
  }

  static void whole(Canvas canvas, PackFood food, Offset center, double unit) {
    switch (food) {
      case PackFood.carrot:
        _wholeCarrot(canvas, center, unit);
      case PackFood.cucumber:
        _wholeCucumber(canvas, center, unit);
      case PackFood.tomato:
        _wholeTomato(canvas, center, unit);
      case PackFood.apple:
        _wholeApple(canvas, center, unit);
      case PackFood.grapes:
        _wholeGrapes(canvas, center, unit);
      case PackFood.banana:
        _wholeBanana(canvas, center, unit);
      case PackFood.cheese:
        _wholeCheese(canvas, center, unit);
      case PackFood.egg:
        _wholeEgg(canvas, center, unit);
      case PackFood.chicken:
        _wholeChicken(canvas, center, unit);
      case PackFood.bread:
        _wholeBread(canvas, center, unit);
      case PackFood.pasta:
        _wholePasta(canvas, center, unit);
      case PackFood.rice:
        _wholeRice(canvas, center, unit);
      default:
        _mark(canvas, food, center, unit * 0.8);
    }
  }

  /// [t] runs from 0 to 1: the food pops in, opens into pieces, then lands.
  static void paint(
    Canvas canvas,
    PackFood food,
    BentoLayout layout,
    double t, {
    required bool moving,
    Iterable<PackFood>? present,
  }) {
    final appearT = (t / 0.2).clamp(0.0, 1.0);
    final appear = Curves.easeOutBack.transform(appearT);
    final cutT = ((t - 0.16) / 0.34).clamp(0.0, 1.0);
    final cut = Curves.easeOutCubic.transform(cutT);
    final flyT = ((t - 0.46) / 0.54).clamp(0.0, 1.0);
    final fly = Curves.easeInOutCubic.transform(flyT);
    final bounce = fly < 0.75
        ? 1.0
        : 1 + 0.07 * math.sin((fly - 0.75) / 0.25 * math.pi);
    final home = layout.slot(food, present);
    final stage = layout.stage;
    final photo = sprites[food];
    if (photo != null) {
      _paintPhoto(
        canvas,
        photo,
        food,
        layout,
        home: home,
        stage: stage,
        appear: appear,
        appearT: appearT,
        cut: cut,
        cutT: cutT,
        fly: fly,
        flyT: flyT,
        bounce: bounce,
        moving: moving,
      );
      return;
    }

    if (moving && appearT > 0) {
      final boardAlpha = (1 - fly) * appear.clamp(0.0, 1.0);
      final recoil = _chopRecoil(cutT, flyT);
      _cuttingBoard(canvas, stage, boardAlpha, recoil);
      final wholeOpacity = appear.clamp(0.0, 1.0) * (1 - cutT);
      _layer(canvas, wholeOpacity, () {
        final scale = appear.clamp(0.2, 1.12);
        canvas.save();
        canvas.translate(stage.dx, stage.dy + recoil);
        canvas.scale(scale);
        canvas.translate(-stage.dx, -stage.dy);
        whole(canvas, food, stage, 28);
        canvas.restore();
      });
    }

    final pieceOpacity = moving ? (cutT * 1.9).clamp(0.0, 1.0) : 1.0;
    final pieces = _specs[food] ?? _extraPieces;
    _layer(canvas, pieceOpacity, () {
      for (var i = 0; i < pieces.length; i++) {
        final spec = pieces[i];
        final sliceDelay = i * 0.16;
        final pieceCut = moving
            ? Curves.easeOutBack.transform(
                ((cutT - sliceDelay) / 0.42).clamp(0.0, 1.0),
              )
            : 1.0;
        final hop = moving && flyT == 0
            ? -math.sin(((cutT - sliceDelay) / 0.35).clamp(0.0, 1.0) * math.pi) *
                  9
            : 0.0;
        final pFlyT = moving
            ? ((flyT - i * 0.06) / 0.82).clamp(0.0, 1.0)
            : 1.0;
        final pFly = Curves.easeInOutCubic.transform(pFlyT);
        final arcLift = moving ? -math.sin(pFly * math.pi) * 26 : 0.0;
        final from =
            stage +
            Offset.lerp(spec.packed, spec.spread, pieceCut.clamp(0.0, 1.15))! +
            Offset(0, hop);
        final to = layout.point(home, spec.slot);
        final pos = Offset.lerp(from, to, pFly)! + Offset(0, arcLift);
        final angle = ui.lerpDouble(spec.packedAngle, spec.slotAngle, pFly)!;
        final landed =
            math.min(home.width * 0.34, home.height * 0.2) * spec.scale;
        final unit = ui.lerpDouble(16 * spec.scale, landed, pFly)! * bounce;
        _piece(canvas, food, pos, unit, angle, i);
      }
    });

    if (moving && cutT > 0.01 && cutT < 0.96 && flyT < 0.08) {
      _chopBurst(canvas, stage, cutT, food.corner);
      _chefKnife(canvas, stage, cutT);
    }
  }
}

bool _sameFoods(List<PackFood> a, List<PackFood> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

final Map<PackFood, List<PieceSpec>> _specs = {
  PackFood.carrot: [
    PieceSpec(
      packed: Offset(-45, 0),
      spread: Offset(-69, -10),
      slot: Offset(0.5, 0.17),
    ),
    PieceSpec(
      packed: Offset(-15, 0),
      spread: Offset(-23, 10),
      slot: Offset(0.5, 0.39),
    ),
    PieceSpec(
      packed: Offset(15, 0),
      spread: Offset(23, -10),
      slot: Offset(0.5, 0.61),
    ),
    PieceSpec(
      packed: Offset(45, 0),
      spread: Offset(69, 10),
      slot: Offset(0.5, 0.83),
    ),
  ],
  PackFood.cucumber: [
    PieceSpec(
      packed: Offset(-30, 0),
      spread: Offset(-22, -16),
      slot: Offset(0.32, 0.34),
    ),
    PieceSpec(
      packed: Offset(-10, 0),
      spread: Offset(22, -16),
      slot: Offset(0.68, 0.34),
    ),
    PieceSpec(
      packed: Offset(10, 0),
      spread: Offset(-22, 16),
      slot: Offset(0.32, 0.7),
    ),
    PieceSpec(
      packed: Offset(30, 0),
      spread: Offset(22, 16),
      slot: Offset(0.68, 0.7),
    ),
  ],
  PackFood.tomato: [
    PieceSpec(
      packed: Offset(0, -4),
      spread: Offset(0, -32),
      slot: Offset(0.5, 0.56),
      packedAngle: -math.pi / 2,
      slotAngle: -math.pi / 2,
      scale: 1.16,
    ),
    PieceSpec(
      packed: Offset(4, 0),
      spread: Offset(32, 0),
      slot: Offset(0.5, 0.56),
      packedAngle: 0,
      slotAngle: 0,
      scale: 1.16,
    ),
    PieceSpec(
      packed: Offset(0, 4),
      spread: Offset(0, 32),
      slot: Offset(0.5, 0.56),
      packedAngle: math.pi / 2,
      slotAngle: math.pi / 2,
      scale: 1.16,
    ),
    PieceSpec(
      packed: Offset(-4, 0),
      spread: Offset(-32, 0),
      slot: Offset(0.5, 0.56),
      packedAngle: math.pi,
      slotAngle: math.pi,
      scale: 1.16,
    ),
  ],
  PackFood.apple: [
    PieceSpec(
      packed: Offset(0, -4),
      spread: Offset(0, -32),
      slot: Offset(0.5, 0.56),
      packedAngle: -math.pi / 2,
      slotAngle: -math.pi / 2,
      scale: 1.12,
    ),
    PieceSpec(
      packed: Offset(4, 0),
      spread: Offset(32, 0),
      slot: Offset(0.5, 0.56),
      packedAngle: 0,
      slotAngle: 0,
      scale: 1.12,
    ),
    PieceSpec(
      packed: Offset(0, 4),
      spread: Offset(0, 32),
      slot: Offset(0.5, 0.56),
      packedAngle: math.pi / 2,
      slotAngle: math.pi / 2,
      scale: 1.12,
    ),
    PieceSpec(
      packed: Offset(-4, 0),
      spread: Offset(-32, 0),
      slot: Offset(0.5, 0.56),
      packedAngle: math.pi,
      slotAngle: math.pi,
      scale: 1.12,
    ),
  ],
  PackFood.grapes: [
    PieceSpec(
      packed: Offset(-14, 12),
      spread: Offset(-22, 20),
      slot: Offset(0.32, 0.76),
      scale: 0.92,
    ),
    PieceSpec(
      packed: Offset(14, 12),
      spread: Offset(22, 20),
      slot: Offset(0.68, 0.76),
      scale: 0.92,
    ),
    PieceSpec(
      packed: Offset(-24, -8),
      spread: Offset(-36, -14),
      slot: Offset(0.32, 0.52),
      scale: 0.92,
    ),
    PieceSpec(
      packed: Offset(2, -6),
      spread: Offset(4, -12),
      slot: Offset(0.68, 0.52),
      scale: 0.92,
    ),
    PieceSpec(
      packed: Offset(24, -8),
      spread: Offset(36, -14),
      slot: Offset(0.32, 0.28),
      scale: 0.92,
    ),
    PieceSpec(
      packed: Offset(0, -28),
      spread: Offset(0, -42),
      slot: Offset(0.68, 0.28),
      scale: 0.92,
    ),
  ],
  PackFood.banana: [
    PieceSpec(
      packed: Offset(-42, 6),
      spread: Offset(-58, 14),
      slot: Offset(0.5, 0.17),
    ),
    PieceSpec(
      packed: Offset(-14, -8),
      spread: Offset(-20, -16),
      slot: Offset(0.5, 0.39),
    ),
    PieceSpec(
      packed: Offset(14, 8),
      spread: Offset(20, 16),
      slot: Offset(0.5, 0.61),
    ),
    PieceSpec(
      packed: Offset(42, -4),
      spread: Offset(58, -12),
      slot: Offset(0.5, 0.83),
    ),
  ],
  PackFood.cheese: [
    PieceSpec(
      packed: Offset(-12, -12),
      spread: Offset(-26, -22),
      slot: Offset(0.32, 0.36),
    ),
    PieceSpec(
      packed: Offset(12, -12),
      spread: Offset(26, -22),
      slot: Offset(0.68, 0.36),
    ),
    PieceSpec(
      packed: Offset(-12, 12),
      spread: Offset(-26, 22),
      slot: Offset(0.32, 0.7),
    ),
    PieceSpec(
      packed: Offset(12, 12),
      spread: Offset(26, 22),
      slot: Offset(0.68, 0.7),
    ),
  ],
  PackFood.egg: [
    PieceSpec(
      packed: Offset(0, -12),
      spread: Offset(0, -28),
      slot: Offset(0.5, 0.22),
      scale: 1.05,
    ),
    PieceSpec(
      packed: Offset(0, 0),
      spread: Offset(0, 0),
      slot: Offset(0.5, 0.5),
      scale: 1.05,
    ),
    PieceSpec(
      packed: Offset(0, 12),
      spread: Offset(0, 28),
      slot: Offset(0.5, 0.78),
      scale: 1.05,
    ),
  ],
  PackFood.chicken: [
    PieceSpec(
      packed: Offset(0, -10),
      spread: Offset(-6, -26),
      slot: Offset(0.5, 0.22),
    ),
    PieceSpec(
      packed: Offset(0, 0),
      spread: Offset(0, 0),
      slot: Offset(0.5, 0.5),
    ),
    PieceSpec(
      packed: Offset(0, 10),
      spread: Offset(6, 26),
      slot: Offset(0.5, 0.78),
    ),
  ],
  PackFood.bread: [
    PieceSpec(
      packed: Offset(-10, -8),
      spread: Offset(-16, -26),
      slot: Offset(0.5, 0.22),
    ),
    PieceSpec(
      packed: Offset(0, 0),
      spread: Offset(0, 0),
      slot: Offset(0.5, 0.5),
    ),
    PieceSpec(
      packed: Offset(10, 8),
      spread: Offset(16, 26),
      slot: Offset(0.5, 0.78),
    ),
  ],
  PackFood.pasta: [
    PieceSpec(
      packed: Offset(-14, -10),
      spread: Offset(-28, -20),
      slot: Offset(0.34, 0.36),
      packedAngle: -0.5,
      slotAngle: -0.35,
    ),
    PieceSpec(
      packed: Offset(14, -10),
      spread: Offset(28, -20),
      slot: Offset(0.66, 0.36),
      packedAngle: 0.4,
      slotAngle: 0.4,
    ),
    PieceSpec(
      packed: Offset(-14, 12),
      spread: Offset(-28, 22),
      slot: Offset(0.34, 0.68),
      packedAngle: 0.3,
      slotAngle: 0.25,
    ),
    PieceSpec(
      packed: Offset(14, 12),
      spread: Offset(28, 22),
      slot: Offset(0.66, 0.68),
      packedAngle: -0.35,
      slotAngle: -0.3,
    ),
  ],
  PackFood.rice: [
    PieceSpec(
      packed: Offset(0, 10),
      spread: Offset(0, 18),
      slot: Offset(0.5, 0.72),
      packedAngle: 0.2,
      slotAngle: 0.2,
      scale: 0.82,
    ),
    PieceSpec(
      packed: Offset(-16, 2),
      spread: Offset(-28, 6),
      slot: Offset(0.3, 0.58),
      packedAngle: -0.4,
      slotAngle: -0.3,
      scale: 0.82,
    ),
    PieceSpec(
      packed: Offset(16, 4),
      spread: Offset(28, 8),
      slot: Offset(0.7, 0.6),
      packedAngle: 0.6,
      slotAngle: 0.4,
      scale: 0.82,
    ),
    PieceSpec(
      packed: Offset(-8, -12),
      spread: Offset(-14, -22),
      slot: Offset(0.4, 0.44),
      packedAngle: 0.1,
      slotAngle: 0.1,
      scale: 0.82,
    ),
    PieceSpec(
      packed: Offset(12, -14),
      spread: Offset(20, -24),
      slot: Offset(0.64, 0.42),
      packedAngle: -0.5,
      slotAngle: -0.4,
      scale: 0.82,
    ),
    PieceSpec(
      packed: Offset(0, -26),
      spread: Offset(0, -42),
      slot: Offset(0.48, 0.28),
      packedAngle: 0.3,
      slotAngle: 0.2,
      scale: 0.82,
    ),
    PieceSpec(
      packed: Offset(20, -6),
      spread: Offset(34, -10),
      slot: Offset(0.74, 0.48),
      packedAngle: 0.8,
      slotAngle: 0.5,
      scale: 0.82,
    ),
  ],
};

const _extraPieces = [
  PieceSpec(
    packed: Offset(-18, 0),
    spread: Offset(-28, -8),
    slot: Offset(0.5, 0.28),
  ),
  PieceSpec(packed: Offset(0, 2), spread: Offset(0, 10), slot: Offset(0.5, 0.52)),
  PieceSpec(
    packed: Offset(18, 0),
    spread: Offset(28, -6),
    slot: Offset(0.5, 0.76),
  ),
];

void _layer(Canvas canvas, double opacity, VoidCallback draw) {
  if (opacity <= 0.01) return;
  if (opacity >= 0.99) {
    draw();
    return;
  }
  canvas.saveLayer(
    null,
    Paint()..color = Color.fromRGBO(255, 255, 255, opacity),
  );
  draw();
  canvas.restore();
}

double _spriteSpan(PackFood food) => switch (food) {
  PackFood.carrot => 2.35,
  PackFood.cucumber => 1.45,
  PackFood.tomato => 1.85,
  PackFood.apple => 1.85,
  PackFood.grapes => 1.2,
  PackFood.banana => 1.35,
  PackFood.cheese => 1.5,
  PackFood.egg => 1.6,
  PackFood.chicken => 2.15,
  PackFood.bread => 1.55,
  PackFood.pasta => 1.75,
  PackFood.rice => 1.25,
  _ => 1.4,
};

void _paintPhoto(
  Canvas canvas,
  ui.Image photo,
  PackFood food,
  BentoLayout layout, {
  required Rect home,
  required Offset stage,
  required double appear,
  required double appearT,
  required double cut,
  required double cutT,
  required double fly,
  required double flyT,
  required double bounce,
  required bool moving,
}) {
  final recoil = moving ? _chopRecoil(cutT, flyT) : 0.0;
  if (moving && appearT > 0) {
    final boardAlpha = (1 - fly) * appear.clamp(0.0, 1.0);
    _cuttingBoard(canvas, stage, boardAlpha, recoil);
  }

  final pieceOpacity = moving ? appear.clamp(0.0, 1.0) : 1.0;
  final pop = !moving || flyT > 0 ? 1.0 : appear.clamp(0.55, 1.05);
  final pieces = _specs[food] ?? _extraPieces;
  final span = _spriteSpan(food);
  _layer(canvas, pieceOpacity, () {
    for (var i = 0; i < pieces.length; i++) {
      final spec = pieces[i];
      final sliceDelay = i * 0.16;
      final pieceCut = moving
          ? Curves.easeOutBack.transform(
              ((cutT - sliceDelay) / 0.42).clamp(0.0, 1.0),
            )
          : 1.0;
      final hop = moving && flyT == 0
          ? -math.sin(((cutT - sliceDelay) / 0.34).clamp(0.0, 1.0) * math.pi) *
                10
          : 0.0;
      final pFlyT = moving
          ? ((flyT - i * 0.06) / 0.82).clamp(0.0, 1.0)
          : 1.0;
      final pFly = Curves.easeInOutCubic.transform(pFlyT);
      final arcLift = moving ? -math.sin(pFly * math.pi) * 28 : 0.0;
      final from =
          stage +
          Offset.lerp(spec.packed, spec.spread, pieceCut.clamp(0.0, 1.15))! +
          Offset(0, hop + (flyT == 0 ? recoil : 0));
      final to = layout.point(home, spec.slot);
      final pos = Offset.lerp(from, to, pFly)! + Offset(0, arcLift);
      final landed =
          math.min(home.width * 0.34, home.height * 0.2) * spec.scale;
      final unit = ui.lerpDouble(17 * spec.scale, landed, pFly)! * bounce * pop;
      final baseTilt = (i - (pieces.length - 1) / 2) * 0.14;
      final chopWobble = moving && flyT == 0
          ? math.sin(((cutT - sliceDelay) / 0.34).clamp(0.0, 1.0) * math.pi) *
                (i.isEven ? -0.18 : 0.18)
          : 0.0;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(baseTilt + chopWobble);
      _drawSprite(canvas, photo, Offset.zero, unit * span, shadow: true);
      canvas.restore();
    }
  });

  if (moving && cutT > 0.01 && cutT < 0.96 && flyT < 0.08) {
    _chopBurst(canvas, stage, cutT, food.corner);
    _chefKnife(canvas, stage, cutT);
  }
}

void _drawSprite(
  Canvas canvas,
  ui.Image image,
  Offset c,
  double span, {
  bool shadow = false,
}) {
  final aspect = image.width / image.height;
  final w = aspect >= 1 ? span : span * aspect;
  final h = aspect >= 1 ? span / aspect : span;
  if (shadow) {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(0, h * 0.36),
        width: w * 0.72,
        height: math.max(3, h * 0.16),
      ),
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
    );
  }
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    Rect.fromCenter(center: c, width: w, height: h),
    Paint()..filterQuality = FilterQuality.medium,
  );
}

void _piece(
  Canvas canvas,
  PackFood food,
  Offset c,
  double unit,
  double angle,
  int index,
) {
  switch (food) {
    case PackFood.carrot:
      _carrotStick(canvas, c, unit);
    case PackFood.cucumber:
      _cucumberSlice(canvas, c, unit);
    case PackFood.tomato:
      _tomatoWedge(canvas, c, unit * 1.15, angle);
    case PackFood.apple:
      _appleWedge(canvas, c, unit * 1.15, angle);
    case PackFood.grapes:
      _grape(canvas, c, unit);
    case PackFood.banana:
      _bananaSlice(canvas, c, unit);
    case PackFood.cheese:
      _cheeseCube(canvas, c, unit, index);
    case PackFood.egg:
      _eggSlice(canvas, c, unit);
    case PackFood.chicken:
      _chickenStrip(canvas, c, unit);
    case PackFood.bread:
      _breadSlice(canvas, c, unit);
    case PackFood.pasta:
      _penne(canvas, c, unit, angle);
    case PackFood.rice:
      _grain(canvas, c, unit, angle);
    default:
      _mark(canvas, food, c, unit);
  }
}

void _mark(Canvas canvas, PackFood food, Offset c, double u) {
  final color = food.dye;
  final deep = Color.lerp(color, const Color(0xFF1A120C), 0.28)!;
  final light = Color.lerp(color, Colors.white, 0.4)!;
  _shadow(canvas, c, u * 1.5, u * 1.2);
  switch (food.mark) {
    case 1:
      canvas.drawOval(
        Rect.fromCenter(center: c, width: u * 1.35, height: u * 0.85),
        Paint()..color = color,
      );
      canvas.drawLine(
        c + Offset(-u * 0.2, u * 0.05),
        c + Offset(u * 0.35, -u * 0.12),
        Paint()
          ..color = light
          ..strokeWidth = u * 0.06
          ..strokeCap = StrokeCap.round,
      );
    case 2:
      for (final p in [Offset.zero, Offset(-u * 0.28, u * 0.08), Offset(u * 0.28, u * 0.08), Offset(0, -u * 0.3)]) {
        canvas.drawCircle(c + p, u * 0.28, Paint()..color = color);
        canvas.drawCircle(c + p + Offset(-u * 0.08, -u * 0.08), u * 0.08, Paint()..color = light);
      }
    case 3:
      final cob = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: u * 0.7, height: u * 1.45),
        Radius.circular(u * 0.35),
      );
      canvas.drawRRect(cob, Paint()..color = color);
      canvas.drawRRect(
        cob,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.05
          ..color = deep,
      );
    case 4:
      canvas.drawArc(
        Rect.fromCenter(center: c, width: u * 1.4, height: u * 1.4),
        math.pi,
        math.pi,
        true,
        Paint()..color = color,
      );
      canvas.drawArc(
        Rect.fromCenter(center: c, width: u * 1.4, height: u * 1.4),
        math.pi,
        math.pi,
        true,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.08
          ..color = deep,
      );
    case 5:
      final bowl = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c + Offset(0, u * 0.08), width: u * 1.25, height: u * 0.95),
        Radius.circular(u * 0.28),
      );
      canvas.drawRRect(bowl, Paint()..color = color);
      canvas.drawRRect(
        bowl,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.05
          ..color = deep,
      );
    case 6:
      final bar = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: u * 1.55, height: u * 0.62),
        Radius.circular(u * 0.16),
      );
      canvas.drawRRect(bar, Paint()..color = color);
      canvas.drawRRect(
        bar,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.05
          ..color = deep,
      );
    default:
      canvas.drawCircle(c, u * 0.58, Paint()..color = color);
      canvas.drawCircle(
        c + Offset(-u * 0.16, -u * 0.16),
        u * 0.14,
        Paint()..color = light,
      );
      canvas.drawCircle(
        c,
        u * 0.58,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.05
          ..color = deep,
      );
  }
}

void _shadow(Canvas canvas, Offset c, double w, double h) {
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(0, h * 0.42),
      width: w * 0.72,
      height: h * 0.28,
    ),
    Paint()..color = const Color(0x22000000),
  );
}

void _carrotStick(Canvas canvas, Offset c, double u) {
  _shadow(canvas, c, u * 2.2, u * 0.8);
  final rect = Rect.fromCenter(center: c, width: u * 2.25, height: u * 0.72);
  final body = RRect.fromRectAndRadius(rect, Radius.circular(u * 0.16));
  canvas.drawRRect(
    body,
    Paint()
      ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, const [
        Color(0xFFFFD27A),
        Color(0xFFF07812),
        Color(0xFFD4550C),
      ], const [0, 0.55, 1]),
  );
  canvas.save();
  canvas.clipRRect(body);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, -u * 0.02),
        width: u * 1.9,
        height: u * 0.16,
      ),
      Radius.circular(u),
    ),
    Paint()..color = const Color(0xFFFFE7B0).withValues(alpha: 0.9),
  );
  for (final end in [-1.0, 1.0]) {
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(end * u * 1.02, 0),
        width: u * 0.22,
        height: u * 0.62,
      ),
      Paint()..color = const Color(0xFFFFC56A),
    );
  }
  canvas.restore();
}

void _cucumberSlice(Canvas canvas, Offset c, double u) {
  _shadow(canvas, c, u * 1.25, u * 1.25);
  canvas.drawCircle(
    c,
    u * 0.62,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-u * 0.08, -u * 0.1),
        u * 0.7,
        const [Color(0xFF4EBF78), Color(0xFF1C6B3C)],
      ),
  );
  canvas.drawCircle(
    c,
    u * 0.48,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-u * 0.06, -u * 0.08),
        u * 0.5,
        const [Color(0xFFF4FFE9), Color(0xFFC6E7A8)],
      ),
  );
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi * 2 / 8 - 0.3;
    final p = c + Offset(math.cos(a), math.sin(a)) * u * 0.26;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(a);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: u * 0.11, height: u * 0.06),
      Paint()..color = const Color(0xFFF8FFF2),
    );
    canvas.restore();
  }
  canvas.drawCircle(c, u * 0.07, Paint()..color = const Color(0xFFE8F6D6));
}

Path _sector(double radius, double sweep) => Path()
  ..moveTo(0, 0)
  ..arcTo(
    Rect.fromCircle(center: Offset.zero, radius: radius),
    -sweep / 2,
    sweep,
    false,
  )
  ..close();

void _tomatoWedge(Canvas canvas, Offset c, double radius, double angle) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  canvas.drawPath(
    _sector(radius, 1.32),
    Paint()..color = const Color(0xFFB71C1C),
  );
  final flesh = _sector(radius * 0.84, 1.12);
  canvas.drawPath(
    flesh,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, -radius * 0.2),
        Offset(radius, radius * 0.2),
        const [Color(0xFFFF8A80), Color(0xFFE53935)],
      ),
  );
  for (final spot in [
    Offset(radius * 0.32, -radius * 0.12),
    Offset(radius * 0.46, radius * 0.14),
  ]) {
    canvas.drawOval(
      Rect.fromCenter(center: spot, width: radius * 0.3, height: radius * 0.2),
      Paint()..color = const Color(0xFFFFCDD2),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: spot + Offset(-radius * 0.02, -radius * 0.02),
        width: radius * 0.1,
        height: radius * 0.06,
      ),
      Paint()..color = const Color(0xFFFFF5F5),
    );
  }
  canvas.restore();
}

void _appleWedge(Canvas canvas, Offset c, double radius, double angle) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  canvas.drawPath(
    _sector(radius, 1.32),
    Paint()..color = const Color(0xFFC62828),
  );
  canvas.drawPath(
    _sector(radius * 0.84, 1.12),
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(radius, 0), const [
        Color(0xFFFFF8E8),
        Color(0xFFFFE7C2),
      ]),
  );
  canvas.drawPath(
    _sector(radius * 0.28, 1.05),
    Paint()..color = const Color(0xFFF3E2C4),
  );
  final seed = Path()
    ..moveTo(radius * 0.42, 0)
    ..quadraticBezierTo(radius * 0.55, -radius * 0.08, radius * 0.62, 0)
    ..quadraticBezierTo(radius * 0.55, radius * 0.08, radius * 0.42, 0);
  canvas.drawPath(seed, Paint()..color = const Color(0xFF6B3A2A));
  canvas.restore();
}

void _grape(Canvas canvas, Offset c, double u) {
  _shadow(canvas, c, u * 0.95, u * 0.95);
  canvas.drawCircle(
    c,
    u * 0.46,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-u * 0.12, -u * 0.14),
        u * 0.55,
        const [Color(0xFFC084FC), Color(0xFF6D28A8)],
      ),
  );
  canvas.drawCircle(
    c + Offset(-u * 0.14, -u * 0.16),
    u * 0.12,
    Paint()..color = const Color(0xFFF3E8FF),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(u * 0.06, u * 0.08),
      width: u * 0.32,
      height: u * 0.18,
    ),
    Paint()..color = const Color(0xFF4C1D73).withValues(alpha: 0.28),
  );
}

void _bananaSlice(Canvas canvas, Offset c, double u) {
  _shadow(canvas, c, u * 1.1, u * 1.1);
  canvas.drawCircle(
    c,
    u * 0.5,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-u * 0.08, -u * 0.1),
        u * 0.55,
        const [Color(0xFFFFF4B8), Color(0xFFFFD54A)],
      ),
  );
  final seed = Paint()
    ..color = const Color(0xFFC4922A)
    ..strokeWidth = math.max(1, u * 0.055)
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 3; i++) {
    final a = -math.pi / 2 + i * (math.pi * 2 / 3);
    canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * u * 0.16, seed);
  }
}

void _cheeseCube(Canvas canvas, Offset c, double u, int index) {
  _shadow(canvas, c + Offset(0, u * 0.14), u * 1.1, u * 0.55);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, u * 0.1),
        width: u * 1.02,
        height: u * 0.7,
      ),
      Radius.circular(u * 0.08),
    ),
    Paint()..color = const Color(0xFFF0B429),
  );
  final top = Path()
    ..moveTo(c.dx - u * 0.51, c.dy - u * 0.25)
    ..lineTo(c.dx + u * 0.51, c.dy - u * 0.25)
    ..lineTo(c.dx + u * 0.32, c.dy - u * 0.5)
    ..lineTo(c.dx - u * 0.7, c.dy - u * 0.5)
    ..close();
  canvas.drawPath(top, Paint()..color = const Color(0xFFFFE082));
  canvas.drawCircle(
    c + Offset(-u * 0.1, u * 0.04 + index * u * 0.01),
    u * 0.09,
    Paint()..color = const Color(0xFFE09A16),
  );
  canvas.drawCircle(
    c + Offset(u * 0.2, u * 0.2),
    u * 0.055,
    Paint()..color = const Color(0xFFE09A16),
  );
}

void _eggSlice(Canvas canvas, Offset c, double u) {
  _shadow(canvas, c, u * 1.5, u * 1.05);
  final white = Rect.fromCenter(center: c, width: u * 1.55, height: u * 1.05);
  canvas.drawOval(
    white,
    Paint()
      ..shader = ui.Gradient.linear(white.topCenter, white.bottomCenter, const [
        Color(0xFFFFFFFF),
        Color(0xFFFFF1DC),
      ]),
  );
  canvas.drawCircle(
    c,
    u * 0.32,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-u * 0.06, -u * 0.06),
        u * 0.34,
        const [Color(0xFFFFE082), Color(0xFFFFB300)],
      ),
  );
}

void _chickenStrip(Canvas canvas, Offset c, double u) {
  _shadow(canvas, c, u * 2, u * 0.7);
  final rect = Rect.fromCenter(center: c, width: u * 2.05, height: u * 0.68);
  final body = RRect.fromRectAndRadius(rect, Radius.circular(u * 0.28));
  canvas.drawRRect(
    body,
    Paint()
      ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, const [
        Color(0xFFF0C48A),
        Color(0xFFD4924A),
        Color(0xFFB87333),
      ], const [0, 0.5, 1]),
  );
  canvas.save();
  canvas.clipRRect(body);
  canvas.drawLine(
    c + Offset(-u * 0.5, -u * 0.06),
    c + Offset(u * 0.48, -u * 0.06),
    Paint()
      ..color = const Color(0xFF8C5A2B).withValues(alpha: 0.5)
      ..strokeWidth = u * 0.045
      ..strokeCap = StrokeCap.round,
  );
  canvas.restore();
}

void _breadSlice(Canvas canvas, Offset c, double u) {
  _shadow(canvas, c, u * 1.35, u * 1.05);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: u * 1.28, height: u * 1.05),
      Radius.circular(u * 0.16),
    ),
    Paint()..color = const Color(0xFFFFF6E4),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, -u * 0.34),
        width: u * 1.28,
        height: u * 0.38,
      ),
      Radius.circular(u * 0.16),
    ),
    Paint()..color = const Color(0xFFE09A3E),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(-u * 0.52, u * 0.08),
        width: u * 0.2,
        height: u * 0.68,
      ),
      Radius.circular(u * 0.08),
    ),
    Paint()..color = const Color(0xFFC9843A),
  );
  for (final hole in [
    Offset(u * 0.1, u * 0.12),
    Offset(u * 0.3, 0),
    Offset(-u * 0.04, u * 0.22),
  ]) {
    canvas.drawCircle(
      c + hole,
      u * 0.045,
      Paint()..color = const Color(0xFFF0D9B0),
    );
  }
}

void _penne(Canvas canvas, Offset c, double u, double angle) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  final rect = Rect.fromCenter(
    center: Offset.zero,
    width: u * 1.55,
    height: u * 0.72,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(u * 0.3)),
    Paint()
      ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, const [
        Color(0xFFFFF6D8),
        Color(0xFFF0D48A),
      ]),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: u * 0.22, height: u * 0.28),
    Paint()..color = const Color(0xFFE7C98A),
  );
  canvas.restore();
}

void _grain(Canvas canvas, Offset c, double u, double angle) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  final path = Path()
    ..moveTo(0, -u * 0.42)
    ..quadraticBezierTo(u * 0.26, -u * 0.02, 0, u * 0.42)
    ..quadraticBezierTo(-u * 0.26, -u * 0.02, 0, -u * 0.42);
  canvas.drawPath(path, Paint()..color = const Color(0xFFF3E2B8));
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, u * 0.08)
      ..color = const Color(0xFFE4C98A),
  );
  canvas.drawLine(
    Offset(0, -u * 0.22),
    Offset(0, u * 0.16),
    Paint()
      ..color = Colors.white
      ..strokeWidth = math.max(0.6, u * 0.07)
      ..strokeCap = StrokeCap.round,
  );
  canvas.restore();
}

double _chopRecoil(double cutT, double flyT) {
  if (flyT > 0.05 || cutT <= 0.01 || cutT >= 0.98) return 0;
  final local = (cutT * 3) % 1.0;
  // Crisp downward thump right around local == 0.55
  final dist = (local - 0.55).abs();
  if (dist > 0.14) return 0;
  return (1 - dist / 0.14) * 2.6;
}

void _cuttingBoard(Canvas canvas, Offset stage, double alpha, double recoil) {
  if (alpha <= 0.01) return;
  _layer(canvas, alpha, () {
    final center = stage + Offset(0, 10 + recoil);
    final rect = Rect.fromCenter(center: center, width: 176, height: 64);
    final r = RRect.fromRectAndRadius(rect, const Radius.circular(18));

    // Soft ambient shadow
    canvas.drawRRect(
      r.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0x38000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // 3D wooden thickness edge
    canvas.drawRRect(
      r.shift(const Offset(0, 5)),
      Paint()..color = const Color(0xFFB57F4C),
    );
    // Warm oak top face
    canvas.drawRRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          const [Color(0xFFF3D5B0), Color(0xFFE3B786), Color(0xFFD6A06B)],
          const [0, 0.55, 1],
        ),
    );
    // Subtle wood grain lines
    canvas.save();
    canvas.clipRRect(r);
    final grain = Paint()
      ..color = const Color(0x1C8B5A2B)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final dy in const [-18.0, -7.0, 5.0, 16.0, 24.0]) {
      final path = Path()
        ..moveTo(rect.left - 4, center.dy + dy)
        ..quadraticBezierTo(
          center.dx,
          center.dy + dy + (dy > 0 ? 3 : -3),
          rect.right + 4,
          center.dy + dy,
        );
      canvas.drawPath(path, grain);
    }
    // Inner juice groove
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(6), const Radius.circular(13)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0x2A7A4B22),
    );
    canvas.restore();

    // Cute hanging hole on the right side of the board
    final hole = Offset(rect.right - 15, center.dy);
    canvas.drawCircle(hole + const Offset(0, 1), 5, Paint()..color = const Color(0xFF9C6839));
    canvas.drawCircle(hole, 4.2, Paint()..color = const Color(0xFFFFF6EC));
  });
}

void _chopBurst(Canvas canvas, Offset stage, double cutT, LunchCorner corner) {
  final step = (cutT * 3).floor().clamp(0, 2);
  final local = (cutT * 3) - step;
  if (local < 0.45 || local > 0.96) return;
  final p = ((local - 0.45) / 0.51).clamp(0.0, 1.0);
  final chopX = stage.dx + (step - 1) * 28.0;
  final origin = Offset(chopX, stage.dy + 2);

  // Crisp slice glint line on impact
  if (p < 0.42) {
    final g = 1 - (p / 0.42);
    canvas.drawLine(
      Offset(chopX, stage.dy - 24),
      Offset(chopX, stage.dy + 22),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85 * g)
        ..strokeWidth = 2.6 * g
        ..strokeCap = StrokeCap.round,
    );
  }

  // Tiny juicy droplets / crumbs bursting out
  final color = switch (corner) {
    LunchCorner.veg => const Color(0xFF3CB371),
    LunchCorner.fruit => const Color(0xFFFF6B8B),
    LunchCorner.protein => const Color(0xFFFFC233),
    LunchCorner.carb => const Color(0xFFE59A4C),
  };
  final angles = const [-2.4, -1.9, -1.2, -0.7, -2.8];
  for (var i = 0; i < angles.length; i++) {
    final a = angles[i] + step * 0.12;
    final dist = (14 + i * 5) * Curves.easeOut.transform(p);
    final gravity = 16 * p * p;
    final pt = origin + Offset(math.cos(a) * dist, math.sin(a) * dist + gravity);
    canvas.drawCircle(
      pt,
      (3.2 - i * 0.3) * (1 - p * 0.7),
      Paint()..color = color.withValues(alpha: (1 - p) * 0.9),
    );
  }
}

void _chefKnife(Canvas canvas, Offset stage, double cutT) {
  final step = (cutT * 3).floor().clamp(0, 2);
  final local = (cutT * 3) - step;

  // Horizontal position moves cleanly between 3 chop spots
  final targetX = stage.dx + (step - 1) * 28.0;
  final prevX = step == 0 ? stage.dx - 46.0 : stage.dx + (step - 2) * 28.0;
  final x = local < 0.35
      ? ui.lerpDouble(prevX, targetX, Curves.easeOut.transform(local / 0.35))!
      : targetX;

  // Vertical chopping motion: raise -> fast chop down -> rebound
  double liftY;
  double pitch;
  if (local < 0.35) {
    final p = Curves.easeOut.transform(local / 0.35);
    liftY = ui.lerpDouble(-18, -46, p)!;
    pitch = ui.lerpDouble(-0.22, -0.48, p)!;
  } else if (local < 0.56) {
    final p = Curves.easeIn.transform((local - 0.35) / 0.21);
    liftY = ui.lerpDouble(-46, 2, p)!;
    pitch = ui.lerpDouble(-0.48, 0.08, p)!;
  } else {
    final p = Curves.easeOut.transform((local - 0.56) / 0.44);
    liftY = ui.lerpDouble(2, -22, p)!;
    pitch = ui.lerpDouble(0.08, -0.24, p)!;
  }

  canvas.save();
  canvas.translate(x + 12, stage.dy + liftY);
  canvas.rotate(pitch);

  // Soft blade shadow on board
  final shadowOffset = (48 + liftY).clamp(4.0, 48.0) * 0.16;
  canvas.drawOval(
    Rect.fromCenter(center: Offset(-22, 16 + shadowOffset), width: 64, height: 10),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  // Realistic tapered chef's blade (pointing left toward food)
  final blade = Path()
    ..moveTo(4, -8)
    ..lineTo(-56, -7)
    ..quadraticBezierTo(-74, -4, -76, 6)
    ..quadraticBezierTo(-42, 12, 4, 10)
    ..close();

  canvas.drawPath(
    blade,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-36, -8),
        const Offset(-36, 12),
        const [Color(0xFFF3F7FA), Color(0xFFD0DCE6), Color(0xFF9EB0C0)],
        const [0, 0.65, 1],
      ),
  );
  // Gleaming sharp lower edge
  final edge = Path()
    ..moveTo(-74, 6)
    ..quadraticBezierTo(-40, 11.5, 4, 9.5);
  canvas.drawPath(
    edge,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: 0.92),
  );
  // Subtle blade outline
  canvas.drawPath(
    blade,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFF5D6D7E),
  );

  // Metallic bolster
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(2, -8, 8, 17),
      const Radius.circular(2.5),
    ),
    Paint()..color = const Color(0xFFB4C2CE),
  );

  // Ergonomic walnut handle
  final handle = RRect.fromRectAndCorners(
    const Rect.fromLTWH(9, -7, 36, 14),
    topRight: const Radius.circular(7),
    bottomRight: const Radius.circular(7),
    topLeft: const Radius.circular(2),
    bottomLeft: const Radius.circular(2),
  );
  canvas.drawRRect(
    handle,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(9, -7),
        const Offset(9, 7),
        const [Color(0xFF7B4B2A), Color(0xFF5A3319), Color(0xFF3E2210)],
        const [0, 0.55, 1],
      ),
  );
  // Brass rivets on handle
  for (final rx in const [18.0, 32.0]) {
    canvas.drawCircle(Offset(rx, 0), 2.1, Paint()..color = const Color(0xFFE7C582));
  }
  canvas.restore();
}

void _wholeCarrot(Canvas canvas, Offset c, double u) {
  final body = Path()
    ..moveTo(c.dx - u * 2.7, c.dy)
    ..quadraticBezierTo(
      c.dx - u * 0.2,
      c.dy - u * 0.82,
      c.dx + u * 1.65,
      c.dy - u * 0.46,
    )
    ..quadraticBezierTo(c.dx + u * 1.1, c.dy, c.dx + u * 1.65, c.dy + u * 0.46)
    ..quadraticBezierTo(c.dx - u * 0.2, c.dy + u * 0.82, c.dx - u * 2.7, c.dy)
    ..close();
  canvas.drawPath(
    body,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(c.dx, c.dy - u * 0.7),
        Offset(c.dx, c.dy + u * 0.7),
        const [Color(0xFFFFC56A), Color(0xFFF07812), Color(0xFFD4550C)],
        const [0, 0.55, 1],
      ),
  );
  canvas.drawPath(
    Path()
      ..moveTo(c.dx - u * 2.1, c.dy - u * 0.12)
      ..quadraticBezierTo(
        c.dx,
        c.dy - u * 0.42,
        c.dx + u * 1.2,
        c.dy - u * 0.2,
      ),
    Paint()
      ..color = const Color(0xFFFFC56A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.16
      ..strokeCap = StrokeCap.round,
  );
  for (final a in [-0.9, -0.15, 0.5]) {
    canvas.save();
    canvas.translate(c.dx + u * 1.8, c.dy);
    canvas.rotate(a);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(u * 0.42, 0),
        width: u * 0.9,
        height: u * 0.3,
      ),
      Paint()..color = const Color(0xFF3C9A4A),
    );
    canvas.restore();
  }
}

void _wholeCucumber(Canvas canvas, Offset c, double u) {
  final rect = Rect.fromCenter(center: c, width: u * 5.2, height: u * 1.25);
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(u)),
    Paint()
      ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, const [
        Color(0xFF8ED18A),
        Color(0xFF1F7A45),
        Color(0xFF145C32),
      ], const [0, 0.45, 1]),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, -u * 0.28),
        width: u * 4.2,
        height: u * 0.22,
      ),
      Radius.circular(u),
    ),
    Paint()..color = const Color(0xFFD7F5C8).withValues(alpha: 0.85),
  );
}

void _wholeTomato(Canvas canvas, Offset c, double u) {
  canvas.drawCircle(
    c,
    u * 1.4,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-u * 0.35, -u * 0.4),
        u * 1.8,
        const [Color(0xFFFF8A7A), Color(0xFFE23B3B), Color(0xFFB71C1C)],
        const [0, 0.45, 1],
      ),
  );
  canvas.drawCircle(
    c + Offset(-u * 0.45, -u * 0.5),
    u * 0.28,
    Paint()..color = const Color(0xFFFFE0DC).withValues(alpha: 0.85),
  );
  for (final a in [-0.7, 0.0, 0.7]) {
    canvas.save();
    canvas.translate(c.dx, c.dy - u * 1.2);
    canvas.rotate(a);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -u * 0.26),
        width: u * 0.4,
        height: u * 0.18,
      ),
      Paint()..color = const Color(0xFF3C9A4A),
    );
    canvas.restore();
  }
}

void _wholeApple(Canvas canvas, Offset c, double u) {
  canvas.drawCircle(
    c + Offset(-u * 0.42, u * 0.08),
    u * 1.1,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-u * 0.7, -u * 0.3),
        u * 1.4,
        const [Color(0xFFFF8A7A), Color(0xFFE23B3B)],
      ),
  );
  canvas.drawCircle(
    c + Offset(u * 0.42, u * 0.08),
    u * 1.1,
    Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(u * 0.1, -u * 0.2),
        u * 1.4,
        const [Color(0xFFE23B3B), Color(0xFFC62828)],
      ),
  );
  canvas.drawCircle(
    c + Offset(-u * 0.5, -u * 0.32),
    u * 0.26,
    Paint()..color = const Color(0xFFFF8A7A),
  );
  canvas.drawLine(
    c + Offset(0, -u * 1.0),
    c + Offset(u * 0.08, -u * 1.5),
    Paint()
      ..color = const Color(0xFF8A5A2B)
      ..strokeWidth = math.max(1, u * 0.12)
      ..strokeCap = StrokeCap.round,
  );
  canvas.save();
  canvas.translate(c.dx + u * 0.12, c.dy - u * 1.28);
  canvas.rotate(-0.6);
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(u * 0.32, 0),
      width: u * 0.66,
      height: u * 0.28,
    ),
    Paint()..color = const Color(0xFF3C9A4A),
  );
  canvas.restore();
}

void _wholeGrapes(Canvas canvas, Offset c, double u) {
  const spots = [
    Offset(-0.55, 0.45),
    Offset(0.55, 0.45),
    Offset(-1.0, -0.25),
    Offset(0.05, -0.18),
    Offset(1.0, -0.25),
    Offset(0, -0.95),
  ];
  for (final spot in spots) {
    final p = c + spot * u;
    canvas.drawCircle(
      p,
      u * 0.46,
      Paint()
        ..shader = ui.Gradient.radial(
          p + Offset(-u * 0.12, -u * 0.12),
          u * 0.5,
          const [Color(0xFFD8B4FE), Color(0xFF7D3AA8)],
        ),
    );
    canvas.drawCircle(
      p + Offset(-u * 0.14, -u * 0.14),
      u * 0.1,
      Paint()..color = const Color(0xFFF3E8FF),
    );
  }
  canvas.drawLine(
    c + Offset(0, -u * 1.35),
    c + Offset(u * 0.32, -u * 1.8),
    Paint()
      ..color = const Color(0xFF3C7A45)
      ..strokeWidth = math.max(1, u * 0.1)
      ..strokeCap = StrokeCap.round,
  );
}

void _wholeBanana(Canvas canvas, Offset c, double u) {
  final path = Path()
    ..moveTo(c.dx - u * 2.2, c.dy - u * 0.12)
    ..quadraticBezierTo(c.dx, c.dy + u * 1.3, c.dx + u * 2.3, c.dy - u * 0.04)
    ..quadraticBezierTo(c.dx + u * 1.4, c.dy + u * 0.16, c.dx, c.dy + u * 0.68)
    ..quadraticBezierTo(
      c.dx - u * 0.75,
      c.dy + u * 0.12,
      c.dx - u * 2.2,
      c.dy - u * 0.12,
    )
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..shader = ui.Gradient.linear(
        c + Offset(0, -u * 0.4),
        c + Offset(0, u * 1.1),
        const [Color(0xFFFFF4B0), Color(0xFFFFD54A), Color(0xFFF0B429)],
        const [0, 0.5, 1],
      ),
  );
  canvas.drawCircle(
    c + Offset(-u * 2.15, -u * 0.1),
    u * 0.14,
    Paint()..color = const Color(0xFF8A5A2B),
  );
  canvas.drawCircle(
    c + Offset(u * 2.25, -u * 0.02),
    u * 0.12,
    Paint()..color = const Color(0xFF6B8F3C),
  );
}

void _wholeCheese(Canvas canvas, Offset c, double u) {
  final path = Path()
    ..moveTo(c.dx - u * 1.45, c.dy + u * 0.95)
    ..lineTo(c.dx + u * 1.5, c.dy + u * 0.95)
    ..lineTo(c.dx + u * 0.12, c.dy - u * 1.3)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..shader = ui.Gradient.linear(c + Offset(0, -u), c + Offset(0, u), const [
        Color(0xFFFFE082),
        Color(0xFFF0B429),
      ]),
  );
  canvas.drawCircle(
    c + Offset(-u * 0.1, u * 0.32),
    u * 0.16,
    Paint()..color = const Color(0xFFF0B429),
  );
  canvas.drawCircle(
    c + Offset(u * 0.42, u * 0.12),
    u * 0.11,
    Paint()..color = const Color(0xFFF0B429),
  );
  canvas.drawCircle(
    c + Offset(u * 0.08, -u * 0.22),
    u * 0.09,
    Paint()..color = const Color(0xFFF0B429),
  );
}

void _wholeEgg(Canvas canvas, Offset c, double u) {
  final shell = Rect.fromCenter(center: c, width: u * 2.05, height: u * 2.6);
  canvas.drawOval(
    shell,
    Paint()
      ..shader = ui.Gradient.linear(shell.topLeft, shell.bottomRight, const [
        Color(0xFFFFFFFF),
        Color(0xFFFFF3E0),
        Color(0xFFF3D7B0),
      ], const [0, 0.55, 1]),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(-u * 0.32, -u * 0.4),
      width: u * 0.4,
      height: u * 0.65,
    ),
    Paint()..color = Colors.white,
  );
}

void _wholeChicken(Canvas canvas, Offset c, double u) {
  final body = Rect.fromCenter(center: c, width: u * 3.1, height: u * 1.7);
  canvas.drawOval(
    body,
    Paint()
      ..shader = ui.Gradient.linear(body.topCenter, body.bottomCenter, const [
        Color(0xFFF0C48A),
        Color(0xFFD4924A),
        Color(0xFFB87333),
      ], const [0, 0.5, 1]),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(-u * 0.35, -u * 0.22),
      width: u * 1.05,
      height: u * 0.36,
    ),
    Paint()..color = const Color(0xFFF0C48A),
  );
}

void _wholeBread(Canvas canvas, Offset c, double u) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, u * 0.12),
        width: u * 3.2,
        height: u * 1.6,
      ),
      Radius.circular(u * 0.65),
    ),
    Paint()..color = const Color(0xFFE0A04A),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(0, u * 0.32),
      width: u * 2.3,
      height: u * 0.75,
    ),
    Paint()..color = const Color(0xFFFFF3D6),
  );
}

void _wholePasta(Canvas canvas, Offset c, double u) {
  _penne(canvas, c + Offset(-u * 0.55, u * 0.2), u * 0.85, -0.5);
  _penne(canvas, c + Offset(u * 0.6, u * 0.12), u * 0.85, 0.4);
  _penne(canvas, c + Offset(0, -u * 0.35), u * 0.9, 0.15);
}

void _wholeRice(Canvas canvas, Offset c, double u) {
  const spots = [
    Offset(0, 0.35),
    Offset(-0.55, 0.05),
    Offset(0.55, 0.1),
    Offset(-0.25, -0.35),
    Offset(0.3, -0.4),
    Offset(0, -0.7),
  ];
  for (var i = 0; i < spots.length; i++) {
    _grain(canvas, c + spots[i] * u, u * 0.85, i * 0.45);
  }
}
