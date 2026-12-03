import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/motion.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/kids_providers.dart';
import '../../logic/stars_provider.dart';
import '../../ui/time_up_screen.dart';
import '../data/snakes_game.dart';
import '../logic/games_provider.dart';
import 'game_toast.dart';
import 'kids_play_frame.dart';
import 'snakes_board_painter.dart';

/// Classic 100-square snakes & ladders, styled like the reference board.
class SnakesGameScreen extends ConsumerStatefulWidget {
  const SnakesGameScreen({super.key, this.seed});

  final int? seed;

  @override
  ConsumerState<SnakesGameScreen> createState() => _SnakesGameScreenState();
}

class _SnakesGameScreenState extends ConsumerState<SnakesGameScreen>
    with SingleTickerProviderStateMixin {
  late final Random _rng = Random(
    widget.seed ?? DateTime.now().microsecondsSinceEpoch,
  );
  late final WatchUsageNotifier _usage;
  Timer? _ticker;
  var _ticks = 0;
  var _board = const SnakesBoard();
  var _lastRoll = 0;
  var _rolling = false;
  var _won = false;
  var _leaving = false;
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    _usage = ref.read(watchUsageProvider.notifier);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _leaving) return;
      _ticks++;
      _usage.addSecond(persist: _ticks % 5 == 0);
      final settings = ref.read(kidSettingsProvider);
      if (isTimeUp(
        settings,
        _usage.todaySeconds,
        bonusMinutes: ref.read(starsProvider).bonusMinutes,
      )) {
        _leaving = true;
        _usage.save();
        replaceKidsWithTimeUp(context);
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _usage.save();
    _bounce.dispose();
    dismissGameToast();
    super.dispose();
  }

  Future<void> _roll() async {
    if (_rolling || _won) return;
    setState(() => _rolling = true);
    HapticFeedback.mediumImpact();
    final turn = _board.roll(random: _rng);
    setState(() => _lastRoll = turn.roll);
    await _bounce.forward(from: 0);
    if (!mounted) return;
    final copy = ref.read(appCopyProvider);
    setState(() {
      _board = _board.apply(turn);
      _rolling = false;
      _won = turn.won;
    });
    if (turn.climbed) {
      showGameToast(context, emoji: '🪜', message: copy.snakesLadderToast);
    } else if (turn.slid) {
      showGameToast(context, emoji: '🐍', message: copy.snakesSnakeToast);
    } else if (turn.landed == turn.from && turn.from != 0) {
      showGameToast(context, emoji: '🎲', message: copy.snakesStayToast);
    }
    if (turn.won) {
      showGameToast(context, emoji: '🎉', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).addSnakesWin();
    }
  }

  void _again() {
    setState(() {
      _board = const SnakesBoard();
      _lastRoll = 0;
      _rolling = false;
      _won = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFF7EC8E3)),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        AppIcons.close,
                        color: Color(0xFF0D47A1),
                      ),
                      tooltip: copy.g('ارجعي', 'ارجع', 'Back'),
                    ),
                    Expanded(
                      child: Text(
                        copy.snakesGameTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF0D3B66),
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final side = min(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      return Center(
                        child: SizedBox(
                          width: side,
                          height: side,
                          child: AnimatedBuilder(
                            animation: _bounce,
                            builder: (context, _) => CustomPaint(
                              painter: SnakesBoardPainter(
                                cell: _board.displayCell,
                                tokenT: _bounce.value,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (!_won)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: Row(
                    children: [
                      _RollButton(
                        spinning: _rolling,
                        bounce: _bounce,
                        onTap: _rolling ? null : _roll,
                      ),
                      const SizedBox(width: 10),
                      _RollPill(value: _lastRoll),
                      const Spacer(),
                    ],
                  ),
                ),
              if (_won) KidsWinBar(accent: accent, onAgain: _again),
            ],
          ),
        ),
      ),
    );
  }
}

class _RollButton extends StatelessWidget {
  const _RollButton({
    required this.spinning,
    required this.bounce,
    required this.onTap,
  });

  final bool spinning;
  final Animation<double> bounce;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: bounce,
        builder: (context, child) {
          final squash = spinning ? 1 - 0.06 * sin(bounce.value * pi) : 1.0;
          return Transform.scale(scale: squash, child: child);
        },
        child: Container(
          width: 78,
          height: 78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4FC3F7), Color(0xFF1565C0)],
            ),
            border: Border.all(color: const Color(0xFF0D47A1), width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: const Center(
            child: Icon(Icons.casino_rounded, color: Colors.white, size: 36),
          ),
        ),
      ),
    );
  }
}

class _RollPill extends StatelessWidget {
  const _RollPill({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      constraints: const BoxConstraints(minWidth: 72),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF1B1B1B),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        '$value',
        style: const TextStyle(
          color: Color(0xFF4FC3F7),
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
