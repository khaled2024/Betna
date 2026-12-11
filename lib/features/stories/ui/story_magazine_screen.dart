import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../../core/audio/speak.dart';
import '../../settings/logic/app_copy.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/story.dart';
import '../logic/story_audio_cache.dart';
import '../logic/story_magazine_cache.dart';

Future<void> openStoryMagazine(BuildContext context, BedtimeStory story) {
  return Navigator.push<void>(
    context,
    CupertinoPageRoute(builder: (_) => StoryMagazineScreen(story: story)),
  );
}

class StoryMagazineScreen extends ConsumerStatefulWidget {
  const StoryMagazineScreen({super.key, required this.story});

  final BedtimeStory story;

  @override
  ConsumerState<StoryMagazineScreen> createState() =>
      _StoryMagazineScreenState();
}

class _StoryMagazineScreenState extends ConsumerState<StoryMagazineScreen> {
  final _page = PageController(viewportFraction: 0.92);
  final _speaker = ArabicSpeaker();
  List<ImageProvider>? _pages;
  var _loading = true;
  var _index = 0;
  var _playing = false;
  var _preparingAudio = false;
  var _audioGen = 0;
  var _syncingPage = false;
  String _status = currentAppCopy().preparingMagazine;
  String _audioStatus = '';
  double _progress = 0;
  Object? _error;

  BedtimeStory get story => widget.story;

  StoryVoiceDialect get _dialect {
    final raw = Storage.read(StorageKeys.storyVoice) as String?;
    return StoryVoiceDialect.values.asNameMap()[raw] ??
        StoryVoiceDialect.egyptian;
  }

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _audioGen++;
    _speaker.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    final bundled = await StoryMagazineCache.bundledAssetPaths(story);
    if (bundled.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _pages = [for (final asset in bundled) AssetImage(asset)];
        _loading = false;
        _error = null;
        _status = '';
      });
      return;
    }
    final keys = ref.read(apiKeysProvider);
    final cached = await StoryMagazineCache.cachedPages(story);
    if (cached != null) {
      if (!mounted) return;
      setState(() {
        _pages = [for (final file in cached) FileImage(file)];
        _loading = false;
        _error = null;
        _status = '';
      });
      return;
    }
    if (!keys.hasCloudflare) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ApiException(
          currentAppCopy().needCloudflareMagazine,
          missingKey: true,
        );
      });
      return;
    }
    final needsGroqArt =
        story.cast.trim().isEmpty ||
        story.coverVisual.trim().isEmpty ||
        story.visuals.length != story.paragraphs.length;
    if (needsGroqArt && !keys.hasGroq) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ApiException(
          currentAppCopy().needGroqMagazine,
          missingKey: true,
        );
      });
      return;
    }
    final saved = await StoryMagazineCache.savedCount(story);
    final total = StoryMagazineCache.pageCount(story);
    final copy = currentAppCopy();
    setState(() {
      _loading = true;
      _error = null;
      _status = saved > 0
          ? copy.resumeMagazineFromPage(saved, total)
          : copy.drawingMagazine;
    });
    try {
      final files = await StoryMagazineCache.loadOrBuild(
        story: story,
        cloudflareAccountId: keys.cloudflareAccountKey,
        cloudflareToken: keys.cloudflareTokenKey,
        groqKey: keys.groqKey,
        onStatus: (s) {
          if (!mounted) return;
          setState(() => _status = s);
        },
        onProgress: (done, total) {
          if (!mounted || total <= 0) return;
          setState(() => _progress = done / total);
        },
      );
      if (!mounted) return;
      setState(() {
        _pages = [for (final file in files) FileImage(file)];
        _loading = false;
        _status = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  String _captionFor(int index) {
    if (index == 0) return story.title;
    final paraIndex = index - 1;
    if (paraIndex < story.paragraphs.length) return story.paragraphs[paraIndex];
    if (story.moral.trim().isNotEmpty) {
      return currentAppCopy().moralLabel(story.moral);
    }
    return '';
  }

  void _goTo(int i, {bool animate = true}) {
    if (!_page.hasClients) return;
    if (animate) {
      _page.animateToPage(
        i,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _page.jumpToPage(i);
    }
  }

  /// Content pages only (cover is page 0; narration follows paragraphs + moral).
  List<({int page, int weight})> _narrationPages() {
    final pages = _pages;
    if (pages == null || pages.length <= 1) return const [];
    final out = <({int page, int weight})>[];
    for (var i = 1; i < pages.length; i++) {
      final len = _captionFor(i).trim().length;
      out.add((page: i, weight: len < 1 ? 1 : len));
    }
    return out;
  }

  int _pageForProgress(double progress) {
    final parts = _narrationPages();
    if (parts.isEmpty) return 0;
    final total = parts.fold<int>(0, (sum, p) => sum + p.weight);
    final target = progress.clamp(0.0, 0.9999) * total;
    var acc = 0.0;
    for (final part in parts) {
      acc += part.weight;
      if (target < acc) return part.page;
    }
    return parts.last.page;
  }

  double _progressForPage(int page) {
    final parts = _narrationPages();
    if (parts.isEmpty) return 0;
    if (page <= 0) return 0;
    final total = parts.fold<int>(0, (sum, p) => sum + p.weight);
    var before = 0;
    for (final part in parts) {
      if (part.page >= page) break;
      before += part.weight;
    }
    return (before / total).clamp(0.0, 0.999);
  }

  void _syncToPage(int page) {
    if (!mounted || _pages == null) return;
    final clamped = page.clamp(0, _pages!.length - 1);
    if (clamped == _index &&
        _page.hasClients &&
        (_page.page?.round() ?? clamped) == clamped) {
      return;
    }
    _syncingPage = true;
    setState(() => _index = clamped);
    if (_page.hasClients) {
      // Jump keeps flips in lockstep with audio (no queued animations).
      _page.jumpToPage(clamped);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncingPage = false;
    });
  }

  Future<void> _toggleAudio() async {
    if (_pages == null || _pages!.isEmpty) return;
    if (_playing || _preparingAudio) {
      _audioGen++;
      await _speaker.stop();
      if (!mounted) return;
      setState(() {
        _playing = false;
        _preparingAudio = false;
        _audioStatus = '';
      });
      return;
    }

    final systemFallback = currentAppCopy().language.isEnglish;
    final keys = ref.read(apiKeysProvider);
    final dialect = _dialect;
    final fromCache =
        !systemFallback && StoryAudioCache.isReady(story.id, dialect);
    final needsGemini =
        !systemFallback && !fromCache && dialect == StoryVoiceDialect.egyptian;
    final needsGroq =
        !systemFallback && !fromCache && dialect == StoryVoiceDialect.saudi;
    if ((needsGemini && !keys.hasGemini) || (needsGroq && !keys.hasGroq)) {
      openApiSettings(context);
      return;
    }

    final gen = ++_audioGen;
    final startPage = _index;

    setState(() {
      _playing = true;
      _preparingAudio = !systemFallback && !fromCache;
      final copy = currentAppCopy();
      _audioStatus = systemFallback
          ? copy.readingPhoneVoice
          : fromCache
          ? copy.readingFromCache
          : dialect == StoryVoiceDialect.egyptian
          ? copy.preparingEgyptianVoice
          : copy.preparingSaudiVoice;
    });

    // English: page-by-page system voice (no API tokens) with auto-advance.
    if (systemFallback) {
      final total = _pages!.length;
      final start = startPage.clamp(0, total - 1);
      for (var i = start; i < total; i++) {
        if (!mounted || gen != _audioGen) return;
        final text = _captionFor(i).trim();
        if (text.isEmpty) continue;
        _syncToPage(i);
        setState(
          () => _audioStatus = currentAppCopy().readingPage(i + 1, total),
        );
        final ok = await _speaker.speak(
          text,
          allowSystemFallback: true,
          onPreparing: (status) {
            if (!mounted || gen != _audioGen) return;
            if (status.isNotEmpty) setState(() => _audioStatus = status);
          },
        );
        if (!mounted || gen != _audioGen) return;
        if (!ok) {
          setState(() {
            _playing = false;
            _preparingAudio = false;
            _audioStatus =
                _speaker.lastError?.toString() ??
                currentAppCopy().couldNotPlayAudio;
          });
          return;
        }
      }
      if (!mounted || gen != _audioGen) return;
      setState(() {
        _playing = false;
        _preparingAudio = false;
        _audioStatus = '';
      });
      return;
    }

    // Arabic: reuse the same story audio cache as the stories list,
    // and flip pages from playback progress (works even with one long clip).
    final ok = await _speaker.speak(
      story.fullText,
      geminiKey: dialect == StoryVoiceDialect.egyptian ? keys.geminiKey : null,
      groqKey: dialect == StoryVoiceDialect.saudi ? keys.groqKey : null,
      cacheKey: story.id,
      dialect: dialect,
      allowSystemFallback: false,
      startProgressOf: () => _progressForPage(startPage),
      onPreparing: (status) {
        if (!mounted || gen != _audioGen) return;
        setState(() {
          _audioStatus = status.isEmpty
              ? (fromCache ? currentAppCopy().readingFromCache : '')
              : status;
          _preparingAudio =
              !fromCache && currentAppCopy().isVoicePreparingStatus(status);
        });
      },
      onProgress: (progress) {
        if (!mounted || gen != _audioGen) return;
        final page = _pageForProgress(progress);
        if (page == _index) return;
        _syncingPage = true;
        setState(() {
          _index = page;
          final copy = currentAppCopy();
          _audioStatus = fromCache
              ? copy.readingCachePage(page + 1)
              : copy.readingPage(page + 1, _pages?.length ?? (page + 1));
        });
        if (_page.hasClients) _page.jumpToPage(page);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _syncingPage = false;
        });
      },
    );

    if (!mounted || gen != _audioGen) return;
    final err = _speaker.lastError;
    setState(() {
      _playing = false;
      _preparingAudio = false;
      _audioStatus = ok
          ? ''
          : (err?.toString() ?? currentAppCopy().couldNotPlayAudio);
    });
    if (!ok && err is ApiException && err.missingKey) {
      openApiSettings(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    final total = pages?.length ?? StoryMagazineCache.pageCount(story);
    final accent = brandOf(context);
    final canPlay =
        pages != null && pages.isNotEmpty && !_loading && _error == null;

    return Scaffold(
      backgroundColor: const Color(0xFF14101F),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1730), Color(0xFF100C18)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _MagazineHeader(
                title: story.title,
                subtitle: _audioStatus.isNotEmpty
                    ? _audioStatus
                    : pages == null
                    ? currentAppCopy().cartoonMagazine
                    : currentAppCopy().magazinePageOf(_index + 1, total),
                emoji: story.emoji,
                accent: accent,
                playing: _playing || _preparingAudio,
                canPlay: canPlay,
                onBack: () {
                  _speaker.stop();
                  Navigator.pop(context);
                },
                onToggleAudio: canPlay ? _toggleAudio : null,
              ),
              Expanded(
                child: _loading
                    ? _LoadingPane(
                        status: _status,
                        progress: _progress,
                        accent: accent,
                      )
                    : _error != null
                    ? _ErrorPane(
                        error: _error!,
                        onRetry: _prepare,
                        onSettings: () => openApiSettings(context),
                      )
                    : PageView.builder(
                        controller: _page,
                        itemCount: pages!.length,
                        onPageChanged: (i) {
                          final wasSync = _syncingPage;
                          setState(() => _index = i);
                          if (wasSync) return;
                          HapticFeedback.selectionClick();
                          // Manual swipe while narrating: continue from the new page.
                          if (_playing || _preparingAudio) {
                            _audioGen++;
                            _speaker.stop();
                            setState(() {
                              _playing = false;
                              _preparingAudio = false;
                              _audioStatus = '';
                            });
                            Future<void>.microtask(_toggleAudio);
                          }
                        },
                        itemBuilder: (context, i) {
                          final selected = i == _index;
                          return AnimatedScale(
                            scale: selected ? 1 : 0.94,
                            duration: const Duration(milliseconds: 220),
                            child: AnimatedOpacity(
                              opacity: selected ? 1 : 0.7,
                              duration: const Duration(milliseconds: 220),
                              child: _MagazinePage(
                                image: pages[i],
                                caption: _captionFor(i),
                                isCover: i == 0,
                                pageLabel: '${i + 1} / ${pages.length}',
                                accent: accent,
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (pages != null && pages.isNotEmpty)
                _MagazineFooter(
                  index: _index,
                  count: pages.length,
                  accent: accent,
                  onPrev: _index > 0 ? () => _goTo(_index - 1) : null,
                  onNext: _index < pages.length - 1
                      ? () => _goTo(_index + 1)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MagazineHeader extends StatelessWidget {
  const _MagazineHeader({
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.accent,
    required this.playing,
    required this.canPlay,
    required this.onBack,
    required this.onToggleAudio,
  });

  final String title;
  final String subtitle;
  final String emoji;
  final Color accent;
  final bool playing;
  final bool canPlay;
  final VoidCallback onBack;
  final VoidCallback? onToggleAudio;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: Row(
        children: [
          _GlassBackButton(onTap: onBack),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (canPlay)
            _AudioToggleButton(
              playing: playing,
              accent: accent,
              onTap: onToggleAudio,
            ),
          if (canPlay) const SizedBox(width: 8),
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: EmojiIcon(emoji, size: 22),
          ),
        ],
      ),
    );
  }
}

class _AudioToggleButton extends StatelessWidget {
  const _AudioToggleButton({
    required this.playing,
    required this.accent,
    required this.onTap,
  });

  final bool playing;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return Semantics(
      button: true,
      label: playing ? copy.stopSound : copy.playSound,
      child: Pressable(
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: playing
                    ? accent.withValues(alpha: 0.42)
                    : Colors.white.withValues(alpha: 0.14),
                border: Border.all(
                  color: playing
                      ? accent.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.28),
                ),
              ),
              child: Icon(
                playing ? AppIcons.pause : AppIcons.sound,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Visible back control on dark magazine chrome (white circle was hiding the icon).
class _GlassBackButton extends StatelessWidget {
  const _GlassBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: currentAppCopy().back,
      child: Pressable(
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: const Icon(AppIcons.back, color: Colors.white, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

class _MagazineFooter extends StatelessWidget {
  const _MagazineFooter({
    required this.index,
    required this.count,
    required this.accent,
    required this.onPrev,
    required this.onNext,
  });

  final int index;
  final int count;
  final Color accent;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
      child: Row(
        children: [
          _NavChip(
            icon: AppIcons.back,
            enabled: onPrev != null,
            accent: accent,
            onTap: onPrev,
          ),
          Expanded(
            child: Center(
              child: Wrap(
                spacing: 6,
                children: [
                  for (var i = 0; i < count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      width: i == index ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == index
                            ? accent
                            : Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _NavChip(
            icon: AppIcons.forward,
            enabled: onNext != null,
            accent: accent,
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}

class _MagazinePage extends StatelessWidget {
  const _MagazinePage({
    required this.image,
    required this.caption,
    required this.isCover,
    required this.pageLabel,
    required this.accent,
  });

  final ImageProvider image;
  final String caption;
  final bool isCover;
  final String pageLabel;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8EF),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 32,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image(
                    image: image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: Pastel.lilac.fill,
                      alignment: Alignment.center,
                      child: Icon(AppIcons.gallery, size: 40, color: accent),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x33000000),
                          Color(0x00000000),
                          Color(0x14000000),
                        ],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 12,
                    start: 12,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          color: Colors.black.withValues(alpha: 0.38),
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              pageLabel,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: isCover ? 3 : 4,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFFFF8EF),
                      Color.lerp(accent, const Color(0xFFF3E7D8), 0.88)!,
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isCover) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            currentAppCopy().storyMagazineTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Text(
                          caption,
                          textAlign: isCover
                              ? TextAlign.center
                              : TextAlign.start,
                          style: TextStyle(
                            color: inkOf(context),
                            fontSize: isCover ? 22 : 17,
                            height: 1.55,
                            fontWeight: isCover
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingPane extends StatelessWidget {
  const _LoadingPane({
    required this.status,
    required this.progress,
    required this.accent,
  });

  final String status;
  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).clamp(0, 100).round();
    return Center(
      child: EntranceAnimation(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  value: progress > 0 ? progress : null,
                  color: accent,
                  strokeWidth: 3.5,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                status,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              if (pct > 0) ...[
                const SizedBox(height: 8),
                Text(
                  '$pct٪',
                  style: TextStyle(
                    color: accent,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                currentAppCopy().magazineFirstReadTokens,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({
    required this.error,
    required this.onRetry,
    required this.onSettings,
  });

  final Object error;
  final VoidCallback onRetry;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final api = error is ApiException ? error as ApiException : null;
    final missing = api?.missingKey == true;
    final limited = api?.rateLimited == true;
    final accent = brandOf(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.warning, color: accent, size: 36),
            const SizedBox(height: 12),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.45,
              ),
            ),
            if (limited) ...[
              const SizedBox(height: 10),
              Text(
                currentAppCopy().magazineQuotaNote,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 18),
            GlowButton(
              label: missing
                  ? currentAppCopy().openSettings
                  : limited
                  ? currentAppCopy().continueLater
                  : currentAppCopy().tryAgain,
              icon: missing ? AppIcons.settings : AppIcons.retry,
              colors: [accent],
              onTap: missing ? onSettings : onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavChip extends StatelessWidget {
  const _NavChip({
    required this.icon,
    required this.enabled,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : 0.32,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: enabled
                ? accent.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.08),
            shape: BoxShape.circle,
            border: Border.all(
              color: enabled ? accent.withValues(alpha: 0.45) : Colors.white24,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}
