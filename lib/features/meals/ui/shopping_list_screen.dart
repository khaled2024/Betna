import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme.dart';
import '../../../core/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../../core/ui/voice_input.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/meal.dart';
import '../logic/meal_planner.dart';
import '../logic/meals_providers.dart';

class ShoppingListScreen extends ConsumerStatefulWidget {
  const ShoppingListScreen({super.key, this.weekStart});

  final DateTime? weekStart;

  @override
  ConsumerState<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends ConsumerState<ShoppingListScreen> {
  late final DateTime _weekStart =
      widget.weekStart ?? weekStartOf(DateTime.now());
  final _extra = TextEditingController();

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  void _addExtra() {
    final text = _extra.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    ref.read(shoppingProvider.notifier).addExtra(_weekStart, text);
    _extra.clear();
  }

  Future<void> _addByVoice() async {
    final text = await showVoiceInput(
      context,
      hint: ref.read(appCopyProvider).shoppingVoiceExample,
    );
    if (text == null) return;
    HapticFeedback.lightImpact();
    for (final item in splitSpokenItems(text)) {
      await ref.read(shoppingProvider.notifier).addExtra(_weekStart, item);
    }
  }

  Future<void> _share(List<String> all, Set<String> checked) async {
    final copy = ref.read(appCopyProvider);
    final missing = all.where((i) => !checked.contains(i)).toList();
    final items = missing.isEmpty ? all : missing;
    final text = [
      '🛒 ${copy.shopping}',
      '',
      for (final item in items) '▫️ $item',
      if (missing.isNotEmpty && checked.isNotEmpty) ...[
        '',
        copy.shareAlreadyBought(checked.length),
      ],
    ].join('\n');
    HapticFeedback.lightImpact();
    await SharePlus.instance.share(
      ShareParams(text: text, subject: copy.shopping),
    );
  }

  List<String> _visibleItems(
    WeekPlan plan,
    List<Meal> meals,
    ShoppingState shopping,
  ) {
    final fromMeals = shoppingItems(
      plan,
      meals,
    ).where((e) => !shopping.hidden.contains(e)).toList();
    final extras = shopping.extras
        .where((e) => !fromMeals.contains(e) && !shopping.hidden.contains(e))
        .toList();
    return [...fromMeals, ...extras];
  }

  Future<void> _editSection(
    String item, {
    double? budget,
    double? consumed,
  }) async {
    final shopping =
        ref.read(shoppingProvider)[dateKey(_weekStart)] ??
        const ShoppingState();
    final meals = ref.read(mealsProvider);
    final plan = ref.read(weekPlansProvider)[dateKey(_weekStart)] ?? const {};
    final visible = _visibleItems(plan, meals, shopping);
    final planned = shoppingPlanned(shopping, visible);
    final selfAllocated = shopping.prices[item] ?? 0;
    final selfUsed = shopping.spentFor(item);
    final self = selfAllocated > selfUsed ? selfAllocated : selfUsed;
    final now = DateTime.now();
    final monthSpent = shoppingSpentInMonth(
      ref.read(shoppingProvider),
      DateTime(now.year, now.month),
    );
    final carried = monthSpent - shopping.spent;
    final result = await showModalBottomSheet<_SectionEdit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SectionBudgetSheet(
        item: item,
        budget: budget,
        consumed: consumed,
        purchases: shopping.purchases[item] ?? const [],
        monthBudget: ref.read(budgetProvider),
        otherPlanned: (carried < 0 ? 0 : carried) + (planned - self),
        copy: ref.read(appCopyProvider),
        onPurchases: (lines) => ref
            .read(shoppingProvider.notifier)
            .setPurchases(_weekStart, item, lines),
      ),
    );
    if (result == null) return;
    HapticFeedback.mediumImpact();
    await ref
        .read(shoppingProvider.notifier)
        .setSection(
          _weekStart,
          item,
          budget: result.clear ? null : result.budget,
          consumed: result.clear ? null : result.consumed,
        );
  }

  Future<void> _editBudget(double current) async {
    final copy = ref.read(appCopyProvider);
    final controller = TextEditingController(
      text: current == 0 ? '' : _money(current),
    );
    final value = await showCupertinoDialog<double>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(copy.shoppingBudgetMonthly),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            placeholder: copy.budgetExamplePlaceholder,
            suffix: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(copy.currencyShort),
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: Text(copy.cancel),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () =>
                Navigator.pop(ctx, _parseMoney(controller.text) ?? 0),
            child: Text(copy.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) await ref.read(budgetProvider.notifier).set(value);
  }

  @override
  Widget build(BuildContext context) {
    final meals = ref.watch(mealsProvider);
    final plan = ref.watch(weekPlansProvider)[dateKey(_weekStart)] ?? const {};
    final shoppingByWeek = ref.watch(shoppingProvider);
    final shopping =
        shoppingByWeek[dateKey(_weekStart)] ?? const ShoppingState();
    final notifier = ref.read(shoppingProvider.notifier);

    final fromMeals = shoppingItems(
      plan,
      meals,
    ).where((e) => !shopping.hidden.contains(e)).toList();
    final extras = shopping.extras
        .where((e) => !fromMeals.contains(e) && !shopping.hidden.contains(e))
        .toList();
    final all = [...fromMeals, ...extras];
    final done = all.where(shopping.checked.contains).length;
    final budget = ref.watch(budgetProvider);
    final copy = ref.watch(appCopyProvider);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0);
    final monthSpent = shoppingSpentInMonth(shoppingByWeek, monthStart);
    final weekPlanned = shoppingPlanned(shopping, all);
    final carried = monthSpent - shopping.spent;
    final planned = (carried < 0 ? 0 : carried) + weekPlanned;
    final brand = brandOf(context);
    final over = budget > 0 && monthSpent > budget;

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: ColoredBox(
        color: pageBgOf(context),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: Icon(AppIcons.back, color: brand),
                        tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              copy.shoppingListTitle,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: inkOf(context),
                              ),
                            ),
                            Text(
                              copy.monthRangeHeader(
                                shortDate(monthStart),
                                shortDate(monthEnd),
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: mutedInkOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (shopping.checked.isNotEmpty)
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          onPressed: () => notifier.clearChecks(_weekStart),
                          child: Text(
                            copy.resetShoppingChecks,
                            style: TextStyle(
                              color: brand,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      if (all.isNotEmpty)
                        CircleIconButton(
                          icon: AppIcons.share,
                          label: copy.shareList,
                          onTap: () => _share(all, shopping.checked),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: EntranceAnimation(
                    child: _HeroBudget(
                      copy: copy,
                      budget: budget,
                      spent: monthSpent,
                      planned: planned,
                      done: done,
                      total: all.length,
                      onEdit: () => _editBudget(budget),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: EntranceAnimation(
                    index: 1,
                    child: _AddBar(
                      controller: _extra,
                      placeholder: copy.addShoppingExtra,
                      onSubmit: _addExtra,
                      onMic: _addByVoice,
                      onAdd: _addExtra,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          copy.shopping,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: inkOf(context),
                          ),
                        ),
                      ),
                      if (all.isNotEmpty)
                        AnimatedDefaultTextStyle(
                          duration: Duration(
                            milliseconds: reduceMotion(context) ? 0 : 250,
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: over
                                ? dangerColor
                                : (done == all.length
                                      ? successColor
                                      : mutedInkOf(context)),
                          ),
                          child: Text('$done/${all.length}'),
                        ),
                    ],
                  ),
                ),
              ),
              if (all.isEmpty)
                SliverToBoxAdapter(
                  child: EntranceAnimation(
                    index: 2,
                    child: EmptyState(
                      emoji: '🛒',
                      title: copy.listEmpty,
                      message: copy.shoppingPlanFirstHint,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  sliver: SliverList.separated(
                    itemCount: all.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = all[index];
                      return EntranceAnimation(
                        index: (index + 2).clamp(0, 10),
                        child: _ShoppingRow(
                          key: ValueKey(item),
                          copy: copy,
                          item: item,
                          checked: shopping.checked.contains(item),
                          budget: shopping.prices[item],
                          consumed: shopping.spentFor(item) == 0
                              ? shopping.consumed[item]
                              : shopping.spentFor(item),
                          purchaseCount: shopping.purchases[item]?.length ?? 0,
                          onEdit: () => _editSection(
                            item,
                            budget: shopping.prices[item],
                            consumed:
                                shopping.purchases[item]?.isNotEmpty == true
                                ? shopping.spentFor(item)
                                : shopping.consumed[item],
                          ),
                          onToggle: () {
                            HapticFeedback.selectionClick();
                            notifier.toggle(_weekStart, item);
                          },
                          onRemove: () {
                            HapticFeedback.lightImpact();
                            notifier.removeItem(_weekStart, item);
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroBudget extends StatelessWidget {
  const _HeroBudget({
    required this.copy,
    required this.budget,
    required this.spent,
    required this.planned,
    required this.done,
    required this.total,
    required this.onEdit,
  });

  final AppCopy copy;
  final double budget;
  final double spent;
  final double planned;
  final int done;
  final int total;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    final over = budget > 0 && spent > budget;
    final planOver = budget > 0 && planned > budget;
    final alert = over || planOver;
    final accent = alert ? dangerColor : brand;
    final left = budget - spent;
    final ratio = budget <= 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final listDone = total > 0 && done == total;

    final headline = budget <= 0
        ? copy.monthSpentOnly(copy.priceWithCurrency(_money(spent)))
        : (alert
              ? copy.budgetWontFinish
              : copy.sectionLeftHero(copy.priceWithCurrency(_money(left))));

    final warning = !alert
        ? null
        : (over
              ? copy.monthWontLast(
                  copy.priceWithCurrency(_money(spent - budget)),
                )
              : copy.sectionsWontCover(
                  copy.priceWithCurrency(_money(planned)),
                  copy.priceWithCurrency(_money(budget)),
                  copy.priceWithCurrency(_money(planned - budget)),
                ));

    return Material(
      color: cardColorOf(context),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: hairlineOf(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      copy.shoppingBudgetMonthly,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: mutedInkOf(context),
                      ),
                    ),
                  ),
                  Text(
                    budget == 0 ? copy.setBudgetLabel : copy.editBudgetLabel,
                    style: TextStyle(
                      color: brand,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                headline,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: accent,
                  height: 1.15,
                ),
              ),
              if (budget > 0) ...[
                const SizedBox(height: 6),
                Text(
                  copy.sectionConsumedOfBudget(
                    copy.priceWithCurrency(_money(spent)),
                    copy.priceWithCurrency(_money(budget)),
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: mutedInkOf(context),
                  ),
                ),
                const SizedBox(height: 14),
                _GrowBar(value: ratio, color: accent),
              ],
              if (warning != null) ...[
                const SizedBox(height: 12),
                _BudgetAlert(message: warning),
              ],
              if (total > 0) ...[
                const SizedBox(height: 12),
                Text(
                  listDone
                      ? copy.shoppingAllDone
                      : copy.shoppingBoughtProgress(done, total),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: listDone ? successColor : mutedInkOf(context),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GrowBar extends StatelessWidget {
  const _GrowBar({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0.0, 1.0)),
        duration: Duration(milliseconds: reduceMotion(context) ? 0 : 450),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: 5,
          backgroundColor: pageBgOf(context),
          color: color,
        ),
      ),
    );
  }
}

class _BudgetAlert extends StatelessWidget {
  const _BudgetAlert({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: dangerColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(AppIcons.warning, size: 18, color: dangerColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: dangerColor,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddBar extends StatelessWidget {
  const _AddBar({
    required this.controller,
    required this.placeholder,
    required this.onSubmit,
    required this.onMic,
    required this.onAdd,
  });

  final TextEditingController controller;
  final String placeholder;
  final VoidCallback onSubmit;
  final VoidCallback onMic;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    return Container(
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: hairlineOf(context)),
      ),
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: const BoxDecoration(color: Colors.transparent),
        onSubmitted: (_) => onSubmit(),
        suffix: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              onPressed: onMic,
              child: Icon(AppIcons.mic, color: brand),
            ),
            CupertinoButton(
              padding: const EdgeInsetsDirectional.only(start: 2, end: 8),
              onPressed: onAdd,
              child: Icon(AppIcons.addCircle, color: brand, size: 28),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShoppingRow extends StatelessWidget {
  const _ShoppingRow({
    super.key,
    required this.copy,
    required this.item,
    required this.checked,
    required this.onToggle,
    required this.onRemove,
    required this.budget,
    required this.consumed,
    required this.purchaseCount,
    required this.onEdit,
  });

  final AppCopy copy;
  final String item;
  final bool checked;
  final double? budget;
  final double? consumed;
  final int purchaseCount;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final allocated = budget ?? 0;
    final used = consumed ?? 0;
    final hasBudget = allocated > 0;
    final ratio = hasBudget ? (used / allocated).clamp(0.0, 1.0) : 0.0;
    final over = hasBudget && used > allocated;
    final brand = brandOf(context);
    final accent = over ? dangerColor : brand;
    final left = allocated - used;

    return Dismissible(
      key: ValueKey('dismiss-$item'),
      direction: DismissDirection.horizontal,
      onDismissed: (_) => onRemove(),
      background: _DismissBg(alignEnd: false),
      secondaryBackground: _DismissBg(alignEnd: true),
      child: AnimatedContainer(
        duration: Duration(milliseconds: reduceMotion(context) ? 0 : 280),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: checked
              ? Color.lerp(cardColorOf(context), successColor, 0.06)
              : cardColorOf(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: checked
                ? successColor.withValues(alpha: 0.28)
                : hairlineOf(context),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onEdit,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: onToggle,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: _Check(checked: checked, color: brand),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AnimatedDefaultTextStyle(
                          duration: Duration(
                            milliseconds: reduceMotion(context) ? 0 : 220,
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: checked
                                ? mutedInkOf(context)
                                : inkOf(context),
                            decoration: checked
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                          child: Text(
                            item,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (hasBudget)
                        Pressable(
                          onTap: onEdit,
                          child: AnimatedContainer(
                            duration: Duration(
                              milliseconds: reduceMotion(context) ? 0 : 220,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              over
                                  ? copy.sectionBudgetOver(
                                      copy.priceWithCurrency(
                                        _money(used - allocated),
                                      ),
                                    )
                                  : copy.priceWithCurrency(_money(left)),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                        )
                      else if (used > 0)
                        Pressable(
                          onTap: onEdit,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: brand.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              copy.priceWithCurrency(_money(used)),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: brand,
                              ),
                            ),
                          ),
                        )
                      else
                        Pressable(
                          onTap: onEdit,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: brand.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(AppIcons.wallet, size: 14, color: brand),
                                const SizedBox(width: 4),
                                Text(
                                  copy.addSectionBudget,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: brand,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(34, 34),
                        onPressed: onRemove,
                        child: Icon(
                          AppIcons.removeCircle,
                          size: 18,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ],
                  ),
                  if (purchaseCount > 0) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 42,
                        end: 8,
                      ),
                      child: Text(
                        copy.purchaseCount(purchaseCount),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: mutedInkOf(context),
                        ),
                      ),
                    ),
                  ],
                  if (hasBudget) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 34,
                        end: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              copy.sectionConsumedOfBudget(
                                copy.priceWithCurrency(_money(used)),
                                copy.priceWithCurrency(_money(allocated)),
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: mutedInkOf(context),
                              ),
                            ),
                          ),
                          Text(
                            '${(ratio * 100).round()}%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: mutedInkOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 34,
                        end: 8,
                      ),
                      child: _GrowBar(value: ratio, color: accent),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.checked, required this.color});

  final bool checked;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 220),
      // easeOutBack بيتجاوز 1.0 ويكسر رسم الـ BoxShadow؛ نستخدم منحنى بدون تجاوز
      curve: Curves.easeOutCubic,
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? color : Colors.transparent,
        border: Border.all(
          color: checked ? color : hairlineOf(context),
          width: 2,
        ),
        boxShadow: checked
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : const [],
      ),
      child: AnimatedScale(
        scale: checked ? 1 : 0,
        duration: Duration(milliseconds: reduceMotion(context) ? 0 : 200),
        curve: Curves.easeOutBack,
        child: const Icon(AppIcons.check, size: 14, color: Colors.white),
      ),
    );
  }
}

class _DismissBg extends StatelessWidget {
  const _DismissBg({required this.alignEnd});

  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignEnd
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: dangerColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Icon(AppIcons.removeCircle, color: dangerColor),
    );
  }
}

class _SectionEdit {
  const _SectionEdit({required this.budget, required this.consumed})
    : clear = false;
  const _SectionEdit.clear() : budget = 0, consumed = 0, clear = true;

  final double budget;
  final double consumed;
  final bool clear;
}

class _SectionBudgetSheet extends StatefulWidget {
  const _SectionBudgetSheet({
    required this.item,
    required this.copy,
    required this.purchases,
    required this.monthBudget,
    required this.otherPlanned,
    required this.onPurchases,
    this.budget,
    this.consumed,
  });

  final String item;
  final AppCopy copy;
  final List<SectionPurchase> purchases;
  final double monthBudget;
  final double otherPlanned;
  final void Function(List<SectionPurchase> lines) onPurchases;
  final double? budget;
  final double? consumed;

  @override
  State<_SectionBudgetSheet> createState() => _SectionBudgetSheetState();
}

class _SectionBudgetSheetState extends State<_SectionBudgetSheet> {
  late final _budgetCtrl = TextEditingController(
    text: widget.budget == null ? '' : _money(widget.budget!),
  );
  late final _consumedCtrl = TextEditingController(
    text: widget.consumed == null || widget.consumed! <= 0
        ? ''
        : _money(widget.consumed!),
  );
  late final _nameCtrl = TextEditingController();
  late final _amountCtrl = TextEditingController();
  late List<SectionPurchase> _lines = [...widget.purchases];

  @override
  void initState() {
    super.initState();
    _budgetCtrl.addListener(_refresh);
    _consumedCtrl.addListener(_refresh);
    _nameCtrl.addListener(_refresh);
    _amountCtrl.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _budgetCtrl.dispose();
    _consumedCtrl.dispose();
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _addLine() {
    final name = _nameCtrl.text.trim();
    final amount = _parseMoney(_amountCtrl.text);
    if (name.isEmpty || amount == null || amount <= 0) return;
    final next = [..._lines];
    if (next.isEmpty) {
      final legacy = _parseMoney(_consumedCtrl.text) ?? 0;
      if (legacy > 0) {
        next.add(
          SectionPurchase(id: _newPurchaseId(), name: '', amount: legacy),
        );
      }
    }
    next.add(SectionPurchase(id: _newPurchaseId(), name: name, amount: amount));
    _nameCtrl.clear();
    _amountCtrl.clear();
    setState(() => _lines = next);
    widget.onPurchases(next);
  }

  void _removeLine(String id) {
    final next = [
      for (final line in _lines)
        if (line.id != id) line,
    ];
    setState(() => _lines = next);
    widget.onPurchases(next);
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.copy;
    final brand = brandOf(context);
    final allocated = _parseMoney(_budgetCtrl.text) ?? 0;
    final lineTotal = sectionPurchaseTotal(_lines);
    final used = _lines.isEmpty
        ? (_parseMoney(_consumedCtrl.text) ?? 0)
        : lineTotal;
    final hasBudget = allocated > 0;
    final ratio = hasBudget ? (used / allocated).clamp(0.0, 1.0) : 0.0;
    final over = hasBudget && used > allocated;
    final accent = over ? dangerColor : brand;
    final left = hasBudget ? (allocated - used) : 0.0;
    final cap = hasBudget ? allocated : 0.0;
    final thisNeed = cap > used ? cap : used;
    final monthPressure = widget.otherPlanned + thisNeed;
    final monthShort =
        widget.monthBudget > 0 && monthPressure > widget.monthBudget;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final focusBudget = widget.budget == null || widget.budget! <= 0;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: hairlineOf(context),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  copy.sectionBudgetTitle(widget.item),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                if (hasBudget) ...[
                  const SizedBox(height: 14),
                  Text(
                    over
                        ? copy.sectionBudgetOver(
                            copy.priceWithCurrency(_money(used - allocated)),
                          )
                        : copy.sectionLeftHero(
                            copy.priceWithCurrency(_money(left)),
                          ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    copy.sectionConsumedOfBudget(
                      copy.priceWithCurrency(_money(used)),
                      copy.priceWithCurrency(_money(allocated)),
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: mutedInkOf(context)),
                  ),
                  const SizedBox(height: 14),
                  _GrowBar(value: ratio, color: accent),
                ],
                if (monthShort) ...[
                  const SizedBox(height: 14),
                  _BudgetAlert(
                    message: copy.sectionsWontCover(
                      copy.priceWithCurrency(_money(monthPressure)),
                      copy.priceWithCurrency(_money(widget.monthBudget)),
                      copy.priceWithCurrency(
                        _money(monthPressure - widget.monthBudget),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                _SheetField(
                  label: copy.sectionBudgetField,
                  controller: _budgetCtrl,
                  placeholder: '1000',
                  currency: copy.currencyShort,
                  autofocus: focusBudget,
                ),
                if (_lines.isEmpty) ...[
                  const SizedBox(height: 12),
                  _SheetField(
                    label: copy.sectionConsumedField,
                    controller: _consumedCtrl,
                    placeholder: '0',
                    currency: copy.currencyShort,
                  ),
                ],
                const SizedBox(height: 22),
                Text(
                  copy.sectionPurchasesTitle,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                if (_lines.isEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    copy.purchasesEmptyHint,
                    style: TextStyle(fontSize: 12, color: mutedInkOf(context)),
                  ),
                ],
                const SizedBox(height: 10),
                for (final line in _lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            line.name.isEmpty
                                ? copy.previousAmountName
                                : line.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: inkOf(context),
                            ),
                          ),
                        ),
                        Text(
                          copy.priceWithCurrency(_money(line.amount)),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: inkOf(context),
                          ),
                        ),
                        CupertinoButton(
                          padding: const EdgeInsetsDirectional.only(start: 4),
                          minimumSize: const Size(32, 32),
                          onPressed: () => _removeLine(line.id),
                          child: Icon(
                            AppIcons.removeCircle,
                            size: 18,
                            color: mutedInkOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: CupertinoTextField(
                        controller: _nameCtrl,
                        autofocus: !focusBudget,
                        textInputAction: TextInputAction.next,
                        placeholder: copy.purchaseNameHint,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: pageBgOf(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: hairlineOf(context)),
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: inkOf(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 88,
                      child: CupertinoTextField(
                        controller: _amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textAlign: TextAlign.center,
                        placeholder: copy.purchaseAmountHint,
                        onSubmitted: (_) => _addLine(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: pageBgOf(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: hairlineOf(context)),
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: inkOf(context),
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      minimumSize: const Size(36, 36),
                      onPressed: _addLine,
                      child: Icon(AppIcons.addCircle, color: brand, size: 28),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: CupertinoButton(
                    color: brand,
                    borderRadius: BorderRadius.circular(14),
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      final b = _parseMoney(_budgetCtrl.text);
                      final spent = _lines.isEmpty
                          ? (_parseMoney(_consumedCtrl.text) ?? 0)
                          : sectionPurchaseTotal(_lines);
                      if (b == null || b <= 0) {
                        Navigator.pop(context, const _SectionEdit.clear());
                        return;
                      }
                      Navigator.pop(
                        context,
                        _SectionEdit(budget: b, consumed: spent),
                      );
                    },
                    child: Text(
                      copy.save,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (widget.budget != null)
                      Expanded(
                        child: CupertinoButton(
                          onPressed: () => Navigator.pop(
                            context,
                            const _SectionEdit.clear(),
                          ),
                          child: Text(
                            copy.delete,
                            style: const TextStyle(
                              color: dangerColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: CupertinoButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          copy.cancel,
                          style: TextStyle(
                            color: mutedInkOf(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.label,
    required this.controller,
    required this.placeholder,
    required this.currency,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final String placeholder;
  final String currency;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: mutedInkOf(context),
          ),
        ),
        const SizedBox(height: 8),
        CupertinoTextField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          placeholder: placeholder,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: pageBgOf(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: hairlineOf(context)),
          ),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: inkOf(context),
          ),
          suffix: Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Text(
              currency,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: mutedInkOf(context),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _money(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

int _purchaseSeq = 0;

String _newPurchaseId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_purchaseSeq++}';

double? _parseMoney(String text) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var t = text.trim().replaceAll('٫', '.').replaceAll(',', '.');
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(arabic[i], '$i');
  }
  return double.tryParse(t);
}
