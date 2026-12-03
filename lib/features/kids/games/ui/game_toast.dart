import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/ui/motion.dart';

OverlayEntry? _toast;

/// White pill at the top of a kids game. No sound and no network.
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
    duration: const Duration(milliseconds: 1200),
  );
  late final Animation<double> _opacity = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 18,
    ),
    TweenSequenceItem(tween: ConstantTween(1), weight: 64),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 18,
    ),
  ]).animate(_controller);
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: const Offset(0, -0.35), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _controller,
          curve: const Interval(0, 0.22, curve: Curves.easeOutCubic),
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
      _hold = Timer(const Duration(milliseconds: 900), _finish);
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
            padding: const EdgeInsets.only(top: 8),
            child: FadeTransition(
              opacity: _opacity,
              child: SlideTransition(
                position: _slide,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x332A1E3C),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EmojiIcon(widget.emoji, size: 28),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: min(width - 96, 280),
                          ),
                          child: Text(
                            widget.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF1F1B24),
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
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
    );
  }
}
