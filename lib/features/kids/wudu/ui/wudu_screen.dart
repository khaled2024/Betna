import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/speak.dart';
import '../../../../core/audio/voice_recorder.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/app_popups.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../duas/data/dua_models.dart';
import '../../games/ui/soft_game_route.dart';
import '../../pet/data/pet_models.dart';
import '../../pet/logic/pet_provider.dart';
import '../../ui/pin_dialog.dart';
import '../data/wudu_step.dart';
import '../logic/wudu_provider.dart';
import 'wudu_illustration.dart';

Route<void> wuduScreenRoute() =>
    softGameRoute(builder: (_) => const WuduScreen());

const _ink = Color(0xFF1E293B);
const _muted = Color(0xFF64748B);

class WuduScreen extends ConsumerStatefulWidget {
  const WuduScreen({super.key});

  @override
  ConsumerState<WuduScreen> createState() => _WuduScreenState();
}

class _WuduScreenState extends ConsumerState<WuduScreen> {
  final _speaker = ArabicSpeaker();
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;
  var _index = 0;
  var _tapsOnStep = 0;
  var _soundOn = true;
  var _speaking = false;
  var _finished = false;
  var _firstToday = false;

  WuduStep get _step => wuduSteps[_index];

  @override
  void initState() {
    super.initState();
    _playerSub = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed) {
        _player.stop();
        setState(() => _speaking = false);
      }
    });
    // Auto-play step 1 from bundled Egyptian audio (or Mom/Dad's recording).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _soundOn) _speakStep(_step);
    });
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _player.dispose();
    _speaker.dispose();
    super.dispose();
  }

  Future<void> _stopAudio() async {
    await _speaker.stop();
    try {
      await _player.stop();
    } catch (_) {}
    if (mounted && _speaking) setState(() => _speaking = false);
  }

  Future<void> _toggleSound() async {
    HapticFeedback.selectionClick();
    final next = !_soundOn;
    setState(() => _soundOn = next);
    if (!next) {
      await _stopAudio();
    } else if (!_finished) {
      await _speakStep(_step);
    }
  }

  Future<void> _speakCurrent() async {
    HapticFeedback.selectionClick();
    if (_speaking) {
      await _stopAudio();
      return;
    }
    if (!_soundOn) setState(() => _soundOn = true);
    await _speakStep(_step);
  }

  Future<void> _speakStep(WuduStep step) async {
    if (!mounted) return;
    await _stopAudio();
    if (!mounted) return;
    setState(() => _speaking = true);

    // 1. Parent's own recorded voice if available.
    final voice = ref.read(wuduVoicesProvider)[step.id];
    if (voice != null && File(voice.filePath).existsSync()) {
      try {
        await _player.setFilePath(voice.filePath);
        await _player.play();
        return;
      } catch (_) {}
    }

    // 2. Bundled realistic Arabic audio asset shipped inside the app.
    try {
      await _player.setAsset('assets/audio/wudu/${step.id}.m4a');
      await _player.play();
      return;
    } catch (_) {}

    // 3. Fallback to device offline TTS.
    await _speaker.speakOfflineFusha(step.spokenAr);
    if (mounted && _step.id == step.id) {
      setState(() => _speaking = false);
    }
  }

  Future<void> _recordVoice() async {
    await _stopAudio();
    if (!mounted) return;
    if (!await requestParentPin(context, ref) || !mounted) return;
    await showAppBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _WuduVoiceSheet(step: _step),
    );
  }

  Future<void> _tapDrop() async {
    if (_finished) return;
    HapticFeedback.mediumImpact();
    final nextTaps = _tapsOnStep + 1;
    if (nextTaps < _step.repeats) {
      setState(() => _tapsOnStep = nextTaps);
      return;
    }
    await _advance();
  }

  Future<void> _advance() async {
    await _stopAudio();
    if (!mounted) return;
    if (_index < wuduSteps.length - 1) {
      HapticFeedback.selectionClick();
      setState(() {
        _index++;
        _tapsOnStep = 0;
        _speaking = false;
      });
      if (_soundOn) _speakStep(_step);
      return;
    }
    // Completed all 10 steps!
    HapticFeedback.heavyImpact();
    final copy = ref.read(appCopyProvider);
    final first = await ref
        .read(wuduProgressProvider.notifier)
        .completeWudu(arabic: copy.isArabic);
    if (!mounted) return;
    setState(() {
      _finished = true;
      _firstToday = first;
      _speaking = false;
    });
    final pet = ref.read(petProvider);
    showAppToast(
      context,
      first
          ? copy.t(
              'ما شاء الله! كسبت ⭐ نجمة و ${pet.species.treatEmoji()} لصاحبك 🕌',
              'MashaAllah! Earned ⭐ star & ${pet.species.treatEmoji()} 🕌',
            )
          : copy.t(
              'وضوء جميل! +1 ${pet.species.treatEmoji()} لصاحبك 💧',
              'Great Wudu! +1 ${pet.species.treatEmoji()} for your pet 💧',
            ),
      icon: AppIcons.sparkle,
      celebrate: true,
    );
  }

  void _backStep() {
    if (_index == 0) return;
    _stopAudio();
    HapticFeedback.selectionClick();
    setState(() {
      _index--;
      _tapsOnStep = 0;
      _speaking = false;
    });
    if (_soundOn) _speakStep(_step);
  }

  void _restart() {
    _stopAudio();
    HapticFeedback.selectionClick();
    setState(() {
      _index = 0;
      _tapsOnStep = 0;
      _finished = false;
      _speaking = false;
    });
    if (_soundOn) _speakStep(_step);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final pet = ref.watch(petProvider);
    final dark = isDarkOf(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [
                    Color(0xFF101924),
                    Color(0xFF141826),
                    Color(0xFF121D1B),
                  ]
                : const [
                    Color(0xFFE0F4FF),
                    Color(0xFFF0FAFF),
                    Color(0xFFF5FBF7),
                  ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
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
                                  : const Color(0x160284C7),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: dark
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF0284C7),
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        copy.t('تعلّم الوضوء 💧', 'Learn Wudu 💧'),
                        style: TextStyle(
                          color: inkOf(context),
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (!_finished) ...[
                      Pressable(
                        onTap: _toggleSound,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _soundOn
                                ? _step.accent
                                : cardColorOf(context),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _step.accent.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Icon(
                            _soundOn
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            color: _soundOn
                                ? Colors.white
                                : mutedInkOf(context),
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cardColorOf(context),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: _step.accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          '${_step.number} / ${wuduSteps.length}',
                          style: TextStyle(
                            color: dark
                                ? Color.lerp(_step.accent, Colors.white, 0.35)
                                : _step.accent,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // 10-step progress bar
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                child: Row(
                  children: [
                    for (var i = 0; i < wuduSteps.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 7,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: _finished || i < _index
                                ? const Color(0xFF2FA86E)
                                : i == _index
                                ? _step.accent
                                : (dark
                                      ? Colors.white.withValues(alpha: 0.14)
                                      : Colors.white.withValues(alpha: 0.75)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              Expanded(
                child: _finished
                    ? _WuduCelebration(
                        firstToday: _firstToday,
                        treatEmoji: pet.species.treatEmoji(),
                        petName: pet.displayName(arabic: ar),
                        onAgain: _restart,
                        onDone: () => Navigator.maybePop(context),
                      )
                    : _StepBody(
                        step: _step,
                        arabic: ar,
                        taps: _tapsOnStep,
                        speaking: _speaking,
                        voice: () {
                          final v = ref.watch(wuduVoicesProvider)[_step.id];
                          return v != null && File(v.filePath).existsSync()
                              ? v
                              : null;
                        }(),
                        canGoBack: _index > 0,
                        isLast: _index == wuduSteps.length - 1,
                        onSpeak: _speakCurrent,
                        onRecord: _recordVoice,
                        onTapDrop: _tapDrop,
                        onBack: _backStep,
                        onSkipStep: _advance,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepBody extends StatelessWidget {
  const _StepBody({
    required this.step,
    required this.arabic,
    required this.taps,
    required this.speaking,
    required this.voice,
    required this.canGoBack,
    required this.isLast,
    required this.onSpeak,
    required this.onRecord,
    required this.onTapDrop,
    required this.onBack,
    required this.onSkipStep,
  });

  final WuduStep step;
  final bool arabic;
  final int taps;
  final bool speaking;
  final DuaVoiceRecording? voice;
  final bool canGoBack;
  final bool isLast;
  final VoidCallback onSpeak;
  final VoidCallback onRecord;
  final VoidCallback onTapDrop;
  final VoidCallback onBack;
  final VoidCallback onSkipStep;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final dark = isDarkOf(context);
    final accentTint = dark
        ? Color.lerp(step.accent, Colors.white, 0.38)!
        : step.accent;
    final washBg = dark
        ? Color.lerp(const Color(0xFF262036), step.accent, 0.22)!
        : step.wash;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Main 3D Step Card
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: Container(
              key: ValueKey(step.id),
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
              decoration: BoxDecoration(
                color: cardColorOf(context),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: step.accent.withValues(alpha: dark ? 0.38 : 0.22),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: dark
                        ? const Color(0x55000000)
                        : step.accent.withValues(alpha: 0.14),
                    blurRadius: 0,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: dark
                        ? const Color(0x44000000)
                        : const Color(0x180284C7),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Step badge + Listen button
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: washBg,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          step.repeats > 1
                              ? copy.t('${step.repeats} مرات 💧', '${step.repeats} times 💧')
                              : copy.t('مرة واحدة ✨', 'Once ✨'),
                          style: TextStyle(
                            color: accentTint,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Tooltip(
                        message: copy.t('سجّل بصوت ماما أو بابا', 'Record Mom/Dad voice'),
                        child: Pressable(
                          onTap: onRecord,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: voice != null
                                  ? washBg
                                  : (dark
                                        ? const Color(0xFF2B253A)
                                        : const Color(0xFFF1F5F9)),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.mic_rounded,
                              size: 18,
                              color: voice != null
                                  ? accentTint
                                  : mutedInkOf(context),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Pressable(
                        onTap: onSpeak,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: speaking ? step.accent : washBg,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                speaking
                                    ? Icons.stop_rounded
                                    : Icons.volume_up_rounded,
                                size: 18,
                                color: speaking ? Colors.white : accentTint,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                speaking
                                    ? copy.t('وقف', 'Stop')
                                    : voice != null
                                    ? '${voice!.emoji} ${voice!.label(arabic: arabic)}'
                                    : copy.t('اسمع', 'Listen'),
                                style: TextStyle(
                                  color: speaking ? Colors.white : accentTint,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Custom animated illustration
                  SizedBox(
                    height: 185,
                    child: WuduIllustration(step: step, splashTrigger: taps),
                  ),
                  const SizedBox(height: 12),

                  // Step Title
                  Text(
                    arabic ? step.titleAr : step.titleEn,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: inkOf(context),
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Instruction text
                  Text(
                    arabic ? step.instructionAr : step.instructionEn,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: mutedInkOf(context),
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),

                  // Optional Dua box
                  if (step.duaAr != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: washBg.withValues(alpha: dark ? 0.9 : 0.7),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          step.duaAr!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: accentTint,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ),
                  ],

                  // Interactive 3x water-drop counter
                  if (step.repeats > 1) ...[
                    const SizedBox(height: 18),
                    Text(
                      copy.t(
                        'دوس على نقطة المية مع كل مرة ($taps من ${step.repeats})',
                        'Tap a water drop each time ($taps of ${step.repeats})',
                      ),
                      style: TextStyle(
                        color: mutedInkOf(context),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < step.repeats; i++) ...[
                          if (i > 0) const SizedBox(width: 14),
                          Pressable(
                            onTap: i == taps ? onTapDrop : null,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: i < taps
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFF1F7A54),
                                          Color(0xFF2FA86E),
                                        ],
                                      )
                                    : i == taps
                                    ? LinearGradient(
                                        colors: [
                                          step.accent,
                                          step.accent.withValues(alpha: 0.75),
                                        ],
                                      )
                                    : null,
                                color: i > taps ? washBg : null,
                                boxShadow: i <= taps
                                    ? [
                                        BoxShadow(
                                          color: step.accent
                                              .withValues(alpha: 0.32),
                                          blurRadius: 12,
                                          offset: const Offset(0, 5),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: i < taps
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 30,
                                    )
                                  : Text(
                                      '💧',
                                      style: TextStyle(
                                        fontSize: i == taps ? 28 : 22,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Bottom action row
          Row(
            children: [
              if (canGoBack) ...[
                Pressable(
                  onTap: onBack,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: step.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: accentTint,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Pressable(
                  onTap: step.repeats > 1 ? onTapDrop : onSkipStep,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          step.accent,
                          Color.lerp(step.accent, const Color(0xFF0F172A), 0.16)!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: step.accent.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      isLast
                          ? copy.t('خلصت الوضوء! 🕌✨', 'Finished Wudu! 🕌✨')
                          : step.repeats > 1 && taps + 1 < step.repeats
                          ? copy.t(
                              'عملت مرة ${taps + 1} من ${step.repeats} 💧',
                              'Done ${taps + 1} of ${step.repeats} 💧',
                            )
                          : copy.t('عملتها! الخطوة الجاية 💧', 'Done! Next step 💧'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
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

class _WuduCelebration extends StatelessWidget {
  const _WuduCelebration({
    required this.firstToday,
    required this.treatEmoji,
    required this.petName,
    required this.onAgain,
    required this.onDone,
  });

  final bool firstToday;
  final String treatEmoji;
  final String petName;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardColorOf(context),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: const Color(0xFF2FA86E).withValues(alpha: 0.45),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isDarkOf(context)
                    ? const Color(0x48000000)
                    : const Color(0x221F7A54),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FloatingMotion(
                distance: 7,
                child: Text('🕌✨💧', style: TextStyle(fontSize: 56)),
              ),
              const SizedBox(height: 14),
              Text(
                copy.t('ما شاء الله يا بطل!', 'MashaAllah, Hero!'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: inkOf(context),
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                firstToday
                    ? copy.t(
                        'اتوضّيت صح كله! كسبت ⭐ نجمة و $treatEmoji لـ $petName',
                        'You completed Wudu! Earned ⭐ star & $treatEmoji for $petName',
                      )
                    : copy.t(
                        'تقبل الله! كسبت +1 $treatEmoji لـ $petName',
                        'May Allah accept it! +1 $treatEmoji for $petName',
                      ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: mutedInkOf(context),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: onAgain,
                      child: Text(
                        copy.t('اتوضى تاني 💧', 'Practice again 💧'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1F7A54),
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: onDone,
                      child: Text(
                        copy.t('تمام ✓', 'Done ✓'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WuduVoiceSheet extends ConsumerStatefulWidget {
  const _WuduVoiceSheet({required this.step});

  final WuduStep step;

  @override
  ConsumerState<_WuduVoiceSheet> createState() => _WuduVoiceSheetState();
}

class _WuduVoiceSheetState extends ConsumerState<_WuduVoiceSheet> {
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
    final existing = ref.read(wuduVoicesProvider)[widget.step.id];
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
      final ok = saved != null &&
          File(saved).existsSync() &&
          File(saved).lengthSync() > 0;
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
        await ref.read(wuduVoicesProvider.notifier).pathForStep(widget.step.id);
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
    await ref.read(wuduVoicesProvider.notifier).saveRecording(
          DuaVoiceRecording(
            duaId: widget.step.id,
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
      copy.t('اتحفظت الخطوة بصوتك 💛', 'Saved in your voice 💛'),
      icon: Icons.check_circle_rounded,
    );
  }

  Future<void> _delete() async {
    await _player.stop();
    await ref.read(wuduVoicesProvider.notifier).deleteRecording(widget.step.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final existing = ref.watch(wuduVoicesProvider)[widget.step.id];
    final dark = isDarkOf(context);
    final washBg = dark
        ? Color.lerp(const Color(0xFF262036), widget.step.accent, 0.22)!
        : widget.step.wash;
    final accentTint = dark
        ? Color.lerp(widget.step.accent, Colors.white, 0.38)!
        : widget.step.accent;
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
            copy.t('سجّل الخطوة بصوتك 🎙️', 'Record this step 🎙️'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: inkOf(context),
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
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
                                ? widget.step.accent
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
              color: washBg.withValues(alpha: dark ? 0.9 : 0.65),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              widget.step.spokenAr,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: inkOf(context),
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                height: 1.5,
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
                      : widget.step.accent,
                  boxShadow: [
                    BoxShadow(
                      color: (_recording
                              ? const Color(0xFFE5484D)
                              : widget.step.accent)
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
                : copy.t('دوس على المايك واقرأ الخطوة بصوتك', 'Tap mic & read aloud'),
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
