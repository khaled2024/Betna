import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/audio/game_sfx.dart';
import '../../../core/ui/fancy.dart';
import '../../../core/ui/motion.dart';
import '../../settings/logic/app_language_provider.dart';
import 'home_task_models.dart';

/// Interactive animated Spin-the-Wheel sheet that helps Mom break inertia
/// by picking one open task (favoring quick wins) and launching the timer!
class TaskSpinWheelSheet extends ConsumerStatefulWidget {
  const TaskSpinWheelSheet({super.key, required this.tasks});

  final List<HomeTask> tasks;

  @override
  ConsumerState<TaskSpinWheelSheet> createState() => _TaskSpinWheelSheetState();
}

class _TaskSpinWheelSheetState extends ConsumerState<TaskSpinWheelSheet>
    with SingleTickerProviderStateMixin {
  final _rng = math.Random();
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..addListener(_onSpinTick);

  late final List<HomeTask> _slices = widget.tasks.take(8).toList();
  double _startAngle = 0.0;
  double _targetAngle = 0.0;
  double _currentAngle = 0.0;
  int _lastTickSlice = -1;
  HomeTask? _winner;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _spinNow();
    });
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _onSpinTick() {
    final eased = Curves.easeOutQuart.transform(_spin.value);
    _currentAngle = _startAngle + (_targetAngle - _startAngle) * eased;

    final sliceAngle = (math.pi * 2) / _slices.length;
    final normalized = (-_currentAngle) % (math.pi * 2);
    final idx = (normalized / sliceAngle).floor() % _slices.length;
    if (idx != _lastTickSlice) {
      _lastTickSlice = idx;
      if (_spinning) {
        HapticFeedback.selectionClick();
        GameSfx.pop();
      }
    }
    setState(() {});
  }

  void _spinNow() {
    if (_spinning || _slices.isEmpty) return;
    // Gently favor shorter tasks (<= 15 min) so Mom gets an easy win!
    final weighted = <int>[];
    for (var i = 0; i < _slices.length; i++) {
      weighted.add(i);
      if (_slices[i].minutes <= 15) weighted.add(i);
    }
    final winnerIdx = weighted[_rng.nextInt(weighted.length)];
    final sliceAngle = (math.pi * 2) / _slices.length;
    // Pointer sits at top (-pi/2); align center of winnerIdx under top pointer.
    final centerOfSlice = (winnerIdx + 0.5) * sliceAngle;
    final extraTurns = (4 + _rng.nextInt(3)) * math.pi * 2;
    _startAngle = _currentAngle % (math.pi * 2);
    _targetAngle = _startAngle + extraTurns + (math.pi * 2 - centerOfSlice) - _startAngle;

    setState(() {
      _spinning = true;
      _winner = null;
    });
    _spin.forward(from: 0).then((_) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      GameSfx.win();
      setState(() {
        _spinning = false;
        _winner = _slices[winnerIdx];
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final ar = copy.isArabic;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const EmojiIcon('🎡', size: 26),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  copy.t('عجلة الحظ للمهام!', 'Task Spin Wheel!'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: inkOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            copy.t(
              'محتارة تبدئي بإيه؟ سيبي العجلة تختارلك مهمة خفيفة!',
              'Not sure where to start? Let the wheel pick an easy win!',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: mutedInkOf(context),
            ),
          ),
          const SizedBox(height: 16),

          // Animated Roulette Wheel + Top Pointer
          SizedBox(
            width: 248,
            height: 258,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 12,
                  child: SizedBox(
                    width: 236,
                    height: 236,
                    child: CustomPaint(
                      painter: _WheelPainter(
                        slices: _slices,
                        rotation: _currentAngle,
                      ),
                    ),
                  ),
                ),
                // Golden top pointer triangle
                Positioned(
                  top: 0,
                  child: CustomPaint(
                    size: const Size(28, 24),
                    painter: _PointerPainter(),
                  ),
                ),
                // Center spin hub
                Positioned(
                  top: 102,
                  child: Pressable(
                    onTap: _spinNow,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFD54F), Color(0xFFF59E0B)],
                        ),
                        border: Border.all(color: Colors.white, width: 3.5),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x38000000),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const EmojiIcon('🎲', size: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (_winner != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _winner!.category.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _winner!.category.color.withValues(alpha: 0.45),
                  width: 1.8,
                ),
              ),
              child: Row(
                children: [
                  EmojiIcon(_winner!.emoji, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _winner!.title,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: inkOf(context),
                          ),
                        ),
                        Text(
                          '${ar ? _winner!.category.ar : _winner!.category.en} • ⏱ ${_winner!.minutes} ${copy.t('دقيقة', 'min')}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: mutedInkOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GlowButton(
                label: copy.t(
                  'ابدئي دلوقتي (${_winner!.minutes} د)',
                  'Start Now (${_winner!.minutes}m)',
                ),
                height: 52,
                colors: const [Color(0xFF22C55E), Color(0xFF16A34A)],
                foreground: Colors.white,
                onTap: () => Navigator.pop(context, _winner),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _spinNow,
              icon: const Icon(Icons.casino_rounded, size: 18),
              label: Text(
                copy.t('لفي العجلة تاني 🎲', 'Spin again 🎲'),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                copy.t('العجلة بتلف... يا ترى هتقف على إيه؟ ✨', 'Spinning... ✨'),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: mutedInkOf(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({required this.slices, required this.rotation});

  final List<HomeTask> slices;
  final double rotation;

  static const _palette = [
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF06B6D4),
    Color(0xFFD946EF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 8;
    final n = slices.length;
    final sweep = (math.pi * 2) / n;

    // Outer golden rim shadow
    canvas.drawCircle(
      c + const Offset(0, 5),
      r + 7,
      Paint()..color = const Color(0x28000000),
    );
    canvas.drawCircle(
      c,
      r + 6,
      Paint()..color = const Color(0xFFF59E0B),
    );

    // Draw wheel slices rotated around center (starting at top -pi/2)
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + rotation + i * sweep;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        sweep,
        true,
        Paint()..color = _palette[i % _palette.length],
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        sweep,
        true,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = Colors.white.withValues(alpha: 0.75),
      );

      // Draw emoji icon on each slice
      final mid = start + sweep / 2;
      final ep = c + Offset(math.cos(mid), math.sin(mid)) * (r * 0.65);
      final tp = TextPainter(
        text: TextSpan(
          text: slices[i].emoji,
          style: const TextStyle(fontSize: 22),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, ep - Offset(tp.width / 2, tp.height / 2));
    }

    // Rim festive bulb dots
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      final bp = c + Offset(math.cos(a), math.sin(a)) * (r + 3);
      canvas.drawCircle(
        bp,
        2.3,
        Paint()..color = i.isEven ? Colors.white : const Color(0xFFFFF59D),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) =>
      old.rotation != rotation || old.slices.length != slices.length;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFFEF4444));
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
