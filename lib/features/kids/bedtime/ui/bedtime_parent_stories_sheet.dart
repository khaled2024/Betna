import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/ui/app_popups.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../../stories/data/story.dart';
import '../../../stories/logic/parent_voice_store.dart';
import '../../../stories/logic/stories_provider.dart';

const _nightBg = Color(0xFF1E2548);
const _nightCard = Color(0xFF2B3460);
const _cream = Color(0xFFF6F1E7);
const _moon = Color(0xFFFFE8A3);

/// Calm starry offline player for bedtime stories recorded by Mom or Dad.
Future<void> openBedtimeParentStories(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => const _BedtimeParentStoriesSheet(),
  );
}

class _BedtimeParentStoriesSheet extends ConsumerStatefulWidget {
  const _BedtimeParentStoriesSheet();

  @override
  ConsumerState<_BedtimeParentStoriesSheet> createState() =>
      _BedtimeParentStoriesSheetState();
}

class _BedtimeParentStoriesSheetState
    extends ConsumerState<_BedtimeParentStoriesSheet> {
  final _player = AudioPlayer();
  String? _playingId;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      final done = state.processingState == ProcessingState.completed;
      if (done) {
        _player.seek(Duration.zero);
        _player.pause();
      }
      setState(() => _isPlaying = state.playing && !done);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle(BedtimeStory story, ParentVoiceRecording rec) async {
    HapticFeedback.selectionClick();
    if (_playingId == story.id && _isPlaying) {
      await _player.pause();
      return;
    }
    if (!File(rec.filePath).existsSync()) return;
    try {
      if (_playingId != story.id) {
        await _player.setVolume(1.0);
        await _player.setFilePath(rec.filePath);
        setState(() => _playingId = story.id);
      }
      unawaited(_player.play());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final stories = ref.watch(storiesProvider);
    final voices = ref.watch(parentVoiceProvider);

    final recorded = <(BedtimeStory, ParentVoiceRecording)>[
      for (final s in stories)
        if (voices[s.id] != null && File(voices[s.id]!.filePath).existsSync())
          (s, voices[s.id]!),
    ];

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: _nightBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: _cream.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 16, 10),
            child: Row(
              children: [
                const Text('🎙️', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.t('حواديت بصوت ماما وبابا', 'Mom & Dad’s stories'),
                        style: const TextStyle(
                          color: _cream,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        copy.t(
                          'تشتغل أوفلاين حتى من غير نت 🌙',
                          'Plays offline anytime 🌙',
                        ),
                        style: TextStyle(
                          color: _cream.withValues(alpha: 0.7),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: _cream),
                ),
              ],
            ),
          ),
          Expanded(
            child: recorded.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🌙', style: TextStyle(fontSize: 54)),
                          const SizedBox(height: 14),
                          Text(
                            copy.t(
                              'لسه مفيش حواديت مسجّلة بصوت ماما أو بابا',
                              'No parent voice stories recorded yet',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _cream,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            copy.t(
                              'من شاشة الحواديت في ركن ماما، اضغطي «سجّلي بصوتك» على أي حدوتة عشان تسمعها هنا قبل النوم.',
                              'From the Stories screen, tap "Record in your voice" on any story to play it here at bedtime.',
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _cream.withValues(alpha: 0.72),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: recorded.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final (story, rec) = recorded[i];
                      final active = _playingId == story.id && _isPlaying;
                      return GestureDetector(
                        onTap: () => _toggle(story, rec),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFF3E4B8A)
                                : _nightCard,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: active
                                  ? _moon
                                  : _cream.withValues(alpha: 0.1),
                              width: active ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                story.emoji,
                                style: const TextStyle(fontSize: 34),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      story.title,
                                      style: const TextStyle(
                                        color: _cream,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${rec.emoji} ${rec.label(arabic: ar)} • ${rec.formattedDuration}',
                                      style: TextStyle(
                                        color: _moon.withValues(alpha: 0.9),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: active ? _moon : _cream.withValues(alpha: 0.14),
                                ),
                                child: Icon(
                                  active
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: active ? _nightBg : _cream,
                                  size: 28,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
