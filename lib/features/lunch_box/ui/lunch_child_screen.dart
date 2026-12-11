import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../logic/lunch_days.dart';
import 'lunch_pack_art.dart';
import 'lunch_pack_screen.dart';

void openLunchChild(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LunchChildScreen()),
  );
}

class LunchChildScreen extends ConsumerStatefulWidget {
  const LunchChildScreen({super.key});

  @override
  ConsumerState<LunchChildScreen> createState() => _LunchChildScreenState();
}

class _LunchChildScreenState extends ConsumerState<LunchChildScreen> {
  DateTime _weekStart = lunchWeekStart(DateTime.now());

  @override
  void initState() {
    super.initState();
    FoodArt.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _move(int weeks) {
    HapticFeedback.selectionClick();
    setState(() => _weekStart = addDays(_weekStart, weeks * 7));
  }

  void _backToThisWeek() {
    final start = lunchWeekStart(DateTime.now());
    if (_weekStart == start) return;
    HapticFeedback.selectionClick();
    setState(() => _weekStart = start);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final arabic = copy.isArabic;
    final dark = isDarkOf(context);
    final days = ref.watch(lunchDaysProvider);
    final today = dateOnly(DateTime.now());
    final end = addDays(_weekStart, 6);
    final isThisWeek = _weekStart == lunchWeekStart(today);
    final title = isThisWeek
        ? copy.thisWeek
        : _weekStart == addDays(lunchWeekStart(today), 7)
        ? copy.t('الأسبوع الجاي', 'Next week')
        : _weekStart == addDays(lunchWeekStart(today), -7)
        ? copy.t('الأسبوع اللي فات', 'Last week')
        : copy.weekLabel(shortDate(_weekStart));
    final range = copy.t(
      '${copy.weekday(DateTime.saturday)} ${shortDate(_weekStart)} – ${copy.weekday(DateTime.friday)} ${shortDate(end)}',
      '${shortDate(_weekStart)} – ${shortDate(end)}',
    );

    final packedDays = [
      for (final day in weekdayOrder)
        (days[dateKey(lunchDateForWeekday(_weekStart, day))] ?? const [])
            .isNotEmpty,
    ];
    final packedCount = packedDays.where((e) => e).length;
    final todayFoods = lunchFoods(days[dateKey(today)] ?? const []);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? [pageBgOf(context), pageBgOf(context)]
                : const [
                    Color(0xFFFFF8F2),
                    Color(0xFFFFF3E8),
                    Color(0xFFFDFBF8),
                  ],
          ),
        ),
        child: Column(
          children: [
            ScreenHeader(
              title: copy.g('علبة السناك 🥪', 'علبة السناك 🥪', 'Snack Box 🥪'),
              subtitle: copy.g(
                'جهّزي علبة كل يوم بضغطة واحدة',
                'جهّز علبة كل يوم بضغطة واحدة',
                'Plan every day’s snack box in one tap',
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  MediaQuery.paddingOf(context).bottom + 24,
                ),
                children: [
                  _WeekHeroCard(
                    title: title,
                    range: range,
                    packedCount: packedCount,
                    packedDays: packedDays,
                    dark: dark,
                    onPrevious: () => _move(-1),
                    onNext: () => _move(1),
                    onThisWeek: isThisWeek ? null : _backToThisWeek,
                    thisWeekLabel: copy.g(
                      'ارجعي للأسبوع ده',
                      'ارجع للأسبوع ده',
                      'Back to this week',
                    ),
                    previousLabel: copy.t('الأسبوع اللي فات', 'Previous week'),
                    nextLabel: copy.t('الأسبوع الجاي', 'Next week'),
                    summaryLabel: copy.t(
                      '$packedCount من 7 أيام جاهزة',
                      '$packedCount of 7 days ready',
                    ),
                    packTodayLabel: todayFoods.isEmpty
                        ? copy.g(
                            'حضّري علبة النهاردة ✨',
                            'حضّر علبة النهاردة ✨',
                            'Pack today’s box ✨',
                          )
                        : copy.g(
                            'عدّلي علبة النهاردة 🥪',
                            'عدّل علبة النهاردة 🥪',
                            'Edit today’s box 🥪',
                          ),
                    onPackToday: () {
                      HapticFeedback.selectionClick();
                      openLunchPack(
                        context,
                        foods: todayFoods,
                        targetDate: today,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < weekdayOrder.length; i++)
                    Builder(
                      builder: (context) {
                        final day = weekdayOrder[i];
                        final date = lunchDateForWeekday(_weekStart, day);
                        final isToday = dateOnly(date) == today;
                        final foods = lunchFoods(
                          days[dateKey(date)] ?? const [],
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: EntranceAnimation(
                            index: i > 6 ? 6 : i,
                            child: _DayCard(
                              name: copy.weekday(day),
                              dayNumber: '${date.day}',
                              dateLabel: shortDate(date),
                              today: isToday,
                              arabic: arabic,
                              dark: dark,
                              foods: foods,
                              empty: copy.g(
                                'اضغطي لتحضير علبة اليوم',
                                'اضغط لتحضير علبة اليوم',
                                'Tap to pack this day’s box',
                              ),
                              todayLabel: copy.t('النهاردة ✨', 'Today ✨'),
                              countLabel: copy.t(
                                '${foods.length} أصناف',
                                '${foods.length} items',
                              ),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                openLunchPack(
                                  context,
                                  foods: foods,
                                  targetDate: date,
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekHeroCard extends StatelessWidget {
  const _WeekHeroCard({
    required this.title,
    required this.range,
    required this.packedCount,
    required this.packedDays,
    required this.dark,
    required this.onPrevious,
    required this.onNext,
    required this.onThisWeek,
    required this.thisWeekLabel,
    required this.previousLabel,
    required this.nextLabel,
    required this.summaryLabel,
    required this.packTodayLabel,
    required this.onPackToday,
  });

  final String title;
  final String range;
  final int packedCount;
  final List<bool> packedDays;
  final bool dark;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onThisWeek;
  final String thisWeekLabel;
  final String previousLabel;
  final String nextLabel;
  final String summaryLabel;
  final String packTodayLabel;
  final VoidCallback onPackToday;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: foodColor.withValues(alpha: dark ? 0.25 : 0.16),
        ),
        boxShadow: softShadowOf(context),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: AppIcons.back,
                label: previousLabel,
                onTap: onPrevious,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Column(
                    key: ValueKey(range),
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        range,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              CircleIconButton(
                icon: AppIcons.forward,
                label: nextLabel,
                onTap: onNext,
              ),
            ],
          ),
          if (onThisWeek != null) ...[
            const SizedBox(height: 10),
            Pressable(
              onTap: onThisWeek,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: foodColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: foodColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  thisWeekLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: foodColor,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          // 7-day progress dots + summary
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: dark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFFFF5EB),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Text(
                  summaryLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final filled in packedDays)
                      Container(
                        width: filled ? 12 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: filled
                              ? foodColor
                              : foodColor.withValues(alpha: 0.2),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Pressable(
            onTap: onPackToday,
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
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                packTodayLabel,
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
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.name,
    required this.dayNumber,
    required this.dateLabel,
    required this.today,
    required this.arabic,
    required this.dark,
    required this.foods,
    required this.empty,
    required this.todayLabel,
    required this.countLabel,
    required this.onTap,
  });

  final String name;
  final String dayNumber;
  final String dateLabel;
  final bool today;
  final bool arabic;
  final bool dark;
  final List<PackFood> foods;
  final String empty;
  final String todayLabel;
  final String countLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasFood = foods.isNotEmpty;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: today
              ? (dark
                    ? foodColor.withValues(alpha: 0.16)
                    : const Color(0xFFFFFAF5))
              : cardColorOf(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: today
                ? foodColor.withValues(alpha: 0.7)
                : hasFood
                ? foodColor.withValues(alpha: 0.22)
                : hairlineOf(context),
            width: today ? 1.8 : 1.1,
          ),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date badge
            Container(
              width: 48,
              height: 52,
              decoration: BoxDecoration(
                gradient: today
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFC2532A), Color(0xFFE87E45)],
                      )
                    : null,
                color: today
                    ? null
                    : hasFood
                    ? foodColor.withValues(alpha: dark ? 0.2 : 0.12)
                    : chipColorOf(context),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    dayNumber,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      color: today
                          ? Colors.white
                          : hasFood
                          ? foodColor
                          : inkOf(context),
                    ),
                  ),
                  Text(
                    hasFood ? '🥪' : '＋',
                    style: TextStyle(
                      fontSize: hasFood ? 13 : 12,
                      fontWeight: FontWeight.w900,
                      color: today ? Colors.white70 : mutedInkOf(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: today ? foodColor : inkOf(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        dateLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
                        ),
                      ),
                      const Spacer(),
                      if (today)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: foodColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            todayLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: foodColor,
                            ),
                          ),
                        )
                      else if (hasFood)
                        Text(
                          countLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: mutedInkOf(context),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!hasFood)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: chipColorOf(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_circle_outline_rounded,
                            size: 15,
                            color: mutedInkOf(context),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            empty,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: mutedInkOf(context),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final food in foods)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: food.corner.well(dark),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: food.corner
                                    .ink(dark)
                                    .withValues(alpha: 0.16),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CustomPaint(
                                  size: const Size(20, 20),
                                  painter: PackIconPainter(
                                    food,
                                    stamp: FoodArt.stamp,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  food.title(arabic),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: inkOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
