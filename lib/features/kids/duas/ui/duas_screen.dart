import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/voice_recorder.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/app_popups.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/motion.dart';
import '../../../../core/audio/speak.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../games/ui/soft_game_route.dart';
import '../../pet/data/pet_models.dart';
import '../../pet/logic/pet_provider.dart';
import '../../ui/pin_dialog.dart';
import '../data/dua_models.dart';
import '../logic/dua_provider.dart';

Route<void> duasScreenRoute() =>
    softGameRoute(builder: (_) => const DuasScreen());

const _ink = Color(0xFF243047);
const _muted = Color(0xFF6B6475);

class DuasScreen extends ConsumerStatefulWidget {
  const DuasScreen({super.key});

  @override
  ConsumerState<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends ConsumerState<DuasScreen> {
  final _speaker = ArabicSpeaker();
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;
  String? _playingId;
  DuaCategory? _filter;

  @override
  void initState() {
    super.initState();
    _playerSub = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed) {
        _player.stop();
        setState(() => _playingId = null);
      }
    });
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _player.dispose();
    _speaker.dispose();
    super.dispose();
  }

  Future<void> _stopAll() async {
    await _speaker.stop();
    try {
      await _player.stop();
    } catch (_) {}
    if (mounted && _playingId != null) {
      setState(() => _playingId = null);
    }
  }

  Future<void> _playDua(DailyDua dua) async {
    HapticFeedback.selectionClick();
    if (_playingId == dua.id) {
      await _stopAll();
      return;
    }
    await _stopAll();
    setState(() => _playingId = dua.id);

    // 1. Parent's own recorded voice if available.
    final voice = ref.read(duaVoicesProvider)[dua.id];
    if (voice != null && File(voice.filePath).existsSync()) {
      try {
        await _player.setFilePath(voice.filePath);
        await _player.play();
        return;
      } catch (_) {}
    }

    // 2. Bundled realistic Arabic audio asset shipped inside the app.
    try {
      await _player.setAsset('assets/audio/duas/${dua.id}.m4a');
      await _player.play();
      return;
    } catch (_) {}

    // 3. Fallback to device offline TTS.
    final ok = await _speaker.speakOfflineFusha(dua.arabicText);
    if (!mounted) return;
    if (_playingId == dua.id) {
      setState(() => _playingId = null);
    }
    if (!ok) {
      final copy = ref.read(appCopyProvider);
      showAppToast(
        context,
        copy.t('مش قادر أنطق الدعاء دلوقتي', 'Could not play voice right now'),
        icon: Icons.volume_off_rounded,
      );
    }
  }

  Future<void> _markSaid(DailyDua dua) async {
    final copy = ref.read(appCopyProvider);
    final pet = ref.read(petProvider);
    final newlyDone = await ref
        .read(duaProgressProvider.notifier)
        .markSaid(dua, arabic: copy.isArabic);
    if (!mounted) return;
    if (newlyDone) {
      HapticFeedback.heavyImpact();
      showAppToast(
        context,
        copy.t(
          'شطور! كسبت +1 ${pet.species.treatEmoji()} لـ ${pet.displayName(arabic: true)} 🤲',
          'Great job! +1 ${pet.species.treatEmoji()} for ${pet.displayName(arabic: false)} 🤲',
        ),
        icon: AppIcons.sparkle,
        celebrate: true,
      );
    } else {
      HapticFeedback.lightImpact();
      showAppToast(
        context,
        copy.t('قلته النهاردة بالفعل! بارك الله فيك 💛', 'Already said today! 💛'),
      );
    }
  }

  Future<void> _recordVoice(DailyDua dua) async {
    await _stopAll();
    if (!mounted) return;
    if (!await requestParentPin(context, ref) || !mounted) return;
    await showAppBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _DuaVoiceSheet(dua: dua),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final doneIds = ref.watch(duaProgressProvider);
    final voices = ref.watch(duaVoicesProvider);
    final pet = ref.watch(petProvider);
    final total = dailyDuas.length;
    final done = doneIds.length.clamp(0, total);
    final visible = _filter == null
        ? dailyDuas
        : [for (final d in dailyDuas) if (d.category == _filter) d];

    final dark = isDarkOf(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [
                    Color(0xFF101C18),
                    Color(0xFF121A1C),
                    Color(0xFF12101A),
                  ]
                : const [
                    Color(0xFFF3FBF7),
                    Color(0xFFE7F5EE),
                    Color(0xFFF9FCFA),
                  ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    Pressable(
                      onTap: () => Navigator.maybePop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: dark ? const Color(0xFF231E2E) : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: dark
                                  ? const Color(0x40000000)
                                  : const Color(0x14243047),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: dark
                              ? const Color(0xFF4CD396)
                              : const Color(0xFF1F7A54),
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.t('أذكار وأدعية يومية 🤲', 'Daily Duas 🤲'),
                            style: TextStyle(
                              color: inkOf(context),
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            copy.t(
                              'اسمع وردد عشان تاخد ${pet.species.treatEmoji()} لصاحبك',
                              'Listen & repeat to earn ${pet.species.treatEmoji()} for your pet',
                            ),
                            style: TextStyle(
                              color: mutedInkOf(context),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Daily progress banner
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1F7A54), Color(0xFF2FA86E)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x281F7A54),
                        blurRadius: 16,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text('🌟', style: TextStyle(fontSize: 24)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              done >= total
                                  ? copy.t(
                                      'ما شاء الله! خلصت كل أدعية النهاردة 🎉',
                                      'MashaAllah! All duas done today 🎉',
                                    )
                                  : copy.t(
                                      'أدعية النهاردة: $done من $total',
                                      'Today’s duas: $done of $total',
                                    ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '+1 ${pet.species.treatEmoji()}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : done / total,
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.25),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFFFFE59E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Category filter chips
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _FilterPill(
                      label: copy.t('الكل ($total)', 'All ($total)'),
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    for (final cat in DuaCategory.values) ...[
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: '${cat.emoji} ${cat.label(arabic: ar)}',
                        selected: _filter == cat,
                        onTap: () => setState(() => _filter = cat),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Dua cards list
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    MediaQuery.paddingOf(context).bottom + 24,
                  ),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final dua = visible[index];
                    final voice = voices[dua.id];
                    final hasVoice =
                        voice != null && File(voice.filePath).existsSync();
                    return EntranceAnimation(
                      index: index > 6 ? 6 : index,
                      child: _DuaCard(
                        dua: dua,
                        arabic: ar,
                        done: doneIds.contains(dua.id),
                        playing: _playingId == dua.id,
                        voice: hasVoice ? voice : null,
                        treatEmoji: pet.species.treatEmoji(),
                        onPlay: () => _playDua(dua),
                        onMarkSaid: () => _markSaid(dua),
                        onRecord: () => _recordVoice(dua),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DuaCard extends StatelessWidget {
  const _DuaCard({
    required this.dua,
    required this.arabic,
    required this.done,
    required this.playing,
    required this.voice,
    required this.treatEmoji,
    required this.onPlay,
    required this.onMarkSaid,
    required this.onRecord,
  });

  final DailyDua dua;
  final bool arabic;
  final bool done;
  final bool playing;
  final DuaVoiceRecording? voice;
  final String treatEmoji;
  final VoidCallback onPlay;
  final VoidCallback onMarkSaid;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final dark = isDarkOf(context);
    final washBg = dark
        ? Color.lerp(const Color(0xFF262036), dua.accent, 0.22)!
        : dua.wash;
    final accentTint = dark
        ? Color.lerp(dua.accent, Colors.white, 0.38)!
        : dua.accent;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: done
              ? const Color(0xFF2FA86E).withValues(alpha: 0.55)
              : dua.accent.withValues(alpha: dark ? 0.3 : 0.16),
          width: done ? 2 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: dark ? const Color(0x40000000) : const Color(0x12243047),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: washBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(dua.emoji, style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      arabic ? dua.titleAr : dua.titleEn,
                      style: TextStyle(
                        color: inkOf(context),
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (voice != null)
                      Text(
                        '${voice!.emoji} ${voice!.label(arabic: arabic)}',
                        style: TextStyle(
                          color: accentTint,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              ),
              Tooltip(
                message: copy.t('سجّل بصوت ماما أو بابا', 'Record Mom/Dad voice'),
                child: Pressable(
                  onTap: onRecord,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: voice != null
                          ? washBg
                          : (dark
                                ? const Color(0xFF2B253A)
                                : const Color(0xFFF3F4F6)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.mic_rounded,
                      size: 19,
                      color: voice != null ? accentTint : mutedInkOf(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: washBg.withValues(alpha: dark ? 0.9 : 0.55),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                dua.arabicText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: inkOf(context),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            arabic ? dua.meaningAr : dua.meaningEn,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedInkOf(context),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Pressable(
                  onTap: onPlay,
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: playing ? dua.accent : washBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          playing
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                          size: 20,
                          color: playing ? Colors.white : accentTint,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          playing
                              ? copy.t('وقف', 'Stop')
                              : copy.t('اسمع', 'Listen'),
                          style: TextStyle(
                            color: playing ? Colors.white : accentTint,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Pressable(
                  onTap: onMarkSaid,
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: done
                            ? const [Color(0xFF1F7A54), Color(0xFF2FA86E)]
                            : [dua.accent, dua.accent.withValues(alpha: 0.8)],
                      ),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          done ? Icons.check_circle_rounded : Icons.favorite_rounded,
                          size: 19,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          done
                              ? copy.t('قلتها النهاردة ✓', 'Said today ✓')
                              : copy.t('قلتها! (+1 $treatEmoji)',
                                  'I said it! (+1 $treatEmoji)'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DuaVoiceSheet extends ConsumerStatefulWidget {
  const _DuaVoiceSheet({required this.dua});

  final DailyDua dua;

  @override
  ConsumerState<_DuaVoiceSheet> createState() => _DuaVoiceSheetState();
}

class _DuaVoiceSheetState extends ConsumerState<_DuaVoiceSheet> {
  final _recorder = NativeVoiceRecorder();
  final _player = AudioPlayer();
  DuaVoiceRole _role = DuaVoiceRole.mom;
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
    final existing = ref.read(duaVoicesProvider)[widget.dua.id];
    if (existing != null && File(existing.filePath).existsSync()) {
      _role = existing.role;
      _draftPath = existing.filePath;
      _draftDuration = existing.durationSeconds;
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
    if (_recording) _recorder.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    final copy = ref.read(appCopyProvider);
    if (_recording) {
      _timer?.cancel();
      HapticFeedback.mediumImpact();
      final saved = await _recorder.stop();
      if (!mounted) return;
      final ok =
          saved != null && File(saved).existsSync() && File(saved).lengthSync() > 0;
      setState(() {
        _recording = false;
        if (ok) {
          _draftPath = saved;
          _draftDuration = _elapsed < 1 ? 1 : _elapsed;
          _error = null;
        } else {
          _error = copy.t('التسجيل فاضي، جرب تاني', 'Recording was empty');
        }
      });
      return;
    }

    await _player.stop();
    final path =
        await ref.read(duaVoicesProvider.notifier).pathForDua(widget.dua.id);
    final started = await _recorder.start(path);
    if (!mounted) return;
    if (!started) {
      setState(() {
        _error = copy.t(
          'محتاجين إذن المايك عشان نسجل الصوت',
          'Microphone permission is needed to record',
        );
      });
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _recording = true;
      _elapsed = 0;
      _error = null;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed++);
    });
  }

  Future<void> _togglePreview() async {
    if (_draftPath == null || !File(_draftPath!).existsSync()) return;
    if (_playing) {
      await _player.pause();
      return;
    }
    await _player.setFilePath(_draftPath!);
    await _player.play();
  }

  Future<void> _save() async {
    if (_draftPath == null) return;
    await ref.read(duaVoicesProvider.notifier).saveRecording(
          DuaVoiceRecording(
            duaId: widget.dua.id,
            filePath: _draftPath!,
            role: _role,
            durationSeconds: _draftDuration,
          ),
        );
    if (!mounted) return;
    Navigator.pop(context);
    final copy = ref.read(appCopyProvider);
    showAppToast(
      context,
      copy.t('اتحفظ الدعاء بصوتك 💛', 'Saved in your voice 💛'),
      icon: Icons.check_circle_rounded,
    );
  }

  Future<void> _delete() async {
    await _player.stop();
    await ref.read(duaVoicesProvider.notifier).deleteRecording(widget.dua.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final existing = ref.watch(duaVoicesProvider)[widget.dua.id];
    final dark = isDarkOf(context);
    final washBg = dark
        ? Color.lerp(const Color(0xFF262036), widget.dua.accent, 0.22)!
        : widget.dua.wash;
    final accentTint = dark
        ? Color.lerp(widget.dua.accent, Colors.white, 0.38)!
        : widget.dua.accent;
    return Container(
      margin: const EdgeInsets.all(12),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      decoration: sheetCardDecorationOf(context, floating: true),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSheetDragHandle(),
          const SizedBox(height: 14),
          Text(
            copy.t('سجّل الدعاء بصوتك 🎙️', 'Record in your voice 🎙️'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: inkOf(context),
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          // Role picker: Mom / Dad
          Row(
            children: [
              for (final role in DuaVoiceRole.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Pressable(
                      onTap: () => setState(() => _role = role),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _role == role
                              ? washBg
                              : (dark
                                    ? const Color(0xFF2B253A)
                                    : const Color(0xFFF3F4F6)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _role == role
                                ? widget.dua.accent
                                : Colors.transparent,
                            width: 1.8,
                          ),
                        ),
                        child: Text(
                          role == DuaVoiceRole.mom
                              ? copy.t('💛 ماما', '💛 Mom')
                              : copy.t('💙 بابا', '💙 Dad'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _role == role ? accentTint : inkOf(context),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: washBg.withValues(alpha: dark ? 0.9 : 0.55),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                widget.dua.arabicText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: inkOf(context),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.5,
                ),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFDC2626),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Center(
            child: Pressable(
              onTap: _toggleRecord,
              child: Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _recording
                      ? const Color(0xFFE5484D)
                      : widget.dua.accent,
                  boxShadow: [
                    BoxShadow(
                      color: (_recording
                              ? const Color(0xFFE5484D)
                              : widget.dua.accent)
                          .withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  _recording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _recording
                ? copy.t('بيسجّل... $_elapsed ث (دوس عشان توقف)',
                    'Recording... ${_elapsed}s (tap to stop)')
                : _draftPath != null
                ? copy.t('جاهز ($_draftDuration ث)', 'Ready (${_draftDuration}s)')
                : copy.t('دوس على المايك واقرأ الدعاء', 'Tap mic and read the dua'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedInkOf(context),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (_draftPath != null && !_recording)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _togglePreview,
                    icon: Icon(
                      _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    label: Text(copy.t('اسمع', 'Play')),
                  ),
                ),
              if (_draftPath != null && !_recording) const SizedBox(width: 8),
              if (existing != null && !_recording)
                IconButton(
                  onPressed: _delete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFE5484D),
                  ),
                ),
              if (_draftPath != null && !_recording)
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(copy.t('حفظ', 'Save')),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1F7A54) : cardColorOf(context),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? const Color(0xFF1F7A54)
                : const Color(0xFF1F7A54)
                    .withValues(alpha: isDarkOf(context) ? 0.35 : 0.18),
          ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x241F7A54),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : inkOf(context),
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
