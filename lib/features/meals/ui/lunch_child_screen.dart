import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/dates.dart';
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

class LunchChildScreen extends ConsumerWidget {
  const LunchChildScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final arabic = copy.isArabic;
    final days = ref.watch(lunchDaysProvider);
    final today = DateTime.now().weekday;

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
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.paddingOf(context).bottom + 16,
              ),
              children: [
                for (final day in weekdayOrder)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _DayCard(
                      name: copy.weekday(day),
                      today: day == today,
                      arabic: arabic,
                      dark: isDarkOf(context),
                      foods: lunchFoods(days[day] ?? const []),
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

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.name,
    required this.today,
    required this.arabic,
    required this.dark,
    required this.foods,
    required this.empty,
    required this.todayLabel,
  });

  final String name;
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
