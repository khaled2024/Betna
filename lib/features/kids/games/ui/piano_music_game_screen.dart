import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/game_sfx.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

enum _PianoMode { free, songs, quiz }

class _PianoKeySpec {
  const _PianoKeySpec(this.ar, this.en, this.color);
  final String ar;
  final String en;
  final Color color;
}

const _pianoKeys = <_PianoKeySpec>[
  _PianoKeySpec('دو', 'Do', Color(0xFFEF4444)),
  _PianoKeySpec('ري', 'Re', Color(0xFFF97316)),
  _PianoKeySpec('مي', 'Mi', Color(0xFFFACC15)),
  _PianoKeySpec('فا', 'Fa', Color(0xFF22C55E)),
  _PianoKeySpec('صول', 'Sol', Color(0xFF06B6D4)),
  _PianoKeySpec('لا', 'La', Color(0xFF3B82F6)),
  _PianoKeySpec('سي', 'Si', Color(0xFF8B5CF6)),
  _PianoKeySpec('دو', 'Do+', Color(0xFFEC4899)),
];

class _KidsSong {
  const _KidsSong({
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.notes,
  });

  final String emoji;
  final String titleAr;
  final String titleEn;
  final List<int> notes; // 0..7 scale indices
}

const _songs = <_KidsSong>[
  _KidsSong(
    emoji: '⭐',
    titleAr: 'نجمة صغيرة (Twinkle)',
    titleEn: 'Twinkle Little Star',
    notes: [0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0],
  ),
  _KidsSong(
    emoji: '🐑',
    titleAr: 'مريم والخروف الصغير',
    titleEn: 'Mary Had a Little Lamb',
    notes: [2, 1, 0, 1, 2, 2, 2, 1, 1, 1, 2, 4, 4],
  ),
  _KidsSong(
    emoji: '🎂',
    titleAr: 'عيد ميلاد سعيد',
    titleEn: 'Happy Birthday',
    notes: [0, 0, 1, 0, 3, 2, 0, 0, 1, 0, 4, 3],
  ),
];

class _AnimalSound {
  const _AnimalSound({
    required this.id,
    required this.emoji,
    required this.nameAr,
    required this.nameEn,
    required this.soundAr,
    required this.soundEn,
    required this.color,
  });

  final String id;
  final String emoji;
  final String nameAr;
  final String nameEn;
  final String soundAr;
  final String soundEn;
  final Color color;
}

const _animals = <_AnimalSound>[
  _AnimalSound(
    id: 'cat',
    emoji: '🐱',
    nameAr: 'قطة',
    nameEn: 'Cat',
    soundAr: 'مياو مياو!',
    soundEn: 'Meow meow!',
    color: Color(0xFFEC4899),
  ),
  _AnimalSound(
    id: 'dog',
    emoji: '🐶',
    nameAr: 'كلب',
    nameEn: 'Dog',
    soundAr: 'هو هو! هاو هاو!',
    soundEn: 'Woof woof!',
    color: Color(0xFFF59E0B),
  ),
  _AnimalSound(
    id: 'duck',
    emoji: '🦆',
    nameAr: 'بطة',
    nameEn: 'Duck',
    soundAr: 'كواك كواك!',
    soundEn: 'Quack quack!',
    color: Color(0xFF0EA5E9),
  ),
  _AnimalSound(
    id: 'cow',
    emoji: '🐮',
    nameAr: 'بقرة',
    nameEn: 'Cow',
    soundAr: 'مووو! مووو!',
    soundEn: 'Moooo!',
    color: Color(0xFF8B5CF6),
  ),
  _AnimalSound(
    id: 'sheep',
    emoji: '🐑',
    nameAr: 'خروف',
    nameEn: 'Sheep',
    soundAr: 'ماء ماء! باء باء!',
    soundEn: 'Baa baa!',
    color: Color(0xFF10B981),
  ),
  _AnimalSound(
    id: 'lion',
    emoji: '🦁',
    nameAr: 'أسد',
    nameEn: 'Lion',
    soundAr: 'آآآآآر!',
    soundEn: 'Roaaar!',
    color: Color(0xFFEA580C),
  ),
  _AnimalSound(
    id: 'frog',
    emoji: '🐸',
    nameAr: 'ضفدع',
    nameEn: 'Frog',
    soundAr: 'ريبيت ريبيت!',
    soundEn: 'Ribbit ribbit!',
    color: Color(0xFF16A34A),
  ),
  _AnimalSound(
    id: 'rooster',
    emoji: '🐓',
    nameAr: 'ديك',
    nameEn: 'Rooster',
    soundAr: 'كوكو كوكو!',
    soundEn: 'Cock-a-doodle-doo!',
    color: Color(0xFFDC2626),
  ),
];

/// 3D Rainbow Piano & Animal Sounds Studio:
/// 1. Free Play (8-key rainbow piano + animal soundboard)
/// 2. Light-Guided Kids Songs (follow the glowing star key!)
/// 3. Guess the Animal Sound quiz with combo streaks & star rewards!
class PianoMusicGameScreen extends ConsumerStatefulWidget {
  const PianoMusicGameScreen({super.key});

  @override
  ConsumerState<PianoMusicGameScreen> createState() =>
      _PianoMusicGameScreenState();
}

class _PianoMusicGameScreenState extends ConsumerState<PianoMusicGameScreen> {
  final _rng = math.Random();

  _PianoMode _mode = _PianoMode.free;
  SfxInstrument _instrument = SfxInstrument.piano;
  int? _pressedKey;
  Timer? _keyClear;
  Timer? _demoTimer;
  bool _demoPlaying = false;
  int _noteBurstId = 0;
  int? _lastBurstKey;
  String? _floatingNote;
  String? _playingAnimalId;
  Timer? _animalClear;

  // Songs mode
  int _songIdx = 0;
  int _songStep = 0;

  // Animal quiz mode
  late List<_AnimalSound> _quizChoices;
  late _AnimalSound _quizTarget;
  String? _wrongAnimalId;
  Timer? _wrongTimer;
  int _quizScore = 0;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _newQuizRound(speak: false);
  }

  @override
  void dispose() {
    _keyClear?.cancel();
    _demoTimer?.cancel();
    _wrongTimer?.cancel();
    _animalClear?.cancel();
    super.dispose();
  }

  void _stopDemo() {
    _demoTimer?.cancel();
    _demoTimer = null;
    if (_demoPlaying && mounted) {
      setState(() => _demoPlaying = false);
    }
  }

  void _playSongDemo() {
    if (_demoPlaying) {
      _stopDemo();
      return;
    }
    final song = _songs[_songIdx];
    var step = 0;
    setState(() {
      _demoPlaying = true;
      _songStep = 0;
    });
    _demoTimer?.cancel();
    _demoTimer = Timer.periodic(const Duration(milliseconds: 420), (timer) {
      if (!mounted || !_demoPlaying || step >= song.notes.length) {
        timer.cancel();
        if (mounted) {
          setState(() {
            _demoPlaying = false;
            _pressedKey = null;
          });
        }
        return;
      }
      final keyIdx = song.notes[step++];
      GameSfx.note(keyIdx, instrument: _instrument);
      setState(() {
        _pressedKey = keyIdx;
        _lastBurstKey = keyIdx;
        _noteBurstId++;
      });
    });
  }

  void _pressPianoKey(int index) {
    _stopDemo();
    HapticFeedback.lightImpact();
    GameSfx.note(index, instrument: _instrument);
    _keyClear?.cancel();
    final key = _pianoKeys[index];
    setState(() {
      _pressedKey = index;
      _lastBurstKey = index;
      _noteBurstId++;
      _floatingNote = '🎵 ${key.ar}';
    });
    _keyClear = Timer(const Duration(milliseconds: 260), () {
      if (mounted) setState(() => _pressedKey = null);
    });

    if (_mode == _PianoMode.songs) {
      final song = _songs[_songIdx];
      if (_songStep < song.notes.length && song.notes[_songStep] == index) {
        final next = _songStep + 1;
        if (next >= song.notes.length) {
          _onSongCompleted(song);
        } else {
          setState(() => _songStep = next);
        }
      }
    }
  }

  Future<void> _onSongCompleted(_KidsSong song) async {
    setState(() => _songStep = 0);
    HapticFeedback.heavyImpact();
    GameSfx.win();
    final copy = ref.read(appCopyProvider);
    showConfettiBurst(context);
    try {
      await ref
          .read(starsProvider.notifier)
          .give(copy.t('عزف البيانو 🎹', 'Piano Song 🎹'));
    } catch (_) {}
    if (!mounted) return;
    showAppToast(
      context,
      copy.t(
        'برافو يا فنان! عزفت «${song.titleAr}» وكسبت نجمة ⭐🎹',
        'Bravo! You played ${song.titleEn} + a star ⭐🎹',
      ),
      celebrate: true,
    );
  }

  Future<void> _playAnimalSound(_AnimalSound animal) async {
    HapticFeedback.selectionClick();
    GameSfx.animal(animal.id);
    _animalClear?.cancel();
    if (mounted) {
      setState(() => _playingAnimalId = animal.id);
    }
    _animalClear = Timer(const Duration(milliseconds: 950), () {
      if (mounted) setState(() => _playingAnimalId = null);
    });
  }

  void _newQuizRound({bool speak = true}) {
    final pool = List<_AnimalSound>.of(_animals)..shuffle(_rng);
    _quizChoices = pool.take(4).toList();
    _quizTarget = _quizChoices[_rng.nextInt(_quizChoices.length)];
    _wrongAnimalId = null;
    if (speak) {
      unawaited(_playAnimalSound(_quizTarget));
    }
  }

  Future<void> _answerQuiz(_AnimalSound pick) async {
    final copy = ref.read(appCopyProvider);
    if (pick.id == _quizTarget.id) {
      HapticFeedback.mediumImpact();
      GameSfx.snap();
      _quizScore++;
      _streak++;
      showGameToast(
        context,
        emoji: pick.emoji,
        message: copy.t(
          'شطور! ده صوت ${pick.nameAr} 🎉',
          'Correct! That’s the ${pick.nameEn} 🎉',
        ),
      );
      if (_quizScore % 4 == 0) {
        GameSfx.win();
        showConfettiBurst(context);
        try {
          await ref
              .read(starsProvider.notifier)
              .give(copy.t('تخمين الأصوات 🦁', 'Animal Sounds 🦁'));
        } catch (_) {}
      }
      setState(() => _newQuizRound(speak: true));
    } else {
      HapticFeedback.lightImpact();
      GameSfx.wrong();
      _wrongTimer?.cancel();
      setState(() {
        _wrongAnimalId = pick.id;
        _streak = 0;
      });
      _wrongTimer = Timer(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _wrongAnimalId = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;
    final dark = isDarkOf(context);

    return KidsPlayFrame(
      title: copy.t('بيانو الموسيقى', 'Music & Sounds'),
      world: GameWorld.candy,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(
          children: [
            // 3-Mode Switcher
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: cardColorOf(context).withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: hairlineOf(context)),
              ),
              child: Row(
                children: [
                  _ModeTab(
                    label: copy.t('عزف حر 🎹', 'Free Play 🎹'),
                    active: _mode == _PianoMode.free,
                    onTap: () => setState(() => _mode = _PianoMode.free),
                  ),
                  _ModeTab(
                    label: copy.t('أغاني بالنور ✨', 'Songs ✨'),
                    active: _mode == _PianoMode.songs,
                    onTap: () => setState(() {
                      _mode = _PianoMode.songs;
                      _songStep = 0;
                    }),
                  ),
                  _ModeTab(
                    label: copy.t('تخمين الصوت 🦁', 'Quiz 🦁'),
                    active: _mode == _PianoMode.quiz,
                    onTap: () {
                      setState(() => _mode = _PianoMode.quiz);
                      unawaited(_playAnimalSound(_quizTarget));
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            if (_mode == _PianoMode.quiz)
              Expanded(child: _buildAnimalQuiz(copy, ar, dark))
            else
              Expanded(child: _buildPianoView(copy, ar, dark)),
          ],
        ),
      ),
    );
  }

  Widget _buildPianoView(AppCopy copy, bool ar, bool dark) {
    final song = _songs[_songIdx];
    final targetKey =
        _mode == _PianoMode.songs && _songStep < song.notes.length
            ? song.notes[_songStep]
            : null;

    return Column(
      children: [
        // Instrument Switcher (Grand Piano / Wooden Marimba / Magic Music Box)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final inst in SfxInstrument.values) ...[
              if (inst != SfxInstrument.values.first) const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _instrument = inst);
                  GameSfx.note(4, instrument: inst);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _instrument == inst
                        ? const Color(0xFF8B5CF6)
                        : cardColorOf(context),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: _instrument == inst
                          ? const Color(0xFF8B5CF6)
                          : hairlineOf(context),
                    ),
                  ),
                  child: Text(
                    switch (inst) {
                      SfxInstrument.piano => copy.t('🎹 بيانو', '🎹 Piano'),
                      SfxInstrument.marimba => copy.t('🎼 ماريمبا', '🎼 Marimba'),
                      SfxInstrument.musicBox => copy.t('🔔 أجراس', '🔔 Bells'),
                    },
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: _instrument == inst ? Colors.white : inkOf(context),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (_mode == _PianoMode.songs) ...[
          // Song selector pills + Auto-Demo Play Button
          Row(
            children: [
              Pressable(
                onTap: _playSongDemo,
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _demoPlaying
                          ? const [Color(0xFFEF4444), Color(0xFFDC2626)]
                          : const [Color(0xFF22C55E), Color(0xFF16A34A)],
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _demoPlaying
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _demoPlaying
                            ? copy.t('إيقاف', 'Stop')
                            : copy.t('اسمعها', 'Demo'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _songs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final s = _songs[i];
                      final sel = i == _songIdx;
                      return GestureDetector(
                        onTap: () {
                          _stopDemo();
                          HapticFeedback.selectionClick();
                          setState(() {
                            _songIdx = i;
                            _songStep = 0;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: sel
                                ? const Color(0xFFEC4899)
                                : cardColorOf(context),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: sel
                                  ? const Color(0xFFEC4899)
                                  : hairlineOf(context),
                            ),
                          ),
                          child: Text(
                            '${s.emoji} ${ar ? s.titleAr : s.titleEn}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                              color: sel ? Colors.white : inkOf(context),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          KidsRoundDots(
            filled: _songStep,
            total: song.notes.length,
            color: const Color(0xFFEC4899),
          ),
        ] else ...[
          // Cute Animal Soundboard Strip in Free Play!
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _animals.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final a = _animals[i];
                final playing = _playingAnimalId == a.id;
                return Pressable(
                  onTap: () => _playAnimalSound(a),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 66,
                    transform: Matrix4.diagonal3Values(
                      playing ? 1.07 : 1.0,
                      playing ? 1.07 : 1.0,
                      1,
                    ),
                    transformAlignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: playing
                          ? a.color.withValues(alpha: 0.22)
                          : cardColorOf(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: playing
                            ? a.color
                            : a.color.withValues(alpha: 0.55),
                        width: playing ? 2.8 : 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: a.color.withValues(alpha: playing ? 0.42 : 0.25),
                          blurRadius: playing ? 10 : 0,
                          offset: Offset(0, playing ? 2 : 3.5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        EmojiIcon(a.emoji, size: 30),
                        Text(
                          ar ? a.nameAr : a.nameEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: inkOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          ArcadePromptPill(
            emoji: '🎶',
            accent: const Color(0xFFEC4899),
            text: _floatingNote ??
                copy.t(
                  'اعزف على مفاتيح البيانو أو اضغط على الحيوانات!',
                  'Tap the rainbow keys or animal friends!',
                ),
          ),
        ],

        const SizedBox(height: 12),

        // 8-Key 3D Glossy Rainbow Piano
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF231B36) : const Color(0xFF33264A),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 2.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x38000000),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < _pianoKeys.length; i++) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: _RainbowPianoKey(
                        key: ValueKey('piano-key-$i'),
                        spec: _pianoKeys[i],
                        pressed: _pressedKey == i,
                        guided: targetKey == i,
                        burstId: _lastBurstKey == i ? _noteBurstId : 0,
                        arabic: ar,
                        onTap: () => _pressPianoKey(i),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimalQuiz(AppCopy copy, bool ar, bool dark) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            KidsRoundDots(
              filled: _quizScore % 4,
              total: 4,
              color: const Color(0xFFF59E0B),
            ),
            if (_streak >= 2) ...[
              const SizedBox(width: 8),
              ArcadeStreakBadge(streak: _streak),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Pressable(
          onTap: () => _playAnimalSound(_quizTarget),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x406D28D9),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: _playingAnimalId == _quizTarget.id ? 1.24 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  child: const Icon(
                    Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.t('مين بيعمل الصوت ده؟', 'Who makes this sound?'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        copy.t('اضغط هنا عشان تسمع الصوت 🔊', 'Tap to hear the sound 🔊'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _quizChoices.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemBuilder: (_, i) {
              final a = _quizChoices[i];
              return ArcadeTile3D(
                accent: a.color,
                state: _wrongAnimalId == a.id
                    ? ArcadeTileState.wrong
                    : ArcadeTileState.idle,
                onTap: () => _answerQuiz(a),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    EmojiIcon(a.emoji, size: 54),
                    const SizedBox(height: 6),
                    Text(
                      ar ? a.nameAr : a.nameEn,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: inkOf(context),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFEC4899) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: active ? Colors.white : inkOf(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _RainbowPianoKey extends StatelessWidget {
  const _RainbowPianoKey({
    super.key,
    required this.spec,
    required this.pressed,
    required this.guided,
    required this.burstId,
    required this.arabic,
    required this.onTap,
  });

  final _PianoKeySpec spec;
  final bool pressed;
  final bool guided;
  final int burstId;
  final bool arabic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final deep = Color.lerp(spec.color, Colors.black, 0.34)!;
    final light = Color.lerp(spec.color, Colors.white, 0.25)!;
    return GestureDetector(
      onTapDown: (_) => onTap(),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: double.infinity,
            height: double.infinity,
            margin: EdgeInsets.only(
              top: pressed ? 10 : 0,
              bottom: pressed ? 0 : 8,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [light, spec.color, deep],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
                bottom: Radius.circular(18),
              ),
              border: Border.all(
                color: guided
                    ? const Color(0xFFFFF59D)
                    : Colors.white.withValues(alpha: 0.45),
                width: guided ? 3.2 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: deep,
                  blurRadius: 0,
                  offset: Offset(0, pressed ? 2 : 7),
                ),
                if (guided)
                  const BoxShadow(
                    color: Color(0xCCFFD54F),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (guided)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: FloatingMotion(
                      distance: 5,
                      child: Text('⭐', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    arabic ? spec.ar : spec.en,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      shadows: [Shadow(color: Color(0x66000000), blurRadius: 3)],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Floating musical note burst right above the key!
          if (burstId > 0)
            Positioned(
              top: -12,
              left: 0,
              right: 0,
              child: Center(
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('note-burst-$burstId'),
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, child) => Opacity(
                      opacity: (1.0 - t).clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, -34 * t),
                        child: Transform.scale(
                          scale: 0.8 + 0.4 * (1 - t),
                          child: child,
                        ),
                      ),
                    ),
                    child: const Text('🎵', style: TextStyle(fontSize: 22)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
