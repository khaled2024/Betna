import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../../core/utils/dates.dart';
import '../../lunch_box/ui/lunch_box_screen.dart';
import '../../lunch_box/ui/lunch_child_screen.dart';
import '../../lunch_box/ui/lunch_pack_screen.dart';
import '../../meals/data/meal.dart';
import '../../meals/logic/meals_providers.dart';
import '../../meals/logic/pantry_provider.dart';
import '../../meals/ui/meal_library_screen.dart';
import '../../meals/ui/meal_suggestions_screen.dart';
import '../../meals/ui/pantry_screen.dart';
import '../../meals/ui/recipe_screen.dart';
import '../../meals/ui/shopping_list_screen.dart';
import '../../meals/ui/week_plan_screen.dart';
import '../../settings/logic/app_language_provider.dart';

class KitchenHubScreen extends ConsumerWidget {
  const KitchenHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(mealsProvider);
    final pantry = ref.watch(pantryProvider);
    final copy = ref.watch(appCopyProvider);
    final brand = brandOf(context);
    final dark = isDarkOf(context);

    final now = DateTime.now();
    final weekStart = weekStartOf(now);
    final thisWeek = ref.watch(weekPlansProvider)[dateKey(weekStart)] ?? const {};
    final lunchDays = {...ref.watch(mealDaysProvider), ...thisWeek.keys};
    final byId = {for (final m in meals) m.id: m};
    final todayMeal = byId[thisWeek[now.weekday]];
    final nextDay = weekdayOrder
        .where(
          (d) =>
              dateForWeekday(weekStart, d).isAfter(dateOnly(now)) &&
              byId[thisWeek[d]] != null,
        )
        .firstOrNull;
    final nextLabel = nextDay == null
        ? null
        : '${weekdayNames(copy)[nextDay]}: ${byId[thisWeek[nextDay]]!.name}';

    final weekEmojis = {
      for (final MapEntry(:key, :value) in thisWeek.entries)
        if (byId[value]?.emoji.isNotEmpty ?? false) key: byId[value]!.emoji,
    };

    final libraryEmojis = meals
        .map((m) => m.emoji)
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();

    void open(Widget screen) {
      HapticFeedback.selectionClick();
      Navigator.push(context, CupertinoPageRoute(builder: (_) => screen));
    }

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // 1. Curved Atmospheric Header + Unified Today & AI Chef Hero
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                18,
                MediaQuery.paddingOf(context).top + 12,
                18,
                20,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: dark
                      ? [
                          Color.alphaBlend(
                            brand.withValues(alpha: 0.18),
                            const Color(0xFF1C1726),
                          ),
                          const Color(0xFF15121D),
                        ]
                      : [
                          Color.alphaBlend(
                            brand.withValues(alpha: 0.11),
                            const Color(0xFFFFFAF7),
                          ),
                          Color.alphaBlend(
                            brand.withValues(alpha: 0.03),
                            pageBgOf(context),
                          ),
                        ],
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: brand.withValues(alpha: dark ? 0.18 : 0.10),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EntranceAnimation(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  copy.kitchenTitle,
                                  style: TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                    color: inkOf(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  copy.kitchenSubtitle,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: mutedInkOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Pressable(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              openMealSuggestions(context);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: cardColorOf(
                                  context,
                                ).withValues(alpha: dark ? 0.85 : 0.94),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: brand.withValues(
                                    alpha: dark ? 0.28 : 0.18,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppIcons.sparkle,
                                    size: 15,
                                    color: brand,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    copy.t('الشيف', 'AI Chef'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: brand,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Unified Today's Meal + AI Chef Centerpiece Card
                  EntranceAnimation(
                    index: 1,
                    child: _TodayKitchenHero(
                      todayMeal: todayMeal,
                      nextLabel: nextLabel,
                      onPrimaryTap: todayMeal != null
                          ? () => openMealRecipe(context, todayMeal)
                          : () => open(const WeekPlanScreen()),
                      onChefTap: () {
                        HapticFeedback.selectionClick();
                        openMealSuggestions(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Live 7-Day Week Strip Section
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            sliver: SliverToBoxAdapter(
              child: _SectionHeader(
                title: copy.weekLunch,
                actionLabel: copy.t('تعديل', 'Edit'),
                onAction: () => open(const WeekPlanScreen()),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 2,
                child: WeekStrip(
                  weekStart: weekStart,
                  lunchDays: lunchDays,
                  emojis: weekEmojis,
                  onTapDay: (_) => open(const WeekPlanScreen()),
                ),
              ),
            ),
          ),

          // 3. Asymmetric Live Bento: Shopping + Fridge (pair) & Meal Library (full-width)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            sliver: SliverToBoxAdapter(
              child: _SectionHeader(
                title: copy.t('تنظيم المطبخ', 'Kitchen essentials'),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 3,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _FeatureBentoCard(
                          pastel: Pastel.peach,
                          emoji: '🛒',
                          title: copy.shopping,
                          subtitle: copy.shoppingWeekList,
                          onTap: () => open(const ShoppingListScreen()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _FridgeBentoCard(
                          pantry: pantry,
                          onTap: () => open(const PantryScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 4,
                child: _MealLibraryRowCard(
                  count: meals.length,
                  previewEmojis: libraryEmojis,
                  onTap: () => open(const MealLibraryScreen()),
                ),
              ),
            ),
          ),

          // 4. Airy 3-Tile Lunch Box Studio Row (no box-in-box clutter)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
            sliver: SliverToBoxAdapter(
              child: _SectionHeader(
                title: copy.t('ستوديو اللانش بوكس', 'Lunch Box Studio'),
                subtitle: copy.g(
                  'علبة المدرسة والسناك بسهولة',
                  'علبة المدرسة والسناك بسهولة',
                  'School lunch & snacks',
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 5,
                child: Row(
                  children: [
                    Expanded(
                      child: _LunchStudioTile(
                        emoji: '🧩',
                        title: copy.g(
                          'رتّبي العلبة',
                          'رتّب العلبة',
                          'Pack box',
                        ),
                        pastel: Pastel.blush,
                        onTap: () => openLunchPack(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _LunchStudioTile(
                        emoji: '🥪',
                        title: copy.t('علبة الطفل', 'Kid’s box'),
                        pastel: Pastel.peach,
                        onTap: () => openLunchChild(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _LunchStudioTile(
                        emoji: '🍎',
                        title: copy.t('سناك', 'Snacks'),
                        pastel: Pastel.mint,
                        onTap: () => openLunchBox(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: 112 + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final brand = brandOf(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: inkOf(context),
                  letterSpacing: -0.2,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: mutedInkOf(context),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          Pressable(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: brand,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(AppIcons.forward, size: 11, color: brand),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Unified centerpiece card: Today's lunch + instant Recipe / Plan + AI Chef CTA.
class _TodayKitchenHero extends ConsumerWidget {
  const _TodayKitchenHero({
    required this.todayMeal,
    required this.nextLabel,
    required this.onPrimaryTap,
    required this.onChefTap,
  });

  final Meal? todayMeal;
  final String? nextLabel;
  final VoidCallback onPrimaryTap;
  final VoidCallback onChefTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final brand = brandOf(context);
    final dark = isDarkOf(context);
    final planned = todayMeal != null;
    final emoji = (todayMeal?.emoji.isNotEmpty ?? false)
        ? todayMeal!.emoji
        : '🍲';
    final sub = planned
        ? (todayMeal!.ingredients.isEmpty
            ? copy.g(
                'دوسي وشوفي طريقة العمل',
                'دوس وشوف طريقة العمل',
                'Tap to see the recipe',
              )
            : copy.t(
                '${todayMeal!.ingredients.length} مكونات',
                '${todayMeal!.ingredients.length} ingredients',
              ))
        : (nextLabel != null
            ? copy.t('الجاي: $nextLabel', 'Next: $nextLabel')
            : copy.chefSuggestsSub);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColorOf(context).withValues(alpha: dark ? 0.90 : 0.96),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: brand.withValues(alpha: dark ? 0.22 : 0.14),
        ),
        boxShadow: softShadowOf(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      brand.withValues(alpha: dark ? 0.22 : 0.13),
                      brand.withValues(alpha: dark ? 0.08 : 0.04),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(
                    color: brand.withValues(alpha: dark ? 0.24 : 0.12),
                  ),
                ),
                alignment: Alignment.center,
                child: EmojiIcon(emoji, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: brand.withValues(alpha: dark ? 0.18 : 0.10),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        copy.t('غداء النهارده', 'Today’s lunch'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: brand,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      todayMeal?.name ?? copy.noLunchPlanned,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: inkOf(context),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: mutedInkOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Pressable(
                  onTap: onPrimaryTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: brand,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          planned ? AppIcons.book : AppIcons.calendar,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            planned
                                ? copy.t('شوفي الوصفة', 'View recipe')
                                : copy.g(
                                    'خططي الأسبوع',
                                    'خطط الأسبوع',
                                    'Plan week',
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Pressable(
                  onTap: onChefTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: brand.withValues(alpha: dark ? 0.16 : 0.09),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: brand.withValues(alpha: dark ? 0.24 : 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(AppIcons.sparkle, size: 16, color: brand),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            copy.g(
                              'اقترحي أكلة',
                              'اقترح أكلة',
                              'Suggest meal',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: brand,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureBentoCard extends StatelessWidget {
  const _FeatureBentoCard({
    required this.pastel,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Pastel pastel;
  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = pastel.resolve(context);
    final dark = isDarkOf(context);
    final tint = dark
        ? Color.alphaBlend(
            tone.accent.withValues(alpha: 0.10),
            cardColorOf(context),
          )
        : Color.alphaBlend(
            tone.fill.withValues(alpha: 0.36),
            cardColorOf(context),
          );

    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 146),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [tint, cardColorOf(context)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: tone.accent.withValues(alpha: dark ? 0.20 : 0.11),
          ),
          boxShadow: softShadowOf(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: dark
                        ? tone.accent.withValues(alpha: 0.18)
                        : tone.fill.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: EmojiIcon(emoji, size: 23),
                ),
                const Spacer(),
                Icon(
                  AppIcons.forward,
                  size: 12,
                  color: mutedInkOf(context).withValues(alpha: 0.55),
                ),
              ],
            ),
            const Spacer(),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: inkOf(context),
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: mutedInkOf(context),
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fridge card with live preview chips of items inside the pantry.
class _FridgeBentoCard extends ConsumerWidget {
  const _FridgeBentoCard({required this.pantry, required this.onTap});

  final List<String> pantry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final tone = Pastel.sky.resolve(context);
    final dark = isDarkOf(context);
    final tint = dark
        ? Color.alphaBlend(
            tone.accent.withValues(alpha: 0.10),
            cardColorOf(context),
          )
        : Color.alphaBlend(
            tone.fill.withValues(alpha: 0.36),
            cardColorOf(context),
          );

    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 146),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [tint, cardColorOf(context)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: tone.accent.withValues(alpha: dark ? 0.20 : 0.11),
          ),
          boxShadow: softShadowOf(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: dark
                        ? tone.accent.withValues(alpha: 0.18)
                        : tone.fill.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: const EmojiIcon('🧊', size: 23),
                ),
                const Spacer(),
                if (pantry.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: dark
                          ? tone.accent.withValues(alpha: 0.20)
                          : tone.fill,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${pantry.length}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: tone.accent,
                      ),
                    ),
                  )
                else
                  Icon(
                    AppIcons.forward,
                    size: 12,
                    color: mutedInkOf(context).withValues(alpha: 0.55),
                  ),
              ],
            ),
            const Spacer(),
            const SizedBox(height: 10),
            Text(
              copy.pantryTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: inkOf(context),
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            if (pantry.isEmpty)
              Text(
                copy.g(
                  'أضيفي اللي في التلاجة',
                  'أضف اللي في التلاجة',
                  'Add fridge items',
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: mutedInkOf(context),
                ),
              )
            else
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final item in pantry.take(2))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: dark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: tone.accent.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Text(
                        item,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: inkOf(context),
                        ),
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

/// Full-width horizontal Meal Library card with live meal emoji preview cluster.
class _MealLibraryRowCard extends ConsumerWidget {
  const _MealLibraryRowCard({
    required this.count,
    required this.previewEmojis,
    required this.onTap,
  });

  final int count;
  final List<String> previewEmojis;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    final tone = Pastel.lilac.resolve(context);
    final dark = isDarkOf(context);
    final tint = dark
        ? Color.alphaBlend(
            tone.accent.withValues(alpha: 0.10),
            cardColorOf(context),
          )
        : Color.alphaBlend(
            tone.fill.withValues(alpha: 0.34),
            cardColorOf(context),
          );

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [tint, cardColorOf(context)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: tone.accent.withValues(alpha: dark ? 0.20 : 0.11),
          ),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: dark
                    ? tone.accent.withValues(alpha: 0.18)
                    : tone.fill.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const EmojiIcon('📖', size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.mealLibrary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    copy.mealsCount(count),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: mutedInkOf(context),
                    ),
                  ),
                ],
              ),
            ),
            if (previewEmojis.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.06)
                      : tone.fill.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < previewEmojis.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      EmojiIcon(previewEmojis[i], size: 17),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ],
            Icon(
              AppIcons.forward,
              size: 13,
              color: mutedInkOf(context).withValues(alpha: 0.55),
            ),
          ],
        ),
      ),
    );
  }
}

class _LunchStudioTile extends StatelessWidget {
  const _LunchStudioTile({
    required this.emoji,
    required this.title,
    required this.pastel,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final Pastel pastel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = pastel.resolve(context);
    final dark = isDarkOf(context);
    final tint = dark
        ? Color.alphaBlend(
            tone.accent.withValues(alpha: 0.11),
            cardColorOf(context),
          )
        : Color.alphaBlend(
            tone.fill.withValues(alpha: 0.38),
            cardColorOf(context),
          );

    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tint, cardColorOf(context)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: tone.accent.withValues(alpha: dark ? 0.20 : 0.11),
          ),
          boxShadow: softShadowOf(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: dark
                    ? tone.accent.withValues(alpha: 0.18)
                    : tone.fill.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: EmojiIcon(emoji, size: 23),
            ),
            const SizedBox(height: 9),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: inkOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
