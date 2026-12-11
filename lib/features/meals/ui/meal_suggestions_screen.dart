import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../../core/audio/voice_input.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/meal.dart';
import '../logic/meal_ai.dart';
import '../logic/meals_providers.dart';
import 'recipe_screen.dart';

void openMealSuggestions(BuildContext context) =>
    Navigator.push(context, CupertinoPageRoute(builder: (_) => const MealSuggestionsScreen()));

class MealSuggestionsScreen extends ConsumerStatefulWidget {
  const MealSuggestionsScreen({super.key});

  @override
  ConsumerState<MealSuggestionsScreen> createState() => _MealSuggestionsScreenState();
}

class _MealSuggestionsScreenState extends ConsumerState<MealSuggestionsScreen> {
  final _hint = TextEditingController();
  final _moodsPicked = <String>{};
  var _suggestions = <MealSuggestion>[];
  var _loading = false;
  Object? _error;

  @override
  void dispose() {
    _hint.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.mediumImpact();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final copy = ref.read(appCopyProvider);
      final sep = copy.isArabic ? '، ' : ', ';
      final result = await suggestMeals(
        apiKey: ref.read(apiKeysProvider).groqKey,
        existing: ref.read(mealsProvider).map((m) => m.name).toList(),
        hint: [..._moodsPicked, _hint.text].where((s) => s.trim().isNotEmpty).join(sep),
      );
      if (!mounted) return;
      setState(() {
        _suggestions = result;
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

  Future<void> _add(MealSuggestion s) async {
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

  Future<void> _addAll(Set<String> saved) async {
    for (final s in _suggestions) {
      if (!saved.contains(s.name)) await _add(s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = {for (final m in ref.watch(mealsProvider)) m.name};
    final hasKey = ref.watch(apiKeysProvider).hasGroq;
    final copy = ref.watch(appCopyProvider);
    final unsaved = _suggestions.where((s) => !saved.contains(s.name)).length;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: _header(context, hasKey)),
          if (_error != null)
            SliverToBoxAdapter(
              child: ApiErrorView(error: _error!, onRetry: _ask),
            )
          else if (_loading)
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.list(
                children: [
                  for (var i = 0; i < 4; i++)
                    const Padding(padding: EdgeInsets.only(bottom: 14), child: Shimmer(height: 150, radius: 22)),
                ],
              ),
            )
          else if (_suggestions.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 32, 32, 0),
                child: Column(
                  children: [
                    FloatingMotion(child: EmojiIcon('👩‍🍳', size: 64)),
                    const SizedBox(height: 12),
                    Text(copy.mealSuggestionsTitle, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      copy.mealSuggestionsHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: mutedInkOf(context), height: 1.5),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 12, 6),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        copy.suggestionsForYou(_suggestions.length),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (unsaved > 1)
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        onPressed: () => _addAll(saved),
                        child: Text(copy.addAllSuggestions, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: _suggestions.length,
                itemBuilder: (context, i) {
                  final s = _suggestions[i];
                  return EntranceAnimation(
                    key: ValueKey('${s.name}-$i'),
                    index: i,
                    child: _SuggestionCard(
                      suggestion: s,
                      saved: saved.contains(s.name),
                      copy: copy,
                      onAdd: () => _add(s),
                      onRecipe: () => openRecipe(
                        context,
                        name: s.name,
                        emoji: s.emoji,
                        description: s.description,
                        ingredients: s.ingredients,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 60)),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, bool hasKey) {
    final copy = ref.watch(appCopyProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenHeader(
          title: copy.chefSuggests,
          emoji: '👩‍🍳',
          pastel: Pastel.lilac,
          subtitle: copy.chefSuggestsSub,
          trailing: CircleIconButton(
            label: copy.settingsTitle,
            icon: hasKey ? AppIcons.settings : AppIcons.warning,
            color: hasKey ? inkOf(context) : warningColor,
            onTap: () => openApiSettings(context),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mood in copy.mealMoodChips)
                    PillChip(
                      label: mood,
                      selected: _moodsPicked.contains(mood),
                      onTap: () => setState(
                        () => _moodsPicked.contains(mood) ? _moodsPicked.remove(mood) : _moodsPicked.add(mood),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              CupertinoTextField(
                controller: _hint,
                placeholder: copy.fridgeOptionalHint,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _ask(),
                decoration: cardDecorationOf(context),
                prefix: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12),
                  child: Icon(AppIcons.box, color: brandOf(context)),
                ),
                suffix: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onPressed: () async {
                    final text = await showVoiceInput(context, hint: copy.fridgeVoiceHint);
                    if (text != null) setState(() => _hint.text = text);
                  },
                  child: Icon(AppIcons.mic, color: brandOf(context)),
                ),
              ),
              const SizedBox(height: 14),
              GlowButton(
                loading: _loading,
                icon: _suggestions.isEmpty ? AppIcons.sparkle : AppIcons.shuffle,
                label: _loading
                    ? copy.chefThinking
                    : (_suggestions.isEmpty ? copy.chefSuggests : copy.moreSuggestions),
                onTap: _ask,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.saved,
    required this.copy,
    required this.onAdd,
    required this.onRecipe,
  });

  final MealSuggestion suggestion;
  final bool saved;
  final AppCopy copy;
  final VoidCallback onAdd;
  final VoidCallback onRecipe;

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: cardDecorationOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: brandOf(context).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: EmojiIcon(s.emoji, size: 32),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(s.description, style: TextStyle(color: mutedInkOf(context), height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (s.minutes > 0) _Tag('⏱ ${copy.minutesTag(s.minutes)}', color: const Color(0xFFFF9500)),
              for (final i in s.ingredients) _Tag(i),
            ],
          ),
          const SizedBox(height: 14),
          GlowButton(
            height: 44,
            colors: [cardColorOf(context)],
            foreground: brandOf(context),
            icon: AppIcons.book,
            label: copy.recipeTitle,
            onTap: onRecipe,
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: saved
                ? Container(
                    key: const ValueKey('saved'),
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: successColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      copy.addedToLibrary,
                      style: const TextStyle(color: successColor, fontWeight: FontWeight.w800),
                    ),
                  )
                : GlowButton(
                    key: const ValueKey('add'),
                    height: 44,
                    icon: AppIcons.add,
                    label: copy.addToLibrary,
                    onTap: onAdd,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tagColor = color ?? brandOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: tagColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
      child: Text(
        text,
        style: TextStyle(fontSize: 12.5, color: tagColor, fontWeight: FontWeight.w600),
      ),
    );
  }
}
