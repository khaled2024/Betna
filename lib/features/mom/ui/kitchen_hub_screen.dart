import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../meals/logic/meals_providers.dart';
import '../../meals/logic/pantry_provider.dart';
import '../../meals/ui/lunch_box_screen.dart';
import '../../meals/ui/lunch_child_screen.dart';
import '../../meals/ui/lunch_pack_screen.dart';
import '../../meals/ui/meal_library_screen.dart';
import '../../meals/ui/meal_suggestions_screen.dart';
import '../../meals/ui/pantry_screen.dart';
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

    void open(Widget screen) =>
        Navigator.push(context, CupertinoPageRoute(builder: (_) => screen));

    return IosPage(
      title: copy.kitchenTitle,
      subtitle: copy.kitchenSubtitle,
      emoji: '👩‍🍳',
      pastel: Pastel.peach,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              EntranceAnimation(
                child: Row(
                  children: [
                    Expanded(
                      child: BentoCard(
                        pastel: Pastel.lilac,
                        emoji: '👩‍🍳',
                        title: copy.chefSuggests,
                        subtitle: copy.chefSuggestsSub,
                        badge: 'AI',
                        height: 180,
                        emojiSize: 72,
                        onTap: () => openMealSuggestions(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BentoCard(
                        pastel: Pastel.mint,
                        emoji: '🗓️',
                        title: copy.weekLunch,
                        subtitle: copy.weekLunchSub,
                        height: 180,
                        emojiSize: 64,
                        onTap: () => open(const WeekPlanScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              EntranceAnimation(
                index: 1,
                child: BentoCard(
                  pastel: Pastel.blush,
                  emoji: '🍱',
                  title: copy.g('رتّبي العلبة', 'رتّب العلبة', 'Pack the box'),
                  subtitle: copy.g(
                    'المكوّن يتقطّع ويروح لركنه',
                    'المكوّن يتقطع ويروح لركنه',
                    'Each ingredient is cut and lands in its corner',
                  ),
                  height: 118,
                  emojiSize: 58,
                  onTap: () => openLunchPack(context),
                ),
              ),
              const SizedBox(height: 12),
              EntranceAnimation(
                index: 2,
                child: Row(
                  children: [
                    Expanded(
                      child: BentoCard(
                        pastel: Pastel.mint,
                        emoji: '📖',
                        title: copy.mealLibrary,
                        subtitle: copy.mealsCount(meals.length),
                        height: 125,
                        emojiSize: 50,
                        onTap: () => open(const MealLibraryScreen()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BentoCard(
                        pastel: Pastel.peach,
                        emoji: '🛒',
                        title: copy.shopping,
                        subtitle: copy.shoppingWeekList,
                        height: 125,
                        emojiSize: 50,
                        onTap: () => open(const ShoppingListScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              EntranceAnimation(
                index: 3,
                child: BentoCard(
                  pastel: Pastel.sky,
                  emoji: '🧊',
                  title: copy.pantryTitle,
                  subtitle: pantry.isEmpty
                      ? copy.g(
                          'قوليلنا عندك إيه ونقولك تطبخي إيه',
                          'قوليلنا عندك إيه ونقولك تطبخ إيه',
                          'Tell us what’s in the fridge and we’ll suggest meals',
                        )
                      : copy.pantryCount(pantry.length),
                  height: 108,
                  emojiSize: 58,
                  onTap: () => open(const PantryScreen()),
                ),
              ),
              const SizedBox(height: 20),
              IosSectionHeader(copy.t('اختصارات', 'Shortcuts')),
              const SizedBox(height: 8),
              EntranceAnimation(
                index: 4,
                child: Container(
                  decoration: cardDecorationOf(context),
                  child: Column(
                    children: [
                      CupertinoListTile(
                        leading: const IosIconBox(
                          icon: Icons.grid_view_rounded,
                          color: foodColor,
                        ),
                        title: Text(
                          copy.g('رتّبي العلبة', 'رتّب العلبة', 'Pack the box'),
                        ),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => openLunchPack(context),
                      ),
                      CupertinoListTile(
                        leading: const IosIconBox(
                          icon: AppIcons.calendar,
                          color: foodColor,
                        ),
                        title: Text(
                          copy.g('علبة الطفل', 'علبة الطفل', 'The child’s box'),
                        ),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => openLunchChild(context),
                      ),
                      CupertinoListTile(
                        leading: const IosIconBox(
                          icon: AppIcons.meal,
                          color: foodColor,
                        ),
                        title: Text(
                          copy.t('لانش بوكس وسنك', 'Lunch box and snack'),
                        ),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => openLunchBox(context),
                      ),
                      CupertinoListTile(
                        leading: IosIconBox(
                          icon: AppIcons.calendar,
                          color: brandOf(context),
                        ),
                        title: Text(copy.planLunchCta),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => open(const WeekPlanScreen()),
                      ),
                      CupertinoListTile(
                        leading: const IosIconBox(
                          icon: AppIcons.cart,
                          color: foodColor,
                        ),
                        title: Text(
                          copy.g(
                            'شوفي المشتريات',
                            'شوف المشتريات',
                            'See shopping list',
                          ),
                        ),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => open(const ShoppingListScreen()),
                      ),
                      CupertinoListTile(
                        leading: IosIconBox(
                          icon: AppIcons.sparkle,
                          color: brandOf(context),
                        ),
                        title: Text(
                          copy.g(
                            'خلّي الشيف يقترح',
                            'خلّي الشيف يقترح',
                            'Let the chef suggest',
                          ),
                        ),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => openMealSuggestions(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
