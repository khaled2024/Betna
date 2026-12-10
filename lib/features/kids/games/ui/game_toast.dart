import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/ui/motion.dart';

OverlayEntry? _toast;

/// Sleek frosted pill at the top of kids screens. No sound and no network.
void showGameToast(
  BuildContext context, {
  required String emoji,
  required String message,
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  dismissGameToast();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _GameToast(
      emoji: emoji,
      message: message,
      onDone: () {
        if (_toast != entry || !entry.mounted) return;
        _toast = null;
        entry.remove();
      },
    ),
  );
  _toast = entry;
  overlay.insert(entry);
}

void dismissGameToast() {
  final entry = _toast;
  _toast = null;
  if (entry != null && entry.mounted) entry.remove();
}

class _GameToast extends StatefulWidget {
  const _GameToast({
    required this.emoji,
    required this.message,
    required this.onDone,
  });

  final String emoji;
  final String message;
  final VoidCallback onDone;

  @override
  State<_GameToast> createState() => _GameToastState();
}

class _GameToastState extends State<_GameToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final Animation<double> _opacity = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 14,
    ),
    TweenSequenceItem(tween: ConstantTween(1), weight: 72),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 14,
    ),
  ]).animate(_controller);
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: const Offset(0, -0.4), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0, 0.18, curve: Curves.easeOutBack),
        ),
      );
  late final Animation<double> _scale = Tween<double>(begin: 0.92, end: 1.0)
      .animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0, 0.18, curve: Curves.easeOutCubic),
        ),
      );
  Timer? _hold;
  var _started = false;
  var _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _controller.value = 1;
      _hold = Timer(const Duration(milliseconds: 1400), _finish);
      return;
    }
    _controller.forward().whenComplete(_finish);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _hold?.cancel();
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Material(
              type: MaterialType.transparency,
              child: FadeTransition(
                opacity: _opacity,
                child: SlideTransition(
                  position: _slide,
                  child: ScaleTransition(
                    scale: _scale,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xF2FFFFFF),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: const Color(0x266554C8),
                              width: 1.4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x222A1E3C),
                                blurRadius: 24,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFF3EEFF),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: EmojiIcon(widget.emoji, size: 24),
                              ),
                              const SizedBox(width: 10),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: min(width - 110, 290),
                                ),
                                child: Text(
                                  widget.message,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF1F1B24),
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.3,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
