import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/audio/speak.dart';
import '../../../../core/ui/app_popups.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import '../data/letters_game.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

const _inkSwatches = <Color>[
  Color(0xFFEC4899),
  Color(0xFF3B82F6),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFF8B5CF6),
  Color(0xFFEF4444),
];

/// Guided Calligraphy & Numbers Studio:
/// - All 28 Arabic letters (ا – ي)
/// - All 26 English letters (A – Z)
/// - All 101 Numbers (0 – 100) in both Arabic-Indic (٠–١٠٠) and Western (0–100)
/// with per-stroke validation (start-to-end + every dot), stroke-order badges,
/// quick jump sheet, spoken names, and magic ink colors.
class LettersGameScreen extends ConsumerWidget {
  const LettersGameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = ref.watch(appCopyProvider);
    return KidsPlayFrame(
      title: copy.t('الحروف والأرقام', 'Letters & Numbers'),
      world: GameWorld.candy,
      child: const _LetterTracePlay(),
    );
  }
}

class _LetterTracePlay extends ConsumerStatefulWidget {
  const _LetterTracePlay();

  @override
  ConsumerState<_LetterTracePlay> createState() => _LetterTracePlayState();
}

class _LetterTracePlayState extends ConsumerState<_LetterTracePlay>
    with SingleTickerProviderStateMixin {
  final List<List<LetterGuidePoint>> _ink = [];
  final _speaker = ArabicSpeaker();
  final _stripController = ScrollController();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  Timer? _advance;
  TraceCategory _category = TraceCategory.arabic;
  TraceNumeralStyle _numeralStyle = TraceNumeralStyle.arabicIndic;
  final Map<TraceCategory, int> _indices = {
    TraceCategory.arabic: 0,
    TraceCategory.english: 0,
    TraceCategory.numbers: 1, // starts cleanly on 1 (0 is right beside it!)
  };
  final Set<String> _masteredKeys = {};

  var _mark = 0;
  var _holding = false;
  var _tracedCount = 0;
  var _completedStrokesCount = 0;
  int? _pointer;
  Color? _customInk;

  List<TraceLetter> get _items => switch (_category) {
    TraceCategory.arabic => traceLetters,
    TraceCategory.english => traceEnglishLetters,
    TraceCategory.numbers =>
      _numeralStyle == TraceNumeralStyle.arabicIndic
          ? traceNumbersArabic
          : traceNumbersWestern,
  };

  int get _index => (_indices[_category] ?? 0) % _items.length;

  TraceLetter get _letter => _items[_index];

  String _masteredKey(TraceCategory cat, int idx) => '${cat.name}-$idx';

  List<LetterGuidePoint> _samples() => [for (final stroke in _ink) ...stroke];

  double get _progress =>
      letterOverallProgress(letter: _letter, finger: _samples());

  List<bool> _strokeStates(List<LetterGuidePoint> samples) {
    final r = effectiveTraceRadius(_letter);
    return [
      for (final s in _letter.strokes)
        letterStrokeComplete(stroke: s, finger: samples, radius: r),
    ];
  }

  @override
  void dispose() {
    _advance?.cancel();
    _pulse.dispose();
    _stripController.dispose();
    _speaker.dispose();
    super.dispose();
  }

  void _scrollStripTo(int index) {
    if (!_stripController.hasClients) return;
    final tileW = _category == TraceCategory.numbers ? 62.0 : 56.0;
    final target = (index * tileW - 110).clamp(
      0.0,
      _stripController.position.maxScrollExtent,
    );
    _stripController.animateTo(
      target,
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _speakLetter() async {
    HapticFeedback.selectionClick();
    try {
      final text = _category == TraceCategory.english
          ? _letter.nameEn
          : (_category == TraceCategory.numbers &&
                    _numeralStyle == TraceNumeralStyle.western &&
                    !ref.read(appCopyProvider).isArabic)
                ? _letter.nameEn
                : _letter.nameAr;
      await _speaker.speak(text, allowSystemFallback: true);
    } catch (_) {}
  }

  void _clearInk() {
    HapticFeedback.selectionClick();
    setState(() {
      _ink.clear();
      _pointer = null;
      _completedStrokesCount = 0;
      _mark++;
    });
  }

  void _setCategory(TraceCategory cat) {
    if (_category == cat) return;
    HapticFeedback.selectionClick();
    _advance?.cancel();
    setState(() {
      _category = cat;
      _ink.clear();
      _holding = false;
      _pointer = null;
      _completedStrokesCount = 0;
      _mark++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollStripTo(_index);
    });
  }

  void _toggleNumeralStyle() {
    HapticFeedback.selectionClick();
    _advance?.cancel();
    setState(() {
      _numeralStyle = _numeralStyle == TraceNumeralStyle.arabicIndic
          ? TraceNumeralStyle.western
          : TraceNumeralStyle.arabicIndic;
      _ink.clear();
      _holding = false;
      _pointer = null;
      _completedStrokesCount = 0;
      _mark++;
    });
  }

  void _selectIndex(int i) {
    HapticFeedback.selectionClick();
    _advance?.cancel();
    final wrapped = i % _items.length;
    setState(() {
      _indices[_category] = wrapped < 0 ? wrapped + _items.length : wrapped;
      _ink.clear();
      _holding = false;
      _pointer = null;
      _completedStrokesCount = 0;
      _mark++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollStripTo(_index);
    });
  }

  Future<void> _openQuickPicker() async {
    HapticFeedback.selectionClick();
    final copy = ref.read(appCopyProvider);
    final items = _items;
    final baseAccent = ref.read(kidAccentProvider);
    final accent = _customInk ?? baseAccent;
    final picked = await showAppBottomSheet<int>(
      context: context,
      builder: (ctx) => _QuickGridPickerSheet(
        title: switch (_category) {
          TraceCategory.arabic => copy.t(
            'اختار حرف عربي (${items.length})',
            'Pick an Arabic letter (${items.length})',
          ),
          TraceCategory.english => copy.t(
            'اختار حرف إنجليزي (A–Z)',
            'Pick an English letter (A–Z)',
          ),
          TraceCategory.numbers => copy.t(
            'اختار رقم (٠ – ١٠٠)',
            'Pick a number (0 – 100)',
          ),
        },
        items: items,
        selectedIndex: _index,
        mastered: {
          for (var i = 0; i < items.length; i++)
            if (_masteredKeys.contains(_masteredKey(_category, i))) i,
        },
        accent: accent,
      ),
    );
    if (picked != null && mounted) {
      _selectIndex(picked);
    }
  }

  void _down(PointerDownEvent event, Size size) {
    if (_holding || _pointer != null) return;
    _pointer = event.pointer;
    _add(_point(event.localPosition, size), fresh: true);
  }

  void _move(PointerMoveEvent event, Size size) {
    if (_holding || event.pointer != _pointer) return;
    _add(_point(event.localPosition, size), fresh: false);
  }

  void _up(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    if (_holding) return;
    final samples = _samples();
    if (letterAllStrokesComplete(letter: _letter, finger: samples)) {
      _finish();
    }
  }

  LetterGuidePoint _point(Offset local, Size size) {
    final x = size.width == 0 ? 0.0 : local.dx / size.width;
    final y = size.height == 0 ? 0.0 : local.dy / size.height;
    return LetterGuidePoint(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0));
  }

  void _add(LetterGuidePoint point, {required bool fresh}) {
    if (!fresh && _ink.isNotEmpty && _ink.last.isNotEmpty) {
      final last = _ink.last.last;
      final dx = point.x - last.x;
      final dy = point.y - last.y;
      if (dx * dx + dy * dy < 0.000049) return;
    }
    final stroke = fresh || _ink.isEmpty
        ? <LetterGuidePoint>[point]
        : traceSegment(from: _ink.last.last, to: point);
    if (!fresh && stroke.isEmpty) return;

    setState(() {
      if (fresh || _ink.isEmpty) {
        _ink.add(stroke);
      } else {
        _ink.last.addAll(stroke);
      }
      _mark++;
    });

    final samples = _samples();
    final doneNow = _strokeStates(samples).where((d) => d).length;
    if (doneNow > _completedStrokesCount) {
      _completedStrokesCount = doneNow;
      HapticFeedback.selectionClick();
    }
  }

  void _finish() {
    if (_holding) return;
    final letter = _letter;
    final glyph = letter.glyph;
    final copy = ref.read(appCopyProvider);
    final key = _masteredKey(_category, _index);
    setState(() {
      _holding = true;
      _pointer = null;
      _tracedCount++;
      _masteredKeys.add(key);
    });
    HapticFeedback.heavyImpact();
    showGameToast(
      context,
      emoji: letter.wordEmoji ?? '🎉',
      message: _category == TraceCategory.numbers
          ? copy.t('برافو! كتبت رقم $glyph 🌟', 'Awesome $glyph! 🌟')
          : copy.t('برافو! كتبت حرف $glyph 🌟', 'Awesome $glyph! 🌟'),
    );
    if (_tracedCount % 3 == 0) {
      ref
          .read(starsProvider.notifier)
          .give(copy.t('كتابة الحروف والأرقام ✏️', 'Tracing letters & numbers ✏️'));
      showConfettiBurst(context);
    }
    _advance?.cancel();

    // For Arabic letters with an animal/object word, show the celebratory flashcard popup!
    if (_category == TraceCategory.arabic &&
        letter.wordAr != null &&
        letter.wordEmoji != null) {
      _advance = Timer(const Duration(milliseconds: 480), () {
        if (!mounted) return;
        _showArabicWordPopup(letter);
      });
      return;
    }

    _advance = Timer(const Duration(milliseconds: 1250), () {
      if (!mounted) return;
      _advanceToNextLetter();
    });
  }

  void _advanceToNextLetter() {
    final next = (_index + 1) % _items.length;
    setState(() {
      _indices[_category] = next;
      _ink.clear();
      _holding = false;
      _pointer = null;
      _completedStrokesCount = 0;
      _mark++;
    });
    _scrollStripTo(next);
  }

  Future<void> _speakLetterWord(TraceLetter letter) async {
    HapticFeedback.selectionClick();
    try {
      final phrase = letter.wordAr != null
          ? '${letter.nameAr}، ${letter.wordAr}'
          : letter.nameAr;
      await _speaker.speak(phrase, allowSystemFallback: true);
    } catch (_) {}
  }

  Future<void> _showArabicWordPopup(TraceLetter letter) async {
    unawaited(_speakLetterWord(letter));
    final action = await showGeneralDialog<_WordPopupAction>(
      context: context,
      barrierDismissible: true,
      barrierLabel: letter.nameAr,
      barrierColor: Colors.black.withValues(alpha: 0.56),
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (ctx, _, _) => _ArabicLetterWordPopup(
        letter: letter,
        onSpeak: () => _speakLetterWord(letter),
      ),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: curved, child: child),
        );
      },
    );
    if (!mounted) return;
    if (action == _WordPopupAction.replay) {
      setState(() {
        _ink.clear();
        _holding = false;
        _pointer = null;
        _completedStrokesCount = 0;
        _mark++;
      });
    } else {
      _advanceToNextLetter();
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final baseAccent = ref.watch(kidAccentProvider);
    final accent = _customInk ?? baseAccent;
    final items = _items;
    final current = _letter;
    final samples = _samples();
    final strokeStates = _strokeStates(samples);
    final progress = _holding ? 1.0 : _progress;
    final dark = isDarkOf(context);

    final nextPendingIndex = strokeStates.indexWhere((done) => !done);
    final waitingForDot =
        !_holding &&
        nextPendingIndex >= 0 &&
        current.strokes[nextPendingIndex].dot;

    final promptText = waitingForDot
        ? copy.t(
            'ممتاز! دلوقتي حط النقطة الخضرا 👇',
            'Nice! Now tap the green dot 👇',
          )
        : switch (_category) {
            TraceCategory.arabic => copy.t(
              'ارسم حرف «${current.glyph}» (${current.nameAr})',
              'Trace "${current.glyph}" (${current.nameEn})',
            ),
            TraceCategory.english => copy.t(
              'ارسم حرف «${current.glyph}»',
              'Trace letter "${current.glyph}"',
            ),
            TraceCategory.numbers => copy.t(
              'ارسم رقم «${current.glyph}» (${current.nameAr})',
              'Trace "${current.glyph}" (${current.nameEn})',
            ),
          };

    return Column(
      children: [
        // 1. Sleek 3-Tab Category Switcher (Arabic 28 | English A-Z | Numbers 0-100)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: cardColorOf(context).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: dark ? hairlineOf(context) : const Color(0xFFF0D4E8),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: dark
                      ? const Color(0x38000000)
                      : const Color(0x12000000),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                _CategoryTab(
                  label: copy.t('أ ب ت', 'Arabic'),
                  badge: '٢٨',
                  active: _category == TraceCategory.arabic,
                  accent: accent,
                  onTap: () => _setCategory(TraceCategory.arabic),
                ),
                const SizedBox(width: 4),
                _CategoryTab(
                  label: 'A B C',
                  badge: '26',
                  active: _category == TraceCategory.english,
                  accent: accent,
                  onTap: () => _setCategory(TraceCategory.english),
                ),
                const SizedBox(width: 4),
                _CategoryTab(
                  label: copy.t('٠–١٠٠', '0–100'),
                  badge: '١٢٣',
                  active: _category == TraceCategory.numbers,
                  accent: accent,
                  onTap: () => _setCategory(TraceCategory.numbers),
                ),
              ],
            ),
          ),
        ),

        // 2. Horizontal 3D Picker Strip + Quick Grid Jump Button (+ Numeral Toggle for Numbers)
        SizedBox(
          height: 52,
          child: Row(
            children: [
              const SizedBox(width: 12),
              // Quick Jump Grid Sheet button (huge win for 0..100!)
              Pressable(
                onTap: _openQuickPicker,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(accent, Colors.white, 0.2)!,
                        accent,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Color.lerp(accent, Colors.black, 0.3)!,
                        blurRadius: 0,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.grid_view_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
              ),
              if (_category == TraceCategory.numbers) ...[
                const SizedBox(width: 6),
                Pressable(
                  onTap: _toggleNumeralStyle,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.55),
                        width: 1.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _numeralStyle == TraceNumeralStyle.arabicIndic
                          ? '123'
                          : '١٢٣',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Expanded(
                child: ListView.separated(
                  controller: _stripController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(right: 12, top: 2, bottom: 4),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 7),
                  itemBuilder: (_, i) {
                    final item = items[i];
                    final sel = i == _index;
                    final mastered = _masteredKeys.contains(
                      _masteredKey(_category, i),
                    );
                    final isWideNumber = item.glyph.length >= 3;
                    return GestureDetector(
                      onTap: () => _selectIndex(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: isWideNumber
                            ? 62
                            : (_category == TraceCategory.numbers ? 52 : 46),
                        decoration: BoxDecoration(
                          color: sel ? accent : cardColorOf(context),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: sel
                                ? accent
                                : (mastered
                                      ? const Color(0xFF22C55E)
                                      : (dark
                                            ? const Color(0xFF3E3652)
                                            : const Color(0xFFF0D4E8))),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: sel
                                  ? Color.lerp(accent, Colors.black, 0.32)!
                                  : (dark
                                        ? const Color(0xFF14101E)
                                        : const Color(0xFFE4C4DB)),
                              blurRadius: 0,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text(
                              item.glyph,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: isWideNumber ? 17 : 20,
                                fontWeight: FontWeight.w900,
                                color: sel ? Colors.white : inkOf(context),
                              ),
                            ),
                            if (mastered)
                              Positioned(
                                top: 2,
                                right: 3,
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF22C55E),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 10,
                                    color: Colors.white,
                                  ),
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
        ),

        const SizedBox(height: 6),

        // 3. Prompt + Hear + Clear row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              IconButton.filledTonal(
                onPressed: _speakLetter,
                icon: const Icon(Icons.volume_up_rounded),
                tooltip: copy.t('اسمع', 'Hear'),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      promptText,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: waitingForDot
                            ? const Color(0xFF16A34A)
                            : inkOf(context),
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: accent.withValues(alpha: 0.16),
                          valueColor: AlwaysStoppedAnimation(
                            _holding ? const Color(0xFF16A34A) : accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: _ink.isEmpty ? null : _clearInk,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: copy.t('امسح', 'Clear'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 4),

        // 4. Magic Ink Swatches + Prev/Next + Star Counter
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _selectIndex(_index - 1),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: mutedInkOf(context),
                ),
                tooltip: copy.t('السابق', 'Previous'),
              ),
              for (final swatch in _inkSwatches)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _customInk = swatch;
                      _mark++;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: accent == swatch ? 26 : 20,
                    height: accent == swatch ? 26 : 20,
                    margin: const EdgeInsets.symmetric(horizontal: 3.5),
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent == swatch
                            ? Colors.white
                            : Colors.transparent,
                        width: 2.4,
                      ),
                      boxShadow: accent == swatch
                          ? [
                              BoxShadow(
                                color: swatch.withValues(alpha: 0.55),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _selectIndex(_index + 1),
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: mutedInkOf(context),
                ),
                tooltip: copy.t('التالي', 'Next'),
              ),
              if (_tracedCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0x33F59E0B)
                        : const Color(0xFFFFF3CC),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '⭐ $_tracedCount',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: dark
                          ? const Color(0xFFFFD166)
                          : const Color(0xFF9A6500),
                    ),
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 6),

        // 5. Tracing Pad (Dark Mode aware, stroke-order guides & crisp multi-digit support!)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: KidsStage(
              padding: const EdgeInsets.all(10),
              color: dark ? const Color(0xFF221C30) : const Color(0xFFFFFDF9),
              borderColor: (_holding ? const Color(0xFF16A34A) : accent)
                  .withValues(alpha: 0.4),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final side = math.min(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  if (side < 20) return const SizedBox.shrink();
                  return Center(
                    child: SizedBox(
                      key: const Key('letter-trace-pad'),
                      width: side,
                      height: side,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (e) => _down(e, Size(side, side)),
                        onPointerMove: (e) => _move(e, Size(side, side)),
                        onPointerUp: _up,
                        onPointerCancel: _up,
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (context, _) => CustomPaint(
                              painter: _LetterTracePainter(
                                letter: current,
                                ink: _ink,
                                strokeStates: strokeStates,
                                nextPendingIndex: nextPendingIndex,
                                accent: accent,
                                mark: _mark,
                                pulse: _pulse.value,
                                done: _holding,
                                dark: dark,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({
    required this.label,
    required this.badge,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String badge;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            gradient: active
                ? LinearGradient(
                    colors: [Color.lerp(accent, Colors.white, 0.14)!, accent],
                  )
                : null,
            borderRadius: BorderRadius.circular(15),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.32),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : inkOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white.withValues(alpha: 0.24)
                      : (dark
                            ? Colors.white.withValues(alpha: 0.08)
                            : accent.withValues(alpha: 0.12)),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : accent,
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

class _QuickGridPickerSheet extends StatelessWidget {
  const _QuickGridPickerSheet({
    required this.title,
    required this.items,
    required this.selectedIndex,
    required this.mastered,
    required this.accent,
  });

  final String title;
  final List<TraceLetter> items;
  final int selectedIndex;
  final Set<int> mastered;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    final isNumbers = items.length > 40;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.68,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: inkOf(context),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isNumbers ? 6 : 5,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.05,
                  ),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final item = items[i];
                    final sel = i == selectedIndex;
                    final done = mastered.contains(i);
                    return GestureDetector(
                      onTap: () => Navigator.pop(ctx, i),
                      child: Container(
                        decoration: BoxDecoration(
                          color: sel
                              ? accent
                              : (done
                                    ? const Color(
                                        0xFF22C55E,
                                      ).withValues(alpha: dark ? 0.25 : 0.14)
                                    : cardColorOf(context)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: sel
                                ? accent
                                : (done
                                      ? const Color(0xFF22C55E)
                                      : hairlineOf(context)),
                            width: sel ? 2.2 : 1.4,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          item.glyph,
                          style: TextStyle(
                            fontSize: item.glyph.length >= 3 ? 15 : 19,
                            fontWeight: FontWeight.w900,
                            color: sel ? Colors.white : inkOf(context),
                          ),
                        ),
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

class _LetterTracePainter extends CustomPainter {
  const _LetterTracePainter({
    required this.letter,
    required this.ink,
    required this.strokeStates,
    required this.nextPendingIndex,
    required this.accent,
    required this.mark,
    required this.pulse,
    required this.done,
    required this.dark,
  });

  final TraceLetter letter;
  final List<List<LetterGuidePoint>> ink;
  final List<bool> strokeStates;
  final int nextPendingIndex;
  final Color accent;
  final int mark;
  final double pulse;
  final bool done;
  final bool dark;

  Offset _at(LetterGuidePoint point, Size size) =>
      Offset(point.x * size.width, point.y * size.height);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = letter.strokeScale;

    // 1. Notebook ruled guide lines (top, faint center, bottom)
    final rulePaint = Paint()
      ..color = dark ? const Color(0xFF38304D) : const Color(0xFFE3ECF5)
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(12, size.height * 0.18),
      Offset(size.width - 12, size.height * 0.18),
      rulePaint,
    );
    canvas.drawLine(
      Offset(12, size.height * 0.82),
      Offset(size.width - 12, size.height * 0.82),
      rulePaint,
    );
    final midRule = Paint()
      ..color = (dark ? const Color(0xFF38304D) : const Color(0xFFE3ECF5))
          .withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    for (var x = 16.0; x < size.width - 16; x += 14) {
      canvas.drawLine(
        Offset(x, size.height * 0.50),
        Offset(x + 7, size.height * 0.50),
        midRule,
      );
    }

    // 2. Wide soft track behind each stroke (highlights completed strokes in emerald)
    for (var sIdx = 0; sIdx < letter.strokes.length; sIdx++) {
      final stroke = letter.strokes[sIdx];
      final strokeDone = sIdx < strokeStates.length && strokeStates[sIdx];
      final baseColor = strokeDone ? const Color(0xFF22C55E) : accent;

      if (stroke.dot) {
        final center = _at(stroke.points.first, size);
        canvas.drawCircle(
          center,
          size.width * 0.056 * scale,
          Paint()..color = baseColor.withValues(alpha: strokeDone ? 0.34 : 0.2),
        );
        canvas.drawCircle(
          center,
          size.width * 0.03 * scale,
          Paint()..color = baseColor.withValues(alpha: strokeDone ? 0.9 : 0.55),
        );
        continue;
      }

      if (stroke.points.length < 2) continue;
      final path = Path()
        ..moveTo(
          stroke.points.first.x * size.width,
          stroke.points.first.y * size.height,
        );
      for (var i = 1; i < stroke.points.length; i++) {
        path.lineTo(
          stroke.points[i].x * size.width,
          stroke.points[i].y * size.height,
        );
      }

      final trackPaint = Paint()
        ..color = baseColor.withValues(alpha: dark ? 0.20 : 0.14)
        ..strokeWidth = size.width * 0.135 * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path, trackPaint);

      final dashPaint = Paint()
        ..color = baseColor.withValues(alpha: strokeDone ? 0.55 : 0.45)
        ..strokeWidth = 3.5 * scale
        ..strokeCap = StrokeCap.round;

      final dashStep = (16.0 * scale).clamp(9.0, 18.0);
      for (final metric in path.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += dashStep) {
          final tangent = metric.getTangentForOffset(d);
          if (tangent != null) {
            canvas.drawCircle(tangent.position, 2.9 * scale, dashPaint);
          }
        }
      }
    }

    // 3. Child's glowing ink trail
    final inkColor = done ? const Color(0xFF16A34A) : accent;
    final inkPaint = Paint()
      ..color = inkColor
      ..strokeWidth = size.width * 0.09 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in ink) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          _at(stroke.first, size),
          size.width * 0.045 * scale,
          Paint()..color = inkColor,
        );
        continue;
      }
      final path = Path()
        ..moveTo(stroke.first.x * size.width, stroke.first.y * size.height);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].x * size.width, stroke[i].y * size.height);
      }
      canvas.drawPath(path, inkPaint);
    }

    // 4. Pulsing Green Start Guide (+ stroke number on multi-stroke glyphs)
    //    and Golden Finish Ring at the end of the active stroke!
    if (!done &&
        nextPendingIndex >= 0 &&
        nextPendingIndex < letter.strokes.length) {
      final active = letter.strokes[nextPendingIndex];
      if (active.points.isNotEmpty) {
        final start = _at(active.points.first, size);
        final dotR = (10.5 * (0.7 + 0.3 * scale)).clamp(8.0, 11.5);

        canvas.drawCircle(
          start,
          dotR + 3 + pulse * 9,
          Paint()..color = const Color(0xFF22C55E).withValues(alpha: 0.28),
        );
        canvas.drawCircle(start, dotR, Paint()..color = const Color(0xFF22C55E));

        if (letter.strokes.length > 1) {
          final tp = TextPainter(
            text: TextSpan(
              text: '${nextPendingIndex + 1}',
              style: TextStyle(
                color: Colors.white,
                fontSize: dotR * 1.15,
                fontWeight: FontWeight.w900,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(start.dx - tp.width / 2, start.dy - tp.height / 2));
        } else {
          canvas.drawCircle(start, dotR * 0.4, Paint()..color = Colors.white);
        }

        // Golden finish target ring at the end of non-dot strokes
        if (!active.dot && active.points.length >= 2) {
          final end = _at(active.points.last, size);
          // Avoid overlapping start ring on closed loops like O / 0 / ه / ٥
          if ((end - start).distance > 18) {
            canvas.drawCircle(
              end,
              dotR + pulse * 3.5,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.8
                ..color = const Color(0xFFF59E0B).withValues(alpha: 0.88),
            );
            canvas.drawCircle(
              end,
              dotR * 0.42,
              Paint()..color = const Color(0xFFF59E0B),
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LetterTracePainter old) =>
      old.letter.glyph != letter.glyph ||
      old.mark != mark ||
      old.pulse != pulse ||
      old.done != done ||
      old.accent != accent ||
      old.nextPendingIndex != nextPendingIndex ||
      old.dark != dark;
}

enum _WordPopupAction { next, replay }

/// Celebratory flashcard popup shown after finishing an Arabic letter,
/// featuring the letter, a matching animal/object (e.g. ب -> بقرة 🐄),
/// its name pill, audio pronunciation, and Next / Replay controls.
class _ArabicLetterWordPopup extends StatelessWidget {
  const _ArabicLetterWordPopup({
    required this.letter,
    required this.onSpeak,
  });

  final TraceLetter letter;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final dark = isDarkOf(context);
    const orange = Color(0xFFFF7A00);
    const gold = Color(0xFFFFB703);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Material(
            type: MaterialType.transparency,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Playful orange decorative tabs peeking out (inspired by storybook flashcards)
                Positioned(
                  top: -14,
                  left: 58,
                  child: Container(
                    width: 58,
                    height: 28,
                    decoration: BoxDecoration(
                      color: orange,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: gold, width: 2.5),
                    ),
                  ),
                ),
                Positioned(
                  top: -16,
                  right: 54,
                  child: Container(
                    width: 66,
                    height: 30,
                    decoration: BoxDecoration(
                      color: orange,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: gold, width: 2.5),
                    ),
                  ),
                ),

                // Main Glossy Flashcard
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF211C2E) : Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: gold, width: 3.5),
                    boxShadow: [
                      BoxShadow(
                        color: orange.withValues(alpha: dark ? 0.28 : 0.24),
                        blurRadius: 30,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Top row: Sound button + celebratory sparkle badge
                      Row(
                        children: [
                          Pressable(
                            onTap: onSpeak,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF26C6DA), Color(0xFF0097A7)],
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x330097A7),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.volume_up_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: dark
                                  ? const Color(0x33FFB703)
                                  : const Color(0xFFFFF4D6),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              copy.t('برافو يا بطل! ⭐', 'Great job! ⭐'),
                              style: TextStyle(
                                color: dark
                                    ? const Color(0xFFFFD166)
                                    : const Color(0xFFB45309),
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Flashcard Body: Letter + Word on one side, Big Animal/Object on the other
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  letter.glyph,
                                  style: TextStyle(
                                    color: orange,
                                    fontSize: 78,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                    shadows: [
                                      Shadow(
                                        color: gold.withValues(alpha: 0.45),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  letter.wordAr ?? '',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: dark
                                        ? const Color(0xFFFFB74D)
                                        : const Color(0xFFD96400),
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    height: 1.15,
                                  ),
                                ),
                                if (!copy.isArabic && letter.wordEn != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    letter.wordEn!,
                                    style: TextStyle(
                                      color: mutedInkOf(context),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                // Letter name pill (like «باء» badge at the bottom of the screenshot)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: dark
                                        ? const Color(0xFF2D2640)
                                        : const Color(0xFFFFF8EC),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: gold.withValues(alpha: 0.75),
                                      width: 2,
                                    ),
                                  ),
                                  child: Text(
                                    letter.nameAr,
                                    style: TextStyle(
                                      color: dark
                                          ? const Color(0xFFFFD166)
                                          : const Color(0xFFD96400),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Big bouncy illustrated animal / object medallion
                          Expanded(
                            child: FloatingMotion(
                              distance: 6,
                              child: Container(
                                height: 152,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: dark
                                        ? const [
                                            Color(0xFF3A2D4D),
                                            Color(0xFF271F38),
                                          ]
                                        : const [
                                            Color(0xFFFFF7E0),
                                            Color(0xFFFFE7B8),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: gold.withValues(alpha: 0.45),
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: EmojiIcon(
                                  letter.wordEmoji ?? '🌟',
                                  size: 88,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Action row: Replay + Next Letter
                      Row(
                        children: [
                          Pressable(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.pop(context, _WordPopupAction.replay);
                            },
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: dark
                                    ? const Color(0xFF2D273E)
                                    : const Color(0xFFF3F4F8),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: hairlineOf(context),
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                Icons.refresh_rounded,
                                color: inkOf(context),
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Pressable(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.pop(context, _WordPopupAction.next);
                              },
                              child: Container(
                                height: 54,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF8BC34A),
                                      Color(0xFF558B2F),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF33691E),
                                      blurRadius: 0,
                                      offset: Offset(0, 4),
                                    ),
                                    BoxShadow(
                                      color: Color(0x33558B2F),
                                      blurRadius: 12,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      copy.t('الحرف الجاي', 'Next Letter'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 22,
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
