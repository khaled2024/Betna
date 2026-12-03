import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/cache/thumb_cache.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/cached_image.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../../core/youtube/youtube_search.dart';
import '../../../core/youtube/youtube_sheet.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/meal.dart';
import '../logic/meal_ai.dart';
import '../logic/meals_providers.dart';

void openRecipe(
  BuildContext context, {
  required String name,
  String emoji = '',
  String description = '',
  List<String> ingredients = const [],
}) {
  Navigator.push(
    context,
    CupertinoPageRoute(
      builder: (_) => RecipeScreen(name: name, emoji: emoji, description: description, ingredients: ingredients),
    ),
  );
}

void openMealRecipe(BuildContext context, Meal meal) =>
    openRecipe(context, name: meal.name, emoji: meal.emoji, description: meal.note, ingredients: meal.ingredients);

/// How to cook one meal: written steps from the chef, or YouTube videos.
class RecipeScreen extends ConsumerStatefulWidget {
  const RecipeScreen({
    super.key,
    required this.name,
    this.emoji = '',
    this.description = '',
    this.ingredients = const [],
  });

  final String name;
  final String emoji;
  final String description;
  final List<String> ingredients;

  @override
  ConsumerState<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends ConsumerState<RecipeScreen> {
  var _showVideos = false;

  var _steps = <String>[];
  var _stepsLoading = false;
  Object? _stepsError;
  final _done = <int>{};

  List<YoutubeResult>? _videos;
  var _videosLoading = false;
  Object? _videosError;

  /// The library copy of this meal, matched by name so suggestions saved later still share steps.
  Meal? get _saved => ref.read(mealsProvider).where((m) => m.name == widget.name).firstOrNull;

  @override
  void initState() {
    super.initState();
    final cached = _saved?.steps ?? const [];
    if (cached.isNotEmpty) {
      _steps = cached;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadSteps());
    }
  }

  Future<void> _loadSteps() async {
    setState(() {
      _stepsLoading = true;
      _stepsError = null;
      _done.clear();
    });
    try {
      final steps = await recipeSteps(
        apiKey: ref.read(apiKeysProvider).groqKey,
        name: widget.name,
        ingredients: widget.ingredients,
      );
      final saved = _saved;
      if (saved != null) await ref.read(mealsProvider.notifier).upsert(saved.copyWith(steps: steps));
      if (!mounted) return;
      setState(() {
        _steps = steps;
        _stepsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stepsError = e;
        _stepsLoading = false;
      });
    }
  }

  Future<void> _loadVideos() async {
    setState(() {
      _videosLoading = true;
      _videosError = null;
    });
    try {
      final page = await cachedSearchYoutube(
        apiKey: ref.read(apiKeysProvider).youtubeKey,
        query: ref.read(appCopyProvider).recipeSearchQuery(widget.name),
      );
      if (!mounted) return;
      warmThumbs(page.results.map((result) => result.thumbnailUrl));
      setState(() {
        _videos = page.results;
        _videosLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _videosError = e;
        _videosLoading = false;
      });
    }
  }

  void _switchTab(bool videos) {
    if (_showVideos == videos) return;
    HapticFeedback.selectionClick();
    setState(() => _showVideos = videos);
    if (videos && _videos == null && !_videosLoading) _loadVideos();
  }

  @override
  Widget build(BuildContext context) {
    final hasGroq = ref.watch(apiKeysProvider).hasGroq;
    final copy = ref.watch(appCopyProvider);
    ref.listen(apiKeysProvider, (_, keys) {
      if (_stepsError != null && keys.hasGroq) _loadSteps();
      if (_videosError != null && keys.hasYoutube && _showVideos) _loadVideos();
    });
    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(
            child: ScreenHeader(
              title: widget.name,
              emoji: widget.emoji.isEmpty ? '🍳' : widget.emoji,
              pastel: Pastel.peach,
              subtitle: widget.description.isEmpty ? copy.recipeTitle : widget.description,
              trailing: CircleIconButton(
                label: copy.settingsTitle,
                icon: hasGroq ? AppIcons.settings : AppIcons.warning,
                color: hasGroq ? inkOf(context) : warningColor,
                onTap: () => openApiSettings(context),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverList.list(
              children: [
                if (widget.ingredients.isNotEmpty) ...[
                  _IngredientsCard(copy: copy, emoji: widget.emoji, ingredients: widget.ingredients),
                  const SizedBox(height: 16),
                ],
                _TabSwitch(
                  showVideos: _showVideos,
                  onChanged: _switchTab,
                  recipeLabel: copy.recipeTitle,
                  videosLabel: copy.videosTab,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          if (_showVideos) ..._videoSlivers(copy) else ..._stepSlivers(copy),
          const SliverToBoxAdapter(child: SizedBox(height: 60)),
        ],
      ),
    );
  }

  List<Widget> _stepSlivers(AppCopy copy) {
    if (_stepsError != null) {
      return [
        SliverToBoxAdapter(
          child: ApiErrorView(error: _stepsError!, onRetry: _loadSteps),
        ),
      ];
    }
    if (_stepsLoading || _steps.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  copy.chefThinking,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedInkOf(context)),
                ),
              ),
              for (var i = 0; i < 5; i++)
                const Padding(padding: EdgeInsets.only(bottom: 10), child: Shimmer(height: 64)),
            ],
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.builder(
          itemCount: _steps.length,
          itemBuilder: (context, i) => EntranceAnimation(
            key: ValueKey('step-$i-${_steps[i].hashCode}'),
            index: i.clamp(0, 8),
            child: _StepCard(
              number: i + 1,
              text: _steps[i],
              done: _done.contains(i),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _done.contains(i) ? _done.remove(i) : _done.add(i));
              },
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        sliver: SliverToBoxAdapter(
          child: Column(
            children: [
              if (_done.length == _steps.length)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    copy.bonAppetit,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: brandOf(context)),
                  ),
                ),
              CupertinoButton(
                onPressed: _loadSteps,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(AppIcons.shuffle, size: 18),
                    const SizedBox(width: 6),
                    Text(copy.rewriteRecipe, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _videoSlivers(AppCopy copy) {
    if (_videosError != null) {
      return [
        SliverToBoxAdapter(
          child: ApiErrorView(error: _videosError!, onRetry: _loadVideos),
        ),
      ];
    }
    final videos = _videos;
    if (_videosLoading || videos == null) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.list(
            children: [
              for (var i = 0; i < 3; i++)
                const Padding(padding: EdgeInsets.only(bottom: 14), child: Shimmer(height: 230)),
            ],
          ),
        ),
      ];
    }
    if (videos.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              copy.noRecipeVideos,
              textAlign: TextAlign.center,
              style: TextStyle(color: mutedInkOf(context)),
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.builder(
          itemCount: videos.length,
          itemBuilder: (context, i) => EntranceAnimation(
            key: ValueKey(videos[i].youtubeId),
            index: i.clamp(0, 6),
            child: _VideoCard(
              video: videos[i],
              onTap: () => showYoutubeSheet(context, youtubeId: videos[i].youtubeId, title: videos[i].title),
            ),
          ),
        ),
      ),
    ];
  }
}

class _TabSwitch extends StatelessWidget {
  const _TabSwitch({
    required this.showVideos,
    required this.onChanged,
    required this.recipeLabel,
    required this.videosLabel,
  });

  final bool showVideos;
  final ValueChanged<bool> onChanged;
  final String recipeLabel;
  final String videosLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: cardDecorationOf(context),
      child: Row(
        children: [
          for (final (videos, icon, label) in [
            (false, AppIcons.book, recipeLabel),
            (true, AppIcons.youtube, videosLabel),
          ])
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(videos),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: showVideos == videos ? (videos ? Color(0xFFFF3B30) : brandOf(context)) : Colors.transparent,
                    borderRadius: BorderRadius.circular(cardRadius - 4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 20, color: showVideos == videos ? Colors.white : inkOf(context)),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(fontWeight: FontWeight.w700, color: showVideos == videos ? Colors.white : inkOf(context)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IngredientsCard extends StatelessWidget {
  const _IngredientsCard({required this.copy, required this.emoji, required this.ingredients});

  final AppCopy copy;
  final String emoji;
  final List<String> ingredients;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecorationOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (emoji.isNotEmpty) ...[EmojiIcon(emoji, size: 26), const SizedBox(width: 8)],
              Text(
                copy.ingredientsLabel,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: inkOf(context)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final i in ingredients)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: brandOf(context).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    i,
                    style: TextStyle(fontSize: 13, color: brandOf(context), fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.text, required this.done, required this.onTap});

  final int number;
  final String text;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: done ? 0.55 : 1,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: cardDecorationOf(context),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done ? successColor : brandOf(context).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: done
                    ? Icon(AppIcons.check, color: Colors.white, size: 18)
                    : Text(
                        '$number',
                        style: TextStyle(fontWeight: FontWeight.w800, color: brandOf(context)),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.55,
                    color: inkOf(context),
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video, required this.onTap});

  final YoutubeResult video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: cardDecorationOf(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedImage(
                    video.thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(color: pageBgOf(context)),
                  ),
                  Center(
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: Icon(AppIcons.play, color: Colors.white, size: 36),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: inkOf(context)),
                  ),
                  const SizedBox(height: 2),
                  Text(video.channel, style: TextStyle(fontSize: 13, color: mutedInkOf(context))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
