import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/game_sfx.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

enum _ChefStep { menu, prep, sauce, toppings, bake, serve }

class _ToppingSpec {
  const _ToppingSpec(this.id, this.emoji, this.labelAr, this.labelEn);
  final String id;
  final String emoji;
  final String labelAr;
  final String labelEn;
}

enum _ChefRecipe {
  pizza(
    emoji: '🍕',
    titleAr: 'بيتزا إيطالي',
    titleEn: 'Italian Pizza',
    subtitleAr: 'افرد، ادهن صلصة، واخبز في الفرن!',
    subtitleEn: 'Roll dough, sauce & bake crispy!',
    accent: Color(0xFFEF4444),
    baseColor: Color(0xFFF6D99F),
    bakedColor: Color(0xFFE09F42),
    sauceColor: Color(0xFFD62828),
    sauceHighlight: Color(0xFFFF6B57),
    sauceNameAr: 'صلصة الطماطم',
    sauceNameEn: 'Tomato Sauce',
    prepHintAr: 'افرد عجينة البيتزا بالنشّابة الخشبية!',
    prepHintEn: 'Roll the pizza dough flat!',
    bakeHintAr: 'في الفرن الحجري... الجبنة بتسيح وبتبقبق! 🔥',
    bakeHintEn: 'Baking in the stone oven... 🔥',
    toppings: [
      _ToppingSpec('mozzarella', '🧀', 'موتزاريلا', 'Cheese'),
      _ToppingSpec('pepperoni', '🍕', 'بيبروني', 'Pepperoni'),
      _ToppingSpec('olive', '🫒', 'زيتون', 'Olives'),
      _ToppingSpec('mushroom', '🍄', 'مشروم', 'Mushroom'),
      _ToppingSpec('pepper', '🫑', 'فلفل', 'Pepper'),
      _ToppingSpec('basil', '🌿', 'ريحان', 'Basil'),
    ],
  ),
  burger(
    emoji: '🍔',
    titleAr: 'برجر شيف مشوي',
    titleEn: 'Grilled Burger',
    subtitleAr: 'اشوي البرجر على الجريل ورصّ الطبقات!',
    subtitleEn: 'Sizzle the patty & stack juicy layers!',
    accent: Color(0xFFD97706),
    baseColor: Color(0xFF9E5A3C),
    bakedColor: Color(0xFF5D2E18),
    sauceColor: Color(0xFFE84A27),
    sauceHighlight: Color(0xFFFF984F),
    sauceNameAr: 'صوص البرجر والكاتشب',
    sauceNameEn: 'Burger Sauce',
    prepHintAr: 'اضغط بالسباتيولا عشان تشوي البرجر على الجريل! 🔥',
    prepHintEn: 'Press the spatula to sear the patty! 🔥',
    bakeHintAr: 'الجبنة الشيدر بتسيح على البرجر السخن! 🧀',
    bakeHintEn: 'Melting golden cheddar on the burger! 🧀',
    toppings: [
      _ToppingSpec('cheddar', '🧀', 'شيدر', 'Cheddar'),
      _ToppingSpec('lettuce', '🥬', 'خس', 'Lettuce'),
      _ToppingSpec('tomato', '🍅', 'طماطم', 'Tomato'),
      _ToppingSpec('pickle', '🥒', 'مخلل', 'Pickles'),
      _ToppingSpec('onion', '🧅', 'بصل', 'Onion'),
      _ToppingSpec('egg', '🍳', 'بيض', 'Egg'),
    ],
  ),
  cake(
    emoji: '🎂',
    titleAr: 'تورتة الحفلة',
    titleEn: 'Party Cake',
    subtitleAr: 'اخفق الكيكة وزيّنها بالكريمة والشموع!',
    subtitleEn: 'Whisk batter, frost & light candles!',
    accent: Color(0xFFEC4899),
    baseColor: Color(0xFFFDE6A8),
    bakedColor: Color(0xFFF3C66E),
    sauceColor: Color(0xFF6B3418),
    sauceHighlight: Color(0xFFA8643B),
    sauceNameAr: 'كريمة الشوكولاتة',
    sauceNameEn: 'Chocolate Frosting',
    prepHintAr: 'حرّك المضرب عشان تخفق عجينة التورتة الهشة! 🥣',
    prepHintEn: 'Whisk the fluffy cake batter! 🥣',
    bakeHintAr: 'التورتة بتتخبز وبتعلى وريحتها فانيليا تحفة! ✨',
    bakeHintEn: 'Baking a tall fluffy vanilla cake! ✨',
    toppings: [
      _ToppingSpec('cream', '🍦', 'كريمة', 'Cream'),
      _ToppingSpec('strawberry', '🍓', 'فراولة', 'Berry'),
      _ToppingSpec('cherry', '🍒', 'كريز', 'Cherry'),
      _ToppingSpec('sprinkles', '🌈', 'سبرنكلز', 'Sprinkles'),
      _ToppingSpec('choco', '🍫', 'شوكو', 'Choco'),
      _ToppingSpec('candle', '🕯️', 'شمعة', 'Candle'),
    ],
  ),
  donut(
    emoji: '🍩',
    titleAr: 'دونات ملون',
    titleEn: 'Glazed Donut',
    subtitleAr: 'شكّل حلقة الدونات وغطّسها في الصوص الوردي!',
    subtitleEn: 'Shape the ring & swirl sweet pink glaze!',
    accent: Color(0xFFF43F5E),
    baseColor: Color(0xFFF7D59C),
    bakedColor: Color(0xFFD9903B),
    sauceColor: Color(0xFFF45B9A),
    sauceHighlight: Color(0xFFFFA8CC),
    sauceNameAr: 'جليز الفراولة الوردي',
    sauceNameEn: 'Pink Strawberry Glaze',
    prepHintAr: 'شكّل حلقة الدونات المنفوشة بالنشّابة! 🍩',
    prepHintEn: 'Shape the puffy donut ring! 🍩',
    bakeHintAr: 'الدونات بيتحمّر وبيبقى دهبي ومقرمش! ✨',
    bakeHintEn: 'Baking golden & puffy! ✨',
    toppings: [
      _ToppingSpec('sprinkles', '🌈', 'سبرنكلز', 'Sprinkles'),
      _ToppingSpec('choco', '🍫', 'شوكو', 'Choco'),
      _ToppingSpec('star', '⭐', 'نجوم', 'Stars'),
      _ToppingSpec('strawberry', '🍓', 'فراولة', 'Berry'),
      _ToppingSpec('nuts', '🥜', 'بندق', 'Nuts'),
      _ToppingSpec('cream', '🍦', 'فانيليا', 'Vanilla'),
    ],
  ),
  pancakes(
    emoji: '🥞',
    titleAr: 'بان كيك بالعسل',
    titleEn: 'Honey Pancakes',
    subtitleAr: 'اقلب البان كيك الدهبي وغرّقه عسل وفواكه!',
    subtitleEn: 'Flip fluffy pancakes & pour golden syrup!',
    accent: Color(0xFFF59E0B),
    baseColor: Color(0xFFFCE2A6),
    bakedColor: Color(0xFFD6882C),
    sauceColor: Color(0xFFD97706),
    sauceHighlight: Color(0xFFFFD54F),
    sauceNameAr: 'العسل والقيقب الدهبي',
    sauceNameEn: 'Golden Honey Syrup',
    prepHintAr: 'اقلب البان كيك على الطاسة عشان يترصّ طبقات دهبية! 🍳',
    prepHintEn: 'Flip golden pancakes on the skillet! 🍳',
    bakeHintAr: 'العسل والزبدة بيسيحوا على البان كيك السخن! 🍯',
    bakeHintEn: 'Warming with melting butter & syrup! 🍯',
    toppings: [
      _ToppingSpec('butter', '🧈', 'زبدة', 'Butter'),
      _ToppingSpec('blueberry', '🫐', 'توت', 'Blueberry'),
      _ToppingSpec('banana', '🍌', 'موز', 'Banana'),
      _ToppingSpec('strawberry', '🍓', 'فراولة', 'Berry'),
      _ToppingSpec('cream', '🍦', 'كريمة', 'Cream'),
      _ToppingSpec('choco', '🍫', 'شوكو', 'Choco'),
    ],
  ),
  taco(
    emoji: '🌮',
    titleAr: 'تاكو مقرمش',
    titleEn: 'Crispy Taco',
    subtitleAr: 'حمّص التورتيلا واحشيها لحم وأفوكادو وجبنة!',
    subtitleEn: 'Toast tortilla & load with tasty fillings!',
    accent: Color(0xFF16A34A),
    baseColor: Color(0xFFF9DC8E),
    bakedColor: Color(0xFFE0A63A),
    sauceColor: Color(0xFF65A30D),
    sauceHighlight: Color(0xFFBEF264),
    sauceNameAr: 'صوص الأفوكادو والصلصة',
    sauceNameEn: 'Guacamole Salsa',
    prepHintAr: 'حمّص عيش التورتيلا على الصاج السخن! 🌮',
    prepHintEn: 'Toast the corn tortilla golden! 🌮',
    bakeHintAr: 'التاكو بيقرمش والجبنة بتسيح جواه! 🔥',
    bakeHintEn: 'Crisping the taco & melting cheese! 🔥',
    toppings: [
      _ToppingSpec('meat', '🥩', 'لحم مشوي', 'Beef'),
      _ToppingSpec('cheddar', '🧀', 'جبنة', 'Cheese'),
      _ToppingSpec('lettuce', '🥬', 'خس', 'Lettuce'),
      _ToppingSpec('tomato', '🍅', 'طماطم', 'Tomato'),
      _ToppingSpec('avocado', '🥑', 'أفوكادو', 'Avocado'),
      _ToppingSpec('corn', '🌽', 'ذرة', 'Corn'),
    ],
  );

  const _ChefRecipe({
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.accent,
    required this.baseColor,
    required this.bakedColor,
    required this.sauceColor,
    required this.sauceHighlight,
    required this.sauceNameAr,
    required this.sauceNameEn,
    required this.prepHintAr,
    required this.prepHintEn,
    required this.bakeHintAr,
    required this.bakeHintEn,
    required this.toppings,
  });

  final String emoji;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final Color accent;
  final Color baseColor;
  final Color bakedColor;
  final Color sauceColor;
  final Color sauceHighlight;
  final String sauceNameAr;
  final String sauceNameEn;
  final String prepHintAr;
  final String prepHintEn;
  final String bakeHintAr;
  final String bakeHintEn;
  final List<_ToppingSpec> toppings;
}

class _PlacedTopping {
  const _PlacedTopping(this.id, this.pos, this.bornAt, this.rot);
  final String id;
  final Offset pos;
  final double bornAt;
  final double rot;
}

class _KitchenParticle {
  _KitchenParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.r,
    required this.color,
    required this.life,
    this.gravity = 0.25,
  });

  double x;
  double y;
  double vx;
  double vy;
  double r;
  Color color;
  double life;
  double gravity;
}

/// Pro-animated 6-recipe Little Chef Kitchen with realistic vector-painted
/// dishes, custom cooking tools per recipe, unlimited glossy sauce spreading,
/// realistic hand-drawn ingredients, glowing stone oven, and bite eating!
class LittleChefGameScreen extends ConsumerStatefulWidget {
  const LittleChefGameScreen({super.key});

  @override
  ConsumerState<LittleChefGameScreen> createState() =>
      _LittleChefGameScreenState();
}

class _LittleChefGameScreenState extends ConsumerState<LittleChefGameScreen>
    with SingleTickerProviderStateMixin {
  final _rng = math.Random();
  late final AnimationController _sim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..addListener(_tick);

  _ChefStep _step = _ChefStep.menu;
  _ChefRecipe _recipe = _ChefRecipe.pizza;

  // Stage 1: Recipe-specific prep physics (rolling pin / grill spatula / whisk / skillet flip)
  int _prepTaps = 0;
  double _prepToolAnim = 0.0; // 1 -> 0 sweep
  double _doughSquish = 0.0; // 1 -> 0 elastic bounce
  bool _prepSweepRight = true;

  // Stage 2: Unlimited smooth glossy sauce strokes + live tool position
  final List<List<Offset>> _sauceStrokes = [];
  int _saucePointCount = 0;
  Offset? _toolNormPos;

  // Stage 3: Bouncy drop-in realistic painted toppings
  final List<_PlacedTopping> _placedToppings = [];
  String _activeToppingId = 'mozzarella';

  // Stage 4: Glowing oven / grill
  double _bakeProgress = 0.0;
  bool _sizzledMid = false;

  // Stage 5: Serve & playful bite interaction!
  int _bitesTaken = 0;
  int _dishesServed = 0;

  // Shared 60fps particle system
  final List<_KitchenParticle> _particles = [];
  double _time = 0.0;
  double _lastTick = 0.0;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _sim.repeat();
  }

  @override
  void dispose() {
    _sim.dispose();
    super.dispose();
  }

  void _spawnParticles(
    double nx,
    double ny, {
    required int count,
    required Color color,
    double speed = 0.22,
    double gravity = 0.35,
    double size = 5.5,
  }) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final sp = speed * (0.35 + _rng.nextDouble() * 0.75);
      _particles.add(
        _KitchenParticle(
          x: nx,
          y: ny,
          vx: math.cos(a) * sp,
          vy: math.sin(a) * sp - 0.08,
          r: size * (0.65 + _rng.nextDouble() * 0.7),
          color: color,
          life: 1.0,
          gravity: gravity,
        ),
      );
    }
  }

  void _tick() {
    final now = _sim.value * 60.0;
    var dt = now - _lastTick;
    _lastTick = now;
    if (dt < 0 || dt > 0.15) dt = 0.016;
    _time += dt;

    if (_prepToolAnim > 0) {
      _prepToolAnim = (_prepToolAnim - dt * 2.5).clamp(0.0, 1.0);
    }
    if (_doughSquish > 0) {
      _doughSquish = (_doughSquish - dt * 3.4).clamp(0.0, 1.0);
    }

    if (_step == _ChefStep.bake) {
      _bakeProgress = (_bakeProgress + dt / 3.4).clamp(0.0, 1.0);
      if (!_sizzledMid && _bakeProgress > 0.52) {
        _sizzledMid = true;
        GameSfx.sizzle();
      }
      if (_particles.length < 36 && _rng.nextDouble() < dt * 9) {
        _particles.add(
          _KitchenParticle(
            x: 0.22 + _rng.nextDouble() * 0.56,
            y: 0.84,
            vx: (_rng.nextDouble() - 0.5) * 0.08,
            vy: -(0.18 + _rng.nextDouble() * 0.18),
            r: 3.0 + _rng.nextDouble() * 3.5,
            color: _rng.nextBool()
                ? const Color(0xFFFFD54F)
                : const Color(0xFFFF7043),
            life: 1.0,
            gravity: -0.05,
          ),
        );
      }
      if (_bakeProgress >= 1.0) {
        _finishDish();
      }
    }

    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += p.gravity * dt;
      p.life -= dt * 1.45;
    }
    _particles.removeWhere((p) => p.life <= 0);

    _version++;
    if (mounted) setState(() {});
  }

  void _pickRecipe(_ChefRecipe recipe) {
    HapticFeedback.mediumImpact();
    GameSfx.pop();
    setState(() {
      _recipe = recipe;
      _step = _ChefStep.prep;
      _prepTaps = 0;
      _prepToolAnim = 0;
      _doughSquish = 0;
      _sauceStrokes.clear();
      _saucePointCount = 0;
      _toolNormPos = null;
      _placedToppings.clear();
      _activeToppingId = recipe.toppings.first.id;
      _bakeProgress = 0;
      _sizzledMid = false;
      _bitesTaken = 0;
      _particles.clear();
    });
  }

  void _doPrepAction() {
    if (_step != _ChefStep.prep) return;
    HapticFeedback.mediumImpact();
    if (_recipe == _ChefRecipe.burger || _recipe == _ChefRecipe.taco) {
      GameSfx.sizzle();
    } else {
      GameSfx.pop();
    }
    _prepTaps++;
    _prepToolAnim = 1.0;
    _doughSquish = 1.0;
    _prepSweepRight = !_prepSweepRight;

    // Recipe-specific prep particles (flour puffs, grill steam, vanilla droplets)
    final pColor = switch (_recipe) {
      _ChefRecipe.burger => const Color(0xFFFFCC80),
      _ChefRecipe.cake => const Color(0xFFFFF8DC),
      _ChefRecipe.pancakes => const Color(0xFFFFE082),
      _ChefRecipe.taco => const Color(0xFFFFF3C4),
      _ => const Color(0xFFFFFBF2),
    };
    _spawnParticles(
      0.50,
      0.52,
      count: 10,
      color: pColor,
      speed: 0.24,
      gravity: _recipe == _ChefRecipe.burger ? -0.14 : 0.12,
      size: 6.2,
    );
    if (_prepTaps >= 5) {
      Future<void>.delayed(const Duration(milliseconds: 340), () {
        if (!mounted || _step != _ChefStep.prep) return;
        GameSfx.snap();
        setState(() => _step = _ChefStep.sauce);
      });
    }
  }

  void _paintSauce(Offset local, Size size, {required bool startNew}) {
    if (_step != _ChefStep.sauce || size.width <= 0 || size.height <= 0) return;
    _toolNormPos = Offset(
      (local.dx / size.width).clamp(0.05, 0.95),
      (local.dy / size.height).clamp(0.05, 0.95),
    );
    final center = Offset(size.width / 2, size.height * 0.52);
    final radius = math.min(size.width, size.height) * 0.36;
    final rel = (local - center) / radius;
    if (rel.distance > 0.96) return;

    if (startNew || _sauceStrokes.isEmpty) {
      if (_saucePointCount < 450) {
        _sauceStrokes.add([rel]);
        _saucePointCount++;
      }
      HapticFeedback.selectionClick();
      _spawnParticles(
        _toolNormPos!.dx,
        _toolNormPos!.dy,
        count: 4,
        color: _recipe.sauceHighlight,
        speed: 0.16,
        gravity: 0.4,
        size: 4.0,
      );
    } else {
      final last = _sauceStrokes.last.last;
      if ((last - rel).distance < 0.045) return;
      if (_saucePointCount < 450) {
        _sauceStrokes.last.add(rel);
        _saucePointCount++;
      }
      if (_saucePointCount % 4 == 0) {
        HapticFeedback.selectionClick();
        _spawnParticles(
          _toolNormPos!.dx,
          _toolNormPos!.dy,
          count: 3,
          color: _recipe.sauceHighlight,
          speed: 0.14,
          gravity: 0.4,
          size: 3.5,
        );
      }
    }
  }

  void _pourExtraSauce() {
    if (_step != _ChefStep.sauce) return;
    HapticFeedback.mediumImpact();
    GameSfx.pop();
    final spiral = <Offset>[];
    for (var i = 0; i < 26; i++) {
      final t = i / 25.0;
      final angle = t * math.pi * 4.4 + _rng.nextDouble() * 0.25;
      final minR = _recipe == _ChefRecipe.donut ? 0.46 : 0.08;
      final r = minR + t * (0.72 - minR);
      spiral.add(Offset(math.cos(angle) * r, math.sin(angle) * r));
    }
    setState(() {
      _sauceStrokes.add(spiral);
      _saucePointCount += spiral.length;
    });
    _spawnParticles(
      0.5,
      0.52,
      count: 14,
      color: _recipe.sauceHighlight,
      speed: 0.26,
      gravity: 0.35,
      size: 5.0,
    );
  }

  void _goToToppings() {
    if (_step != _ChefStep.sauce) return;
    HapticFeedback.mediumImpact();
    GameSfx.snap();
    _toolNormPos = null;
    _spawnParticles(
      0.5,
      0.52,
      count: 14,
      color: const Color(0xFFFFD54F),
      speed: 0.28,
    );
    setState(() => _step = _ChefStep.toppings);
  }

  void _placeToppingAt(Offset local, Size size) {
    if (_step != _ChefStep.toppings || _placedToppings.length >= 26) return;
    final center = Offset(size.width / 2, size.height * 0.52);
    final radius = math.min(size.width, size.height) * 0.36;
    final rel = (local - center) / radius;
    if (rel.distance > 0.84) return;
    if (_recipe == _ChefRecipe.donut && rel.distance < 0.34) return;
    HapticFeedback.selectionClick();
    GameSfx.pop();
    _placedToppings.add(
      _PlacedTopping(
        _activeToppingId,
        rel,
        _time,
        (_rng.nextDouble() - 0.5) * 0.65,
      ),
    );
    _spawnParticles(
      local.dx / size.width,
      local.dy / size.height,
      count: 6,
      color: const Color(0xFFFFE082),
      speed: 0.18,
      size: 4.0,
    );
  }

  void _quickDropTopping(String id) {
    HapticFeedback.selectionClick();
    GameSfx.pop();
    final angle = _rng.nextDouble() * math.pi * 2;
    final minR = _recipe == _ChefRecipe.donut ? 0.44 : 0.12;
    final dist = minR + _rng.nextDouble() * (0.72 - minR);
    final rel = Offset(math.cos(angle) * dist, math.sin(angle) * dist);
    setState(() {
      _activeToppingId = id;
      if (_placedToppings.length < 26) {
        _placedToppings.add(
          _PlacedTopping(
            id,
            rel,
            _time,
            (_rng.nextDouble() - 0.5) * 0.65,
          ),
        );
      }
    });
    _spawnParticles(
      0.5 + rel.dx * 0.32,
      0.52 + rel.dy * 0.32,
      count: 6,
      color: const Color(0xFFFFE082),
      speed: 0.18,
      size: 4.0,
    );
  }

  void _startBaking() {
    HapticFeedback.mediumImpact();
    GameSfx.sizzle();
    setState(() {
      _step = _ChefStep.bake;
      _bakeProgress = 0.0;
      _sizzledMid = false;
    });
  }

  Future<void> _finishDish() async {
    if (_step == _ChefStep.serve) return;
    HapticFeedback.heavyImpact();
    GameSfx.win();
    setState(() {
      _step = _ChefStep.serve;
      _dishesServed++;
      _bitesTaken = 0;
    });
    _spawnParticles(
      0.5,
      0.48,
      count: 22,
      color: const Color(0xFFFFD54F),
      speed: 0.34,
      gravity: 0.25,
      size: 6.0,
    );
    final copy = ref.read(appCopyProvider);
    showConfettiBurst(context);
    try {
      await ref
          .read(starsProvider.notifier)
          .give(
            copy.t(
              'مطبخ الشيف ${_recipe.emoji}',
              'Little Chef ${_recipe.emoji}',
            ),
          );
    } catch (_) {}
    if (!mounted) return;
    showAppToast(
      context,
      copy.t(
        'تسلم إيدك يا شيف! ${_recipe.titleAr} تحفة + نجمة ⭐👨‍🍳',
        'Yummy! Delicious ${_recipe.titleEn} + a star ⭐👨‍🍳',
      ),
      celebrate: true,
    );
  }

  void _takeBite(Offset local, Size size) {
    if (_step != _ChefStep.serve || _bitesTaken >= 5) return;
    HapticFeedback.mediumImpact();
    GameSfx.pop();
    _bitesTaken++;
    _doughSquish = 0.85;
    _spawnParticles(
      (local.dx / size.width).clamp(0.15, 0.85),
      (local.dy / size.height).clamp(0.15, 0.85),
      count: 10,
      color: _recipe.bakedColor,
      speed: 0.26,
      gravity: 0.55,
      size: 4.8,
    );
    final copy = ref.read(appCopyProvider);
    if (_bitesTaken == 5) {
      GameSfx.win();
      showGameToast(
        context,
        emoji: '😋',
        message: copy.t('يمي! أكلتها كلها بالهنا والشفا!', 'Yum! All gone!'),
      );
    } else {
      showGameToast(
        context,
        emoji: '😋',
        message: copy.t('يمي! قطمة لذيذة!', 'Yum! Tasty bite!'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return KidsPlayFrame(
      title: copy.t('مطبخ الشيف الصغير 👨‍🍳', 'Little Chef Kitchen 👨‍🍳'),
      world: GameWorld.candy,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: _step == _ChefStep.menu
            ? _buildMenu(copy, ar, dark)
            : _buildCookingStage(copy, ar, dark),
      ),
    );
  }

  Widget _buildMenu(AppCopy copy, bool ar, bool dark) {
    return Column(
      children: [
        ArcadePromptPill(
          emoji: '👨‍🍳',
          accent: const Color(0xFFEA580C),
          text: _dishesServed > 0
              ? copy.t(
                  'طبخت $_dishesServed أطباق! اختار الأكلة الجاية 🍽️',
                  'Cooked $_dishesServed dishes! Pick your next one 🍽️',
                )
              : copy.t(
                  'اختار الأكلة اللي نفسك تطبخها النهاردة!',
                  'Pick what you want to cook today!',
                ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            physics: const BouncingScrollPhysics(),
            itemCount: _ChefRecipe.values.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.96,
            ),
            itemBuilder: (_, i) {
              final r = _ChefRecipe.values[i];
              return Pressable(
                onTap: () => _pickRecipe(r),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: dark
                          ? [
                              Color.lerp(
                                const Color(0xFF1E2235),
                                r.accent,
                                0.24,
                              )!,
                              const Color(0xFF161927),
                            ]
                          : [
                              Colors.white,
                              Color.lerp(Colors.white, r.accent, 0.14)!,
                            ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: r.accent.withValues(alpha: 0.45),
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: r.accent.withValues(alpha: 0.18),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 76,
                        height: 76,
                        child: CustomPaint(
                          painter: _MenuDishPreviewPainter(r),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ar ? r.titleAr : r.titleEn,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        ar ? r.subtitleAr : r.subtitleEn,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCookingStage(AppCopy copy, bool ar, bool dark) {
    final stepNum = switch (_step) {
      _ChefStep.prep => 1,
      _ChefStep.sauce => 2,
      _ChefStep.toppings => 3,
      _ChefStep.bake => 4,
      _ChefStep.serve => 5,
      _ChefStep.menu => 0,
    };

    final hint = switch (_step) {
      _ChefStep.prep => copy.t(
        '${_recipe.prepHintAr} ($_prepTaps/5)',
        '${_recipe.prepHintEn} ($_prepTaps/5)',
      ),
      _ChefStep.sauce => copy.t(
        'حط ${_recipe.sauceNameAr} براحتك بالمغرفة ولما تخلّص اضغط التالي! 🥄',
        'Spread as much ${_recipe.sauceNameEn} as you like, then tap Next! 🥄',
      ),
      _ChefStep.toppings => copy.t(
        'اختار المكونات ورصّها فوق ${_recipe.titleAr} بإيدك ✨',
        'Pick & place realistic toppings on your ${_recipe.titleEn} ✨',
      ),
      _ChefStep.bake => copy.t(_recipe.bakeHintAr, _recipe.bakeHintEn),
      _ChefStep.serve => _bitesTaken < 5
          ? copy.t(
              'جاهزة! اضغط على ${_recipe.titleAr} عشان تدوقها 😋',
              'Ready! Tap to take a yummy bite 😋',
            )
          : copy.t('بالهنا والشفا يا أشطر شيف! 🌟', 'All eaten! Best Chef! 🌟'),
      _ChefStep.menu => '',
    };

    return Column(
      children: [
        KidsRoundDots(filled: stepNum, total: 5, color: _recipe.accent),
        const SizedBox(height: 6),
        ArcadePromptPill(
          emoji: _recipe.emoji,
          accent: _recipe.accent,
          text: hint,
        ),
        const SizedBox(height: 10),

        // Pro 60fps Animated Realistic Kitchen Stage
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: _step == _ChefStep.bake
                    ? const Color(0xFFFF8F00)
                    : (dark ? const Color(0xFF4A3B32) : Colors.white),
                width: 4.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x30000000),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final sz = constraints.biggest;
                  return GestureDetector(
                    onTapDown: (d) {
                      if (_step == _ChefStep.prep) {
                        _doPrepAction();
                      } else if (_step == _ChefStep.sauce) {
                        _paintSauce(d.localPosition, sz, startNew: true);
                      } else if (_step == _ChefStep.toppings) {
                        _placeToppingAt(d.localPosition, sz);
                      } else if (_step == _ChefStep.serve) {
                        _takeBite(d.localPosition, sz);
                      }
                    },
                    onPanStart: (d) {
                      if (_step == _ChefStep.sauce) {
                        _paintSauce(d.localPosition, sz, startNew: true);
                      } else if (_step == _ChefStep.prep) {
                        _doPrepAction();
                      }
                    },
                    onPanUpdate: (d) {
                      if (_step == _ChefStep.sauce) {
                        _paintSauce(d.localPosition, sz, startNew: false);
                      }
                    },
                    onPanEnd: (_) {
                      if (_toolNormPos != null) {
                        setState(() => _toolNormPos = null);
                      }
                    },
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: sz,
                        painter: _ProChefKitchenPainter(
                          recipe: _recipe,
                          step: _step,
                          prepProgress: (_prepTaps / 5.0).clamp(0.0, 1.0),
                          prepToolAnim: _prepToolAnim,
                          prepSweepRight: _prepSweepRight,
                          doughSquish: _doughSquish,
                          sauceStrokes: _sauceStrokes,
                          toolNormPos: _toolNormPos,
                          toppings: _placedToppings,
                          bakeProgress: _bakeProgress,
                          bitesTaken: _bitesTaken,
                          particles: _particles,
                          t: _time,
                          dark: dark,
                          version: _version,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Bottom Controls per step
        if (_step == _ChefStep.sauce) ...[
          Row(
            children: [
              Pressable(
                onTap: _pourExtraSauce,
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _recipe.sauceColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _recipe.sauceColor.withValues(alpha: 0.45),
                      width: 1.8,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const EmojiIcon('🥄', size: 22),
                      const SizedBox(width: 6),
                      Text(
                        copy.t('زوّد صوص!', 'More sauce!'),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                          color: _recipe.sauceColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlowButton(
                  label: _saucePointCount >= 3
                      ? copy.t('خلّصت الصوص ← المكونات 🧀', 'Done! Next: Toppings 🧀')
                      : copy.t('ادهن الصوص الأول 🍅', 'Spread some sauce first 🍅'),
                  height: 54,
                  colors: _saucePointCount >= 3
                      ? const [Color(0xFF22C55E), Color(0xFF16A34A)]
                      : const [Color(0xFFBDBDBD), Color(0xFF9E9E9E)],
                  foreground: Colors.white,
                  onTap: _saucePointCount >= 3 ? _goToToppings : null,
                ),
              ),
            ],
          ),
        ] else if (_step == _ChefStep.toppings) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: cardColorOf(context).withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: hairlineOf(context)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final t in _recipe.toppings)
                  Pressable(
                    onTap: () => _quickDropTopping(t.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _activeToppingId == t.id
                            ? _recipe.accent.withValues(alpha: 0.18)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _activeToppingId == t.id
                              ? _recipe.accent
                              : Colors.transparent,
                          width: 2.0,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: CustomPaint(
                              painter: _SingleToppingIconPainter(t.id),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ar ? t.labelAr : t.labelEn,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: _activeToppingId == t.id
                                  ? _recipe.accent
                                  : mutedInkOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GlowButton(
            label: _placedToppings.length >= 3
                ? copy.t('دخّلها الفرن! 🔥', 'Cook it now! 🔥')
                : copy.t(
                    'ضيف على الأقل ٣ مكونات (${_placedToppings.length}/3)',
                    'Add at least 3 toppings (${_placedToppings.length}/3)',
                  ),
            height: 54,
            colors: _placedToppings.length >= 3
                ? const [Color(0xFFFF7043), Color(0xFFE64A19)]
                : const [Color(0xFFBDBDBD), Color(0xFF9E9E9E)],
            foreground: Colors.white,
            onTap: _placedToppings.length >= 3 ? _startBaking : null,
          ),
        ] else if (_step == _ChefStep.bake) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _bakeProgress,
              minHeight: 14,
              backgroundColor: Colors.orange.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFF6D00)),
            ),
          ),
        ] else if (_step == _ChefStep.serve) ...[
          GlowButton(
            label: copy.t('اعمل أكلة تانية! 👨‍🍳', 'Cook another dish! 👨‍🍳'),
            height: 56,
            colors: const [Color(0xFF22C55E), Color(0xFF16A34A)],
            foreground: Colors.white,
            onTap: () => setState(() => _step = _ChefStep.menu),
          ),
        ],
      ],
    );
  }
}

/// Realistic vector-painted dish preview icon for the 6-recipe Menu Grid.
class _MenuDishPreviewPainter extends CustomPainter {
  const _MenuDishPreviewPainter(this.recipe);
  final _ChefRecipe recipe;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    // Soft plate shadow
    canvas.drawCircle(
      c + const Offset(0, 4),
      r * 1.04,
      Paint()..color = const Color(0x22000000),
    );
    switch (recipe) {
      case _ChefRecipe.pizza:
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFFE3A244));
        canvas.drawCircle(c, r * 0.84, Paint()..color = const Color(0xFFD62828));
        canvas.drawCircle(
          c,
          r * 0.72,
          Paint()..color = const Color(0xFFFFF0B8).withValues(alpha: 0.72),
        );
        for (final o in const [
          Offset(-0.34, -0.26),
          Offset(0.32, -0.22),
          Offset(-0.18, 0.34),
          Offset(0.30, 0.28),
        ]) {
          _drawRealisticTopping(canvas, 'pepperoni', c + o * r, 0.55, 0);
        }
        _drawRealisticTopping(canvas, 'basil', c, 0.65, 0);
      case _ChefRecipe.burger:
        // Sesame burger crown top-down / stacked 3D view
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: c + Offset(0, r * 0.45),
              width: r * 1.75,
              height: r * 0.46,
            ),
            const Radius.circular(12),
          ),
          Paint()..color = const Color(0xFFD99542),
        );
        // Patty
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: c + Offset(0, r * 0.16),
              width: r * 1.82,
              height: r * 0.42,
            ),
            const Radius.circular(10),
          ),
          Paint()..color = const Color(0xFF5D2E18),
        );
        // Melted cheddar
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.85, c.dy - r * 0.04)
            ..lineTo(c.dx + r * 0.85, c.dy - r * 0.04)
            ..lineTo(c.dx + r * 0.65, c.dy + r * 0.24)
            ..lineTo(c.dx, c.dy + r * 0.10)
            ..lineTo(c.dx - r * 0.62, c.dy + r * 0.26)
            ..close(),
          Paint()..color = const Color(0xFFFFB703),
        );
        // Lettuce wave
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: c - Offset(0, r * 0.08),
              width: r * 1.88,
              height: r * 0.22,
            ),
            const Radius.circular(9),
          ),
          Paint()..color = const Color(0xFF4CAF50),
        );
        // Top dome bun
        canvas.drawArc(
          Rect.fromCenter(
            center: c - Offset(0, r * 0.10),
            width: r * 1.76,
            height: r * 1.32,
          ),
          math.pi,
          math.pi,
          true,
          Paint()..color = const Color(0xFFE8A44C),
        );
        for (final s in const [
          Offset(-0.35, -0.42),
          Offset(0.0, -0.52),
          Offset(0.36, -0.40),
          Offset(-0.16, -0.26),
          Offset(0.18, -0.26),
        ]) {
          canvas.drawOval(
            Rect.fromCenter(center: c + s * r, width: 5, height: 3),
            Paint()..color = const Color(0xFFFFF8E1),
          );
        }
      case _ChefRecipe.cake:
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFF6B3418));
        canvas.drawCircle(
          c,
          r * 0.88,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..color = const Color(0xFFFFF5E4),
        );
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          _drawRealisticTopping(
            canvas,
            'cream',
            c + Offset(math.cos(a), math.sin(a)) * r * 0.58,
            0.50,
            0,
          );
        }
        _drawRealisticTopping(canvas, 'strawberry', c, 0.72, 0);
      case _ChefRecipe.donut:
        final ring = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: c, radius: r)),
          Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.34)),
        );
        canvas.drawPath(ring, Paint()..color = const Color(0xFFD9903B));
        final glaze = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.88)),
          Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.38)),
        );
        canvas.drawPath(glaze, Paint()..color = const Color(0xFFF45B9A));
        _drawRealisticTopping(canvas, 'sprinkles', c + Offset(-r * 0.5, -r * 0.3), 0.7, 0);
        _drawRealisticTopping(canvas, 'sprinkles', c + Offset(r * 0.45, r * 0.35), 0.7, 0);
      case _ChefRecipe.pancakes:
        for (var i = 2; i >= 0; i--) {
          canvas.drawOval(
            Rect.fromCenter(
              center: c + Offset(0, (i - 1) * 7.0),
              width: r * 1.9,
              height: r * 1.25,
            ),
            Paint()..color = i == 0 ? const Color(0xFFD6882C) : const Color(0xFFE5A448),
          );
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: c - const Offset(0, 7),
            width: r * 1.1,
            height: r * 0.65,
          ),
          Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.85),
        );
        _drawRealisticTopping(canvas, 'butter', c - const Offset(0, 10), 0.65, 0);
      case _ChefRecipe.taco:
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFFE8B243));
        canvas.drawCircle(c, r * 0.80, Paint()..color = const Color(0xFF65A30D));
        _drawRealisticTopping(canvas, 'meat', c + Offset(-r * 0.25, -r * 0.15), 0.75, 0);
        _drawRealisticTopping(canvas, 'tomato', c + Offset(r * 0.26, -r * 0.10), 0.60, 0);
        _drawRealisticTopping(canvas, 'avocado', c + Offset(0, r * 0.28), 0.70, 0);
    }
  }

  @override
  bool shouldRepaint(covariant _MenuDishPreviewPainter old) =>
      old.recipe != recipe;
}

class _SingleToppingIconPainter extends CustomPainter {
  const _SingleToppingIconPainter(this.id);
  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    _drawRealisticTopping(
      canvas,
      id,
      Offset(size.width / 2, size.height / 2),
      0.88,
      0.0,
    );
  }

  @override
  bool shouldRepaint(covariant _SingleToppingIconPainter old) => old.id != id;
}

/// Shared realistic hand-painted ingredient renderer (NO flat emoji stickers!).
void _drawRealisticTopping(
  Canvas canvas,
  String id,
  Offset pos,
  double scale,
  double t,
) {
  canvas.save();
  canvas.translate(pos.dx, pos.dy);
  canvas.scale(scale);

  switch (id) {
    case 'mozzarella':
      // Organic melted milky-white mozzarella blob with creamy warm highlight
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 26, height: 19),
        Paint()..color = const Color(0xFFFFF8E1),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(5, 3), width: 15, height: 12),
        Paint()..color = const Color(0xFFFFECB3),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-4, -3), width: 10, height: 6),
        Paint()..color = Colors.white,
      );

    case 'pepperoni':
      // Deep crimson Italian pepperoni disc with crispy dark rim & fat speckles
      canvas.drawCircle(
        Offset.zero,
        13.5,
        Paint()..color = const Color(0xFF9B1C1C),
      );
      canvas.drawCircle(
        Offset.zero,
        11.8,
        Paint()..color = const Color(0xFFC82828),
      );
      final speck = Paint()..color = const Color(0xFFFFD8C2);
      for (final o in const [
        Offset(-4, -3),
        Offset(4, -4),
        Offset(2, 4),
        Offset(-5, 4),
        Offset(0, -1),
      ]) {
        canvas.drawCircle(o, 1.5, speck);
      }

    case 'olive':
      // Glossy sliced black olive ring
      canvas.drawCircle(
        Offset.zero,
        10.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0
          ..color = const Color(0xFF1F242D),
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 10.5),
        -2.3,
        1.1,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF6B7280),
      );

    case 'mushroom':
      // Sliced cream champignon mushroom silhouette
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, 5), width: 8, height: 11),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFE6D5C3),
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, 1), width: 24, height: 20),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFFD7C2AD),
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, 1), width: 17, height: 13),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFF8C6E58),
      );

    case 'pepper':
      // Crisp green bell pepper ring
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 22, height: 16),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..color = const Color(0xFF16A34A),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 17, height: 11),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF86EFAC),
      );

    case 'basil':
      // Fresh green Italian basil leaf with central vein
      final leaf = Path()
        ..moveTo(0, -13)
        ..quadraticBezierTo(11, -4, 0, 13)
        ..quadraticBezierTo(-11, -4, 0, -13);
      canvas.drawPath(leaf, Paint()..color = const Color(0xFF15803D));
      canvas.drawLine(
        const Offset(0, -9),
        const Offset(0, 10),
        Paint()
          ..color = const Color(0xFF86EFAC)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );

    case 'cheddar':
      // Golden melted square cheddar cheese slice
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 24, height: 22),
        const Radius.circular(4),
      );
      canvas.drawRRect(r, Paint()..color = const Color(0xFFFFB703));
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = const Color(0xFFFB8500),
      );
      canvas.drawLine(
        const Offset(-7, -6),
        const Offset(6, -6),
        Paint()
          ..color = const Color(0xFFFFE699)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );

    case 'lettuce':
      // Ruffled crisp vibrant green lettuce cluster
      final p = Paint()..color = const Color(0xFF4ADE80);
      final darkL = Paint()..color = const Color(0xFF16A34A);
      for (var i = 0; i < 5; i++) {
        final a = i * math.pi * 2 / 5;
        canvas.drawCircle(Offset(math.cos(a) * 6, math.sin(a) * 5), 7.5, darkL);
      }
      for (var i = 0; i < 5; i++) {
        final a = i * math.pi * 2 / 5 + 0.3;
        canvas.drawCircle(Offset(math.cos(a) * 4.5, math.sin(a) * 4), 6.2, p);
      }

    case 'tomato':
      // Juicy red sliced tomato with seed pockets
      canvas.drawCircle(Offset.zero, 13, Paint()..color = const Color(0xFFDC2626));
      canvas.drawCircle(Offset.zero, 10.2, Paint()..color = const Color(0xFFEF4444));
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2 + 0.4;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(math.cos(a) * 5, math.sin(a) * 5),
            width: 5.5,
            height: 3.5,
          ),
          Paint()..color = const Color(0xFFFCA5A5),
        );
      }
      canvas.drawCircle(Offset.zero, 2.4, Paint()..color = const Color(0xFFFEE2E2));

    case 'pickle':
      // Crinkle-cut green pickle disc
      canvas.drawCircle(Offset.zero, 11, Paint()..color = const Color(0xFF166534));
      canvas.drawCircle(Offset.zero, 8.8, Paint()..color = const Color(0xFF84CC16));
      for (final o in const [Offset(-3, -2), Offset(3, -1), Offset(0, 3)]) {
        canvas.drawCircle(o, 1.3, Paint()..color = const Color(0xFFECFCCB));
      }

    case 'onion':
      // Crisp translucent purple onion rings
      canvas.drawCircle(
        Offset.zero,
        11.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..color = const Color(0xFF9333EA),
      );
      canvas.drawCircle(
        Offset.zero,
        7.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = const Color(0xFFE9D5FF),
      );

    case 'egg':
      // Sunny-side-up fried egg!
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 26, height: 22),
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        const Offset(1, 0),
        7.2,
        Paint()..color = const Color(0xFFFFB703),
      );
      canvas.drawCircle(
        const Offset(-1.5, -2.5),
        2.2,
        Paint()..color = const Color(0xFFFFF8E1),
      );

    case 'cream':
      // Piped whipped cream rosette
      canvas.drawCircle(Offset.zero, 11.5, Paint()..color = const Color(0xFFFFFBF2));
      canvas.drawCircle(
        const Offset(0, -2),
        8.0,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset.zero,
        11.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFEADBC8),
      );
      canvas.drawCircle(
        const Offset(-1, -4),
        3.5,
        Paint()..color = const Color(0xFFFFFFFF),
      );

    case 'strawberry':
      // Heart-shaped red strawberry with yellow seeds & green cap
      final berry = Path()
        ..moveTo(0, 12)
        ..cubicTo(-13, 3, -12, -10, 0, -8)
        ..cubicTo(12, -10, 13, 3, 0, 12);
      canvas.drawPath(berry, Paint()..color = const Color(0xFFE11D48));
      for (final o in const [
        Offset(-4, -2),
        Offset(4, -2),
        Offset(0, 1),
        Offset(-3, 4),
        Offset(3, 4),
      ]) {
        canvas.drawCircle(o, 1.1, Paint()..color = const Color(0xFFFDE047));
      }
      // Green leafy crown
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -8.5), width: 12, height: 5),
        Paint()..color = const Color(0xFF16A34A),
      );

    case 'cherry':
      // Glossy ruby cherry with curved green stem
      canvas.drawPath(
        Path()
          ..moveTo(0, -6)
          ..quadraticBezierTo(5, -14, 10, -13),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF15803D),
      );
      canvas.drawCircle(const Offset(0, 2), 9.5, Paint()..color = const Color(0xFFBE123C));
      canvas.drawCircle(
        const Offset(-3, -1),
        2.8,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );

    case 'sprinkles':
      // Cluster of joyful rainbow sprinkles!
      const colors = [
        Color(0xFFEF4444),
        Color(0xFFF59E0B),
        Color(0xFF22C55E),
        Color(0xFF3B82F6),
        Color(0xFFEC4899),
      ];
      const pts = [
        (Offset(-7, -5), 0.5),
        (Offset(5, -6), -0.4),
        (Offset(-1, 0), 0.8),
        (Offset(7, 4), 0.2),
        (Offset(-6, 6), -0.6),
      ];
      for (var i = 0; i < pts.length; i++) {
        canvas.save();
        canvas.translate(pts[i].$1.dx, pts[i].$1.dy);
        canvas.rotate(pts[i].$2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 9, height: 3.4),
            const Radius.circular(2),
          ),
          Paint()..color = colors[i],
        );
        canvas.restore();
      }

    case 'choco':
      // Rich dark chocolate curls/chips
      for (final o in const [Offset(-5, -3), Offset(5, -2), Offset(0, 5)]) {
        canvas.drawCircle(o, 5.2, Paint()..color = const Color(0xFF3E1F0D));
        canvas.drawCircle(
          o + const Offset(-1.5, -1.5),
          1.5,
          Paint()..color = const Color(0xFF7A4426),
        );
      }

    case 'candle':
      // Striped birthday candle with live flickering golden flame!
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, 4), width: 7.5, height: 22),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF38BDF8),
      );
      for (final y in const [-2.0, 4.0, 10.0]) {
        canvas.drawLine(
          Offset(-3.5, y),
          Offset(3.5, y - 2),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2.0,
        );
      }
      final sway = math.sin(t * 14) * 1.6;
      final flame = Path()
        ..moveTo(0, -7)
        ..quadraticBezierTo(-5 + sway, -13, sway, -20)
        ..quadraticBezierTo(5 + sway, -13, 0, -7);
      canvas.drawPath(flame, Paint()..color = const Color(0xFFFF9800));
      canvas.drawCircle(
        Offset(sway * 0.4, -12),
        2.6,
        Paint()..color = const Color(0xFFFFF59D),
      );

    case 'star':
      // Edible golden sugar star
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final a = -math.pi / 2 + i * math.pi / 5;
        final rad = i.isEven ? 11.5 : 5.2;
        final pt = Offset(math.cos(a) * rad, math.sin(a) * rad);
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      p.close();
      canvas.drawPath(p, Paint()..color = const Color(0xFFFACC15));
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFD97706),
      );

    case 'nuts':
      // Toasted chopped hazelnuts
      for (final o in const [
        Offset(-6, -3),
        Offset(5, -4),
        Offset(0, 2),
        Offset(-4, 6),
        Offset(6, 5),
      ]) {
        canvas.drawOval(
          Rect.fromCenter(center: o, width: 6.5, height: 4.8),
          Paint()..color = const Color(0xFFC28246),
        );
      }

    case 'butter':
      // Melting golden butter pat
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 20, height: 18),
          const Radius.circular(4),
        ),
        Paint()..color = const Color(0xFFFFE066),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(-2, -2), width: 12, height: 8),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFFFF9C4),
      );

    case 'blueberry':
      // Plump deep-blue blueberries
      for (final o in const [Offset(-5, -2), Offset(5, -1), Offset(0, 5)]) {
        canvas.drawCircle(o, 6.2, Paint()..color = const Color(0xFF1D4ED8));
        canvas.drawCircle(
          o + const Offset(-1.8, -1.8),
          1.8,
          Paint()..color = const Color(0xFF93C5FD),
        );
      }

    case 'banana':
      // Creamy sliced banana disc
      canvas.drawCircle(Offset.zero, 11.5, Paint()..color = const Color(0xFFFDE68A));
      canvas.drawCircle(Offset.zero, 9.2, Paint()..color = const Color(0xFFFFFBEB));
      for (final o in const [Offset(-2, -1), Offset(2, -1), Offset(0, 2)]) {
        canvas.drawCircle(o, 1.0, Paint()..color = const Color(0xFFD97706));
      }

    case 'meat':
      // Savory charred grilled beef cubes
      for (final o in const [Offset(-5, -3), Offset(5, -1), Offset(-1, 5)]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: o, width: 11, height: 8.5),
            const Radius.circular(3.5),
          ),
          Paint()..color = const Color(0xFF6B2D14),
        );
        canvas.drawLine(
          o + const Offset(-3, -2),
          o + const Offset(3, 2),
          Paint()
            ..color = const Color(0xFF3E180A)
            ..strokeWidth = 1.6,
        );
      }

    case 'avocado':
      // Creamy green avocado crescent slice
      canvas.drawArc(
        Rect.fromCenter(center: Offset.zero, width: 24, height: 18),
        0.2,
        math.pi - 0.4,
        true,
        Paint()..color = const Color(0xFF15803D),
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, -1), width: 20, height: 14),
        0.2,
        math.pi - 0.4,
        true,
        Paint()..color = const Color(0xFFA3E635),
      );

    case 'corn':
      // Sweet golden corn kernels
      for (final o in const [
        Offset(-6, -3),
        Offset(1, -5),
        Offset(6, -1),
        Offset(-4, 4),
        Offset(3, 5),
      ]) {
        canvas.drawOval(
          Rect.fromCenter(center: o, width: 6.2, height: 5.2),
          Paint()..color = const Color(0xFFFACC15),
        );
      }
  }

  canvas.restore();
}

class _ProChefKitchenPainter extends CustomPainter {
  const _ProChefKitchenPainter({
    required this.recipe,
    required this.step,
    required this.prepProgress,
    required this.prepToolAnim,
    required this.prepSweepRight,
    required this.doughSquish,
    required this.sauceStrokes,
    required this.toolNormPos,
    required this.toppings,
    required this.bakeProgress,
    required this.bitesTaken,
    required this.particles,
    required this.t,
    required this.dark,
    required this.version,
  });

  final _ChefRecipe recipe;
  final _ChefStep step;
  final double prepProgress;
  final double prepToolAnim;
  final bool prepSweepRight;
  final double doughSquish;
  final List<List<Offset>> sauceStrokes;
  final Offset? toolNormPos;
  final List<_PlacedTopping> toppings;
  final double bakeProgress;
  final int bitesTaken;
  final List<_KitchenParticle> particles;
  final double t;
  final bool dark;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h * 0.52);
    final baseR = math.min(w, h) * 0.36;

    // 1. Kitchen Countertop OR Cozy Glowing Brick Oven Backdrop
    if (step == _ChefStep.bake) {
      _drawOvenInterior(canvas, size);
    } else {
      _drawKitchenCounter(canvas, size);
    }

    // 2. Dish surface: Porcelain platter / Cast-iron grill / Skillet / Wooden board
    _drawSurfaceUnderDish(canvas, center, baseR);

    // 3. Dish Base + Clipped Sauce + Realistic Painted Toppings + Bites!
    if (bitesTaken < 5) {
      canvas.save();
      if (bitesTaken > 0 && step == _ChefStep.serve) {
        final fullClip = Path()..addRect(Offset.zero & size);
        final bites = Path();
        const biteAngles = [-0.5, 0.4, 1.35, 2.4];
        for (var i = 0; i < math.min(bitesTaken, biteAngles.length); i++) {
          final a = biteAngles[i];
          final bx = center.dx + math.cos(a) * baseR * 0.78;
          final by = center.dy + math.sin(a) * baseR * 0.78;
          bites.addOval(
            Rect.fromCircle(center: Offset(bx, by), radius: baseR * 0.42),
          );
        }
        canvas.clipPath(Path.combine(PathOperation.difference, fullClip, bites));
      }

      final expand = step == _ChefStep.prep
          ? (0.62 + prepProgress * 0.38)
          : 1.0;
      final squishX =
          1.0 + math.sin(doughSquish * math.pi * 2) * 0.08 * doughSquish;
      final squishY =
          1.0 - math.sin(doughSquish * math.pi * 2) * 0.06 * doughSquish;
      final dishR = baseR * expand;

      final crustColor = Color.lerp(
        recipe.baseColor,
        recipe.bakedColor,
        step == _ChefStep.serve ? 1.0 : bakeProgress,
      )!;

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(squishX, squishY);
      canvas.translate(-center.dx, -center.dy);

      // Draw authentic recipe-specific base shape!
      _drawDishBase(canvas, center, dishR, crustColor);

      // 4. Smooth connected glossy sauce / glaze / syrup clipped inside dish!
      canvas.save();
      canvas.clipPath(_dishInnerClipPath(center, dishR));
      final sauceBase = Paint()
        ..color = recipe.sauceColor.withValues(alpha: 0.96)
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseR * 0.54
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final sauceGloss = Paint()
        ..color = recipe.sauceHighlight.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseR * 0.16
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      for (final stroke in sauceStrokes) {
        if (stroke.isEmpty) continue;
        if (stroke.length == 1) {
          final p = center + stroke.first * baseR;
          canvas.drawCircle(
            p,
            baseR * 0.27,
            Paint()..color = recipe.sauceColor.withValues(alpha: 0.96),
          );
          canvas.drawCircle(
            p + const Offset(-5, -5),
            baseR * 0.09,
            Paint()..color = recipe.sauceHighlight.withValues(alpha: 0.38),
          );
          continue;
        }
        final path = Path();
        final p0 = center + stroke.first * baseR;
        path.moveTo(p0.dx, p0.dy);
        for (var i = 1; i < stroke.length; i++) {
          final pi = center + stroke[i] * baseR;
          path.lineTo(pi.dx, pi.dy);
        }
        canvas.drawPath(path, sauceBase);
        canvas.drawPath(path, sauceGloss);
      }
      canvas.restore();

      // 5. Realistic Hand-Painted Bouncy Drop-In Toppings!
      for (final top in toppings) {
        final age = (t - top.bornAt).clamp(0.0, 0.45) / 0.45;
        final dropY = (1.0 - Curves.easeOutCubic.transform(age)) * -34.0;
        final bounceScale = age < 1.0
            ? (1.0 + math.sin(age * math.pi * 2) * 0.22 * (1.0 - age))
            : 1.0;
        final pos = center + top.pos * baseR;

        // Soft drop shadow on food
        canvas.drawOval(
          Rect.fromCenter(
            center: pos + const Offset(0, 7),
            width: 24 * bounceScale,
            height: 10 * bounceScale,
          ),
          Paint()..color = const Color(0x30000000),
        );

        canvas.save();
        canvas.translate(pos.dx, pos.dy + dropY);
        canvas.rotate(top.rot);
        _drawRealisticTopping(canvas, top.id, Offset.zero, bounceScale * 1.12, t);
        canvas.restore();
      }

      // 6. Crispy Pizza Slice Cut Lines when Served!
      if (recipe == _ChefRecipe.pizza && step == _ChefStep.serve) {
        final cutP = Paint()
          ..color = const Color(0x665D2E0C)
          ..strokeWidth = 2.0;
        for (var i = 0; i < 3; i++) {
          final a = i * math.pi / 3;
          canvas.drawLine(
            center + Offset(math.cos(a), math.sin(a)) * dishR * 0.94,
            center - Offset(math.cos(a), math.sin(a)) * dishR * 0.94,
            cutP,
          );
        }
      }

      // 7. Sizzling melted cheese/glaze bubbles during baking!
      if (step == _ChefStep.bake && bakeProgress > 0.25) {
        final bubP = Paint()
          ..color = const Color(0xFFFFF3C4).withValues(alpha: 0.55);
        for (var i = 0; i < 6; i++) {
          final a = i * 1.1 + 0.4;
          final r0 = baseR * (0.28 + (i % 3) * 0.16);
          final bp = center + Offset(math.cos(a) * r0, math.sin(a) * r0);
          final br = 4.0 + 4.5 * ((math.sin(t * 6 + i * 2) + 1) / 2);
          canvas.drawCircle(bp, br, bubP);
        }
      }

      canvas.restore(); // end squish
      canvas.restore(); // end bite clip
    }

    // 8. Interactive Recipe-Specific Prep Tool (Rolling Pin / Spatula / Whisk)!
    if (step == _ChefStep.prep) {
      _drawPrepTool(canvas, center, baseR);
    }

    // 9. Interactive Sauce Ladle / Spatula following child's fingertip!
    if (step == _ChefStep.sauce) {
      final pos = toolNormPos != null
          ? Offset(toolNormPos!.dx * w, toolNormPos!.dy * h)
          : center + Offset(math.sin(t * 2.2) * 26, math.cos(t * 2.2) * 18);
      _drawSauceLadle(canvas, pos);
    }

    // 10. Oven Glass Door Sheen, Countdown Dial & Rising Steam!
    if (step == _ChefStep.bake) {
      _drawOvenGlassAndSteam(canvas, size, center, baseR);
    }

    // 11. 60fps Particles (flour clouds, sauce droplets, embers, crumbs)
    for (final p in particles) {
      final alpha = p.life.clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.x * w, p.y * h),
        p.r * (0.4 + 0.6 * alpha),
        Paint()..color = p.color.withValues(alpha: alpha),
      );
    }
  }

  void _drawSurfaceUnderDish(Canvas canvas, Offset center, double baseR) {
    if (step == _ChefStep.serve) {
      canvas.drawCircle(
        center + const Offset(0, 10),
        baseR * 1.16,
        Paint()..color = const Color(0x30000000),
      );
      canvas.drawCircle(
        center,
        baseR * 1.15,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.3),
            colors: [Colors.white, Color(0xFFF3EFE8)],
          ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.15)),
      );
      canvas.drawCircle(
        center,
        baseR * 1.06,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..color = const Color(0xFFFFCA28),
      );
      return;
    }
    if (step == _ChefStep.bake) return;

    // Cast-iron grill / skillet for Burger, Pancakes, Taco during Prep!
    if (step == _ChefStep.prep &&
        (recipe == _ChefRecipe.burger ||
            recipe == _ChefRecipe.pancakes ||
            recipe == _ChefRecipe.taco)) {
      // Skillet handle
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(center.dx, center.dy + baseR * 1.15),
            width: 30,
            height: 54,
          ),
          const Radius.circular(12),
        ),
        Paint()..color = const Color(0xFF262A34),
      );
      canvas.drawCircle(
        center,
        baseR * 1.10,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFF3A404D), Color(0xFF1F232B)],
          ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.10)),
      );
      canvas.drawCircle(
        center,
        baseR * 1.04,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFF525A6B),
      );
      return;
    }

    // Wooden cutting board with handle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + baseR * 1.02),
          width: 34,
          height: 44,
        ),
        const Radius.circular(14),
      ),
      Paint()
        ..color = dark ? const Color(0xFF4E3727) : const Color(0xFFD19A5D),
    );
    canvas.drawCircle(
      center + const Offset(0, 7),
      baseR * 1.08,
      Paint()..color = const Color(0x243B2009),
    );
    canvas.drawCircle(
      center,
      baseR * 1.06,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF5D4230), Color(0xFF422E21)]
              : const [Color(0xFFF0C994), Color(0xFFD69F62)],
        ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.06)),
    );
  }

  Path _dishInnerClipPath(Offset center, double dishR) {
    if (recipe == _ChefRecipe.donut) {
      return Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: center, radius: dishR * 0.90)),
        Path()..addOval(Rect.fromCircle(center: center, radius: dishR * 0.34)),
      );
    }
    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: dishR * 0.88));
  }

  void _drawDishBase(
    Canvas canvas,
    Offset center,
    double dishR,
    Color crustColor,
  ) {
    switch (recipe) {
      case _ChefRecipe.donut:
        // Real ring donut with hollow center hole!
        final ring = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: center, radius: dishR)),
          Path()..addOval(Rect.fromCircle(center: center, radius: dishR * 0.32)),
        );
        canvas.drawPath(
          ring,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Color.lerp(crustColor, Colors.white, 0.25)!,
                crustColor,
                Color.lerp(crustColor, const Color(0xFF8C4A0C), 0.30)!,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: dishR)),
        );

      case _ChefRecipe.burger:
        // Golden toasted sesame bun base + juicy seared beef patty with char marks!
        if (step != _ChefStep.prep) {
          canvas.drawCircle(
            center,
            dishR * 1.02,
            Paint()
              ..shader = const RadialGradient(
                center: Alignment(-0.25, -0.25),
                colors: [Color(0xFFF4BD6A), Color(0xFFD99038)],
              ).createShader(Rect.fromCircle(center: center, radius: dishR)),
          );
          // Tiny sesame seeds peeking around bun edge
          for (var i = 0; i < 12; i++) {
            final a = i * math.pi / 6;
            canvas.drawCircle(
              center + Offset(math.cos(a), math.sin(a)) * dishR * 0.93,
              2.2,
              Paint()..color = const Color(0xFFFFF8E1),
            );
          }
        }
        final searColor = Color.lerp(
          const Color(0xFF9E5A3C),
          const Color(0xFF5D2E18),
          step == _ChefStep.prep ? prepProgress : 1.0,
        )!;
        canvas.drawCircle(
          center,
          dishR * 0.88,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.2, -0.2),
              colors: [
                Color.lerp(searColor, const Color(0xFFB56E4B), 0.25)!,
                searColor,
                const Color(0xFF3E1C0D),
              ],
            ).createShader(Rect.fromCircle(center: center, radius: dishR * 0.88)),
        );
        // Authentic dark diagonal grill sear marks!
        final grillAlpha = step == _ChefStep.prep ? prepProgress : 0.9;
        if (grillAlpha > 0.15) {
          final grillP = Paint()
            ..color = const Color(0xFF2B1106).withValues(alpha: grillAlpha * 0.65)
            ..strokeWidth = 6.5
            ..strokeCap = StrokeCap.round;
          for (final off in const [-0.42, -0.14, 0.14, 0.42]) {
            canvas.drawLine(
              center + Offset(-dishR * 0.56, dishR * off - 12),
              center + Offset(dishR * 0.56, dishR * off + 12),
              grillP,
            );
          }
        }

      case _ChefRecipe.pancakes:
        // Fluffy 3-layer stacked golden pancakes!
        final layers = step == _ChefStep.prep
            ? (1 + (prepProgress * 2.5).floor()).clamp(1, 3)
            : 3;
        for (var i = layers - 1; i >= 0; i--) {
          final dy = (i - (layers - 1) / 2) * 8.0;
          final rLayer = dishR * (1.0 - i * 0.04);
          canvas.drawCircle(
            center + Offset(0, dy + 4),
            rLayer,
            Paint()..color = const Color(0x22000000),
          );
          canvas.drawCircle(
            center + Offset(0, dy),
            rLayer,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.2, -0.2),
                colors: [
                  Color.lerp(crustColor, const Color(0xFFFFF3C4), 0.28)!,
                  crustColor,
                  Color.lerp(crustColor, const Color(0xFF9C5412), 0.34)!,
                ],
              ).createShader(
                Rect.fromCircle(center: center + Offset(0, dy), radius: rLayer),
              ),
          );
        }

      case _ChefRecipe.taco:
        // Warm golden corn tortilla with authentic toasted char spots!
        canvas.drawCircle(
          center,
          dishR,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Color.lerp(crustColor, const Color(0xFFFFF3C4), 0.25)!,
                crustColor,
                Color.lerp(crustColor, const Color(0xFFAE6E14), 0.28)!,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: dishR)),
        );
        final spotAlpha = step == _ChefStep.prep ? prepProgress : 0.85;
        if (spotAlpha > 0.1) {
          final spotP = Paint()
            ..color = const Color(0xFF8C5310).withValues(alpha: spotAlpha * 0.35);
          for (final o in const [
            Offset(-0.45, -0.30),
            Offset(0.38, -0.40),
            Offset(-0.30, 0.42),
            Offset(0.45, 0.25),
            Offset(0.05, -0.10),
          ]) {
            canvas.drawOval(
              Rect.fromCenter(center: center + o * dishR, width: 18, height: 11),
              spotP,
            );
          }
        }

      case _ChefRecipe.cake:
      case _ChefRecipe.pizza:
        // Golden outer puffy crust / fluffy sponge cake with 3D shading
        canvas.drawCircle(
          center,
          dishR,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.25, -0.25),
              colors: [
                Color.lerp(crustColor, Colors.white, 0.25)!,
                crustColor,
                Color.lerp(crustColor, const Color(0xFF8C4A0C), 0.28)!,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: dishR)),
        );
        canvas.drawCircle(
          center,
          dishR * 0.87,
          Paint()..color = Color.lerp(crustColor, Colors.white, 0.22)!,
        );
        if (recipe == _ChefRecipe.cake) {
          // Scalloped cream piping edge on cake!
          for (var i = 0; i < 16; i++) {
            final a = i * math.pi / 8;
            canvas.drawCircle(
              center + Offset(math.cos(a), math.sin(a)) * dishR * 0.94,
              7.5,
              Paint()..color = const Color(0xFFFFFBF2),
            );
          }
        }
    }
  }

  void _drawPrepTool(Canvas canvas, Offset center, double baseR) {
    final sweep = prepToolAnim > 0
        ? math.sin(prepToolAnim * math.pi) * (prepSweepRight ? 1.0 : -1.0)
        : math.sin(t * 2.5) * 0.14;

    if (recipe == _ChefRecipe.burger ||
        recipe == _ChefRecipe.pancakes ||
        recipe == _ChefRecipe.taco) {
      // Metallic Grill Spatula!
      final spCenter = center + Offset(sweep * baseR * 0.35, -baseR * 0.18);
      canvas.save();
      canvas.translate(spCenter.dx, spCenter.dy);
      canvas.rotate(-0.35 + sweep * 0.25);
      // Handle
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, 16, 12, 58),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFF334155),
      );
      // Slotted metal blade
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, -10), width: 46, height: 52),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFFCBD5E1),
      );
      for (final x in const [-12.0, 0.0, 12.0]) {
        canvas.drawLine(
          Offset(x, -26),
          Offset(x, 6),
          Paint()
            ..color = const Color(0xFF475569)
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.restore();
      return;
    }

    if (recipe == _ChefRecipe.cake) {
      // Spinning Metallic Balloon Whisk!
      final wCenter = center +
          Offset(
            math.cos(t * 5 + prepToolAnim * 8) * baseR * 0.26,
            math.sin(t * 5 + prepToolAnim * 8) * baseR * 0.20,
          );
      canvas.save();
      canvas.translate(wCenter.dx, wCenter.dy);
      canvas.rotate(0.45);
      for (var i = 0; i < 4; i++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(0, 6),
            width: 14.0 + i * 7.0,
            height: 36,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = const Color(0xFF94A3B8),
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -46, 12, 34),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFEC4899),
      );
      canvas.restore();
      return;
    }

    // 3D Wooden Rolling Pin (Pizza & Donut)
    final pinCenter = center + Offset(0, sweep * baseR * 0.56);
    canvas.save();
    canvas.translate(pinCenter.dx, pinCenter.dy);
    canvas.rotate(sweep * 0.14);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(0, 10),
          width: baseR * 1.48,
          height: 26,
        ),
        const Radius.circular(13),
      ),
      Paint()..color = const Color(0x26000000),
    );
    for (final side in const [-1.0, 1.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(side * baseR * 0.86, 0),
            width: 30,
            height: 15,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF9E5A28),
      );
    }
    final barrel = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: baseR * 1.46,
        height: 28,
      ),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      barrel,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6D2A2), Color(0xFFCF9154), Color(0xFF9C5E28)],
        ).createShader(barrel.outerRect),
    );
    canvas.drawLine(
      Offset(-baseR * 0.58, -6),
      Offset(baseR * 0.58, -6),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _drawKitchenCounter(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF282220), Color(0xFF1D1817)]
              : const [Color(0xFFFFF5E8), Color(0xFFF6DEC2)],
        ).createShader(Offset.zero & size),
    );
    final tileH = h * 0.24;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, tileH),
      Paint()
        ..color = dark
            ? const Color(0xFF332B29)
            : const Color(0xFFFFFBF4),
    );
    final grout = Paint()
      ..color = dark
          ? Colors.white.withValues(alpha: 0.06)
          : const Color(0xFFEBD9C3)
      ..strokeWidth = 1.2;
    for (double y = 26; y < tileH; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grout);
    }
    for (double x = 0; x < w; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, tileH), grout);
    }
    canvas.drawLine(
      Offset(0, tileH),
      Offset(w, tileH),
      Paint()
        ..color = dark ? const Color(0xFF52443E) : const Color(0xFFD9B68C)
        ..strokeWidth = 3,
    );
  }

  void _drawOvenInterior(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final glow = 0.78 + 0.22 * math.sin(t * 7.5);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.35),
          radius: 0.95,
          colors: [
            Color.lerp(const Color(0xFFFF8F00), const Color(0xFFFFB300), glow)!,
            const Color(0xFF7C2D12),
            const Color(0xFF27130D),
          ],
        ).createShader(Offset.zero & size),
    );
    final rackY = h * 0.74;
    final rackP = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 4;
    canvas.drawLine(Offset(18, rackY), Offset(w - 18, rackY), rackP);
    for (var i = 0; i < 6; i++) {
      final fx = w * (0.16 + i * 0.135);
      final fh = 22 + 12 * math.sin(t * 11 + i * 1.4).abs();
      final flame = Path()
        ..moveTo(fx - 12, h)
        ..quadraticBezierTo(fx - 4, h - fh, fx, h - fh - 10)
        ..quadraticBezierTo(fx + 4, h - fh, fx + 12, h)
        ..close();
      canvas.drawPath(
        flame,
        Paint()..color = const Color(0xFFFFD54F).withValues(alpha: 0.82),
      );
    }
  }

  void _drawSauceLadle(Canvas canvas, Offset pos) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(-0.52);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, -5, 58, 10),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF9E5A28),
    );
    canvas.drawCircle(
      Offset.zero,
      19,
      Paint()..color = const Color(0xFFCBD5E1),
    );
    canvas.drawCircle(
      Offset.zero,
      14,
      Paint()..color = recipe.sauceColor,
    );
    canvas.drawCircle(
      const Offset(-4, -4),
      4.5,
      Paint()..color = recipe.sauceHighlight.withValues(alpha: 0.7),
    );
    canvas.restore();
  }

  void _drawOvenGlassAndSteam(
    Canvas canvas,
    Size size,
    Offset center,
    double baseR,
  ) {
    final w = size.width;
    final h = size.height;
    final sheen = Path()
      ..moveTo(w * 0.08, 0)
      ..lineTo(w * 0.24, 0)
      ..lineTo(w * 0.04, h * 0.52)
      ..lineTo(0, h * 0.36)
      ..close();
    canvas.drawPath(
      sheen,
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );

    final steamP = Paint()
      ..color = Colors.white.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final bx = center.dx + (i - 1) * baseR * 0.42;
      final path = Path();
      for (var s = 0; s <= 12; s++) {
        final u = s / 12.0;
        final sy = center.dy - baseR * 0.3 - u * 54;
        final sx = bx + math.sin(u * 5 + t * 5 + i) * 7;
        if (s == 0) {
          path.moveTo(sx, sy);
        } else {
          path.lineTo(sx, sy);
        }
      }
      canvas.drawPath(path, steamP);
    }

    final dialC = Offset(w - 42, 42);
    canvas.drawCircle(dialC, 25, Paint()..color = const Color(0xCC1E1B18));
    canvas.drawArc(
      Rect.fromCircle(center: dialC, radius: 21),
      -math.pi / 2,
      math.pi * 2 * bakeProgress,
      false,
      Paint()
        ..color = const Color(0xFFFFB300)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: '${(bakeProgress * 100).round()}%',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, dialC - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ProChefKitchenPainter old) =>
      old.version != version ||
      old.step != step ||
      old.recipe != recipe ||
      old.dark != dark;
}
