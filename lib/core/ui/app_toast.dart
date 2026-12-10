import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

OverlayEntry? _appToastEntry;

/// Sleek frosted floating toast pill (replaces raw SnackBar).
void showAppToast(
  BuildContext context,
  String message, {
  IconData? icon,
  bool celebrate = false,
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  final prev = _appToastEntry;
  _appToastEntry = null;
  if (prev != null && prev.mounted) prev.remove();

  final accent = brandOf(context);
  final dark = isDarkOf(context);

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _SleekAppToast(
      message: message,
      icon: icon,
      accent: accent,
      dark: dark,
      onDone: () {
        if (_appToastEntry != entry || !entry.mounted) return;
        _appToastEntry = null;
        entry.remove();
      },
    ),
  );
  _appToastEntry = entry;
  overlay.insert(entry);

  if (celebrate && context.mounted) {
    showConfettiBurst(context);
  }
}

class _SleekAppToast extends StatefulWidget {
  const _SleekAppToast({
    required this.message,
    required this.icon,
    required this.accent,
    required this.dark,
    required this.onDone,
  });

  final String message;
  final IconData? icon;
  final Color accent;
  final bool dark;
  final VoidCallback onDone;

  @override
  State<_SleekAppToast> createState() => _SleekAppToastState();
}

class _SleekAppToastState extends State<_SleekAppToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.35),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
  );

  Timer? _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(const Duration(milliseconds: 2400), _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissing) return;
    _dismissing = true;
    _timer?.cancel();
    if (mounted) {
      await _controller.reverse();
    }
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.dark
        ? const Color(0xE8242030)
        : const Color(0xF0FFFFFF);
    final borderColor = widget.dark
        ? Colors.white.withValues(alpha: 0.14)
        : widget.accent.withValues(alpha: 0.18);
    final textColor = widget.dark
        ? Colors.white
        : const Color(0xFF1F1B24);

    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Material(
            type: MaterialType.transparency,
            child: FadeTransition(
              opacity: _opacity,
              child: SlideTransition(
                position: _slide,
                child: GestureDetector(
                  onTap: _dismiss,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 420),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: borderColor, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: widget.dark ? 0.36 : 0.12,
                              ),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: widget.accent.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  widget.icon,
                                  color: widget.accent,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Flexible(
                              child: Text(
                                widget.message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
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
    );
  }
}

/// Lightweight confetti overlay without extra packages.
void showConfettiBurst(BuildContext context) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ConfettiBurst(onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward().whenComplete(widget.onDone);

  final _rand = Random();
  late final _bits = List.generate(18, (_) {
    return (
      dx: _rand.nextDouble() * 2 - 1,
      color: [
        brandOf(context),
        kidColor,
        const Color(0xFFFFB347),
        const Color(0xFF34C759),
        const Color(0xFF4FACFE),
      ][_rand.nextInt(5)],
      size: 6.0 + _rand.nextDouble() * 7,
    );
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeOut.transform(_controller.value);
          return Stack(
            children: [
              for (final bit in _bits)
                Positioned(
                  left:
                      MediaQuery.sizeOf(context).width *
                          (0.5 + bit.dx * 0.35 * t) -
                      bit.size / 2,
                  top: MediaQuery.sizeOf(context).height * (0.42 - 0.22 * t),
                  child: Opacity(
                    opacity: (1 - t).clamp(0.0, 1.0),
                    child: Transform.rotate(
                      angle: bit.dx * 6 * t,
                      child: Container(
                        width: bit.size,
                        height: bit.size * 0.6,
                        decoration: BoxDecoration(
                          color: bit.color,
                          borderRadius: BorderRadius.circular(2),
                        ),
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
}
