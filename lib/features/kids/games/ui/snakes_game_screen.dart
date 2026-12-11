import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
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

/// Classic 100-square snakes & ladders with a wooden 3D board frame and a
/// bouncing 3D die that tumbles right onto the board.
class SnakesGameScreen extends ConsumerStatefulWidget {
  const SnakesGameScreen({super.key, this.seed});

  final int? seed;

  @override
  ConsumerState<SnakesGameScreen> createState() => _SnakesGameScreenState();
}

class _SnakesGameScreenState extends ConsumerState<SnakesGameScreen>
    with TickerProviderStateMixin {
  late final Random _rng = Random(
    widget.seed ?? DateTime.now().microsecondsSinceEpoch,
  );
  late final WatchUsageNotifier _usage;
  Timer? _ticker;
  var _ticks = 0;
  var _board = const SnakesBoard();
  var _lastRoll = 0;
  var _displayFace = 1;
  var _rolling = false;
  var _showBoardDie = false;
  var _won = false;
  var _leaving = false;
  var _bounceStage = 0;
  var _rollsCount = 0;

  late final AnimationController _diceAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _tokenBounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    _usage = ref.read(watchUsageProvider.notifier);
    _diceAnim.addListener(_onDiceTick);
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

  void _onDiceTick() {
    if (!_rolling) return;
    final t = _diceAnim.value;
    // Cycle faces while tumbling in the air, then lock onto the rolled face
    if (t < 0.72) {
      final step = (t * 14).floor();
      final nextFace = ((step * 3 + _lastRoll) % 6) + 1;
      if (nextFace != _displayFace) {
        setState(() => _displayFace = nextFace);
      }
    } else if (_displayFace != _lastRoll && _lastRoll > 0) {
      setState(() => _displayFace = _lastRoll);
    }

    // Crisp haptic taps synced with the 3 bounces on the board
    if (_bounceStage == 0 && t >= 0.42) {
      _bounceStage = 1;
      HapticFeedback.mediumImpact();
    } else if (_bounceStage == 1 && t >= 0.68) {
      _bounceStage = 2;
      HapticFeedback.lightImpact();
    } else if (_bounceStage == 2 && t >= 0.86) {
      _bounceStage = 3;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _usage.save();
    _diceAnim.dispose();
    _tokenBounce.dispose();
    dismissGameToast();
    super.dispose();
  }

  Future<void> _roll() async {
    if (_rolling || _won) return;
    final turn = _board.roll(random: _rng);
    HapticFeedback.mediumImpact();
    setState(() {
      _rolling = true;
      _showBoardDie = true;
      _lastRoll = turn.roll;
      _rollsCount++;
      _bounceStage = 0;
    });

    if (reduceMotion(context)) {
      _displayFace = turn.roll;
      _diceAnim.value = 1;
    } else {
      await _diceAnim.forward(from: 0);
      if (!mounted) return;
      await Future<void>.delayed(const Duration(milliseconds: 340));
    }
    if (!mounted) return;

    final copy = ref.read(appCopyProvider);
    setState(() {
      _showBoardDie = false;
      _board = _board.apply(turn);
      _won = turn.won;
    });
    await _tokenBounce.forward(from: 0);
    if (!mounted) return;
    setState(() => _rolling = false);

    if (turn.climbed) {
      HapticFeedback.heavyImpact();
      showGameToast(context, emoji: '🪜', message: copy.snakesLadderToast);
    } else if (turn.slid) {
      HapticFeedback.heavyImpact();
      showGameToast(context, emoji: '🐍', message: copy.snakesSnakeToast);
    } else if (turn.landed == turn.from && turn.from != 0) {
      showGameToast(context, emoji: '🎲', message: copy.snakesStayToast);
    }
    if (turn.won) {
      showGameToast(context, emoji: '🏆', message: copy.memoryWinTitle);
      ref.read(gameProgressProvider.notifier).addSnakesWin();
    }
  }

  void _again() {
    HapticFeedback.selectionClick();
    setState(() {
      _board = const SnakesBoard();
      _lastRoll = 0;
      _displayFace = 1;
      _rolling = false;
      _showBoardDie = false;
      _won = false;
      _rollsCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = ref.watch(kidAccentProvider);
    final progress = (_board.displayCell / 100).clamp(0.0, 1.0);
    final dark = isDarkOf(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: GameWorld.royal.gradient(dark),
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: GameWorldBackdrop(world: GameWorld.royal, dark: dark),
            ),
            SafeArea(
              child: Column(
            children: [
              // Modern Top Bar + Progress Pill
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                child: Row(
                  children: [
                    Pressable(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: dark ? const Color(0xFF231E2E) : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: dark
                                  ? const Color(0x38000000)
                                  : const Color(0x220D47A1),
                              blurRadius: 0,
                              offset: const Offset(0, 3),
                            ),
                            BoxShadow(
                              color: dark
                                  ? const Color(0x40000000)
                                  : const Color(0x16000000),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Icon(
                          AppIcons.back,
                          color: dark
                              ? const Color(0xFF64B5F6)
                              : const Color(0xFF1565C0),
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${copy.snakesGameTitle} 🎲',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: dark
                              ? inkOf(context)
                              : const Color(0xFF1A365D),
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: dark
                            ? const Color(0xE8231E2E)
                            : Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFF64B5F6)
                              .withValues(alpha: dark ? 0.35 : 0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: dark
                                ? const Color(0x38000000)
                                : const Color(0x14000000),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🏆', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 5),
                          Text(
                            '${_board.displayCell}/100',
                            style: TextStyle(
                              color: dark
                                  ? const Color(0xFF64B5F6)
                                  : const Color(0xFF1565C0),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          if (_rollsCount > 0) ...[
                            const SizedBox(width: 7),
                            Text(
                              '· 🎲$_rollsCount',
                              style: TextStyle(
                                color: mutedInkOf(context),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Subtle progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: dark
                        ? Colors.white.withValues(alpha: 0.12)
                        : Colors.white.withValues(alpha: 0.7),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF2FA86E)),
                  ),
                ),
              ),

              // 3D Carved Wooden Board + Bouncing 3D Dice Overlay
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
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
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Wooden 3D board casing
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFE3B17E),
                                        Color(0xFFC58A52),
                                        Color(0xFF9F6532),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(22),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFF73441D),
                                        blurRadius: 0,
                                        offset: Offset(0, 7),
                                      ),
                                      BoxShadow(
                                        color: Color(0x2E1A1025),
                                        blurRadius: 24,
                                        offset: Offset(0, 16),
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(7),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(15),
                                      child: RepaintBoundary(
                                        child: AnimatedBuilder(
                                          animation: _tokenBounce,
                                          builder: (context, _) => CustomPaint(
                                            painter: SnakesBoardPainter(
                                              cell: _board.displayCell,
                                              tokenT: _tokenBounce.value,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // 3D Tossing & Bouncing Die directly on the board!
                              if (_showBoardDie)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: AnimatedBuilder(
                                      animation: _diceAnim,
                                      builder: (context, _) =>
                                          _BouncingBoardDie(
                                            t: _diceAnim.value,
                                            face: _displayFace,
                                            boardSize: side,
                                          ),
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
              ),

              // Bottom Tactile Roll Dock
              if (!_won)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: dark
                          ? const Color(0xEE231E2E)
                          : Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: const Color(0xFF64B5F6)
                            .withValues(alpha: dark ? 0.28 : 0.14),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: dark
                              ? const Color(0x48000000)
                              : const Color(0x1A1A365D),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // 3D Die face preview
                        _MiniDieCube(
                          face: _lastRoll == 0 ? 1 : _displayFace,
                          dimmed: _lastRoll == 0,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Pressable(
                            onTap: _rolling ? null : _roll,
                            child: AnimatedOpacity(
                              opacity: _rolling ? 0.72 : 1,
                              duration: const Duration(milliseconds: 160),
                              child: Container(
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF3FA9F5),
                                      Color(0xFF1565C0),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF0D47A1),
                                      blurRadius: 0,
                                      offset: Offset(0, 4),
                                    ),
                                    BoxShadow(
                                      color: Color(0x331565C0),
                                      blurRadius: 14,
                                      offset: Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.casino_rounded,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _rolling
                                          ? copy.t('بيترمي...', 'Rolling...')
                                          : copy.t('ارمي النرد!', 'Roll Dice!'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_won) KidsWinBar(accent: accent, onAgain: _again),
            ],
          ),
        ),
          ],
        ),
      ),
    );
  }
}

/// Renders the 3D die flying onto the board, bouncing 3 times with gravity,
/// spinning in 3D, casting a live ground shadow, and landing crisply.
class _BouncingBoardDie extends StatelessWidget {
  const _BouncingBoardDie({
    required this.t,
    required this.face,
    required this.boardSize,
  });

  final double t;
  final int face;
  final double boardSize;

  @override
  Widget build(BuildContext context) {
    // 3 diminishing gravity bounce arcs across the board
    double height;
    if (t < 0.42) {
      final p = t / 0.42;
      height = sin(p * pi) * 110;
    } else if (t < 0.68) {
      final p = (t - 0.42) / 0.26;
      height = sin(p * pi) * 48;
    } else if (t < 0.86) {
      final p = (t - 0.68) / 0.18;
      height = sin(p * pi) * 18;
    } else {
      height = 0;
    }

    // Travels from bottom-start toward center of the board
    final travel = Curves.easeOutCubic.transform(t.clamp(0.0, 0.88) / 0.88);
    final cx = boardSize * (0.28 + 0.22 * travel);
    final groundY = boardSize * (0.82 - 0.28 * travel);

    // 3D tumble rotation slows smoothly to flat on landing
    final spin = (1 - Curves.easeOutCubic.transform(t)) * pi * 4.5;
    final tiltX = (1 - t) * sin(t * pi * 6) * 0.55;
    final scale = 1.0 + (height / 110) * 0.24;
    final shadowScale = (1.0 - (height / 150) * 0.45).clamp(0.45, 1.0);
    final settled = t >= 0.86;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Live ground shadow on the board
        Positioned(
          left: cx - 34 * shadowScale,
          top: groundY + 18,
          child: Container(
            width: 68 * shadowScale,
            height: 20 * shadowScale,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              color: Colors.black.withValues(alpha: 0.28 * shadowScale),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22 * shadowScale),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ),
        // Settled golden glow ring
        if (settled)
          Positioned(
            left: cx - 44,
            top: groundY - 44,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFFFD54F).withValues(
                    alpha: (1 - ((t - 0.86) / 0.14)).clamp(0.0, 1.0),
                  ),
                  width: 4,
                ),
              ),
            ),
          ),
        // The 3D glossy die itself
        Positioned(
          left: cx - 34,
          top: groundY - 34 - height,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002)
              ..rotateX(tiltX)
              ..rotateZ(spin)
              ..scaleByDouble(scale, scale, 1.0, 1.0),
            child: _DieCube(size: 68, face: face),
          ),
        ),
      ],
    );
  }
}

class _MiniDieCube extends StatelessWidget {
  const _MiniDieCube({required this.face, required this.dimmed});

  final int face;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: dimmed ? 0.45 : 1,
      duration: const Duration(milliseconds: 180),
      child: _DieCube(size: 54, face: face),
    );
  }
}

class _DieCube extends StatelessWidget {
  const _DieCube({required this.size, required this.face});

  final double size;
  final int face;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF3F6FA), Color(0xFFDEE6F0)],
        ),
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFFBCC8D6),
            blurRadius: 0,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x331A365D),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(painter: _DiePipsPainter(face)),
    );
  }
}

class _DiePipsPainter extends CustomPainter {
  const _DiePipsPainter(this.face);

  final int face;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = w * 0.095;
    final pipColor = face == 1
        ? const Color(0xFFE53935)
        : const Color(0xFF1E293B);
    final paint = Paint()..color = pipColor;

    final l = w * 0.26;
    final c = w * 0.5;
    final ri = w * 0.74;
    final t = h * 0.26;
    final m = h * 0.5;
    final b = h * 0.74;

    final dots = switch (face) {
      1 => [Offset(c, m)],
      2 => [Offset(l, t), Offset(ri, b)],
      3 => [Offset(l, t), Offset(c, m), Offset(ri, b)],
      4 => [Offset(l, t), Offset(ri, t), Offset(l, b), Offset(ri, b)],
      5 => [
          Offset(l, t),
          Offset(ri, t),
          Offset(c, m),
          Offset(l, b),
          Offset(ri, b),
        ],
      _ => [
          Offset(l, t),
          Offset(ri, t),
          Offset(l, m),
          Offset(ri, m),
          Offset(l, b),
          Offset(ri, b),
        ],
    };

    for (final pt in dots) {
      canvas.drawCircle(
        pt + const Offset(0, 1),
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
      canvas.drawCircle(pt, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiePipsPainter old) => old.face != face;
}
