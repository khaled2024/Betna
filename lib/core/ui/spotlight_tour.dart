import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';

/// A single highlighted target in a [showSpotlightTour] walkthrough.
class SpotlightStep {
  const SpotlightStep({
    required this.targetKey,
    required this.emoji,
    required this.title,
    required this.body,
    this.radius = 22,
    this.padding = const EdgeInsets.all(6),
  });

  final GlobalKey targetKey;
  final String emoji;
  final String title;
  final String body;
  final double radius;
  final EdgeInsets padding;
}

/// Shows an interactive dark-scrim spotlight walkthrough that smoothly animates
/// a glowing cutout around each [SpotlightStep.targetKey] with an explanatory
/// tooltip card positioned automatically above or below the target.
void showSpotlightTour(
  BuildContext context, {
  required List<SpotlightStep> steps,
  required bool arabic,
  Color? accent,
  VoidCallback? onDone,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) {
    onDone?.call();
    return;
  }

  // Keep only steps whose targets are currently laid out on screen.
  final validSteps = <SpotlightStep>[
    for (final s in steps)
      if (_rectForKey(s.targetKey, s.padding) != null) s,
  ];
  if (validSteps.isEmpty) {
    onDone?.call();
    return;
  }

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _SpotlightOverlay(
      steps: validSteps,
      arabic: arabic,
      accent: accent ?? brandOf(context),
      onFinish: () {
        entry.remove();
        onDone?.call();
      },
    ),
  );
  overlay.insert(entry);
}

Rect? _rectForKey(GlobalKey key, EdgeInsets padding) {
  final ctx = key.currentContext;
  if (ctx == null) return null;
  final box = ctx.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  final topLeft = box.localToGlobal(Offset.zero);
  final raw = topLeft & box.size;
  if (raw.width <= 0 || raw.height <= 0) return null;
  return Rect.fromLTRB(
    raw.left - padding.left,
    raw.top - padding.top,
    raw.right + padding.right,
    raw.bottom + padding.bottom,
  );
}

class _SpotlightOverlay extends StatefulWidget {
  const _SpotlightOverlay({
    required this.steps,
    required this.arabic,
    required this.accent,
    required this.onFinish,
  });

  final List<SpotlightStep> steps;
  final bool arabic;
  final Color accent;
  final VoidCallback onFinish;

  @override
  State<_SpotlightOverlay> createState() => _SpotlightOverlayState();
}

class _SpotlightOverlayState extends State<_SpotlightOverlay>
    with TickerProviderStateMixin {
  int _index = 0;
  late Rect _fromRect;
  late Rect _toRect;
  late double _fromRadius;
  late double _toRadius;

  late final AnimationController _entryCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final AnimationController _moveCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    final first = widget.steps.first;
    final rect = _rectForKey(first.targetKey, first.padding) ??
        const Rect.fromLTWH(40, 120, 200, 80);
    _fromRect = rect;
    _toRect = rect;
    _fromRadius = first.radius;
    _toRadius = first.radius;
    _entryCtrl.forward();
    _moveCtrl.value = 1;
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _moveCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _goTo(int nextIndex) {
    if (nextIndex < 0) return;
    if (nextIndex >= widget.steps.length) {
      _dismiss();
      return;
    }
    HapticFeedback.selectionClick();
    final step = widget.steps[nextIndex];
    final nextRect = _rectForKey(step.targetKey, step.padding);
    if (nextRect == null) {
      // Skip any step that disappeared.
      _goTo(nextIndex + (nextIndex > _index ? 1 : -1));
      return;
    }
    final t = Curves.easeOutCubic.transform(_moveCtrl.value);
    _fromRect = Rect.lerp(_fromRect, _toRect, t) ?? _toRect;
    _fromRadius = _fromRadius + (_toRadius - _fromRadius) * t;
    _toRect = nextRect;
    _toRadius = step.radius;
    setState(() => _index = nextIndex);
    _moveCtrl.forward(from: 0);
  }

  Future<void> _dismiss() async {
    HapticFeedback.lightImpact();
    await _entryCtrl.reverse();
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final step = widget.steps[_index];
    final isLast = _index == widget.steps.length - 1;
    final dark = isDarkOf(context);

    return FadeTransition(
      opacity: CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut),
      child: Material(
        color: Colors.transparent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Animated dark scrim with luminous spotlight cutout
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _goTo(_index + 1),
              child: AnimatedBuilder(
                animation: Listenable.merge([_moveCtrl, _pulseCtrl]),
                builder: (context, _) {
                  final t = Curves.easeOutCubic.transform(_moveCtrl.value);
                  final currentRect = Rect.lerp(_fromRect, _toRect, t)!;
                  final currentRadius =
                      _fromRadius + (_toRadius - _fromRadius) * t;
                  return CustomPaint(
                    painter: _SpotlightPainter(
                      hole: currentRect,
                      radius: currentRadius,
                      accent: widget.accent,
                      pulse: _pulseCtrl.value,
                    ),
                  );
                },
              ),
            ),

            // Auto-positioned tooltip card above or below the spotlight
            AnimatedBuilder(
              animation: _moveCtrl,
              builder: (context, child) {
                final t = Curves.easeOutCubic.transform(_moveCtrl.value);
                final rect = Rect.lerp(_fromRect, _toRect, t)!;
                final spaceBelow = screen.height - pad.bottom - rect.bottom;
                final spaceAbove = rect.top - pad.top;
                final showBelow = spaceBelow >= 210 || spaceBelow >= spaceAbove;
                const gap = 16.0;

                return Positioned(
                  left: 18,
                  right: 18,
                  top: showBelow ? (rect.bottom + gap).clamp(pad.top + 12, screen.height - 230) : null,
                  bottom: showBelow
                      ? null
                      : (screen.height - rect.top + gap)
                            .clamp(pad.bottom + 14, screen.height - 230),
                  child: child!,
                );
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                child: Container(
                  key: ValueKey(_index),
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF1C2030) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: widget.accent.withValues(alpha: 0.35),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: widget.accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              step.emoji,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  step.title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: inkOf(context),
                                  ),
                                ),
                                Text(
                                  '${_index + 1} / ${widget.steps.length}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: widget.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _dismiss,
                            style: TextButton.styleFrom(
                              foregroundColor: mutedInkOf(context),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              widget.arabic ? 'تخطي' : 'Skip',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        step.body,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.5,
                          color: mutedInkOf(context),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          // Step dots
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < widget.steps.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsetsDirectional.only(end: 5),
                                  height: 6,
                                  width: i == _index ? 18 : 6,
                                  decoration: BoxDecoration(
                                    color: i == _index
                                        ? widget.accent
                                        : widget.accent.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                            ],
                          ),
                          const Spacer(),
                          if (_index > 0) ...[
                            TextButton(
                              onPressed: () => _goTo(_index - 1),
                              style: TextButton.styleFrom(
                                foregroundColor: mutedInkOf(context),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                              ),
                              child: Text(
                                widget.arabic ? 'السابق' : 'Back',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: widget.accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => _goTo(_index + 1),
                            child: Text(
                              isLast
                                  ? (widget.arabic ? 'فهمت! ✨' : 'Got it! ✨')
                                  : (widget.arabic ? 'التالي' : 'Next'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({
    required this.hole,
    required this.radius,
    required this.accent,
    required this.pulse,
  });

  final Rect hole;
  final double radius;
  final Color accent;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final rrect = RRect.fromRectAndRadius(hole, Radius.circular(radius));
    final cutout = Path()..addRRect(rrect);
    final scrim = Path.combine(PathOperation.difference, full, cutout);

    canvas.drawPath(
      scrim,
      Paint()..color = const Color(0xBD0B0E17),
    );

    // Soft outer pulsing glow around the spotlighted widget
    final glowRect = hole.inflate(4 + pulse * 4);
    final glowRRect = RRect.fromRectAndRadius(
      glowRect,
      Radius.circular(radius + 4),
    );
    canvas.drawRRect(
      glowRRect,
      Paint()
        ..color = accent.withValues(alpha: 0.42 - pulse * 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    // Crisp inner highlight border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter old) =>
      old.hole != hole ||
      old.radius != radius ||
      old.accent != accent ||
      old.pulse != pulse;
}
