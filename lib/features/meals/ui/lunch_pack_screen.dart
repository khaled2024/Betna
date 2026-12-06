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

void openLunchPack(BuildContext context, {List<PackFood> foods = const []}) {
  Navigator.push(
    context,
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 460),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => LunchPackScreen(initialFoods: foods),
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
  const LunchPackScreen({super.key, this.initialFoods = const []});

  final List<PackFood> initialFoods;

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
  var _cutBuzzed = false;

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
    if (_cutBuzzed || _flying == null || _motion.value < 0.3) return;
    _cutBuzzed = true;
    HapticFeedback.mediumImpact();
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
      _cutBuzzed = false;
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
      body: Column(
        children: [
          ScreenHeader(
            title: copy.g('رتّبي العلبة', 'رتّب العلبة', 'Pack the box'),
            subtitle: copy.g(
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Text(
              _status(arabic, copy.g),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _flying == null ? inkOf(context) : foodColor,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final room = math.min(36.0, constraints.maxHeight * 0.1);
                  final height = math.min(
                    math.max(0.0, constraints.maxHeight - room),
                    constraints.maxWidth * 1.55,
                  );
                  return Align(
                    alignment: Alignment.bottomCenter,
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
                        onRemove: _remove,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              MediaQuery.paddingOf(context).bottom + 10,
            ),
            child: Column(
              children: [
                for (final corner in LunchCorner.values) ...[
                  const SizedBox(height: 6),
                  _CornerRow(
                    corner: corner,
                    foods: _shown[corner]!,
                    arabic: arabic,
                    dark: dark,
                    packed: _packed,
                    flying: _flying,
                    onAdd: _add,
                    onRemove: _remove,
                    onMore: () => _openExtras(corner),
                  ),
                ],
              ],
            ),
          ),
        ],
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
            for (final corner in LunchCorner.values)
              Positioned(
                left: layout.well(corner).left + 8,
                top: layout.well(corner).top + 5,
                width: layout.well(corner).width - 16,
                child: Text(
                  corner.label(arabic),
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: corner.ink(dark),
                  ),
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

class _CornerRow extends StatelessWidget {
  const _CornerRow({
    required this.corner,
    required this.foods,
    required this.arabic,
    required this.dark,
    required this.packed,
    required this.flying,
    required this.onAdd,
    required this.onRemove,
    required this.onMore,
  });

  final LunchCorner corner;
  final List<PackFood> foods;
  final bool arabic;
  final bool dark;
  final List<PackFood> packed;
  final PackFood? flying;
  final ValueChanged<PackFood> onAdd;
  final ValueChanged<PackFood> onRemove;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 28,
          decoration: BoxDecoration(
            color: corner.ink(dark),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final food in foods)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: SizedBox(
                      width: 108,
                      child: _FoodChip(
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
                  ),
              ],
            ),
          ),
        ),
        _MoreButton(
          corner: corner,
          dark: dark,
          enabled: flying == null,
          onTap: onMore,
        ),
      ],
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({
    required this.corner,
    required this.dark,
    required this.enabled,
    required this.onTap,
  });

  final LunchCorner corner;
  final bool dark;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Pressable(
        key: ValueKey('pack-add-${corner.name}'),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 42,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: corner.well(dark),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: corner.ink(dark)),
          ),
          child: Icon(AppIcons.add, size: 22, color: corner.ink(dark)),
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
