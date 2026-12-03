import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Soft floating toast — better than a raw SnackBar for mom UX.
void showAppToast(BuildContext context, String message, {IconData? icon, bool celebrate = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.clearSnackBars();
  messenger?.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: inkOf(context),
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: const Color(0xFFFFB347), size: 20),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, height: 1.35),
            ),
          ),
        ],
      ),
      duration: const Duration(milliseconds: 2200),
    ),
  );
  if (celebrate && context.mounted) {
    showConfettiBurst(context);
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

class _ConfettiBurstState extends State<_ConfettiBurst> with SingleTickerProviderStateMixin {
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
                  left: MediaQuery.sizeOf(context).width * (0.5 + bit.dx * 0.35 * t) - bit.size / 2,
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
