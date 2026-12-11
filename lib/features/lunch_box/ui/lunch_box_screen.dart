import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/lunch_catalog.dart';
import '../logic/lunch_favorites.dart';
import '../../meals/logic/meals_providers.dart';

void openLunchBox(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LunchBoxScreen()),
  );
}


class LunchBoxScreen extends ConsumerStatefulWidget {
  const LunchBoxScreen({super.key});

  @override
  ConsumerState<LunchBoxScreen> createState() => _LunchBoxScreenState();
}

class _LunchBoxScreenState extends ConsumerState<LunchBoxScreen> {
  var _snackMode = false;
  var _age = LunchAge.school;
  var _kind = LunchKind.pasta;
  var _favoritesOnly = false;
  String? _addedId;

  bool _allowed(LunchAge minAge) => _age.index >= minAge.index;

  List<LunchMeal> _visible(Set<String> favorites) => lunchMeals.where((m) {
    if (!_allowed(m.minAge)) return false;
    if (_favoritesOnly) return favorites.contains(m.ar);
    return m.kind == _kind;
  }).toList();

  Future<void> _shop(LunchMeal meal, bool arabic) async {
    final week = weekStartOf(DateTime.now());
    final shopping = ref.read(shoppingProvider.notifier);
    for (final item in meal.shopping(arabic)) {
      await shopping.addExtra(week, item);
    }
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _addedId = meal.ar);
  }

  List<LunchMeal> _snacks(Set<String> favorites) => lunchSnacks.where((m) {
    if (!_allowed(m.minAge)) return false;
    if (_favoritesOnly) return favorites.contains(m.ar);
    return true;
  }).toList();

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final arabic = copy.isArabic;
    final favorites = ref.watch(lunchFavoritesProvider);
    final meals = _visible(favorites);
    final snacks = _snacks(favorites);

    return IosPage(
      title: copy.t('لانش بوكس وسنك', 'Lunch box and snack'),
      subtitle: copy.t(
        'كل علبة فيها نشويات وبروتين وخضار وفاكهة',
        'Every box has carbs, protein, vegetables and fruit',
      ),
      emoji: '🥪',
      pastel: Pastel.peach,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: _ModeButton(
                    label: copy.t('سناك صحي', 'Healthy snack'),
                    emoji: '🍎',
                    selected: _snackMode,
                    onTap: () => setState(() => _snackMode = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeButton(
                    label: copy.t('اللانش بوكس', 'Lunch box'),
                    emoji: '🥪',
                    selected: !_snackMode,
                    onTap: () => setState(() => _snackMode = false),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final age in LunchAge.values)
                  PillChip(
                    label: switch (age) {
                      LunchAge.toddler => copy.t('١–٣ سنين', '1–3 years'),
                      LunchAge.school => copy.t('٤ سنين وفوق', '4 years and up'),
                    },
                    selected: _age == age,
                    color: foodColor,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _age = age);
                    },
                  ),
              ],
            ),
          ),
        ),
        if (_snackMode) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _FavoriteBanner(
                active: _favoritesOnly,
                label: _favoritesOnly
                    ? copy.t('المفضلة — حضّريها لبكرة', 'Favorites for tomorrow')
                    : copy.t(
                        'حطيها في المفضلة عشان تحضريها لبكرة',
                        'Save a favorite to pack it tomorrow',
                      ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _favoritesOnly = !_favoritesOnly);
                },
              ),
            ),
          ),
          if (snacks.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Text(
                  copy.t(
                    'لسه مفيش مفضلة. اضغطي القلب على الطبق.',
                    'No favorites yet. Tap the heart on a plate.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: mutedInkOf(context),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              sliver: SliverList.separated(
                itemCount: snacks.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final meal = snacks[i];
                  final kind = lunchKindMeta[meal.kind]!;
                  return LunchMealCard(
                    key: ValueKey(meal.ar),
                    meal: meal,
                    arabic: arabic,
                    index: i + 1,
                    kindLabel: '${kind.$1} ${arabic ? kind.$2 : kind.$3}',
                    favorite: favorites.contains(meal.ar),
                    added: _addedId == meal.ar,
                    onFavorite: () {
                      HapticFeedback.selectionClick();
                      ref.read(lunchFavoritesProvider.notifier).toggle(meal.ar);
                    },
                    onAdd: () => _shop(meal, arabic),
                  );
                },
              ),
            ),
        ]
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: const _BalanceCard(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 16) / 3;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final kind in LunchKind.values.where(
                        (kind) => kind != LunchKind.snack,
                      ))
                        SizedBox(
                          width: width,
                          child: _KindTile(
                            emoji: lunchKindMeta[kind]!.$1,
                            label: arabic
                                ? lunchKindMeta[kind]!.$2
                                : lunchKindMeta[kind]!.$3,
                            selected: !_favoritesOnly && _kind == kind,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _kind = kind;
                                _favoritesOnly = false;
                              });
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _FavoriteBanner(
                active: _favoritesOnly,
                label: _favoritesOnly
                    ? copy.t('المفضلة — حضّريها لبكرة', 'Favorites for tomorrow')
                    : copy.t(
                        'حطيها في المفضلة عشان تحضريها لبكرة',
                        'Save a favorite to pack it tomorrow',
                      ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _favoritesOnly = !_favoritesOnly);
                },
              ),
            ),
          ),
          if (meals.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Text(
                  _favoritesOnly
                      ? copy.t(
                          'لسه مفيش مفضلة. اضغطي القلب على العلبة.',
                          'No favorites yet. Tap the heart on a box.',
                        )
                      : copy.t(
                          'مفيش علب في التصنيف ده للسن ده.',
                          'No boxes in this category for this age.',
                        ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: mutedInkOf(context),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              sliver: SliverList.separated(
                itemCount: meals.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final meal = meals[i];
                  final kind = lunchKindMeta[meal.kind]!;
                  return LunchMealCard(
                    key: ValueKey(meal.ar),
                    meal: meal,
                    arabic: arabic,
                    index: i + 1,
                    kindLabel: '${kind.$1} ${arabic ? kind.$2 : kind.$3}',
                    favorite: favorites.contains(meal.ar),
                    added: _addedId == meal.ar,
                    onFavorite: () {
                      HapticFeedback.selectionClick();
                      ref.read(lunchFavoritesProvider.notifier).toggle(meal.ar);
                    },
                    onAdd: () => _shop(meal, arabic),
                  );
                },
              ),
            ),
        ],
      ],
    );
  }
}

class LunchMealCard extends StatefulWidget {
  const LunchMealCard({
    super.key,
    required this.meal,
    required this.arabic,
    required this.index,
    required this.kindLabel,
    required this.favorite,
    required this.added,
    required this.onFavorite,
    required this.onAdd,
  });

  final LunchMeal meal;
  final bool arabic;
  final int index;
  final String kindLabel;
  final bool favorite;
  final bool added;
  final VoidCallback onFavorite;
  final VoidCallback onAdd;

  @override
  State<LunchMealCard> createState() => LunchMealCardState();
}

class LunchMealCardState extends State<LunchMealCard> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    final arabic = widget.arabic;
    final copy = currentAppCopy();
    final recipe = meal.recipe;
    final rows = [
      ('🍞', copy.t('نشويات', 'Carbs'), meal.carb.of(arabic)),
      ('🥚', copy.t('بروتين', 'Protein'), meal.protein.of(arabic)),
      ('🥦', copy.t('خضار', 'Vegetables'), meal.veg.of(arabic)),
      ('🍎', copy.t('فاكهة', 'Fruit'), meal.fruit.of(arabic)),
    ];
    return Container(
      decoration: cardDecorationOf(context),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Image.asset(
                meal.asset,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                cacheWidth: 640,
              ),
              PositionedDirectional(
                top: 10,
                end: 10,
                child: Pressable(
                  onTap: widget.onFavorite,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      widget.favorite ? AppIcons.heart : AppIcons.heartOutline,
                      color: const Color(0xFFFF5C8A),
                      size: 22,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1E6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.kindLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF8A4B32),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${widget.index}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: mutedInkOf(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  meal.title(arabic),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: inkOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EmojiIcon(row.$1, size: 16),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 72,
                          child: Text(
                            row.$2,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: foodColor,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            row.$3,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: inkOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6EC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      recipe.tip(arabic),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: inkOf(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Pressable(
                    onTap: () => setState(() => _open = !_open),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          copy.t('الوصفة والمكونات', 'Recipe and ingredients'),
                          style: const TextStyle(
                            color: Color(0xFFFF5C8A),
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        Icon(
                          _open
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: const Color(0xFFFF5C8A),
                        ),
                      ],
                    ),
                  ),
                  if (_open) ...[
                    const SizedBox(height: 8),
                    Text(
                      copy.t('المكونات', 'Ingredients'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final row in rows)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '• ${row.$2}: ${row.$3}',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: inkOf(context),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      copy.t('الوصفة', 'Recipe'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (var i = 0; i < recipe.steps(arabic).length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${i + 1}. ${recipe.steps(arabic)[i]}',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            fontWeight: FontWeight.w700,
                            color: inkOf(context),
                          ),
                        ),
                      ),
                  ],
                const SizedBox(height: 8),
                Pressable(
                  onTap: widget.added ? null : widget.onAdd,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: widget.added
                          ? const Color(0xFF1F6F5B).withValues(alpha: 0.14)
                          : foodColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      widget.added
                          ? copy.t('اتضافت للمشتريات', 'Added to shopping')
                          : copy.t(
                              'ضيفي المكونات للمشتريات',
                              'Add ingredients to shopping',
                            ),
                      style: TextStyle(
                        color: widget.added
                            ? const Color(0xFF1F6F5B)
                            : Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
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

class _BalanceCard extends StatelessWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final chips = [
      ('🍞', copy.t('نشويات', 'Carbs')),
      ('💪', copy.t('بروتين', 'Protein')),
      ('🥦', copy.t('خضار', 'Vegetables')),
      ('🍎', copy.t('فاكهة', 'Fruit')),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4EC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFE0C8)),
      ),
      child: Column(
        children: [
          Text(
            copy.t('علبة متكاملة = ٤ حاجات', 'A full box = 4 things'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: inkOf(context),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final chip in chips)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFFE0C8)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        chip.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: inkOf(context),
                        ),
                      ),
                      const SizedBox(width: 4),
                      EmojiIcon(chip.$1, size: 14),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            copy.t(
              'أفكار سهلة — اختاري واحدة كل يوم ونوّعي',
              'Easy ideas — pick one a day and mix it up',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: mutedInkOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const selectedColor = Color(0xFF4A342C);
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? selectedColor : cardColorOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? selectedColor : hairlineOf(context),
          ),
        ),
        child: Text(
          '$label $emoji',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : inkOf(context),
            fontWeight: FontWeight.w800,
            fontSize: 12,
            height: 1.25,
          ),
        ),
      ),
    );
  }
}

class _FavoriteBanner extends StatelessWidget {
  const _FavoriteBanner({
    required this.active,
    required this.label,
    required this.onTap,
  });

  final bool active;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const pink = Color(0xFFFF5C8A);
    return Pressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFFD6E4) : const Color(0xFFFFF0F4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? pink : const Color(0xFFFFD0DC),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              active ? AppIcons.heart : AppIcons.heartOutline,
              color: pink,
              size: 18,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: pink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? foodColor : cardColorOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? foodColor : hairlineOf(context)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            EmojiIcon(emoji, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : inkOf(context),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
