import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/meal.dart';
import '../logic/meals_providers.dart';
import 'meal_library_screen.dart';
import 'meal_suggestions_screen.dart';
import 'recipe_screen.dart';
import 'shopping_list_screen.dart';

class WeekPlanScreen extends ConsumerStatefulWidget {
  const WeekPlanScreen({super.key});

  @override
  ConsumerState<WeekPlanScreen> createState() => _WeekPlanScreenState();
}

class _WeekPlanScreenState extends ConsumerState<WeekPlanScreen> {
  DateTime _weekStart = weekStartOf(DateTime.now());
  double _diceTurns = 0;

  WeekPlansNotifier get _plans => ref.read(weekPlansProvider.notifier);

  void _moveWeek(int weeks) {
    HapticFeedback.selectionClick();
    setState(() => _weekStart = addDays(_weekStart, weeks * 7));
  }

  void _generate() {
    HapticFeedback.mediumImpact();
    setState(() => _diceTurns += 1);
    _plans.generate(_weekStart);
    showAppToast(context, ref.read(appCopyProvider).weekPlanAssignedToast, icon: AppIcons.sparkle, celebrate: true);
  }

  @override
  Widget build(BuildContext context) {
    final meals = ref.watch(mealsProvider);
    final days = ref.watch(mealDaysProvider);
    final plan = ref.watch(weekPlansProvider)[dateKey(_weekStart)] ?? const {};
    final byId = {for (final m in meals) m.id: m};
    final copy = ref.watch(appCopyProvider);
    final isThisWeek = _weekStart == weekStartOf(DateTime.now());
    final plannedDays = weekdayOrder.where((d) => days.contains(d) || plan.containsKey(d)).toList();

    return IosPage(
      title: copy.weekLunch,
      subtitle: copy.weekLunchSub,
      emoji: '🗓️',
      pastel: Pastel.lilac,
      trailing: CircleIconButton(
        label: copy.shopping,
        icon: AppIcons.cart,
        color: brandOf(context),
        onTap: () =>
            Navigator.push(context, CupertinoPageRoute(builder: (_) => ShoppingListScreen(weekStart: _weekStart))),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              _WeekSwitcher(
                label: isThisWeek ? copy.thisWeek : copy.weekLabel(shortDate(_weekStart)),
                range: '${shortDate(_weekStart)} - ${shortDate(addDays(_weekStart, 6))}',
                onPrevious: () => _moveWeek(-1),
                onNext: () => _moveWeek(1),
              ),
              const SizedBox(height: 18),
              IosSectionHeader(
                days.isEmpty ? copy.tapLunchDaysHint(maxMealDays) : copy.lunchDaysSelected(days.length, maxMealDays),
              ),
              const SizedBox(height: 8),
              WeekStrip(
                weekStart: _weekStart,
                lunchDays: days.toSet(),
                emojis: {
                  for (final MapEntry(:key, :value) in plan.entries)
                    if (byId[value]?.emoji.isNotEmpty ?? false) key: byId[value]!.emoji,
                },
                onTapDay: (d) {
                  HapticFeedback.selectionClick();
                  if (!ref.read(mealDaysProvider.notifier).toggle(d)) {
                    showAppToast(
                      context,
                      copy.removeDayFirstSnack(maxMealDays),
                      icon: AppIcons.warning,
                      tone: AppToastTone.warning,
                    );
                  }
                },
              ),
              if (days.isEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  copy.pickDaysToPlan,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedInkOf(context), fontSize: 13),
                ),
              ],
              const SizedBox(height: 20),
              if (meals.isEmpty)
                CupertinoListSection.insetGrouped(
                  backgroundColor: pageBgOf(context),
                  decoration: sectionDecorationOf(context),
                  margin: EdgeInsets.zero,
                  children: [
                    CupertinoListTile(
                      leading: Icon(AppIcons.info, color: brandOf(context)),
                      title: Text(copy.mealLibrary),
                      trailing: const CupertinoListTileChevron(),
                      onTap: () =>
                          Navigator.push(context, CupertinoPageRoute(builder: (_) => const MealLibraryScreen())),
                    ),
                    CupertinoListTile(
                      leading: EmojiIcon('✨', size: 20),
                      title: Text(copy.chefSuggests),
                      trailing: const CupertinoListTileChevron(),
                      onTap: () => openMealSuggestions(context),
                    ),
                  ],
                )
              else
                Pressable(
                  onTap: days.isEmpty ? null : _generate,
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: days.isEmpty ? brandOf(context).withValues(alpha: 0.45) : brandOf(context),
                      borderRadius: BorderRadius.circular(27),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedRotation(
                          turns: _diceTurns,
                          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 600),
                          curve: Curves.easeOutBack,
                          child: EmojiIcon('🎲', size: 24),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          copy.pickForMe,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              for (final (i, d) in plannedDays.indexed)
                EntranceAnimation(
                  key: ValueKey('${dateKey(_weekStart)}-$d'),
                  index: i,
                  child: _DayCard(
                    copy: copy,
                    day: d,
                    date: dateForWeekday(_weekStart, d),
                    meal: byId[plan[d]],
                    missing: plan[d] != null && byId[plan[d]] == null,
                    canPlan: meals.isNotEmpty,
                    onSwap: () {
                      HapticFeedback.lightImpact();
                      _plans.swap(_weekStart, d);
                    },
                    onChoose: () => _chooseMeal(d, meals),
                    onClear: () => _plans.setDay(_weekStart, d, null),
                    onRecipe: byId[plan[d]] == null ? null : () => openMealRecipe(context, byId[plan[d]]!),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _chooseMeal(int day, List<Meal> meals) async {
    final copy = ref.read(appCopyProvider);
    final id = await showIosActionSheet<String>(
      context,
      title: '${copy.weekLunch} · ${weekdayNames(copy)[day]}',
      actions: [for (final m in meals) IosAction(m.name, m.id)],
    );
    if (id != null) await _plans.setDay(_weekStart, day, id);
  }
}

class _WeekSwitcher extends StatelessWidget {
  const _WeekSwitcher({required this.label, required this.range, required this.onPrevious, required this.onNext});

  final String label;
  final String range;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          CupertinoButton(onPressed: onPrevious, child: Icon(AppIcons.back)),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Column(
                key: ValueKey(range),
                children: [
                  Text(label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  Text(range, style: TextStyle(color: mutedInkOf(context), fontSize: 13)),
                ],
              ),
            ),
          ),
          CupertinoButton(onPressed: onNext, child: const Icon(AppIcons.forward)),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.copy,
    required this.day,
    required this.date,
    required this.meal,
    required this.missing,
    required this.canPlan,
    required this.onSwap,
    required this.onChoose,
    required this.onClear,
    this.onRecipe,
  });

  final AppCopy copy;
  final int day;
  final DateTime date;
  final Meal? meal;
  final bool missing;
  final bool canPlan;
  final VoidCallback onSwap;
  final VoidCallback onChoose;
  final VoidCallback onClear;
  final VoidCallback? onRecipe;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    final isToday = dateOnly(DateTime.now()) == date;
    final empty = meal == null;
    final title = empty
        ? (missing ? copy.mealWasDeleted : copy.lunchNotYet)
        : meal!.name;
    final note = meal?.note.trim() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(color: isToday ? brand : hairlineOf(context), width: isToday ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: brand.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${weekdayNames(copy)[day]!} · ${shortDate(date)}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: brand),
                ),
              ),
              if (isToday) ...[
                const SizedBox(width: 8),
                Text(
                  copy.todayChip,
                  style: TextStyle(fontSize: 12, color: brand, fontWeight: FontWeight.w700),
                ),
              ],
              const Spacer(),
              _DayActions(
                canPlan: canPlan,
                hasMeal: meal != null || missing,
                onRecipe: onRecipe,
                onSwap: onSwap,
                onChoose: onChoose,
                onClear: onClear,
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: Row(
              key: ValueKey('${meal?.id ?? 'empty'}-$title'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!empty && meal!.emoji.isNotEmpty) ...[
                  EmojiIcon(meal!.emoji, size: 28),
                  const SizedBox(width: 10),
                ] else if (empty) ...[
                  Icon(AppIcons.meal, size: 22, color: mutedInkOf(context).withValues(alpha: 0.55)),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                          color: empty ? mutedInkOf(context) : inkOf(context),
                        ),
                      ),
                      if (note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.35,
                            color: mutedInkOf(context),
                          ),
                        ),
                      ],
                    ],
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

class _DayActions extends StatelessWidget {
  const _DayActions({
    required this.canPlan,
    required this.hasMeal,
    required this.onSwap,
    required this.onChoose,
    required this.onClear,
    this.onRecipe,
  });

  final bool canPlan;
  final bool hasMeal;
  final VoidCallback onSwap;
  final VoidCallback onChoose;
  final VoidCallback onClear;
  final VoidCallback? onRecipe;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onRecipe != null) _RoundIcon(icon: AppIcons.book, onTap: onRecipe!),
        if (canPlan) ...[
          if (onRecipe != null) const SizedBox(width: 4),
          _RoundIcon(icon: AppIcons.shuffle, onTap: onSwap),
          const SizedBox(width: 4),
          _RoundIcon(icon: AppIcons.edit, onTap: onChoose),
        ],
        if (hasMeal) ...[
          const SizedBox(width: 4),
          _RoundIcon(icon: AppIcons.close, onTap: onClear),
        ],
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.88,
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: pageBgOf(context),
          shape: BoxShape.circle,
          border: Border.all(color: hairlineOf(context)),
        ),
        child: Icon(icon, size: 18, color: brandOf(context)),
      ),
    );
  }
}
