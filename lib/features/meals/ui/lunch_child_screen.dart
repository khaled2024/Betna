import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import 'lunch_pack_screen.dart';
import '../../settings/logic/app_language_provider.dart';
import '../logic/lunch_days.dart';
import 'lunch_pack_art.dart';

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
      'من ${copy.weekday(DateTime.saturday)} ${shortDate(_weekStart)} لحد ${copy.weekday(DateTime.friday)} ${shortDate(end)}',
      '${shortDate(_weekStart)} – ${shortDate(end)}',
    );

    return Scaffold(
      body: Column(
        children: [
          ScreenHeader(
            title: copy.g('علبة الطفل', 'علبة الطفل', 'The child’s box'),
            subtitle: copy.g(
              'العلبة المحفوظة لكل يوم عشان مننساش',
              'العلبة المحفوظة لكل يوم عشان مننساش',
              'The saved box for each day',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: _WeekBar(
              title: title,
              range: range,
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
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.paddingOf(context).bottom + 16,
              ),
              children: [
                for (final day in weekdayOrder)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _DayCard(
                      name: copy.weekday(day),
                      dateLabel: shortDate(lunchDateForWeekday(_weekStart, day)),
                      today:
                          dateOnly(lunchDateForWeekday(_weekStart, day)) ==
                          today,
                      arabic: arabic,
                      dark: isDarkOf(context),
                      foods: lunchFoods(
                        days[dateKey(lunchDateForWeekday(_weekStart, day))] ??
                            const [],
                      ),
                      empty: copy.g(
                        'لسه مفيش علبة',
                        'لسه مفيش علبة',
                        'No box yet',
                      ),
                      todayLabel: copy.g('النهاردة', 'النهاردة', 'Today'),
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

class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.title,
    required this.range,
    required this.onPrevious,
    required this.onNext,
    required this.onThisWeek,
    required this.thisWeekLabel,
    required this.previousLabel,
    required this.nextLabel,
  });

  final String title;
  final String range;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onThisWeek;
  final String thisWeekLabel;
  final String previousLabel;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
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
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  range,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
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
          const SizedBox(height: 8),
          Pressable(
            onTap: onThisWeek,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: foodColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: foodColor),
              ),
              child: Text(
                thisWeekLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: foodColor,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.name,
    required this.dateLabel,
    required this.today,
    required this.arabic,
    required this.dark,
    required this.foods,
    required this.empty,
    required this.todayLabel,
  });

  final String name;
  final String dateLabel;
  final bool today;
  final bool arabic;
  final bool dark;
  final List<PackFood> foods;
  final String empty;
  final String todayLabel;

  @override
  Widget build(BuildContext context) {
    final tone = today ? foodColor : inkOf(context);
    return Pressable(
      onTap: () => openLunchPack(context, foods: foods),
      child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: today ? foodColor.withValues(alpha: 0.08) : cardColorOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: today ? foodColor : hairlineOf(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: tone,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                dateLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: mutedInkOf(context),
                ),
              ),
              if (today) ...[
                const SizedBox(width: 8),
                Text(
                  todayLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: foodColor,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          if (foods.isEmpty)
            Text(
              empty,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: inkOf(context).withValues(alpha: 0.55),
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
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CustomPaint(
                          size: const Size(22, 22),
                          painter: PackIconPainter(food, stamp: FoodArt.stamp),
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
    );
  }
}
