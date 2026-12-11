import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/utils/dates.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_dialogs.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';
import '../../../core/audio/voice_input.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/meal.dart';
import '../logic/meal_ai.dart';
import '../logic/meals_providers.dart';
import '../logic/pantry_provider.dart';
import 'recipe_screen.dart';

/// What is at home right now, and what can be cooked with it: library meals
/// first (no internet needed), then fresh ideas from the chef.
class PantryScreen extends ConsumerStatefulWidget {
  const PantryScreen({super.key});

  @override
  ConsumerState<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends ConsumerState<PantryScreen> {
  final _input = TextEditingController();
  var _ideas = <MealSuggestion>[];
  var _loading = false;
  Object? _error;

  PantryNotifier get _pantry => ref.read(pantryProvider.notifier);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _addTyped() {
    final items = splitSpokenItems(_input.text);
    if (items.isEmpty) return;
    HapticFeedback.lightImpact();
    for (final i in items) {
      _pantry.add(i);
    }
    _input.clear();
  }

  Future<void> _addByVoice() async {
    final copy = ref.read(appCopyProvider);
    final text = await showVoiceInput(context, hint: copy.fridgeVoiceHint);
    if (text == null) return;
    HapticFeedback.lightImpact();
    for (final i in splitSpokenItems(text)) {
      await _pantry.add(i);
    }
  }

  Future<void> _clear() async {
    final copy = ref.read(appCopyProvider);
    final ok = await showIosConfirm(
      context,
      title: copy.clearPantryTitle,
      confirm: copy.clearPantryConfirm,
      destructive: true,
    );
    if (ok) await _pantry.clear();
  }

  Future<void> _askChef(List<String> pantry) async {
    HapticFeedback.mediumImpact();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await suggestMeals(
        apiKey: ref.read(apiKeysProvider).groqKey,
        existing: ref.read(mealsProvider).map((m) => m.name).toList(),
        pantry: pantry,
        count: 4,
      );
      if (!mounted) return;
      setState(() {
        _ideas = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _addMissingToShopping(List<String> missing) async {
    HapticFeedback.lightImpact();
    final week = weekStartOf(DateTime.now());
    for (final item in missing) {
      await ref.read(shoppingProvider.notifier).addExtra(week, item);
    }
    if (!mounted) return;
    showAppToast(
      context,
      ref.read(appCopyProvider).addedCountToShopping(missing.length),
      icon: AppIcons.cart,
      tone: AppToastTone.success,
    );
  }

  Future<void> _saveIdea(MealSuggestion s) async {
    HapticFeedback.lightImpact();
    await ref
        .read(mealsProvider.notifier)
        .upsert(
          Meal(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: s.name,
            ingredients: s.ingredients,
            note: s.description,
            emoji: s.emoji,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final pantry = ref.watch(pantryProvider);
    final meals = ref.watch(mealsProvider);
    final copy = ref.watch(appCopyProvider);
    final saved = {for (final m in meals) m.name};
    final matches = matchPantry(meals, pantry).take(8).toList();
    final quick = copy.pantryQuickAdd.where((q) => !pantry.contains(q)).toList();

    return IosPage(
      title: copy.pantryScreenTitle,
      subtitle: copy.pantryScreenSubtitle,
      emoji: '🧊',
      pastel: Pastel.mint,
      trailing:
          pantry.isEmpty ? null : CircleIconButton(icon: AppIcons.trash, label: copy.clearShoppingList, onTap: _clear),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverList.list(
            children: [
              CupertinoTextField(
                controller: _input,
                placeholder: copy.pantryAddPlaceholder,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: cardDecorationOf(context),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addTyped(),
                suffix: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      onPressed: _addByVoice,
                      child: Icon(AppIcons.mic, color: brandOf(context)),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsetsDirectional.only(start: 10, end: 4),
                      onPressed: _addTyped,
                      child: Icon(AppIcons.addCircle, color: brandOf(context)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (pantry.isNotEmpty) ...[
                IosSectionHeader(copy.pantryHaveCount(pantry.length)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final item in pantry) _ItemChip(label: item, onRemove: () => _pantry.remove(item))],
                ),
                const SizedBox(height: 16),
              ],
              if (quick.isNotEmpty) ...[
                IosSectionHeader(copy.quickAddSection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final q in quick)
                      PillChip(
                        label: '+ $q',
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _pantry.add(q);
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (pantry.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '🧊',
              title: copy.listEmpty,
              message: copy.pantryEmptyHint,
            ),
          )
        else ...[
          if (matches.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
              sliver: SliverList.list(
                children: [
                  IosSectionHeader(copy.fromYourLibrary),
                  const SizedBox(height: 8),
                  for (final (i, m) in matches.indexed)
                    EntranceAnimation(
                      index: i,
                      child: _MatchCard(
                        copy: copy,
                        match: m,
                        onOpen: () => openRecipe(
                          context,
                          name: m.meal.name,
                          emoji: m.meal.emoji,
                          description: m.meal.note,
                          ingredients: m.meal.ingredients,
                        ),
                        onAddMissing: m.missing.isEmpty ? null : () => _addMissingToShopping(m.missing),
                      ),
                    ),
                ],
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
            sliver: SliverList.list(
              children: [
                IosSectionHeader(copy.chefIdeasSection),
                const SizedBox(height: 8),
                if (_error != null)
                  ApiErrorView(error: _error!, onRetry: () => _askChef(pantry))
                else if (_loading)
                  for (var i = 0; i < 3; i++)
                    const Padding(padding: EdgeInsets.only(bottom: 12), child: Shimmer(height: 96, radius: 22))
                else
                  for (final (i, s) in _ideas.indexed)
                    EntranceAnimation(
                      index: i,
                      child: _IdeaCard(
                        copy: copy,
                        idea: s,
                        saved: saved.contains(s.name),
                        onOpen: () => openRecipe(
                          context,
                          name: s.name,
                          emoji: s.emoji,
                          description: s.description,
                          ingredients: s.ingredients,
                        ),
                        onSave: () => _saveIdea(s),
                      ),
                    ),
                const SizedBox(height: 4),
                GlowButton(
                  loading: _loading,
                  icon: AppIcons.sparkle,
                  label: _loading
                      ? copy.chefThinking
                      : (_ideas.isEmpty ? copy.chefSuggests : copy.moreChefIdeas),
                  onTap: ref.watch(apiKeysProvider).hasGroq ? () => _askChef(pantry) : () => openApiSettings(context),
                ),
              ],
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }
}

class _ItemChip extends StatelessWidget {
  const _ItemChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
      decoration: BoxDecoration(color: cardColorOf(context), borderRadius: BorderRadius.circular(20), boxShadow: softShadowOf(context)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: FontWeight.w700, color: inkOf(context)),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(AppIcons.close, size: 18, color: mutedInkOf(context)),
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.copy, required this.match, required this.onOpen, this.onAddMissing});

  final AppCopy copy;
  final PantryMatch match;
  final VoidCallback onOpen;
  final VoidCallback? onAddMissing;

  @override
  Widget build(BuildContext context) {
    final m = match;
    final ready = m.missing.isEmpty;
    final sep = copy.isArabic ? '، ' : ', ';
    return Pressable(
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: cardDecorationOf(context),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: (ready ? successColor : brandOf(context)).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: EmojiIcon(m.meal.emoji.isEmpty ? '🍲' : m.meal.emoji, size: 30),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.meal.name, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(
                    ready ? copy.allIngredientsReady : copy.missingIngredients(m.missing.join(sep)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ready ? successColor : mutedInkOf(context), fontSize: 13.5, height: 1.4),
                  ),
                ],
              ),
            ),
            if (onAddMissing != null)
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                onPressed: onAddMissing,
                child: Icon(AppIcons.cart, color: brandOf(context)),
              ),
          ],
        ),
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({required this.copy, required this.idea, required this.saved, required this.onOpen, required this.onSave});

  final AppCopy copy;
  final MealSuggestion idea;
  final bool saved;
  final VoidCallback onOpen;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: cardDecorationOf(context),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: brandOf(context).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: EmojiIcon(idea.emoji, size: 30),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(idea.name, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (idea.minutes > 0) copy.ideaMinutesShort(idea.minutes),
                      idea.description,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: mutedInkOf(context), fontSize: 13.5, height: 1.4),
                  ),
                ],
              ),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              onPressed: saved ? null : onSave,
              child: Icon(saved ? AppIcons.check : AppIcons.add, color: saved ? successColor : brandOf(context)),
            ),
          ],
        ),
      ),
    );
  }
}
