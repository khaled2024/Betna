import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/dates.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/motion.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../logic/lunch_days.dart';
import 'lunch_pack_art.dart';

void openLunchPack(
  BuildContext context, {
  List<PackFood> foods = const [],
  DateTime? targetDate,
}) {
  Navigator.push(
    context,
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 460),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) =>
          LunchPackScreen(initialFoods: foods, targetDate: targetDate),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class LunchPackScreen extends ConsumerStatefulWidget {
  const LunchPackScreen({
    super.key,
    this.initialFoods = const [],
    this.targetDate,
  });

  final List<PackFood> initialFoods;
  final DateTime? targetDate;

  @override
  ConsumerState<LunchPackScreen> createState() => _LunchPackScreenState();
}

class _LunchPackScreenState extends ConsumerState<LunchPackScreen>
    with TickerProviderStateMixin {
  late final AnimationController _motion;
  late final AnimationController _lid;
  late final CurvedAnimation _lidMotion;
  late final AnimationController _reveal;
  final List<PackFood> _packed = [];
  final Map<LunchCorner, List<PackFood>> _shown = {
    for (final corner in LunchCorner.values) corner: [...corner.foods],
  };
  PackFood? _flying;
  LunchCorner? _blocked;
  LunchCorner _activeCorner = LunchCorner.veg;
  var _chopCount = 0;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _motion.addListener(_onTick);
    _motion.addStatusListener(_onStatus);
    _lid = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1080),
    );
    _lidMotion = CurvedAnimation(
      parent: _lid,
      curve: Curves.easeInOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 980),
      value: widget.initialFoods.isEmpty ? 1 : 0,
    );
    for (final food in widget.initialFoods) {
      final row = _shown[food.corner]!;
      if (!row.contains(food)) row.add(food);
    }
    FoodArt.load().then((_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _openLid());
  }

  void _openLid() {
    if (!mounted) return;
    if (reduceMotion(context)) {
      setState(() {
        for (final food in widget.initialFoods) {
          if (!_packed.contains(food)) _packed.add(food);
        }
        _lid.value = 1;
        _reveal.value = 1;
      });
      return;
    }
    _lid.forward().whenComplete(() {
      if (!mounted || widget.initialFoods.isEmpty) return;
      setState(() {
        for (final food in widget.initialFoods) {
          if (!_packed.contains(food)) _packed.add(food);
        }
      });
      _reveal.forward(from: 0);
      HapticFeedback.lightImpact();
    });
  }

  void _toggleLid() {
    if (reduceMotion(context)) {
      setState(() => _lid.value = _lid.value > 0.5 ? 0 : 1);
      return;
    }
    if (_lid.value > 0.5) {
      _lid.reverse();
    } else {
      _lid.forward();
    }
    HapticFeedback.selectionClick();
  }

  void _onTick() {
    if (_flying == null) return;
    final t = _motion.value;
    // Sync haptic feedback with the 3 knife chops + soft landing
    if (_chopCount == 0 && t >= 0.22) {
      _chopCount = 1;
      HapticFeedback.mediumImpact();
    } else if (_chopCount == 1 && t >= 0.33) {
      _chopCount = 2;
      HapticFeedback.mediumImpact();
    } else if (_chopCount == 2 && t >= 0.45) {
      _chopCount = 3;
      HapticFeedback.heavyImpact();
    } else if (_chopCount == 3 && t >= 0.92) {
      _chopCount = 4;
      HapticFeedback.lightImpact();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (!mounted || status != AnimationStatus.completed || _flying == null) {
      return;
    }
    final food = _flying!;
    setState(() {
      if (!_packed.contains(food)) _packed.add(food);
      _flying = null;
    });
    HapticFeedback.selectionClick();
  }

  void _add(PackFood food) {
    if (_flying != null || _packed.contains(food)) return;
    final placed = _packed.where((item) => item.corner == food.corner).length;
    if (placed >= packSectionCap) {
      setState(() => _blocked = food.corner);
      return;
    }
    if (reduceMotion(context)) {
      setState(() {
        _packed.add(food);
        _blocked = null;
      });
      return;
    }
    setState(() {
      _flying = food;
      _chopCount = 0;
      _blocked = null;
    });
    _motion.forward(from: 0);
  }

  void _remove(PackFood food) {
    if (_flying == food) {
      _motion.stop();
      _motion.value = 0;
      setState(() => _flying = null);
      return;
    }
    if (_flying != null || !_packed.contains(food)) return;
    setState(() {
      _packed.remove(food);
      _blocked = null;
    });
  }

  void _toggleExtra(PackFood food) {
    final list = _shown[food.corner]!;
    if (list.contains(food)) {
      if (_flying == food) {
        _motion.stop();
        _motion.value = 0;
      }
      setState(() {
        list.remove(food);
        _packed.remove(food);
        if (_flying == food) _flying = null;
      });
      return;
    }
    setState(() => list.add(food));
  }

  Future<void> _openExtras(LunchCorner corner) {
    final copy = ref.read(appCopyProvider);
    final arabic = copy.isArabic;
    final dark = isDarkOf(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColorOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final chosen = _shown[corner]!;
            final width = MediaQuery.sizeOf(ctx).width;
            return SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: hairlineOf(context),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      corner.label(arabic),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      copy.g(
                        'اختاري المكوّنات، والعلبة تاخد ٤ في القسم',
                        'اختار المكوّنات، والعلبة تاخد ٤ في القسم',
                        'Pick ingredients, the box holds 4 in this section',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: corner.ink(dark),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final food in corner.extras)
                          SizedBox(
                            width: (width - 16 * 2 - 8) / 2,
                            child: _FoodChip(
                              food: food,
                              arabic: arabic,
                              dark: dark,
                              tag: 'extra',
                              done: chosen.contains(food),
                              checkMark: true,
                              dimmed: false,
                              onTap: () {
                                _toggleExtra(food);
                                setSheet(() {});
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveToTargetDate() async {
    final target = widget.targetDate;
    if (target == null || _packed.isEmpty || _flying != null) return;
    final copy = ref.read(appCopyProvider);
    HapticFeedback.mediumImpact();
    await ref
        .read(lunchDaysProvider.notifier)
        .save(target, List.of(_packed));
    if (!mounted) return;
    showAppToast(
      context,
      copy.g(
        'اتحفظت علبة ${copy.weekday(target.weekday)} 🍱',
        'اتحفظت علبة ${copy.weekday(target.weekday)} 🍱',
        'Saved for ${copy.weekday(target.weekday)} 🍱',
      ),
      icon: AppIcons.check,
      celebrate: true,
    );
  }

  Future<void> _saveForDay() async {
    if (_packed.isEmpty || _flying != null) return;
    final copy = ref.read(appCopyProvider);
    final saved = ref.read(lunchDaysProvider);
    final week = lunchWeekStart(DateTime.now());
    final day = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColorOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final today = DateTime.now().weekday;
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: hairlineOf(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    copy.g(
                      'احفظي العلبة في يوم',
                      'احفظ العلبة في يوم',
                      'Save the box on a day',
                    ),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    copy.g(
                      'اختاري اليوم، والعلبة تتحط مكان القديمة',
                      'اختار اليوم، والعلبة تتحط مكان القديمة',
                      'Pick a day. This box replaces the old one',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: mutedInkOf(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final weekday in weekdayOrder)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _DayChoice(
                        key: ValueKey('pack-day-$weekday'),
                        name: copy.weekday(weekday),
                        today: weekday == today,
                        filled: (saved[dateKey(lunchDateForWeekday(week, weekday))] ??
                                const [])
                            .isNotEmpty,
                        todayLabel: copy.g('النهاردة', 'النهاردة', 'Today'),
                        emptyLabel: copy.g('فاضي', 'فاضي', 'Empty'),
                        savedLabel: copy.g('متسجل', 'متسجل', 'Saved'),
                        onTap: () => Navigator.pop(ctx, weekday),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (day == null || !mounted) return;
    await ref
        .read(lunchDaysProvider.notifier)
        .save(lunchDateForWeekday(week, day), List.of(_packed));
    if (!mounted) return;
    showAppToast(
      context,
      copy.g(
        'اتحفظت ليوم ${copy.weekday(day)}',
        'اتحفظ ليوم ${copy.weekday(day)}',
        'Saved for ${copy.weekday(day)}',
      ),
      icon: AppIcons.check,
    );
  }

  void _clear() {
    _motion.stop();
    _motion.value = 0;
    setState(() {
      _packed.clear();
      _flying = null;
      _blocked = null;
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    _lidMotion.dispose();
    _lid.dispose();
    _reveal.dispose();
    super.dispose();
  }

  String _status(bool arabic, String Function(String, String, String) g) {
    final food = _flying;
    if (food != null) {
      final name = food.title(arabic);
      return g('$name بيتقطّع…', '$name بيتقطع…', '$name is being cut…');
    }
    if (_blocked != null) {
      return g(
        'القسم ده فيه ٤، شيلي واحد عشان تضيف',
        'القسم ده فيه ٤، شيل واحد عشان تضيف',
        'This corner already has 4, remove one to add',
      );
    }
    if (_packed.isEmpty) {
      return g(
        'اختاري مكوّن من تحت',
        'اختار مكوّن من تحت',
        'Pick an ingredient below',
      );
    }
    final shown = _shown.values.fold<int>(0, (n, list) => n + list.length);
    if (_packed.length == shown) {
      return g(
        'العلبة كاملة، اضغطي عشان تشيل',
        'العلبة كاملة، اضغط عشان تشيل',
        'The box is full, tap to remove',
      );
    }
    return g(
      'اضغطي على المكوّن عشان تشيله',
      'اضغط على المكوّن عشان تشيله',
      'Tap an ingredient to remove it',
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final arabic = copy.isArabic;
    final dark = isDarkOf(context);
    final canClear = _packed.isNotEmpty || _flying != null;
    final kidName = ref.watch(profilesProvider)[ProfileId.kid]!.name;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? [pageBgOf(context), pageBgOf(context)]
                : const [
                    Color(0xFFFFFAF4),
                    Color(0xFFFFF1E4),
                    Color(0xFFFFF8F2),
                  ],
          ),
        ),
        child: Column(
          children: [
            ScreenHeader(
              title: copy.g('رتّبي العلبة 🍱', 'رتّب العلبة 🍱', 'Pack the box 🍱'),
              subtitle: widget.targetDate != null
                  ? copy.t(
                      '${copy.weekday(widget.targetDate!.weekday)} • ${shortDate(widget.targetDate!)}',
                      '${copy.weekday(widget.targetDate!.weekday)} • ${shortDate(widget.targetDate!)}',
                    )
                  : copy.g(
                      'المكوّن يتقطّع ويروح لركنه',
                      'المكوّن يتقطع ويروح لركنه',
                      'Each ingredient is cut and lands in its corner',
                    ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _lid,
                    builder: (context, _) {
                      final shut = _lid.value < 0.5;
                      return CircleIconButton(
                        key: const ValueKey('pack-lid'),
                        icon: shut ? AppIcons.unlock : AppIcons.lock,
                        color: foodColor,
                        label: shut
                            ? copy.g('افتحي العلبة', 'افتح العلبة', 'Open the box')
                            : copy.g(
                                'اقفلي العلبة',
                                'اقفل العلبة',
                                'Close the box',
                              ),
                        onTap: _toggleLid,
                      );
                    },
                  ),
                  if (_packed.isNotEmpty && _flying == null) ...[
                    const SizedBox(width: 8),
                    CircleIconButton(
                      key: const ValueKey('pack-save'),
                      icon: AppIcons.calendar,
                      color: foodColor,
                      label: copy.g('احفظيها ليوم', 'احفظها ليوم', 'Save for a day'),
                      onTap: _saveForDay,
                    ),
                  ],
                  if (canClear) ...[
                    const SizedBox(width: 8),
                    CircleIconButton(
                      icon: AppIcons.trash,
                      color: foodColor,
                      label: copy.g('فضي العلبة', 'امسح العلبة', 'Empty the box'),
                      onTap: _clear,
                    ),
                  ],
                ],
              ),
            ),

            // Compact live status + 4-corner balance pill
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: dark
                      ? cardColorOf(context)
                      : Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: _flying != null
                        ? foodColor.withValues(alpha: 0.45)
                        : foodColor.withValues(alpha: 0.14),
                  ),
                  boxShadow: softShadowOf(context),
                ),
                child: Row(
                  children: [
                    Icon(
                      _flying != null
                          ? Icons.content_cut_rounded
                          : _packed.isEmpty
                          ? Icons.touch_app_rounded
                          : Icons.auto_awesome_rounded,
                      size: 16,
                      color: foodColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _status(arabic, copy.g),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _flying == null ? inkOf(context) : foodColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final corner in LunchCorner.values)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: _packed.any((f) => f.corner == corner)
                                  ? 14
                                  : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                color: _packed.any((f) => f.corner == corner)
                                    ? corner.ink(dark)
                                    : hairlineOf(context),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Hero Bento Box
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final room = math.min(24.0, constraints.maxHeight * 0.06);
                    final height = math.min(
                      math.max(0.0, constraints.maxHeight - room),
                      constraints.maxWidth * 1.45,
                    );
                    return Center(
                      child: SizedBox(
                        width: constraints.maxWidth,
                        height: height,
                        child: _BentoBox(
                          packed: _packed,
                          flying: _flying,
                          motion: _motion,
                          lid: _lidMotion,
                          reveal: _reveal,
                          arabic: arabic,
                          dark: dark,
                          name: kidName,
                          activeCorner: _activeCorner,
                          onSelectCorner: (c) {
                            HapticFeedback.selectionClick();
                            setState(() => _activeCorner = c);
                          },
                          onMore: (c) {
                            setState(() => _activeCorner = c);
                            _openExtras(c);
                          },
                          onRemove: _remove,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Modern Tabbed Ingredient Dock
            _IngredientDock(
              activeCorner: _activeCorner,
              shown: _shown,
              packed: _packed,
              flying: _flying,
              arabic: arabic,
              dark: dark,
              targetDate: widget.targetDate,
              saveLabel: widget.targetDate == null
                  ? null
                  : copy.g(
                      'احفظي علبة ${copy.weekday(widget.targetDate!.weekday)} ✓',
                      'احفظ علبة ${copy.weekday(widget.targetDate!.weekday)} ✓',
                      'Save ${copy.weekday(widget.targetDate!.weekday)}’s box ✓',
                    ),
              moreLabel: copy.t('المزيد', 'More'),
              onSelectCorner: (c) {
                HapticFeedback.selectionClick();
                setState(() => _activeCorner = c);
              },
              onAdd: _add,
              onRemove: _remove,
              onMore: () => _openExtras(_activeCorner),
              onSaveTarget: _saveToTargetDate,
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoBox extends StatelessWidget {
  const _BentoBox({
    required this.packed,
    required this.flying,
    required this.motion,
    required this.lid,
    required this.reveal,
    required this.arabic,
    required this.dark,
    required this.name,
    required this.activeCorner,
    required this.onSelectCorner,
    required this.onMore,
    required this.onRemove,
  });

  final List<PackFood> packed;
  final PackFood? flying;
  final Animation<double> motion;
  final Animation<double> lid;
  final Animation<double> reveal;
  final bool arabic;
  final bool dark;
  final String name;
  final LunchCorner activeCorner;
  final ValueChanged<LunchCorner> onSelectCorner;
  final ValueChanged<LunchCorner> onMore;
  final ValueChanged<PackFood> onRemove;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = BentoLayout(
          Size(constraints.maxWidth, constraints.maxHeight),
          Directionality.of(context) == TextDirection.rtl,
        );
        final flying = this.flying;
        return AnimatedBuilder(
          animation: Listenable.merge([lid, reveal]),
          builder: (context, _) {
            final lift = lid.value.clamp(0.0, 1.0);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: BentoPainter(
                      layout: layout,
                      packed: List<PackFood>.of(packed),
                      dark: dark,
                      incoming: flying,
                      stamp: FoodArt.stamp,
                      reveal: reveal.value,
                    ),
                  ),
                ),
                // Tapping a compartment selects its tab; active compartment gets a subtle glow border
                for (final corner in LunchCorner.values)
                  Positioned.fromRect(
                    rect: layout.well(corner),
                    child: GestureDetector(
                      onTap: () => onSelectCorner(corner),
                      behavior: HitTestBehavior.translucent,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(BentoLayout.wellRadius),
                          border: Border.all(
                            color: corner == activeCorner
                                ? corner.ink(dark).withValues(alpha: 0.45)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Corner pill label + quick "+" button on each compartment
                for (final corner in LunchCorner.values)
                  Positioned(
                    left: layout.well(corner).left + 7,
                    top: layout.well(corner).top + 6,
                    width: layout.well(corner).width - 14,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (dark ? Colors.black : Colors.white)
                                .withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            corner.label(arabic),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: corner.ink(dark),
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          key: ValueKey('pack-add-${corner.name}'),
                          onTap: flying == null ? () => onMore(corner) : null,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: (dark ? Colors.black : Colors.white)
                                  .withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: corner.ink(dark).withValues(alpha: 0.35),
                              ),
                            ),
                            child: Icon(
                              AppIcons.add,
                              size: 14,
                              color: corner.ink(dark),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
            if (flying == null)
              for (final food in packed)
                Positioned.fromRect(
                  rect: layout.slot(food, packed),
                  child: GestureDetector(
                    onTap: () => onRemove(food),
                    behavior: HitTestBehavior.opaque,
                  ),
                ),
            if (flying != null)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: motion,
                  builder: (context, _) => CustomPaint(
                    willChange: true,
                    painter: FlightPainter(
                      food: flying,
                      layout: layout,
                      t: motion.value,
                      already: List<PackFood>.of(packed),
                      stamp: FoodArt.stamp,
                    ),
                  ),
                ),
              ),
            if (lift < 0.98)
              Positioned.fromRect(
                rect: layout.shellRect,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(BentoLayout.radius),
                      color: Colors.black.withValues(alpha: 0.16 * (1 - lift)),
                    ),
                  ),
                ),
              ),
            if (lift < 0.995)
              Positioned.fromRect(
                rect: layout.shellRect,
                child: IgnorePointer(
                  child: Transform(
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0015)
                      ..rotateX(BentoLayout.lidAngle * lift),
                    child: CustomPaint(
                      painter: LidPainter(dark: dark, name: name),
                    ),
                  ),
                ),
              ),
              ],
            );
          },
        );
      },
    );
  }
}

String _cornerEmoji(LunchCorner corner) => switch (corner) {
  LunchCorner.veg => '🥒',
  LunchCorner.fruit => '🍓',
  LunchCorner.protein => '🧀',
  LunchCorner.carb => '🍞',
};

class _IngredientDock extends StatelessWidget {
  const _IngredientDock({
    required this.activeCorner,
    required this.shown,
    required this.packed,
    required this.flying,
    required this.arabic,
    required this.dark,
    required this.targetDate,
    required this.saveLabel,
    required this.moreLabel,
    required this.onSelectCorner,
    required this.onAdd,
    required this.onRemove,
    required this.onMore,
    required this.onSaveTarget,
  });

  final LunchCorner activeCorner;
  final Map<LunchCorner, List<PackFood>> shown;
  final List<PackFood> packed;
  final PackFood? flying;
  final bool arabic;
  final bool dark;
  final DateTime? targetDate;
  final String? saveLabel;
  final String moreLabel;
  final ValueChanged<LunchCorner> onSelectCorner;
  final ValueChanged<PackFood> onAdd;
  final ValueChanged<PackFood> onRemove;
  final VoidCallback onMore;
  final VoidCallback onSaveTarget;

  @override
  Widget build(BuildContext context) {
    final foods = shown[activeCorner]!;
    final tone = activeCorner.ink(dark);
    final showSave =
        targetDate != null && saveLabel != null && packed.isNotEmpty && flying == null;

    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        12,
        14,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.3 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 4 Category Tabs
          Row(
            children: [
              for (var i = 0; i < LunchCorner.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final c = LunchCorner.values[i];
                      final selected = c == activeCorner;
                      final count = packed.where((f) => f.corner == c).length;
                      final cInk = c.ink(dark);
                      return Pressable(
                        onTap: () => onSelectCorner(c),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? c.well(dark)
                                : (dark
                                      ? Colors.white.withValues(alpha: 0.04)
                                      : const Color(0xFFF7F4F0)),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? cInk.withValues(alpha: 0.7)
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _cornerEmoji(c),
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  c.label(arabic),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: selected ? cInk : mutedInkOf(context),
                                  ),
                                ),
                              ),
                              if (count > 0) ...[
                                const SizedBox(width: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cInk,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '$count',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Tactile horizontal ingredient cards
          SizedBox(
            height: 86,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final food in foods)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: _FoodCard(
                      food: food,
                      arabic: arabic,
                      dark: dark,
                      done: packed.contains(food),
                      dimmed: flying != null && flying != food,
                      onTap: flying != null && flying != food
                          ? null
                          : () {
                              if (flying == food || packed.contains(food)) {
                                onRemove(food);
                              } else {
                                onAdd(food);
                              }
                            },
                    ),
                  ),
                Opacity(
                  opacity: flying == null ? 1 : 0.45,
                  child: Pressable(
                    onTap: flying == null ? onMore : null,
                    child: Container(
                      width: 74,
                      decoration: BoxDecoration(
                        color: activeCorner.well(dark).withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: tone.withValues(alpha: 0.45),
                          width: 1.4,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(AppIcons.add, size: 24, color: tone),
                          const SizedBox(height: 4),
                          Text(
                            moreLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: tone,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Built-in 1-tap Save CTA when opened for a specific day
          if (showSave) ...[
            const SizedBox(height: 12),
            Pressable(
              onTap: onSaveTarget,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFC2532A), Color(0xFFE87E45)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2EC2532A),
                      blurRadius: 12,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Text(
                  saveLabel!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FoodCard extends StatelessWidget {
  const _FoodCard({
    required this.food,
    required this.arabic,
    required this.dark,
    required this.done,
    required this.dimmed,
    required this.onTap,
  });

  final PackFood food;
  final bool arabic;
  final bool dark;
  final bool done;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tone = food.corner.ink(dark);
    return AnimatedOpacity(
      opacity: dimmed ? 0.45 : 1,
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 180),
      child: Pressable(
        key: ValueKey('pack-${food.name}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 82,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: done
                ? food.corner.well(dark)
                : (dark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFFAF8F5)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: done ? tone : hairlineOf(context),
              width: done ? 1.8 : 1.1,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(38, 38),
                      painter: PackIconPainter(food, stamp: FoodArt.stamp),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      food.title(arabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: done ? tone : inkOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              if (done)
                PositionedDirectional(
                  top: -2,
                  end: -2,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: tone,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      AppIcons.close,
                      size: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoodChip extends StatelessWidget {
  const _FoodChip({
    required this.food,
    required this.arabic,
    required this.dark,
    required this.done,
    required this.dimmed,
    required this.onTap,
    this.tag = 'pack',
    this.checkMark = false,
  });

  final PackFood food;
  final bool arabic;
  final bool dark;
  final bool done;
  final bool dimmed;
  final VoidCallback? onTap;
  final String tag;
  final bool checkMark;

  @override
  Widget build(BuildContext context) {
    final tone = food.corner.ink(dark);
    return AnimatedOpacity(
      opacity: dimmed ? 0.45 : 1,
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 180),
      child: Pressable(
        key: ValueKey('$tag-${food.name}'),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: done ? food.corner.well(dark) : cardColorOf(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: done ? tone : hairlineOf(context)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomPaint(
                size: const Size(28, 28),
                painter: PackIconPainter(food, stamp: FoodArt.stamp),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  food.title(arabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
              ),
              if (done) ...[
                const SizedBox(width: 2),
                Icon(
                  checkMark ? AppIcons.check : AppIcons.close,
                  size: 14,
                  color: tone,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DayChoice extends StatelessWidget {
  const _DayChoice({
    super.key,
    required this.name,
    required this.today,
    required this.filled,
    required this.todayLabel,
    required this.emptyLabel,
    required this.savedLabel,
    required this.onTap,
  });

  final String name;
  final bool today;
  final bool filled;
  final String todayLabel;
  final String emptyLabel;
  final String savedLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = inkOf(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: filled
              ? foodColor.withValues(alpha: 0.08)
              : pageBgOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: today
                ? foodColor
                : filled
                ? foodColor.withValues(alpha: 0.28)
                : hairlineOf(context),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: filled ? foodColor : cardColorOf(context),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                filled ? AppIcons.check : AppIcons.calendar,
                size: 20,
                color: filled ? Colors.white : foodColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  if (today)
                    Text(
                      todayLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: foodColor,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: filled ? foodColor : cardColorOf(context),
                borderRadius: BorderRadius.circular(20),
                border: filled ? null : Border.all(color: hairlineOf(context)),
              ),
              child: Text(
                filled ? savedLabel : emptyLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: filled ? Colors.white : mutedInkOf(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
