import 'dart:async';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app/theme.dart';
import '../../../core/api/api_keys.dart';
import '../../../core/storage/storage.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/ios_page.dart';
import '../../../core/ui/motion.dart';

import '../../../core/ui/app_toast.dart';
import '../../../core/audio/speak.dart';
import '../../../core/audio/voice_input.dart';
import '../../profiles/data/profile.dart';
import '../../profiles/logic/profiles_provider.dart';
import '../../settings/logic/app_language_provider.dart';
import '../../settings/ui/api_settings_screen.dart';
import '../data/story.dart';
import '../logic/parent_voice_store.dart';
import '../logic/stories_provider.dart';
import '../logic/story_ai.dart';
import '../logic/story_audio_cache.dart';
import '../logic/story_magazine_cache.dart';
import 'prophets/islamic_stories_screen.dart';
import 'parent_voice_sheet.dart';
import 'story_magazine_screen.dart';

void openStories(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const StoriesScreen()),
);

class StoriesScreen extends ConsumerStatefulWidget {
  const StoriesScreen({super.key});

  @override
  ConsumerState<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends ConsumerState<StoriesScreen> {
  final _hint = TextEditingController();
  final _speaker = ArabicSpeaker();
  final _parentPlayer = AudioPlayer();
  BedtimeStory? _current;
  var _loading = false;
  var _reading = false;
  var _playingParentVoice = false;
  String? _playingParentStoryId;
  var _preparingVoice = false;
  var _nightRead = true;
  var _readGen = 0;
  String _voiceStatus = '';
  String? _voiceRecovery;
  Object? _error;
  late StoryVoiceDialect _dialect = _loadDialect();
  late StoryLength _length = _loadLength();

  @override
  void initState() {
    super.initState();
    _parentPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      final done = state.processingState == ProcessingState.completed;
      if (done) {
        _parentPlayer.seek(Duration.zero);
        _parentPlayer.pause();
      }
      setState(() {
        _playingParentVoice = state.playing && !done;
        if (done) _playingParentStoryId = null;
      });
    });
  }

  static StoryVoiceDialect _loadDialect() {
    final raw = Storage.read(StorageKeys.storyVoice) as String?;
    return StoryVoiceDialect.values.asNameMap()[raw] ??
        StoryVoiceDialect.egyptian;
  }

  static StoryLength _loadLength() {
    final raw = Storage.read(StorageKeys.storyLength) as String?;
    return StoryLength.values.asNameMap()[raw] ?? StoryLength.small;
  }

  static String _friendlyVoiceError(Object? err) {
    final raw = '${err ?? ''}'.trim();
    if (raw.isEmpty ||
        raw.contains('Null check') ||
        raw.contains('null value') ||
        raw.contains('Unexpected null')) {
      return currentAppCopy().voiceCouldNotFinish;
    }
    return raw;
  }

  Future<void> _setDialect(StoryVoiceDialect dialect) async {
    if (_reading || _preparingVoice) {
      _readGen++;
      await _speaker.stop();
    }
    setState(() {
      _dialect = dialect;
      _reading = false;
      _preparingVoice = false;
      _voiceStatus = '';
      _voiceRecovery = null;
    });
    await Storage.write(StorageKeys.storyVoice, dialect.name);
    HapticFeedback.selectionClick();
  }

  Future<void> _setLength(StoryLength length) async {
    setState(() => _length = length);
    await Storage.write(StorageKeys.storyLength, length.name);
    HapticFeedback.selectionClick();
  }

  @override
  void dispose() {
    _hint.dispose();
    _speaker.dispose();
    _parentPlayer.dispose();
    super.dispose();
  }

  Future<void> _toggleParentVoice(
    BedtimeStory story,
    ParentVoiceRecording rec,
  ) async {
    HapticFeedback.selectionClick();
    if (_playingParentStoryId == story.id && _playingParentVoice) {
      await _parentPlayer.pause();
      return;
    }
    _readGen++;
    await _speaker.stop();
    if (mounted) {
      setState(() {
        _reading = false;
        _preparingVoice = false;
        _voiceStatus = '';
      });
    }
    if (!File(rec.filePath).existsSync()) {
      if (!mounted) return;
      showAppToast(
        context,
        currentAppCopy().t(
          'ملف الصوت مش موجود، جربي تسجّليه تاني',
          'Voice file is missing, please record it again',
        ),
      );
      return;
    }
    try {
      await _parentPlayer.setVolume(1.0);
      await _parentPlayer.setFilePath(rec.filePath);
      setState(() => _playingParentStoryId = story.id);
      unawaited(_parentPlayer.play());
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        currentAppCopy().t(
          'معرفناش نشغّل الصوت، جربي تاني',
          'Could not play the recording, please try again',
        ),
      );
    }
  }

  Future<void> _generate() async {
    final keys = ref.read(apiKeysProvider);
    if (!keys.hasGroq) {
      openApiSettings(context);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    await _speaker.stop();
    try {
      final kid = ref.read(profilesProvider)[ProfileId.kid]!.name;
      final recent = [for (final s in ref.read(storiesProvider)) s.title];
      final story = await generateBedtimeStory(
        apiKey: keys.groqKey,
        kidName: kid,
        hint: _hint.text,
        length: _length,
        recentTitles: recent,
      );
      await ref.read(storiesProvider.notifier).add(story);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _current = story;
        _loading = false;
      });
      showAppToast(
        context,
        currentAppCopy().storyReady,
        icon: AppIcons.sparkle,
        celebrate: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _read(
    BedtimeStory story, {
    bool systemFallback = false,
    bool clearCache = false,
  }) async {
    if (_reading || _preparingVoice) {
      // User pause — never show the failure sheet.
      _readGen++;
      await _speaker.stop();
      if (!mounted) return;
      setState(() {
        _reading = false;
        _preparingVoice = false;
        _voiceStatus = '';
        _voiceRecovery = null;
      });
      return;
    }
    // English stories use the device voice; Gemini/Groq dialect voices are Arabic-first.
    if (!systemFallback && currentAppCopy().language.isEnglish) {
      systemFallback = true;
    }
    final keys = ref.read(apiKeysProvider);
    final fromCache =
        !systemFallback && StoryAudioCache.isReady(story.id, _dialect);
    final needsGemini =
        !systemFallback && !fromCache && _dialect == StoryVoiceDialect.egyptian;
    final needsGroq =
        !systemFallback && !fromCache && _dialect == StoryVoiceDialect.saudi;
    if ((needsGemini && !keys.hasGemini) || (needsGroq && !keys.hasGroq)) {
      openApiSettings(context);
      return;
    }
    if (clearCache) await StoryAudioCache.clearStory(story.id);
    final reuseCache = fromCache && !clearCache;
    final gen = ++_readGen;
    setState(() {
      _current = story;
      _reading = true;
      _preparingVoice = !systemFallback && !reuseCache;
      _voiceRecovery = null;
      final copy = currentAppCopy();
      _voiceStatus = systemFallback
          ? copy.readingPhoneVoice
          : reuseCache
          ? copy.readingFromCache
          : _dialect == StoryVoiceDialect.egyptian
          ? copy.preparingEgyptianVoice
          : copy.preparingSaudiVoice;
    });
    final ok = await _speaker.speak(
      story.fullText,
      geminiKey: systemFallback || _dialect != StoryVoiceDialect.egyptian
          ? null
          : keys.geminiKey,
      groqKey: systemFallback || _dialect != StoryVoiceDialect.saudi
          ? null
          : keys.groqKey,
      cacheKey: systemFallback ? null : story.id,
      dialect: _dialect,
      allowSystemFallback: systemFallback,
      onPreparing: (status) {
        if (!mounted || gen != _readGen) return;
        setState(() {
          _voiceStatus = status;
          _preparingVoice = ref.read(appCopyProvider).isVoicePreparingStatus(status);
        });
      },
    );
    // Stopped / superseded — quiet exit, no recovery sheet.
    if (!mounted || gen != _readGen) return;
    final copy = ref.read(appCopyProvider);
    final label = switch (_speaker.lastMode) {
      SpeakMode.egyptian => copy.readEgyptian,
      SpeakMode.saudi => copy.readSaudi,
      SpeakMode.system => '',
    };
    setState(() {
      _reading = false;
      _preparingVoice = false;
      if (ok) {
        _voiceStatus = label;
        _voiceRecovery = null;
      } else {
        _voiceStatus = _friendlyVoiceError(_speaker.lastError);
        _voiceRecovery = systemFallback ? null : 'show';
      }
    });
  }

  Future<void> _onVoiceRecovery(String action, BedtimeStory story) async {
    setState(() => _voiceRecovery = null);
    switch (action) {
      case 'retry':
        await _read(story, clearCache: true);
      case 'saudi':
        await _setDialect(StoryVoiceDialect.saudi);
        await _read(story);
      case 'egyptian':
        await _setDialect(StoryVoiceDialect.egyptian);
        await _read(story);
      case 'system':
        await _read(story, systemFallback: true);
      case 'settings':
        openAppSettings(context);
    }
  }

  Future<void> _voiceHint() async {
    final text = await showVoiceInput(context, hint: ref.read(appCopyProvider).storyHintLabel);
    if (text != null && text.trim().isNotEmpty) {
      setState(() => _hint.text = text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final stories = ref.watch(storiesProvider);
    final kid = ref.watch(profilesProvider)[ProfileId.kid]!;
    final keys = ref.watch(apiKeysProvider);
    final copy = ref.watch(appCopyProvider);
    final kidAccent = ref.watch(kidAccentProvider);
    final hasKey = keys.hasGroq;
    final hasVoice = keys.hasGemini || keys.hasGroq;
    final story = _current ?? stories.firstOrNull;

    return IosPage(
      title: copy.storiesTitle,
      subtitle: copy.newStoryFor(kid.name),
      emoji: '📖',
      pastel: Pastel.fromAccent(kidAccent),
      trailing: CircleIconButton(
        icon: hasKey && hasVoice ? AppIcons.settings : AppIcons.warning,
        color: hasKey && hasVoice ? inkOf(context) : warningOf(context),
        label: copy.settingsTitle,
        onTap: () => openAppSettings(context),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Pressable(
              onTap: () => openIslamicStories(context),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1F6F5B),
                      const Color(0xFF2E8B6F).withValues(alpha: 0.92),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: softShadowOf(context),
                ),
                child: Row(
                  children: [
                    const EmojiIcon('🕌', size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.islamicStoriesTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            copy.islamicStoriesSubtitle,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(AppIcons.forward, color: Colors.white, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: EntranceAnimation(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColorOf(context),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: softShadowOf(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _hint,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: copy.storyHintLabel,
                        hintText: copy.storyHintPlaceholder,
                        suffixIcon: IconButton(
                          onPressed: _voiceHint,
                          icon: Icon(AppIcons.mic, color: kidAccent),
                        ),
                      ),
                      onSubmitted: (_) => _generate(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      copy.storySize,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: mutedInkOf(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PillChip(
                          label: copy.storySmall,
                          selected: _length == StoryLength.small,
                          color: kidAccent,
                          onTap: () => _setLength(StoryLength.small),
                        ),
                        PillChip(
                          label: copy.storyBig,
                          selected: _length == StoryLength.big,
                          color: kidAccent,
                          onTap: () => _setLength(StoryLength.big),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _length == StoryLength.big
                          ? copy.storyBigHint
                          : copy.storySmallHint,
                      style: TextStyle(fontSize: 12, color: mutedInkOf(context)),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      copy.readingVoice,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: mutedInkOf(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PillChip(
                          label: copy.egyptianVoice,
                          selected: _dialect == StoryVoiceDialect.egyptian,
                          color: kidAccent,
                          onTap: () => _setDialect(StoryVoiceDialect.egyptian),
                        ),
                        PillChip(
                          label: copy.saudiVoice,
                          selected: _dialect == StoryVoiceDialect.saudi,
                          color: kidAccent,
                          onTap: () => _setDialect(StoryVoiceDialect.saudi),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _dialect == StoryVoiceDialect.egyptian
                          ? keys.hasGemini
                                ? copy.firstReadUsesTokens
                                : copy.needGeminiVoice
                          : keys.hasGroq
                          ? copy.firstReadUsesTokens
                          : copy.needGroqVoice,
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            (_dialect == StoryVoiceDialect.egyptian
                                ? keys.hasGemini
                                : keys.hasGroq)
                            ? mutedInkOf(context)
                            : warningOf(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlowButton(
                      label: _loading
                          ? copy.writingStory
                          : copy.tellNewStory,
                      emoji: _loading ? null : '✨',
                      icon: _loading ? null : AppIcons.sparkle,
                      colors: gradientFor(kidAccent),
                      loading: _loading,
                      onTap: _loading ? null : _generate,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        '$_error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: dangerColor,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      if (_error is ApiException &&
                          (_error as ApiException).missingKey)
                        CupertinoButton(
                          onPressed: () => openApiSettings(context),
                          child: Text(copy.openSettings),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (story != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: EntranceAnimation(
                index: 1,
                child: _StoryCard(
                  story: story,
                  copy: copy,
                  accent: kidAccent,
                  reading:
                      (_reading || _preparingVoice) && _current?.id == story.id,
                  status: _current?.id == story.id ? _voiceStatus : '',
                  showRecovery:
                      _current?.id == story.id && _voiceRecovery != null,
                  hasGroq: keys.hasGroq,
                  hasGemini: keys.hasGemini,
                  dialect: _dialect,
                  nightRead: _nightRead,
                  onToggleNight: () => setState(() => _nightRead = !_nightRead),
                  cached: StoryAudioCache.isReady(story.id, _dialect),
                  magazineReady: StoryMagazineCache.isReady(story.id),
                  parentVoice: ref.watch(parentVoiceProvider)[story.id],
                  playingParentVoice:
                      _playingParentStoryId == story.id && _playingParentVoice,
                  onRead: () => _read(story),
                  onPlayParentVoice: () {
                    final rec = ref.read(parentVoiceProvider)[story.id];
                    if (rec != null) _toggleParentVoice(story, rec);
                  },
                  onRecordParentVoice: () async {
                    _readGen++;
                    await _speaker.stop();
                    await _parentPlayer.stop();
                    if (!context.mounted) return;
                    await openParentVoiceSheet(context, story);
                  },
                  onMagazine: () => openStoryMagazine(context, story),
                  onRecovery: (action) => _onVoiceRecovery(action, story),
                  onDelete: () async {
                    _readGen++;
                    await _speaker.stop();
                    await StoryAudioCache.clearStory(story.id);
                    await StoryMagazineCache.clearStory(story.id);
                    await ref.read(storiesProvider.notifier).remove(story.id);
                    if (!mounted) return;
                    setState(() {
                      _current = null;
                      _reading = false;
                      _preparingVoice = false;
                      _voiceStatus = '';
                      _voiceRecovery = null;
                    });
                  },
                ),
              ),
            ),
          ),
        if (stories.length > 1) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(36, 22, 36, 8),
              child: IosSectionHeader(copy.previousStories),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: stories.length,
              itemBuilder: (context, i) {
                final s = stories[i];
                if (s.id == story?.id) return const SizedBox.shrink();
                return EntranceAnimation(
                  index: (i + 2).clamp(0, 8),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Pressable(
                      onTap: () => setState(() => _current = s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: cardColorOf(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: hairlineOf(context)),
                          boxShadow: softShadowOf(context),
                        ),
                        child: Row(
                          children: [
                            _StoryCoverThumb(storyId: s.id, emoji: s.emoji),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: inkOf(context),
                                    ),
                                  ),
                                  if (ref.watch(parentVoiceProvider)[s.id] !=
                                      null) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      '${ref.watch(parentVoiceProvider)[s.id]!.emoji} ${ref.watch(parentVoiceProvider)[s.id]!.label(arabic: copy.isArabic)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: kidAccent,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (StoryMagazineCache.isReady(s.id))
                              Padding(
                                padding: const EdgeInsetsDirectional.only(end: 6),
                                child: Icon(AppIcons.book, color: kidAccent, size: 18),
                              ),
                            const Icon(
                              AppIcons.forward,
                              color: CupertinoColors.systemGrey2,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        if (stories.isEmpty && story == null && !_loading)
          SliverToBoxAdapter(
            child: EmptyState(
              emoji: '🌙',
              title: copy.noStoriesYet,
              message: copy.emptyStoriesHint,
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }
}

class _StoryCoverThumb extends StatelessWidget {
  const _StoryCoverThumb({required this.storyId, required this.emoji});

  final String storyId;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<File?>(
      future: StoryMagazineCache.coverFile(storyId),
      builder: (context, snap) {
        final file = snap.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 44,
            height: 44,
            child: file == null
                ? ColoredBox(
                    color: brandOf(context).withValues(alpha: 0.12),
                    child: Center(child: EmojiIcon(emoji, size: 24)),
                  )
                : Image.file(file, fit: BoxFit.cover, cacheWidth: 180),
          ),
        );
      },
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({
    required this.story,
    required this.copy,
    required this.accent,
    required this.reading,
    required this.status,
    required this.showRecovery,
    required this.hasGroq,
    required this.hasGemini,
    required this.dialect,
    required this.nightRead,
    required this.onToggleNight,
    required this.cached,
    required this.magazineReady,
    required this.parentVoice,
    required this.playingParentVoice,
    required this.onRead,
    required this.onPlayParentVoice,
    required this.onRecordParentVoice,
    required this.onMagazine,
    required this.onRecovery,
    required this.onDelete,
  });

  final BedtimeStory story;
  final AppCopy copy;
  final Color accent;
  final bool reading;
  final String status;
  final bool showRecovery;
  final bool hasGroq;
  final bool hasGemini;
  final StoryVoiceDialect dialect;
  final bool nightRead;
  final VoidCallback onToggleNight;
  final bool cached;
  final bool magazineReady;
  final ParentVoiceRecording? parentVoice;
  final bool playingParentVoice;
  final VoidCallback onRead;
  final VoidCallback onPlayParentVoice;
  final VoidCallback onRecordParentVoice;
  final VoidCallback onMagazine;
  final ValueChanged<String> onRecovery;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final preparing = copy.isVoicePreparingStatus(status);
    final bg = nightRead
        ? const [Color(0xFF2A1B4D), Color(0xFF4A2F7A), Color(0xFF1D3A5F)]
        : const [Color(0xFFFFF8EF), Color(0xFFF3E7D8), Color(0xFFE8D5C4)];
    final fg = nightRead ? Colors.white : inkOf(context);
    final muted = nightRead ? Colors.white70 : mutedInkOf(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: bg,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EmojiIcon(story.emoji, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  story.title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
              IconButton(
                onPressed: onToggleNight,
                tooltip: nightRead ? copy.dayMode : copy.nightMode,
                icon: Icon(
                  nightRead ? AppIcons.moon : Icons.wb_sunny_rounded,
                  color: muted,
                  size: 20,
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: Icon(
                  AppIcons.trash,
                  color: muted,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final p in story.paragraphs) ...[
            Text(
              p,
              style: TextStyle(
                color: fg,
                fontSize: 16,
                height: 1.65,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (story.moral.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (nightRead ? Colors.white : accent).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                copy.moralLabel(story.moral),
                style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (status.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              status,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: showRecovery
                    ? (nightRead ? const Color(0xFFFFC9D4) : dangerColor)
                    : muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (cached) ...[
            const SizedBox(height: 10),
            Text(
              copy.voiceCachedRead,
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 16),
          GlowButton(
            label: reading
                ? (preparing ? copy.cancelPrepare : copy.stopReading)
                : cached
                ? (dialect == StoryVoiceDialect.egyptian
                      ? copy.readEgyptianCache
                      : copy.readSaudiCache)
                : dialect == StoryVoiceDialect.egyptian
                ? copy.readEgyptian
                : copy.readSaudi,
            icon: reading ? AppIcons.pause : AppIcons.sound,
            colors: const [Color(0xFFFFB347)],
            foreground: const Color(0xFF3B2208),
            onTap: onRead,
          ),
          if (showRecovery) ...[
            const SizedBox(height: 12),
            _VoiceRecoveryBar(
              copy: copy,
              nightRead: nightRead,
              dialect: dialect,
              hasGroq: hasGroq,
              hasGemini: hasGemini,
              onAction: onRecovery,
            ),
          ],
          const SizedBox(height: 10),
          if (parentVoice != null)
            Row(
              children: [
                Expanded(
                  child: GlowButton(
                    label: playingParentVoice
                        ? copy.t('إيقاف الصوت', 'Pause voice')
                        : '${parentVoice!.emoji} ${copy.t('اسمعها', 'Play')} ${parentVoice!.label(arabic: copy.isArabic)} (${parentVoice!.formattedDuration})',
                    icon: playingParentVoice
                        ? AppIcons.pause
                        : Icons.play_arrow_rounded,
                    colors: const [Color(0xFF5A4AE3), Color(0xFF7B68EE)],
                    foreground: Colors.white,
                    onTap: onPlayParentVoice,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: onRecordParentVoice,
                  tooltip: copy.t('إعادة التسجيل', 'Re-record'),
                  icon: const Icon(Icons.mic_rounded),
                ),
              ],
            )
          else
            GlowButton(
              label: copy.t('سجّلي الحدوتة بصوتك 🎙️', 'Record in your voice 🎙️'),
              icon: Icons.mic_rounded,
              colors: const [Color(0xFF5A4AE3), Color(0xFF7B68EE)],
              foreground: Colors.white,
              onTap: onRecordParentVoice,
            ),
          const SizedBox(height: 10),
          GlowButton(
            label: magazineReady
                ? copy.openCartoonMagazine
                : copy.makeCartoonMagazine,
            icon: AppIcons.book,
            colors: gradientFor(accent),
            onTap: onMagazine,
          ),
        ],
      ),
    );
  }
}

class _VoiceRecoveryBar extends StatelessWidget {
  const _VoiceRecoveryBar({
    required this.copy,
    required this.nightRead,
    required this.dialect,
    required this.hasGroq,
    required this.hasGemini,
    required this.onAction,
  });

  final AppCopy copy;
  final bool nightRead;
  final StoryVoiceDialect dialect;
  final bool hasGroq;
  final bool hasGemini;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final chipBg = nightRead
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.06);
    final chipFg = nightRead ? Colors.white : inkOf(context);
    final chips = <(String, String)>[
      ('retry', copy.tryAgain),
      if (dialect == StoryVoiceDialect.egyptian && hasGroq)
        ('saudi', copy.saudiVoice),
      if (dialect == StoryVoiceDialect.saudi && hasGemini)
        ('egyptian', copy.egyptianVoice),
      ('system', copy.phoneVoiceChip),
      ('settings', copy.settingsTitle),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.pickVoiceAlternative,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: nightRead ? Colors.white60 : mutedInkOf(context),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final chip in chips)
              Pressable(
                onTap: () => onAction(chip.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: nightRead
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Text(
                    chip.$2,
                    style: TextStyle(
                      color: chipFg,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
