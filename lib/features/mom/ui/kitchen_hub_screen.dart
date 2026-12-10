import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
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
    final dark = isDarkOf(context);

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
          // Editorial Culinary Header
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 14,
              20,
              12,
            ),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.kitchenTitle,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              color: inkOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            copy.kitchenSubtitle,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: mutedInkOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFB347), Color(0xFFFF7A59)],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFFFF7A59,
                            ).withValues(alpha: 0.32),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const EmojiIcon('👩‍🍳', size: 28),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // AI Chef Hero Spotlight Banner
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 1,
                child: Pressable(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    openMealSuggestions(context);
                  },
                  child: Container(
                    height: 176,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                        colors: [
                          Color(0xFF5A4AE3),
                          Color(0xFF9B5DE5),
                          Color(0xFFE45C8A),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6B4CE6).withValues(alpha: 0.34),
                          blurRadius: 26,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        PositionedDirectional(
                          end: -34,
                          top: -34,
                          child: Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          end: 14,
                          bottom: 16,
                          child: FloatingMotion(
                            distance: 5,
                            child: const EmojiIcon('✨', size: 30),
                          ),
                        ),
                        PositionedDirectional(
                          end: 22,
                          top: 26,
                          child: FloatingMotion(
                            distance: 4,
                            child: const EmojiIcon('🍲', size: 78),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Text(
                                  'AI CHEF ✨',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 96,
                                ),
                                child: Text(
                                  copy.chefSuggests,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      AppIcons.sparkle,
                                      size: 16,
                                      color: Color(0xFF5A4AE3),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      copy.g(
                                        'اقترحي غدا النهاردة',
                                        'اقترح غدا النهاردة',
                                        'Suggest today’s meal',
                                      ),
                                      style: const TextStyle(
                                        color: Color(0xFF5A4AE3),
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Lunch Box Studio Card
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            sliver: SliverToBoxAdapter(
              child: EntranceAnimation(
                index: 2,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: dark
                          ? [
                              const Color(0xFF2D222B),
                              const Color(0xFF231D29),
                            ]
                          : const [Color(0xFFFFF0E5), Color(0xFFFFF8F2)],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(
                        0xFFFF8C42,
                      ).withValues(alpha: dark ? 0.3 : 0.22),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(
                          0xFFFF8C42,
                        ).withValues(alpha: dark ? 0.16 : 0.11),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFFF8C42,
                              ).withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const EmojiIcon('🍱', size: 26),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  copy.t('ستوديو اللانش بوكس', 'Lunch Box Studio'),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: inkOf(context),
                                  ),
                                ),
                                Text(
                                  copy.t(
                                    'جهّزي علبة المدرسة والسنك بسهولة',
                                    'Pack school lunch & snacks fast',
                                  ),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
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
                            child: _StudioPill(
                              emoji: '🧩',
                              label: copy.g('رتّبي العلبة', 'رتّب العلبة', 'Pack box'),
                              color: const Color(0xFFE45C8A),
                              onTap: () => openLunchPack(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StudioPill(
                              emoji: '🎒',
                              label: copy.t('علبة الطفل', 'Kid’s box'),
                              color: const Color(0xFFFF8C42),
                              onTap: () => openLunchChild(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StudioPill(
                              emoji: '🍎',
                              label: copy.t('سناك', 'Snacks'),
                              color: const Color(0xFF2AA86B),
                              onTap: () => openLunchBox(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 2x2 Culinary Tools Grid
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.08,
              children: [
                EntranceAnimation(
                  index: 3,
                  child: BentoCard(
                    pastel: Pastel.mint,
                    emoji: '🗓️',
                    title: copy.weekLunch,
                    subtitle: copy.weekLunchSub,
                    height: 160,
                    emojiSize: 56,
                    onTap: () => open(const WeekPlanScreen()),
                  ),
                ),
                EntranceAnimation(
                  index: 4,
                  child: BentoCard(
                    pastel: Pastel.lilac,
                    emoji: '📖',
                    title: copy.mealLibrary,
                    subtitle: copy.mealsCount(meals.length),
                    badge: '${meals.length}',
                    height: 160,
                    emojiSize: 54,
                    onTap: () => open(const MealLibraryScreen()),
                  ),
                ),
                EntranceAnimation(
                  index: 5,
                  child: BentoCard(
                    pastel: Pastel.peach,
                    emoji: '🛒',
                    title: copy.shopping,
                    subtitle: copy.shoppingWeekList,
                    height: 160,
                    emojiSize: 54,
                    onTap: () => open(const ShoppingListScreen()),
                  ),
                ),
                EntranceAnimation(
                  index: 6,
                  child: BentoCard(
                    pastel: Pastel.sky,
                    emoji: '🧊',
                    title: copy.pantryTitle,
                    subtitle: pantry.isEmpty
                        ? copy.t('أضيفي اللي في التلاجة', 'Add fridge items')
                        : copy.pantryCount(pantry.length),
                    badge: pantry.isNotEmpty ? '${pantry.length}' : null,
                    height: 160,
                    emojiSize: 54,
                    onTap: () => open(const PantryScreen()),
                  ),
                ),
              ],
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

class _StudioPill extends StatelessWidget {
  const _StudioPill({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: dark ? color.withValues(alpha: 0.2) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            EmojiIcon(emoji, size: 22),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: dark ? Colors.white : color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
