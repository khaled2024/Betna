import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../app/theme.dart';
import '../../../core/audio/voice_recorder.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_toast.dart';
import '../../../core/ui/fancy.dart';
import '../../settings/logic/app_language_provider.dart';
import '../data/story.dart';
import '../logic/parent_voice_store.dart';

/// Opens a sheet where Mom or Dad can record [story] in their own voice
/// while reading the text right on screen, saved offline for bedtime.
Future<void> openParentVoiceSheet(BuildContext context, BedtimeStory story) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ParentVoiceSheet(story: story),
  );
}

class _ParentVoiceSheet extends ConsumerStatefulWidget {
  const _ParentVoiceSheet({required this.story});

  final BedtimeStory story;

  @override
  ConsumerState<_ParentVoiceSheet> createState() => _ParentVoiceSheetState();
}

class _ParentVoiceSheetState extends ConsumerState<_ParentVoiceSheet>
    with SingleTickerProviderStateMixin {
  final _recorder = NativeVoiceRecorder();
  final _player = AudioPlayer();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  ParentVoiceRole _role = ParentVoiceRole.mom;
  bool _recording = false;
  bool _playing = false;
  int _elapsed = 0;
  Timer? _timer;
  String? _draftPath;
  int _draftDuration = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(parentVoiceProvider)[widget.story.id];
    if (existing != null) {
      _role = existing.role;
      if (File(existing.filePath).existsSync()) {
        _draftPath = existing.filePath;
        _draftDuration = existing.durationSeconds;
      }
    }
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      final done = state.processingState == ProcessingState.completed;
      if (done) {
        _player.seek(Duration.zero);
        _player.pause();
      }
      setState(() => _playing = state.playing && !done);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_recording) {
      _recorder.cancel();
    }
    _player.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    final copy = ref.read(appCopyProvider);
    if (_recording) {
      _timer?.cancel();
      _pulse.stop();
      HapticFeedback.mediumImpact();
      final savedPath = await _recorder.stop();
      if (!mounted) return;
      final exists =
          savedPath != null &&
          File(savedPath).existsSync() &&
          File(savedPath).lengthSync() > 0;
      setState(() {
        _recording = false;
        if (exists) {
          _draftPath = savedPath;
          _draftDuration = _elapsed < 1 ? 1 : _elapsed;
          _error = null;
        } else {
          _error = copy.t(
            'التسجيل فاضي، جربي تسجّلي تاني بصوت واضح',
            'Recording was empty, please try recording again',
          );
        }
      });
      return;
    }

    await _player.stop();
    setState(() {
      _error = null;
      _playing = false;
    });
    try {
      final path = await ref
          .read(parentVoiceProvider.notifier)
          .pathForStory(widget.story.id);
      final started = await _recorder.start(path);
      if (!mounted) return;
      if (!started) {
        setState(() {
          _error = copy.t(
            'محتاجين إذن الميكروفون عشان نسجّل صوتك',
            'Microphone permission is needed to record your voice',
          );
        });
        return;
      }
      HapticFeedback.mediumImpact();
      _elapsed = 0;
      _pulse.repeat(reverse: true);
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _elapsed++);
      });
      setState(() => _recording = true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = copy.t(
          'معرفناش نبدأ التسجيل على الجهاز ده',
          'Could not start recording on this device',
        );
      });
    }
  }

  Future<void> _togglePreview() async {
    final path = _draftPath;
    if (path == null || !File(path).existsSync()) return;
    if (_playing) {
      await _player.pause();
      return;
    }
    try {
      await _player.setVolume(1.0);
      await _player.setFilePath(path);
      unawaited(_player.play());
    } catch (e) {
      if (!mounted) return;
      final copy = ref.read(appCopyProvider);
      setState(() {
        _error = copy.t(
          'معرفناش نشغّل التسجيل: $e',
          'Could not play recording: $e',
        );
      });
    }
  }

  Future<void> _save() async {
    final path = _draftPath;
    if (path == null) return;
    await _player.stop();
    await ref
        .read(parentVoiceProvider.notifier)
        .saveRecording(
          ParentVoiceRecording(
            storyId: widget.story.id,
            filePath: path,
            role: _role,
            durationSeconds: _draftDuration.clamp(1, 36000),
            recordedAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final copy = ref.read(appCopyProvider);
    showAppToast(
      context,
      copy.t(
        'تم حفظ الحدوتة بصوتك أوفلاين 💛',
        'Saved in your voice for offline bedtime 💛',
      ),
      icon: AppIcons.sparkle,
      celebrate: true,
    );
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    await _player.stop();
    await ref
        .read(parentVoiceProvider.notifier)
        .deleteRecording(widget.story.id);
    if (!mounted) return;
    setState(() {
      _draftPath = null;
      _draftDuration = 0;
      _elapsed = 0;
    });
  }

  String _fmt(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final existing = ref.watch(parentVoiceProvider)[widget.story.id];
    final hasDraft = _draftPath != null && File(_draftPath!).existsSync();
    final bg = Theme.of(context).colorScheme.surface;
    final ink = inkOf(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.86,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: ink.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
            child: Row(
              children: [
                Text(widget.story.emoji, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.t('سجّلي الحدوتة بصوتك', 'Record in your voice'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      Text(
                        widget.story.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: ink.withValues(alpha: 0.62),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),

          // Mom / Dad selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: _RoleChip(
                    emoji: '💛',
                    label: copy.t('بصوت ماما', 'Mom’s voice'),
                    selected: _role == ParentVoiceRole.mom,
                    onTap: _recording
                        ? null
                        : () => setState(() => _role = ParentVoiceRole.mom),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _RoleChip(
                    emoji: '💙',
                    label: copy.t('بصوت بابا', 'Dad’s voice'),
                    selected: _role == ParentVoiceRole.dad,
                    onTap: _recording
                        ? null
                        : () => setState(() => _role = ParentVoiceRole.dad),
                  ),
                ),
              ],
            ),
          ),

          // Teleprompter story reader
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: pageBgOf(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ink.withValues(alpha: 0.08)),
              ),
              child: ListView(
                children: [
                  Text(
                    copy.t(
                      'اقري النص براحتك أثناء التسجيل:',
                      'Read along calmly while recording:',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ink.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final p in widget.story.paragraphs) ...[
                    Text(
                      p,
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.75,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (widget.story.moral.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3CD),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '✨ ${widget.story.moral}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5A4200),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFD63B5C),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),

          // Controls
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasDraft && !_recording)
                      IconButton.filledTonal(
                        onPressed: _togglePreview,
                        icon: Icon(
                          _playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        tooltip: copy.t('اسمع التسجيل', 'Preview'),
                      ),
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: _toggleRecord,
                      child: AnimatedBuilder(
                        animation: _pulse,
                        builder: (context, child) {
                          final scale = _recording
                              ? 1.0 + _pulse.value * 0.08
                              : 1.0;
                          return Transform.scale(scale: scale, child: child);
                        },
                        child: Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _recording
                                ? const Color(0xFFE03E52)
                                : const Color(0xFF5A4AE3),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (_recording
                                            ? const Color(0xFFE03E52)
                                            : const Color(0xFF5A4AE3))
                                        .withValues(alpha: 0.35),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Icon(
                            _recording
                                ? Icons.stop_rounded
                                : Icons.mic_rounded,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    if ((existing != null || hasDraft) && !_recording)
                      IconButton.filledTonal(
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        tooltip: copy.t('امسح التسجيل', 'Delete'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _recording
                      ? '${copy.t('جاري التسجيل...', 'Recording...')} ${_fmt(_elapsed)}'
                      : hasDraft
                          ? '${copy.t('جاهز للحفظ', 'Ready to save')} (${_fmt(_draftDuration)})'
                          : copy.t(
                              'اضغطي على الميكروفون وابدئي تحكي الحدوتة',
                              'Tap the mic and start telling the story',
                            ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _recording
                        ? const Color(0xFFE03E52)
                        : ink.withValues(alpha: 0.65),
                  ),
                ),
                if (hasDraft && !_recording) ...[
                  const SizedBox(height: 12),
                  GlowButton(
                    label: ar ? 'احفظ الصوت لوقت النوم 🌙' : 'Save for bedtime 🌙',
                    height: 54,
                    colors: const [Color(0xFF5A4AE3), Color(0xFF8B6EF3)],
                    foreground: Colors.white,
                    onTap: _save,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = inkOf(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF5A4AE3).withValues(alpha: 0.14)
              : pageBgOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? const Color(0xFF5A4AE3)
                : ink.withValues(alpha: 0.1),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: selected ? const Color(0xFF5A4AE3) : ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
