import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../data/islamic_story.dart';
import 'islamic_story_screen.dart';

const _accent = Color(0xFF1F6F5B);
const _gold = Color(0xFFC4A15A);
const _gameRounds = 8;

/// Prophet order and the short clue a child sees. Companions are not included.
const _clues = <_Clue>[
  _Clue('islamic_adam', 'أول إنسان', 'First person'),
  _Clue('islamic_idris', 'أول واحد كتب', 'First to write'),
  _Clue('islamic_nuh', 'السفينة', 'The ark'),
  _Clue('islamic_hud', 'الريح', 'The wind'),
  _Clue('islamic_salih', 'الناقة', 'The camel'),
  _Clue('islamic_ibrahim', 'خليل الله', 'Close to God'),
  _Clue('islamic_lut', 'ابن أخو إبراهيم', "Ibrahim's nephew"),
  _Clue('islamic_ismail', 'الابن الكبير', 'The older son'),
  _Clue('islamic_ishaq', 'الابن الأصغر', 'The younger son'),
  _Clue('islamic_yaqub', 'ابن إسحاق', "Ishaq's son"),
  _Clue('islamic_yusuf', 'ابن يعقوب', "Yaqub's son"),
  _Clue('islamic_ayyub', 'صبر كتير', 'Very patient'),
  _Clue('islamic_dhul_kifl', 'كان صابر', 'He stayed patient'),
  _Clue('islamic_shuaib', 'قبل موسى', 'Before Musa'),
  _Clue('islamic_harun', 'الأخ الكبير', 'The older brother'),
  _Clue('islamic_musa', 'العصا', 'The staff'),
  _Clue('islamic_dawud', 'صوت حلو', 'A beautiful voice'),
  _Clue('islamic_sulaiman', 'ابن داود', "Dawud's son"),
  _Clue('islamic_ilyas', 'دعا قومه', 'He called his people'),
  _Clue('islamic_alyasa', 'بعد إلياس', 'After Ilyas'),
  _Clue('islamic_yunus', 'الحوت', 'The whale'),
  _Clue('islamic_zakariyya', 'أبو يحيى', "Yahya's father"),
  _Clue('islamic_yahya', 'ابن زكريا', "Zakariyya's son"),
  _Clue('islamic_isa', 'ابن مريم', "Maryam's son"),
  _Clue('islamic_muhammad', 'آخر الأنبياء', 'Last prophet'),
];

void openProphetWhoGame(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const _ProphetWhoGameScreen()),
);

class _Clue {
  const _Clue(this.id, this.hintAr, this.hintEn);

  final String id;
  final String hintAr;
  final String hintEn;
}

class _ProphetCard {
  const _ProphetCard(this.story, this.hintAr, this.hintEn);

  final IslamicStory story;
  final String hintAr;
  final String hintEn;
}

class _Round {
  const _Round({
    required this.story,
    required this.hintAr,
    required this.hintEn,
    required this.choices,
  });

  final IslamicStory story;
  final String hintAr;
  final String hintEn;
  final List<IslamicStory> choices;
}

enum _NameTone { plain, correct, wrong, answer }

class _ProphetWhoGameScreen extends ConsumerStatefulWidget {
  const _ProphetWhoGameScreen();

  @override
  ConsumerState<_ProphetWhoGameScreen> createState() =>
      _ProphetWhoGameScreenState();
}

class _ProphetWhoGameScreenState extends ConsumerState<_ProphetWhoGameScreen>
    with TickerProviderStateMixin {
  final _random = math.Random();
  final _answerKey = GlobalKey();
  final _nextKey = GlobalKey();

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  Timer? _advance;
  List<_ProphetCard> _pool = const [];
  List<_Round> _rounds = const [];
  List<bool?> _marks = const [];
  var _loading = true;
  var _failed = false;
  var _finished = false;
  var _locked = false;
  var _showAnswer = false;
  var _index = 0;
  var _score = 0;
  int? _picked;
  bool? _pickedCorrect;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _advance?.cancel();
    _pop.dispose();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final catalog = await IslamicStoriesCatalog.load();
      final byId = {
        for (final story in catalog.stories)
          if (story.isProphet) story.id: story,
      };
      final pool = [
        for (final clue in _clues)
          if (byId[clue.id] != null)
            _ProphetCard(byId[clue.id]!, clue.hintAr, clue.hintEn),
      ];
      if (!mounted) return;
      if (pool.length < 3) {
        setState(() {
          _loading = false;
          _failed = true;
          _pool = pool;
          _rounds = const [];
        });
        return;
      }
      setState(() {
        _pool = pool;
        _loading = false;
        _failed = false;
        _start(pool);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    _load();
  }

  void _start(List<_ProphetCard> pool) {
    _advance?.cancel();
    _rounds = _deal(pool);
    _marks = List<bool?>.filled(_rounds.length, null);
    _index = 0;
    _score = 0;
    _finished = false;
    _locked = false;
    _showAnswer = false;
    _picked = null;
    _pickedCorrect = null;
  }

  List<_Round> _deal(List<_ProphetCard> pool) {
    final order = [...pool]..shuffle(_random);
    final count = math.min(_gameRounds, order.length);
    return [for (final card in order.take(count)) _roundFor(card, pool)];
  }

  _Round _roundFor(_ProphetCard card, List<_ProphetCard> pool) {
    final distractors = [
      for (final other in pool)
        if (other.story.id != card.story.id) other.story,
    ]..shuffle(_random);
    final choices = <IslamicStory>[card.story, distractors[0], distractors[1]]
      ..shuffle(_random);
    return _Round(
      story: card.story,
      hintAr: card.hintAr,
      hintEn: card.hintEn,
      choices: choices,
    );
  }

  void _replay() {
    if (_pool.length < 3) return;
    _pop.reset();
    _shake.reset();
    setState(() => _start(_pool));
  }

  void _pick(int choice) {
    if (_locked || _finished || _index >= _rounds.length) return;
    final round = _rounds[_index];
    final story = round.choices[choice];
    final correct = story.id == round.story.id;
    setState(() {
      _locked = true;
      _picked = choice;
      _pickedCorrect = correct;
      _marks[_index] = correct;
      if (correct) _score += 1;
    });
    if (correct) {
      HapticFeedback.lightImpact();
      if (reduceMotion(context)) {
        _armAdvance();
      } else {
        _pop.forward(from: 0).whenComplete(() {
          if (mounted) _goNext();
        });
      }
      return;
    }
    if (reduceMotion(context)) {
      _reveal();
    } else {
      _shake.forward(from: 0).whenComplete(() {
        if (mounted) _reveal();
      });
    }
  }

  void _armAdvance() {
    _advance?.cancel();
    _advance = Timer(const Duration(milliseconds: 480), () {
      if (mounted) _goNext();
    });
  }

  void _reveal() {
    if (!mounted || _showAnswer) return;
    setState(() => _showAnswer = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node = _answerKey.currentContext;
      if (node == null || !mounted) return;
      Scrollable.ensureVisible(
        node,
        alignment: 0.35,
        duration: Duration(milliseconds: reduceMotion(context) ? 0 : 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _goNext() {
    if (!mounted || !_locked) return;
    _advance?.cancel();
    _pop.reset();
    _shake.reset();
    setState(() {
      _locked = false;
      if (_index + 1 >= _rounds.length) {
        _finished = true;
        return;
      }
      _index += 1;
      _picked = null;
      _pickedCorrect = null;
      _showAnswer = false;
    });
  }

  /// Last prophet the child named correctly, or the final round if none were.
  IslamicStory? get _storyToOpen {
    if (_rounds.isEmpty) return null;
    for (var i = _marks.length - 1; i >= 0; i--) {
      if (_marks[i] == true && i < _rounds.length) return _rounds[i].story;
    }
    return _rounds.last.story;
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final subtitle = _finished
        ? copy.t('خلصت الجولات', 'The rounds are done')
        : _loading
        ? copy.t('لعبة خفيفة عن الأنبياء', 'A little game about the prophets')
        : copy.t('اختار الاسم الصح', 'Pick the right name');

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          final short = constraints.maxHeight < 700;
          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: ScreenHeader(
                  title: copy.t('مين ده؟', 'Who is this?'),
                  subtitle: subtitle,
                  emoji: '❓',
                  pastel: Pastel.fromAccent(_accent),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    28 + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: _body(copy, wide: wide, short: short),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _body(AppCopy copy, {required bool wide, required bool short}) {
    if (_loading) return _LoadingNote(copy: copy);
    if (_failed || _rounds.isEmpty) {
      return _UnavailableNote(copy: copy, onRetry: _retry);
    }
    if (_finished) return _scoreBoard(copy);
    return _play(copy, wide: wide, short: short);
  }

  Widget _play(AppCopy copy, {required bool wide, required bool short}) {
    final round = _rounds[_index];
    final calm = reduceMotion(context);
    final coverHeight = short ? 132.0 : (wide ? 210.0 : 176.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: Duration(milliseconds: calm ? 0 : 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _ClueCard(
            key: ValueKey(round.story.id),
            copy: copy,
            round: round,
            index: _index,
            total: _rounds.length,
            marks: _marks,
            coverHeight: coverHeight,
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Center(
            child: Semantics(
              liveRegion: _feedback(copy).isNotEmpty,
              child: Text(
                _feedback(copy),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                  color: _pickedCorrect == true ? _accent : _goldInk(context),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        for (var i = 0; i < round.choices.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _motion(
            pop: _picked == i && _pickedCorrect == true,
            shake: _picked == i && _pickedCorrect == false,
            child: _NameButton(
              key: _showAnswer && round.choices[i].id == round.story.id
                  ? _answerKey
                  : null,
              label: round.choices[i].title,
              enabled: !_locked,
              tone: _tone(i, round),
              semanticLabel: _choiceLabel(copy, i, round),
              onTap: () => _pick(i),
            ),
          ),
        ],
        if (_showAnswer) ...[
          const SizedBox(height: 12),
          _WideButton(
            key: _nextKey,
            label: _index + 1 >= _rounds.length
                ? copy.t('شوف النتيجة', 'See the score')
                : copy.t('التالي', 'Next'),
            color: _accent,
            onTap: _goNext,
          ),
        ],
      ],
    );
  }

  Widget _motion({
    required bool pop,
    required bool shake,
    required Widget child,
  }) {
    if (reduceMotion(context) || (!pop && !shake)) return child;
    final animation = pop ? _pop : _shake;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        if (pop) {
          final scale = 1 + 0.14 * math.sin(_pop.value * math.pi);
          return Transform.scale(scale: scale, child: child);
        }
        final t = _shake.value;
        final dx = math.sin(t * math.pi * 4) * 6 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }

  _NameTone _tone(int index, _Round round) {
    final picked = _picked == index;
    final isAnswer = round.choices[index].id == round.story.id;
    if (_pickedCorrect == true && picked) return _NameTone.correct;
    if (_pickedCorrect == false && picked) return _NameTone.wrong;
    if (_showAnswer && isAnswer) return _NameTone.answer;
    return _NameTone.plain;
  }

  String _choiceLabel(AppCopy copy, int index, _Round round) {
    final title = round.choices[index].title;
    final revealed = _showAnswer && round.choices[index].id == round.story.id;
    if (!revealed) return title;
    return copy.t('الاسم الصح: $title', 'The right name: $title');
  }

  String _feedback(AppCopy copy) {
    if (_index < 0 || _index >= _rounds.length) return '';
    final title = _rounds[_index].story.title;
    if (_pickedCorrect == true) return copy.t('صح!', 'Yes!');
    if (_showAnswer) {
      return copy.t('الاسم الصح: $title', 'The right name: $title');
    }
    return '';
  }

  Widget _scoreBoard(AppCopy copy) {
    final total = _rounds.length;
    final story = _storyToOpen;
    final perfect = total > 0 && _score == total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: ExcludeSemantics(
            child: Container(
              width: 124,
              height: 124,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accent,
                border: Border.all(
                  color: perfect ? _gold : Colors.white,
                  width: 4,
                ),
                boxShadow: softShadowOf(context),
              ),
              alignment: Alignment.center,
              child: Text(
                copy.t(_east(_score), '$_score'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          copy.t('${_east(_score)} من ${_east(total)}', '$_score of $total'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: inkOf(context),
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < total; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    AppIcons.star,
                    size: 22,
                    color: _marks[i] == true ? _gold : hairlineOf(context),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _cheer(copy, _score, total),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: mutedInkOf(context),
            height: 1.35,
          ),
        ),
        const SizedBox(height: 20),
        _WideButton(
          label: copy.t('العب تاني', 'Play again'),
          color: _accent,
          icon: AppIcons.retry,
          onTap: _replay,
        ),
        if (story != null) ...[
          const SizedBox(height: 12),
          _StoryButton(copy: copy, story: story),
        ],
      ],
    );
  }

  String _cheer(AppCopy copy, int score, int total) {
    if (total > 0 && score == total) {
      return copy.t('كل الإجابات صح', 'Every answer was right');
    }
    if (total > 0 && score * 4 >= total * 3) {
      return copy.t('إجابات كتير صح', 'Lots of right answers');
    }
    if (total > 0 && score * 2 >= total) {
      return copy.t('بداية حلوة', 'A nice start');
    }
    return copy.t('نقدر نحاول تاني', 'We can try again');
  }
}

class _ClueCard extends StatelessWidget {
  const _ClueCard({
    super.key,
    required this.copy,
    required this.round,
    required this.index,
    required this.total,
    required this.marks,
    required this.coverHeight,
  });

  final AppCopy copy;
  final _Round round;
  final int index;
  final int total;
  final List<bool?> marks;
  final double coverHeight;

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotion(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        color: cardColorOf(context),
        borderRadius: BorderRadius.circular(26),
        boxShadow: softShadowOf(context),
        border: isDarkOf(context)
            ? Border.all(color: hairlineOf(context))
            : null,
      ),
      child: Column(
        children: [
          Text(
            copy.t(
              'الجولة ${_east(index + 1)} من ${_east(total)}',
              'Round ${index + 1} of $total',
            ),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: mutedInkOf(context),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < total; i++)
                AnimatedContainer(
                  duration: Duration(milliseconds: calm ? 0 : 220),
                  width: i == index ? 22 : 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: _markColor(context, i),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _ClueCover(story: round.story, height: coverHeight),
          const SizedBox(height: 14),
          Text(
            copy.t('التلميح', 'Clue'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _goldInk(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy.t(round.hintAr, round.hintEn),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: coverHeight < 150 ? 26 : 30,
              fontWeight: FontWeight.w800,
              color: inkOf(context),
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  Color _markColor(BuildContext context, int i) {
    final mark = i < marks.length ? marks[i] : null;
    if (mark == true) return _accent;
    if (mark == false) return _gold;
    if (i == index) return _accent;
    return hairlineOf(context);
  }
}

class _ClueCover extends StatefulWidget {
  const _ClueCover({required this.story, required this.height});

  final IslamicStory story;
  final double height;

  @override
  State<_ClueCover> createState() => _ClueCoverState();
}

class _ClueCoverState extends State<_ClueCover> {
  var _photo = true;

  @override
  void didUpdateWidget(covariant _ClueCover old) {
    super.didUpdateWidget(old);
    if (old.story.id != widget.story.id) _photo = true;
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final height = widget.height;
    final width = height * 0.78;
    return SizedBox(
      width: width,
      height: height + 18,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: softShadowOf(context),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _gold, width: 3),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/islamic_stories/magazines/${story.id}/000.jpg',
                fit: BoxFit.cover,
                cacheWidth: 520,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) {
                  if (_photo) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _photo) setState(() => _photo = false);
                    });
                  }
                  return ColoredBox(
                    color: _accent.withValues(alpha: 0.12),
                    child: Center(
                      child: EmojiIcon(story.emoji, size: height * 0.46),
                    ),
                  );
                },
              ),
            ),
          ),
          if (_photo)
            Positioned(
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: cardColorOf(context),
                  shape: BoxShape.circle,
                  border: Border.all(color: _gold, width: 2),
                  boxShadow: softShadowOf(context),
                ),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(child: EmojiIcon(story.emoji, size: 28)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NameButton extends StatefulWidget {
  const _NameButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.tone,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final _NameTone tone;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  State<_NameButton> createState() => _NameButtonState();
}

class _NameButtonState extends State<_NameButton> {
  var _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(covariant _NameButton old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final calm = reduceMotion(context);
    final tone = widget.tone;
    final showMark = tone == _NameTone.correct || tone == _NameTone.answer;
    final markColor = tone == _NameTone.correct
        ? Colors.white
        : _goldInk(context);
    final textColor = switch (tone) {
      _NameTone.correct => Colors.white,
      _NameTone.answer => _goldInk(context),
      _ => inkOf(context),
    };
    final dim = !widget.enabled && tone == _NameTone.plain;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => _setPressed(true) : null,
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: widget.enabled
            ? () {
                _setPressed(false);
                widget.onTap();
              }
            : null,
        child: AnimatedOpacity(
          opacity: dim ? 0.46 : 1,
          duration: Duration(milliseconds: calm ? 0 : 180),
          child: AnimatedScale(
            scale: _pressed && !calm ? 0.96 : 1,
            duration: Duration(milliseconds: calm ? 0 : (_pressed ? 100 : 240)),
            curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
            child: AnimatedContainer(
              duration: Duration(milliseconds: calm ? 0 : 180),
              constraints: const BoxConstraints(minHeight: 76),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: _nameDecoration(context, tone),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    if (showMark) ...[
                      Icon(AppIcons.check, color: markColor, size: 24),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (showMark) const SizedBox(width: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

BoxDecoration _nameDecoration(BuildContext context, _NameTone tone) {
  final radius = BorderRadius.circular(22);
  return switch (tone) {
    _NameTone.correct => BoxDecoration(
      color: _accent,
      borderRadius: radius,
      boxShadow: softShadowOf(context),
    ),
    _NameTone.wrong => BoxDecoration(
      color: cardColorOf(context),
      borderRadius: radius,
      border: Border.all(color: warningOf(context), width: 2.5),
    ),
    _NameTone.answer => BoxDecoration(
      color: _gold.withValues(alpha: isDarkOf(context) ? 0.2 : 0.16),
      borderRadius: radius,
      border: Border.all(color: _gold, width: 3),
      boxShadow: softShadowOf(context),
    ),
    _NameTone.plain => BoxDecoration(
      color: cardColorOf(context),
      borderRadius: radius,
      boxShadow: softShadowOf(context),
      border: isDarkOf(context) ? Border.all(color: hairlineOf(context)) : null,
    ),
  };
}

class _WideButton extends StatelessWidget {
  const _WideButton({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryButton extends StatelessWidget {
  const _StoryButton({required this.copy, required this.story});

  final AppCopy copy;
  final IslamicStory story;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => openIslamicStory(context, story),
      child: Container(
        constraints: const BoxConstraints(minHeight: 84),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardColorOf(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _gold, width: 2),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 56,
                height: 56,
                child: Center(child: EmojiIcon(story.emoji, size: 32)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t('افتح قصته', 'Open his story'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _goldInk(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    story.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: inkOf(context),
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingNote extends StatelessWidget {
  const _LoadingNote({required this.copy});

  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          const CupertinoActivityIndicator(radius: 14),
          const SizedBox(height: 14),
          Text(
            copy.t('بنجهز اللعبة', 'Getting the game ready'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: mutedInkOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnavailableNote extends StatelessWidget {
  const _UnavailableNote({required this.copy, required this.onRetry});

  final AppCopy copy;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 36),
      child: Column(
        children: [
          Text(
            copy.t('اللعبة مش جاهزة دلوقتي', 'The game is not ready right now'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: inkOf(context),
            ),
          ),
          const SizedBox(height: 16),
          _WideButton(
            label: copy.t('حاول تاني', 'Try again'),
            color: _accent,
            icon: AppIcons.retry,
            onTap: onRetry,
          ),
        ],
      ),
    );
  }
}

Color _goldInk(BuildContext context) =>
    isDarkOf(context) ? const Color(0xFFE7C56A) : const Color(0xFF8A6A12);

String _east(int value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .split('')
      .map((digit) => digits[int.parse(digit)])
      .join();
}
