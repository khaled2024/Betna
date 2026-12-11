import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/kids_providers.dart';
import '../../logic/stars_provider.dart';
import '../../ui/time_up_screen.dart';
import '../data/memory_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';

/// Offline memory match. Play time uses the same daily kids-corner limit.
class MemoryGameScreen extends ConsumerStatefulWidget {
  const MemoryGameScreen({super.key, required this.level, this.seed});

  final int level;

  /// Fixed shuffle for tests. Null deals a new board every time.
  final int? seed;

  @override
  ConsumerState<MemoryGameScreen> createState() => _MemoryGameScreenState();
}

class _MemoryGameScreenState extends ConsumerState<MemoryGameScreen> {
  static const _breakSeconds = 20;
  static const _mismatchDelay = Duration(milliseconds: 800);

  late final WatchUsageNotifier _usage;
  late MemoryBoard _board;
  Timer? _ticker;
  Timer? _mismatch;
  var _ticks = 0;
  var _sinceBreak = 0;
  var _resting = false;
  var _restLeft = 0;
  var _leaving = false;
  var _celebrated = false;
  var _moves = 0;
  var _streak = 0;

  @override
  void initState() {
    super.initState();
    _usage = ref.read(watchUsageProvider.notifier);
    _board = _newBoard();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkTime();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _mismatch?.cancel();
    _usage.save();
    dismissGameToast();
    super.dispose();
  }

  int get _level {
    if (widget.level < 0) return 0;
    if (widget.level >= memoryPairCounts.length) {
      return memoryPairCounts.length - 1;
    }
    return widget.level;
  }

  MemoryBoard _newBoard() => MemoryBoard.deal(
    pairs: memoryPairCounts[_level],
    random: Random(widget.seed ?? DateTime.now().microsecondsSinceEpoch),
  );

  void _checkTime() {
    final settings = ref.read(kidSettingsProvider);
    if (!isTimeUp(
      settings,
      _usage.todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    )) {
      return;
    }
    _leaving = true;
    replaceKidsWithTimeUp(context);
  }

  void _onTick() {
    if (!mounted || _leaving) return;
    final settings = ref.read(kidSettingsProvider);
    if (_resting) {
      if (_restLeft > 0) setState(() => _restLeft--);
      return;
    }
    _ticks++;
    _usage.addSecond(persist: _ticks % 5 == 0);
    if (isTimeUp(
      settings,
      _usage.todaySeconds,
      bonusMinutes: ref.read(starsProvider).bonusMinutes,
    )) {
      _leaving = true;
      _usage.save();
      replaceKidsWithTimeUp(context);
      return;
    }
    if (settings.breakEveryMinutes > 0 &&
        ++_sinceBreak >= settings.breakEveryMinutes * 60) {
      _startRest();
    }
  }

  void _startRest() {
    _sinceBreak = 0;
    _mismatch?.cancel();
    HapticFeedback.mediumImpact();
    setState(() {
      _resting = true;
      _restLeft = _breakSeconds;
      if (_board.pendingMismatch) _board = _board.hideMismatch();
    });
  }

  void _endRest() {
    HapticFeedback.lightImpact();
    setState(() => _resting = false);
  }

  void _tap(int index) {
    if (_resting || _leaving || _board.won) return;
    final before = _board;
    final next = before.flip(index);
    if (identical(next, before)) return;
    setState(() => _board = next);
    final copy = ref.read(appCopyProvider);
    final face = next.cards[index].face;
    final matched = next.matched.length > before.matched.length;
    if (matched) {
      setState(() {
        _moves++;
        _streak++;
      });
      HapticFeedback.mediumImpact();
      showGameToast(context, emoji: face.emoji, message: copy.memoryMatchWord);
      if (next.won) _celebrate();
      return;
    }
    if (next.pendingMismatch) {
      setState(() {
        _moves++;
        _streak = 0;
      });
    }
    HapticFeedback.selectionClick();
    showGameToast(
      context,
      emoji: face.emoji,
      message: face.spoken(copy.isArabic),
    );
    if (!next.pendingMismatch) return;
    _mismatch?.cancel();
    _mismatch = Timer(_mismatchDelay, () {
      if (!mounted || _resting) return;
      setState(() => _board = _board.hideMismatch());
    });
  }

  void _celebrate() {
    if (_celebrated) return;
    _celebrated = true;
    final copy = ref.read(appCopyProvider);
    showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
    ref.read(gameProgressProvider.notifier).clearMemoryLevel(_level);
  }

  void _again() {
    _mismatch?.cancel();
    _celebrated = false;
    setState(() {
      _moves = 0;
      _streak = 0;
      _board = _newBoard();
    });
  }

  int? _secondsLeft() {
    final settings = ref.read(kidSettingsProvider);
    if (settings.dailyLimitMinutes == 0) return null;
    final limit =
        (settings.dailyLimitMinutes + ref.read(starsProvider).bonusMinutes) *
        60;
    return (limit - _usage.todaySeconds).clamp(0, limit);
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    ref.watch(watchUsageProvider);
    final left = _secondsLeft();
    final won = _board.won;
    final last = _level >= memoryPairCounts.length - 1;
    final matchedPairs = _board.matched.length;
    final totalPairs = memoryPairCounts[_level];
    final dark = isDarkOf(context);

    return PopScope(
      canPop: !_leaving,
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: GameWorld.arcade.gradient(dark),
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: GameWorldBackdrop(world: GameWorld.arcade, dark: dark),
              ),
              SafeArea(
            child: Stack(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = memoryGridColumns(
                      constraints.maxWidth,
                      _board.cards.length,
                    );
                    final gridWidth = min(
                      constraints.maxWidth - 28,
                      columns * 168 + (columns - 1) * 12,
                    ).toDouble();
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 0, 16, 0),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: accent,
                                ),
                                tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                              ),
                              Expanded(
                                child: Text(
                                  copy.memoryLevelName(_level),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: inkOf(context),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (left != null && left <= 10 * 60)
                                Text(
                                  copy.minutesLeftShort((left / 60).ceil()),
                                  style: TextStyle(
                                    color: accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            KidsRoundDots(
                              filled: matchedPairs,
                              total: totalPairs,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: dark
                                    ? Colors.white.withValues(alpha: 0.09)
                                    : Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                copy.t('محاولات: $_moves', 'Moves: $_moves'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: inkOf(context),
                                ),
                              ),
                            ),
                            if (_streak >= 2) ...[
                              const SizedBox(width: 6),
                              ArcadeStreakBadge(streak: _streak),
                            ],
                          ],
                        ),
                        Expanded(
                          child: Center(
                            child: SizedBox(
                              width: gridWidth,
                              child: GridView.builder(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 12,
                                    ),
                                itemCount: _board.cards.length,
                                itemBuilder: (context, index) {
                                  final card = _board.cards[index];
                                  final matched = _board.matched.contains(
                                    card.pair,
                                  );
                                  return _FlipCard(
                                    key: ValueKey('memory-card-$index'),
                                    faceUp: _board.isFaceUp(index),
                                    matched: matched,
                                    emoji: card.face.emoji,
                                    spoken: card.face.spoken(copy.isArabic),
                                    hiddenLabel: copy.memoryCardHidden,
                                    accent: accent,
                                    onTap: won || _resting
                                        ? null
                                        : () => _tap(index),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        if (won)
                          KidsWinBar(
                            accent: accent,
                            onAgain: _again,
                            onNext: last
                                ? null
                                : () => Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          MemoryGameScreen(level: _level + 1),
                                    ),
                                  ),
                          ),
                      ],
                    );
                  },
                ),
                if (_resting)
                  _GameEyeRest(
                    secondsLeft: _restLeft,
                    onResume: _restLeft == 0 ? _endRest : null,
                  ),
                if (ref.watch(kidSettingsProvider).isNight(DateTime.now()))
                  const IgnorePointer(
                    child: ColoredBox(color: Color(0x4D2A1400)),
                  ),
              ],
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlipCard extends StatefulWidget {
  const _FlipCard({
    super.key,
    required this.faceUp,
    required this.matched,
    required this.emoji,
    required this.spoken,
    required this.hiddenLabel,
    required this.accent,
    required this.onTap,
  });

  final bool faceUp;
  final bool matched;
  final String emoji;
  final String spoken;
  final String hiddenLabel;
  final Color accent;
  final VoidCallback? onTap;

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: widget.faceUp ? 1 : 0,
  );

  @override
  void didUpdateWidget(_FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.faceUp == widget.faceUp) return;
    _controller.duration = reduceMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 320);
    widget.faceUp ? _controller.forward() : _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.faceUp ? widget.spoken : widget.hiddenLabel,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final angle = _controller.value * pi;
            final past = angle > pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(past ? angle - pi : angle),
              child: past
                  ? _CardFace(
                      emoji: widget.emoji,
                      matched: widget.matched,
                      accent: widget.accent,
                    )
                  : _CardBack(accent: widget.accent),
            );
          },
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.emoji,
    required this.matched,
    required this.accent,
  });

  final String emoji;
  final bool matched;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return AnimatedContainer(
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 240),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: matched
              ? (dark
                    ? [
                        Color.lerp(const Color(0xFF261F38), accent, 0.32)!,
                        Color.lerp(const Color(0xFF1F1A2C), accent, 0.18)!,
                      ]
                    : [
                        Color.lerp(accent, Colors.white, 0.72)!,
                        Color.lerp(accent, Colors.white, 0.88)!,
                      ])
              : (dark
                    ? const [Color(0xFF282238), Color(0xFF1F1A2B)]
                    : const [Colors.white, Color(0xFFFFF8F2)]),
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: matched
              ? accent.withValues(alpha: dark ? 0.72 : 0.55)
              : (dark ? const Color(0xFF3E3554) : const Color(0x22FFFFFF)),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: matched
                ? const Color(0xFFE0A82E)
                : (dark ? const Color(0xFF0D0A14) : const Color(0xFFCFC6DC)),
            blurRadius: 0,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: matched
                ? accent.withValues(alpha: 0.3)
                : (dark ? const Color(0x48000000) : const Color(0x222A1E3C)),
            blurRadius: matched ? 18 : 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FittedBox(
          child: AnimatedScale(
            scale: matched ? 1.05 : 1,
            duration: Duration(milliseconds: reduceMotion(context) ? 0 : 240),
            child: EmojiIcon(emoji, size: 64),
          ),
        ),
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final deep = Color.lerp(accent, const Color(0xFF1A1025), 0.28) ?? accent;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, Colors.white, 0.2)!,
            accent,
            deep,
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: deep,
            blurRadius: 0,
            offset: const Offset(0, 5),
          ),
          const BoxShadow(
            color: Color(0x282A1E3C),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle inner foil frame
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameEyeRest extends StatelessWidget {
  const _GameEyeRest({required this.secondsLeft, required this.onResume});

  final int secondsLeft;
  final VoidCallback? onResume;

  @override
  Widget build(BuildContext context) {
    final copy = currentAppCopy();
    final done = secondsLeft == 0;
    return ColoredBox(
      color: const Color(0xFF4FACFE),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              EmojiIcon(done ? '🤩' : '👀', size: 96),
              const SizedBox(height: 16),
              Text(
                done ? copy.eyeBreakGreatJob : copy.eyeBreak,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                done ? copy.eyeBreakRested : copy.eyeBreakLookAway,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 17),
              ),
              const SizedBox(height: 28),
              Text(
                '$secondsLeft',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (done)
                GlowButton(
                  label: copy.letsContinue,
                  colors: const [Colors.white],
                  foreground: const Color(0xFF1F1B24),
                  onTap: onResume,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
