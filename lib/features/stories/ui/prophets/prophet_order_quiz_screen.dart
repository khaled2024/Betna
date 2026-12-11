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
import 'prophets_path_screen.dart';

/// Lifetime order used to teach who came first.
/// Harun is before Musa because he is the older brother.
/// This is not the order the names appear in the Quran.
const _orderIds = <String>[
  'islamic_adam',
  'islamic_idris',
  'islamic_nuh',
  'islamic_hud',
  'islamic_salih',
  'islamic_ibrahim',
  'islamic_lut',
  'islamic_ismail',
  'islamic_ishaq',
  'islamic_yaqub',
  'islamic_yusuf',
  'islamic_ayyub',
  'islamic_dhul_kifl',
  'islamic_shuaib',
  'islamic_harun',
  'islamic_musa',
  'islamic_dawud',
  'islamic_sulaiman',
  'islamic_ilyas',
  'islamic_alyasa',
  'islamic_yunus',
  'islamic_zakariyya',
  'islamic_yahya',
  'islamic_isa',
  'islamic_muhammad',
];

const _roundCount = 8;
const _accent = Color(0xFF1F6F5B);
const _gold = Color(0xFFC4A15A);

void openProphetOrderQuiz(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const _ProphetOrderQuizScreen()),
);

class _Round {
  const _Round({
    required this.anchor,
    required this.askBefore,
    required this.answer,
    required this.choices,
  });

  final int anchor;
  final bool askBefore;
  final int answer;
  final List<int> choices;
}

enum _NameTone { plain, correct, wrong, answer }

class _ProphetOrderQuizScreen extends ConsumerStatefulWidget {
  const _ProphetOrderQuizScreen();

  @override
  ConsumerState<_ProphetOrderQuizScreen> createState() =>
      _ProphetOrderQuizScreenState();
}

class _ProphetOrderQuizScreenState
    extends ConsumerState<_ProphetOrderQuizScreen>
    with TickerProviderStateMixin {
  final _rng = math.Random();
  final _answerKey = GlobalKey();

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  Timer? _advance;
  List<IslamicStory> _prophets = const [];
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
      final byId = {for (final story in catalog.prophets) story.id: story};
      final prophets = <IslamicStory>[
        for (final id in _orderIds)
          if (byId[id] != null) byId[id]!,
      ];
      if (!mounted) return;
      if (prophets.length < _roundCount + 1) {
        setState(() {
          _loading = false;
          _failed = true;
          _prophets = prophets;
          _rounds = const [];
        });
        return;
      }
      setState(() {
        _prophets = prophets;
        _loading = false;
        _failed = false;
        _start(prophets.length);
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

  void _start(int count) {
    _advance?.cancel();
    _rounds = _deal(count, _rng);
    _marks = List<bool?>.filled(_rounds.length, null);
    _index = 0;
    _score = 0;
    _finished = false;
    _locked = false;
    _showAnswer = false;
    _picked = null;
    _pickedCorrect = null;
  }

  void _replay() {
    if (_prophets.length < _roundCount + 1) return;
    _pop.reset();
    _shake.reset();
    setState(() => _start(_prophets.length));
  }

  void _pick(int choice) {
    if (_locked || _finished || _index >= _rounds.length) return;
    final round = _rounds[_index];
    final correct = round.choices[choice] == round.answer;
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
    HapticFeedback.lightImpact();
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

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final subtitle = _finished
        ? copy.t('خلصت الجولات', 'The rounds are done')
        : _loading
        ? copy.t('لعبة خفيفة عن الترتيب', 'A little game about the order')
        : copy.t('مين جه قبل ومين جه بعد', 'Who came before and after');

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
                  title: copy.t('ترتيب الأنبياء', 'Prophet order'),
                  subtitle: subtitle,
                  emoji: '🔢',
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
    return _play(copy, short: short);
  }

  Widget _play(AppCopy copy, {required bool short}) {
    final round = _rounds[_index];
    final calm = reduceMotion(context);
    final coverHeight = short ? 132.0 : 176.0;
    final anchor = _prophets[round.anchor];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSwitcher(
          duration: Duration(milliseconds: calm ? 0 : 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _QuestionCard(
            key: ValueKey('$_index-${round.anchor}-${round.askBefore}'),
            copy: copy,
            story: anchor,
            question: round.askBefore
                ? copy.t(
                    'مين جه قبل ${_shortName(anchor.title)}؟',
                    'Who came before ${_shortName(anchor.title)}?',
                  )
                : copy.t(
                    'مين جه بعد ${_shortName(anchor.title)}؟',
                    'Who came after ${_shortName(anchor.title)}?',
                  ),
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
              key: _showAnswer && round.choices[i] == round.answer
                  ? _answerKey
                  : null,
              label: _prophets[round.choices[i]].title,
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
    final isAnswer = round.choices[index] == round.answer;
    if (_pickedCorrect == true && picked) return _NameTone.correct;
    if (_pickedCorrect == false && picked) return _NameTone.wrong;
    if (_showAnswer && isAnswer) return _NameTone.answer;
    return _NameTone.plain;
  }

  String _choiceLabel(AppCopy copy, int index, _Round round) {
    final title = _prophets[round.choices[index]].title;
    final revealed = _showAnswer && round.choices[index] == round.answer;
    if (!revealed) return title;
    return copy.t('الاسم الصح: $title', 'The right name: $title');
  }

  String _feedback(AppCopy copy) {
    if (_index < 0 || _index >= _rounds.length) return '';
    final title = _prophets[_rounds[_index].answer].title;
    if (_pickedCorrect == true) return copy.t('صح!', 'Yes!');
    if (_showAnswer) {
      return copy.t(
        'الإجابة غلط. الاسم الصح: $title',
        'Wrong. The right name: $title',
      );
    }
    return '';
  }

  Widget _scoreBoard(AppCopy copy) {
    final total = _rounds.length;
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
        const SizedBox(height: 12),
        _WideButton(
          label: copy.t('شوف الطريق', 'See the path'),
          color: _gold,
          onTap: () => openProphetsPath(context),
        ),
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

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    super.key,
    required this.copy,
    required this.story,
    required this.question,
    required this.index,
    required this.total,
    required this.marks,
    required this.coverHeight,
  });

  final AppCopy copy;
  final IslamicStory story;
  final String question;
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
          _Cover(story: story, height: coverHeight),
          const SizedBox(height: 14),
          Text(
            _shortName(story.title),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _goldInk(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            question,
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

class _Cover extends StatefulWidget {
  const _Cover({required this.story, required this.height});

  final IslamicStory story;
  final double height;

  @override
  State<_Cover> createState() => _CoverState();
}

class _CoverState extends State<_Cover> {
  var _photo = true;

  @override
  void didUpdateWidget(covariant _Cover old) {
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

List<_Round> _deal(int count, math.Random rng) {
  final edges = [for (var i = 0; i < count - 1; i++) i]..shuffle(rng);
  return [
    for (final earlier in edges.take(_roundCount))
      _makeRound(earlier, count, rng),
  ];
}

_Round _makeRound(int earlier, int count, math.Random rng) {
  final later = earlier + 1;
  final askBefore = rng.nextBool();
  final anchor = askBefore ? later : earlier;
  final answer = askBefore ? earlier : later;
  final pool = [
    for (var i = 0; i < count; i++)
      if (i != answer && i != anchor) i,
  ]..shuffle(rng);
  final choices = [answer, pool[0], pool[1]]..shuffle(rng);
  return _Round(
    anchor: anchor,
    askBefore: askBefore,
    answer: answer,
    choices: choices,
  );
}

String _shortName(String title) {
  return title
      .replaceAll('عليه السلام', '')
      .replaceAll('ﷺ', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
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
