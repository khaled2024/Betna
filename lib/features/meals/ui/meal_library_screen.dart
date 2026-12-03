import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/meal.dart';
import '../logic/meal_planner.dart';
import '../logic/meals_providers.dart';
import 'meal_suggestions_screen.dart';
import 'recipe_screen.dart';

class MealLibraryScreen extends ConsumerWidget {
  const MealLibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(mealsProvider);
    final copy = ref.watch(appCopyProvider);
    final sep = copy.isArabic ? '، ' : ', ';
    return IosPage(
      title: copy.mealLibrary,
      subtitle: copy.mealLibrarySubtitle,
      emoji: '📖',
      pastel: Pastel.mint,
      floatingActionButton: IosAddButton(label: copy.newMeal, onPressed: () => showMealEditor(context, ref)),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          sliver: SliverToBoxAdapter(
            child: EntranceAnimation(
              child: ShortcutTile(
                wide: true,
                icon: AppIcons.sparkle,
                title: copy.chefSuggests,
                subtitle: copy.chefSuggestsSub,
                color: brandOf(context),
                badge: 'AI',
                onTap: () => openMealSuggestions(context),
              ),
            ),
          ),
        ),
        if (meals.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '🍲',
              title: copy.listEmpty,
              message: copy.mealLibraryEmptyHint,
            ),
          )
        else
          SliverToBoxAdapter(
            child: CupertinoListSection.insetGrouped(
              backgroundColor: pageBgOf(context),
              decoration: sectionDecorationOf(context),
              header: IosSectionHeader(copy.mealsCount(meals.length)),
              children: [
                for (final (i, meal) in meals.indexed)
                  EntranceAnimation(
                    key: ValueKey(meal.id),
                    index: i.clamp(0, 8),
                    child: Dismissible(
                      key: ValueKey('dismiss-${meal.id}'),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) => showIosConfirm(
                        context,
                        title: copy.deleteNamed(meal.name),
                        confirm: copy.delete,
                        destructive: true,
                      ),
                      onDismissed: (_) => ref.read(mealsProvider.notifier).remove(meal.id),
                      background: Container(
                        color: dangerColor,
                        alignment: AlignmentDirectional.centerEnd,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Icon(AppIcons.trash, color: Colors.white),
                      ),
                      child: CupertinoListTile.notched(
                        leading: meal.emoji.isEmpty
                            ? const IosIconBox(icon: AppIcons.meal, color: warningColor)
                            : Container(
                                width: 30,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: warningColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(7.5),
                                ),
                                child: EmojiIcon(meal.emoji, size: 18),
                              ),
                        title: Text(meal.name),
                        subtitle: meal.ingredients.isEmpty ? null : Text(meal.ingredients.join(sep)),
                        trailing: CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(minTapSize, minTapSize),
                          onPressed: () => openMealRecipe(context, meal),
                          child: Icon(AppIcons.book, color: brandOf(context)),
                        ),
                        onTap: () => showMealEditor(context, ref, meal: meal),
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

Future<void> showMealEditor(BuildContext context, WidgetRef ref, {Meal? meal}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _MealEditor(meal: meal),
  );
}

class _MealEditor extends ConsumerStatefulWidget {
  const _MealEditor({this.meal});

  final Meal? meal;

  @override
  ConsumerState<_MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends ConsumerState<_MealEditor> {
  late final _name = TextEditingController(text: widget.meal?.name);
  late final AppCopy _copy = currentAppCopy();
  late final _ingredients = TextEditingController(
    text: widget.meal?.ingredients.join(_copy.isArabic ? '، ' : ', '),
  );
  late final _note = TextEditingController(text: widget.meal?.note);

  @override
  void dispose() {
    _name.dispose();
    _ingredients.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    await ref
        .read(mealsProvider.notifier)
        .upsert(
          Meal(
            id: widget.meal?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
            name: name,
            ingredients: splitIngredients(_ingredients.text),
            note: _note.text.trim(),
            emoji: widget.meal?.emoji ?? '',
            steps: widget.meal?.name == name ? widget.meal!.steps : const [],
          ),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.meal == null ? copy.newMeal : copy.editMeal,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: widget.meal == null,
            decoration: InputDecoration(labelText: copy.mealNameLabel, hintText: copy.mealNameHint),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ingredients,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(labelText: copy.ingredientsLabel, hintText: copy.ingredientsHint),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: InputDecoration(labelText: copy.noteOptional),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: _save,
            child: Text(copy.saveAction),
          ),
        ],
      ),
    );
  }
}
