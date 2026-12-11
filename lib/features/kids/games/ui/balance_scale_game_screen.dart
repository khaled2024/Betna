import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_toast.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../logic/stars_provider.dart';
import 'kids_play_frame.dart';

class _WeightItem {
  const _WeightItem(this.emoji, this.weight, this.ar, this.en);

  final String emoji;
  final int weight;
  final String ar;
  final String en;
}

const _targets = <_WeightItem>[
  _WeightItem('🍉', 5, 'بطيخة', 'Melon'),
  _WeightItem('🍍', 4, 'أناناس', 'Pineapple'),
  _WeightItem('🎃', 6, 'قرع', 'Pumpkin'),
  _WeightItem('🥥', 3, 'جوز هند', 'Coconut'),
  _WeightItem('🍰', 7, 'تورتة', 'Cake'),
  _WeightItem('🧀', 5, 'جبنة', 'Cheese'),
  _WeightItem('🎁', 8, 'هدية', 'Gift'),
  _WeightItem('🍯', 9, 'عسل', 'Honey'),
];

const _weights = <_WeightItem>[
  _WeightItem('🍓', 1, 'فراولة', 'Berry'),
  _WeightItem('🍊', 2, 'برتقالة', 'Orange'),
  _WeightItem('🍎', 3, 'تفاحة', 'Apple'),
  _WeightItem('🍇', 4, 'عنب', 'Grapes'),
];

/// Smoothly tilting physics Balance Scale game: add weighted fruits to the
/// right pan until both sides balance evenly!
class BalanceScaleGameScreen extends ConsumerStatefulWidget {
  const BalanceScaleGameScreen({super.key});

  @override
  ConsumerState<BalanceScaleGameScreen> createState() =>
      _BalanceScaleGameScreenState();
}

class _BalanceScaleGameScreenState
    extends ConsumerState<BalanceScaleGameScreen> {
  int _level = 0;
  final List<_WeightItem> _rightPan = [];
  bool _won = false;

  _WeightItem get _target => _targets[_level % _targets.length];
  int get _rightWeight => _rightPan.fold<int>(0, (s, w) => s + w.weight);

  Future<void> _addItem(_WeightItem item) async {
    if (_won || _rightPan.length >= 6) return;
    HapticFeedback.selectionClick();
    setState(() => _rightPan.add(item));

    if (_rightWeight == _target.weight) {
      _won = true;
      HapticFeedback.heavyImpact();
      final copy = ref.read(appCopyProvider);
      showConfettiBurst(context);
      try {
        await ref
            .read(starsProvider.notifier)
            .give(copy.t('كفّة وكفّة ⚖️', 'Balance Scale ⚖️'));
      } catch (_) {}
      if (!mounted) return;
      showAppToast(
        context,
        copy.t(
          'الميزان اتوازن بالظبط! برافو ⭐⚖️',
          'Perfect balance! You earned a star ⭐⚖️',
        ),
        celebrate: true,
      );
    }
  }

  void _removeLast() {
    if (_won || _rightPan.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _rightPan.removeLast());
  }

  void _nextLevel() {
    HapticFeedback.selectionClick();
    setState(() {
      _level++;
      _rightPan.clear();
      _won = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final diff = (_rightWeight - _target.weight).clamp(-5, 5);
    final targetAngle = diff * 0.065;
    final balanced = _rightWeight == _target.weight;
    final dark = isDarkOf(context);

    return KidsPlayFrame(
      title: copy.t('كفّة وكفّة', 'Balance Scale'),
      world: GameWorld.lab,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          children: [
            KidsRoundDots(
              filled: (_level % _targets.length) + (_won ? 1 : 0),
              total: _targets.length,
              color: const Color(0xFF6366F1),
            ),
            const SizedBox(height: 6),
            // Live Balance Hint
            ArcadePromptPill(
              emoji: balanced ? '✨' : '⚖️',
              accent: balanced
                  ? const Color(0xFF22C55E)
                  : const Color(0xFF6366F1),
              text: balanced
                  ? copy.t('اتوازنوا قد بعض بالظبط! ✨', 'Perfectly balanced! ✨')
                  : _rightWeight < _target.weight
                  ? copy.t(
                      'الكفة الشمال أتقل! زوّد فواكه على اليمين',
                      'Left side is heavier! Add fruit to the right',
                    )
                  : copy.t(
                      'الكفة اليمين تقيلة شوية! شيل واحدة',
                      'Right side is too heavy! Remove one',
                    ),
            ),

            const SizedBox(height: 12),

            // Animated Tilting Lab Balance Scale Stage
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: dark
                        ? const [Color(0xFF1F223A), Color(0xFF181A2E)]
                        : const [Color(0xFFF6F7FF), Color(0xFFFFFAEE)],
                  ),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: balanced
                        ? const Color(0xFF22C55E)
                        : (dark ? const Color(0xFF393E63) : Colors.white),
                    width: balanced ? 3.5 : (dark ? 2.5 : 4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: dark
                          ? const Color(0xFF0E1020)
                          : const Color(0xFFC9CEF0),
                      blurRadius: 0,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: dark
                          ? const Color(0x44000000)
                          : const Color(0x162A1E3C),
                      blurRadius: 20,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: RepaintBoundary(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: targetAngle),
                    duration: Duration(
                      milliseconds: reduceMotion(context) ? 0 : 420,
                    ),
                    curve: Curves.elasticOut,
                    builder: (context, angle, _) => CustomPaint(
                      painter: _BalanceScalePainter(
                        angle: angle,
                        balanced: balanced,
                        target: _target,
                        rightPan: _rightPan,
                        rightCount: _rightPan.length,
                        rightWeight: _rightWeight,
                        dark: dark,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            if (_won)
              GlowButton(
                label: copy.t('الميزان الجاي! ⚖️', 'Next scale! ⚖️'),
                height: 60,
                colors: const [Color(0xFF22C55E), Color(0xFF10B981)],
                foreground: Colors.white,
                onTap: _nextLevel,
              )
            else
              Row(
                children: [
                  for (final w in _weights) ...[
                    Expanded(
                      child: Pressable(
                        onTap: () => _addItem(w),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: dark
                                  ? const [Color(0xFF2A2E4A), Color(0xFF20243B)]
                                  : const [Color(0xFFFFFFFF), Color(0xFFF3F4FF)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(
                                0xFF818CF8,
                              ).withValues(alpha: dark ? 0.55 : 0.75),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: dark
                                    ? const Color(0xFF121426)
                                    : const Color(0xFFC7CEFA),
                                blurRadius: 0,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              EmojiIcon(w.emoji, size: 30),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: dark
                                      ? const Color(0x33F59E0B)
                                      : const Color(0xFFFFF3CC),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '+${w.weight}',
                                  style: TextStyle(
                                    fontSize: 13,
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
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Pressable(
                    onTap: _rightPan.isEmpty ? null : _removeLast,
                    child: Opacity(
                      opacity: _rightPan.isEmpty ? 0.4 : 1,
                      child: Container(
                        width: 56,
                        height: 76,
                        decoration: BoxDecoration(
                          color: dark
                              ? const Color(0xFF331E2A)
                              : const Color(0xFFFFE4EC),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFE45C8A),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: dark
                                  ? const Color(0xFF1F1018)
                                  : const Color(0xFFE9A8BE),
                              blurRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.undo_rounded,
                          color: Color(0xFFE45C8A),
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _BalanceScalePainter extends CustomPainter {
  const _BalanceScalePainter({
    required this.angle,
    required this.balanced,
    required this.target,
    required this.rightPan,
    required this.rightCount,
    required this.rightWeight,
    required this.dark,
  });

  final double angle;
  final bool balanced;
  final _WeightItem target;
  final List<_WeightItem> rightPan;
  final int rightCount;
  final int rightWeight;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final pivotY = size.height * 0.40;
    final baseBottom = size.height * 0.86;
    final beamHalf = size.width * 0.34;

    final pillarRect = Rect.fromCenter(
      center: Offset(cx, (pivotY + baseBottom) / 2),
      width: 20,
      height: baseBottom - pivotY,
    );
    final pillarPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFFD98B00), Color(0xFFFFD54F), Color(0xFFC87A00)],
      ).createShader(pillarRect);

    final baseRect = Rect.fromCenter(
      center: Offset(cx, baseBottom),
      width: size.width * 0.48,
      height: 26,
    );
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF5A623), Color(0xFFB86E00)],
      ).createShader(baseRect);

    // Protractor balance arc above pivot
    final gaugeRect = Rect.fromCircle(center: Offset(cx, pivotY), radius: 34);
    canvas.drawArc(
      gaugeRect,
      -math.pi * 0.82,
      math.pi * 0.64,
      false,
      Paint()
        ..color = (dark ? Colors.white : const Color(0xFF6366F1))
            .withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    // Center tick mark (0° balanced)
    canvas.drawLine(
      Offset(cx, pivotY - 40),
      Offset(cx, pivotY - 30),
      Paint()
        ..color = balanced ? const Color(0xFF22C55E) : const Color(0xFFF59E0B)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    // Moving balance needle
    final needleTip = Offset(
      cx + math.sin(angle * 2.1) * 28,
      pivotY - math.cos(angle * 2.1) * 28,
    );
    canvas.drawLine(
      Offset(cx, pivotY),
      needleTip,
      Paint()
        ..color = balanced ? const Color(0xFF22C55E) : const Color(0xFFEF4444)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // Center pillar + sturdy sculpted base
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillarRect, const Radius.circular(10)),
      pillarPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, const Radius.circular(13)),
      basePaint,
    );

    // Tilting beam endpoints
    final leftEnd = Offset(
      cx - math.cos(angle) * beamHalf,
      pivotY - math.sin(angle) * beamHalf,
    );
    final rightEnd = Offset(
      cx + math.cos(angle) * beamHalf,
      pivotY + math.sin(angle) * beamHalf,
    );

    canvas.drawLine(
      leftEnd,
      rightEnd,
      Paint()
        ..color = balanced ? const Color(0xFF16A34A) : const Color(0xFFD98B00)
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      leftEnd,
      rightEnd,
      Paint()
        ..color = balanced ? const Color(0xFF4ADE80) : const Color(0xFFFFD54F)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // Center pivot knob
    canvas.drawCircle(
      Offset(cx, pivotY),
      15,
      Paint()..color = const Color(0xFFB86E00),
    );
    canvas.drawCircle(
      Offset(cx, pivotY),
      8.5,
      Paint()..color = balanced ? const Color(0xFF22C55E) : Colors.white,
    );

    // Draw hanging pans + items
    _drawPan(
      canvas,
      leftEnd,
      items: [target],
      totalWeight: target.weight,
      isBalanced: balanced,
    );
    _drawPan(
      canvas,
      rightEnd,
      items: rightPan,
      totalWeight: rightWeight,
      isBalanced: balanced,
    );
  }

  void _drawPan(
    Canvas canvas,
    Offset anchor, {
    required List<_WeightItem> items,
    required int totalWeight,
    required bool isBalanced,
  }) {
    const panDrop = 66.0;
    const panW = 96.0;
    final panCenter = Offset(anchor.dx, anchor.dy + panDrop);

    final rope = Paint()
      ..color = dark ? const Color(0xFFD4B06A) : const Color(0xFFB08A3E)
      ..strokeWidth = 2.4;
    canvas.drawLine(
      anchor,
      Offset(panCenter.dx - panW * 0.42, panCenter.dy),
      rope,
    );
    canvas.drawLine(
      anchor,
      Offset(panCenter.dx + panW * 0.42, panCenter.dy),
      rope,
    );
    canvas.drawCircle(anchor, 4.5, Paint()..color = const Color(0xFFB86E00));

    // Glossy bowl pan
    final panPath = Path()
      ..moveTo(panCenter.dx - panW / 2, panCenter.dy)
      ..lineTo(panCenter.dx + panW / 2, panCenter.dy)
      ..quadraticBezierTo(
        panCenter.dx + panW * 0.36,
        panCenter.dy + 25,
        panCenter.dx,
        panCenter.dy + 25,
      )
      ..quadraticBezierTo(
        panCenter.dx - panW * 0.36,
        panCenter.dy + 25,
        panCenter.dx - panW / 2,
        panCenter.dy,
      )
      ..close();
    final panRect = Rect.fromLTWH(
      panCenter.dx - panW / 2,
      panCenter.dy,
      panW,
      26,
    );
    canvas.drawPath(
      panPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isBalanced
              ? const [Color(0xFF4ADE80), Color(0xFF16A34A)]
              : const [Color(0xFFFFD54F), Color(0xFFD98B00)],
        ).createShader(panRect),
    );

    // Weight pill badge under pan
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(panCenter.dx, panCenter.dy + 38),
        width: 38,
        height: 22,
      ),
      const Radius.circular(99),
    );
    canvas.drawRRect(
      badgeRect,
      Paint()
        ..color = isBalanced
            ? const Color(0xFF22C55E)
            : (dark ? const Color(0xFF34385A) : const Color(0xFFFFF1C7)),
    );
    final badge = TextPainter(
      text: TextSpan(
        text: '$totalWeight',
        style: TextStyle(
          color: isBalanced
              ? Colors.white
              : (dark ? const Color(0xFFFFE082) : const Color(0xFF5C3A00)),
          fontSize: 14,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    badge.paint(
      canvas,
      Offset(panCenter.dx - badge.width / 2, panCenter.dy + 38 - badge.height / 2),
    );

    // Draw items sitting in pan
    final text = items.map((e) => e.emoji).join('');
    if (text.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(fontSize: items.length > 3 ? 22 : 30),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(panCenter.dx - tp.width / 2, panCenter.dy - tp.height + 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BalanceScalePainter old) =>
      old.angle != angle ||
      old.balanced != balanced ||
      old.target != target ||
      old.rightCount != rightCount ||
      old.rightWeight != rightWeight ||
      old.dark != dark;
}
