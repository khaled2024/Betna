import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'app_icons.dart';
import 'motion.dart';

/// Semantic color tone for [showAppToast].
enum AppToastTone { brand, success, warning, danger }

/// Screen edge where [showAppToast] appears.
enum AppToastPosition { bottom, top }

OverlayEntry? _appToastEntry;

/// Dismisses any currently visible app toast immediately.
void dismissAppToast() {
  final prev = _appToastEntry;
  _appToastEntry = null;
  if (prev != null && prev.mounted) prev.remove();
}

/// Single unified frosted floating toast pill used across the entire app
/// (parent screens, kids screens, and games).
void showAppToast(
  BuildContext context,
  String message, {
  IconData? icon,
  String? emoji,
  AppToastTone tone = AppToastTone.brand,
  AppToastPosition position = AppToastPosition.bottom,
  Color? accent,
  Duration duration = const Duration(milliseconds: 2400),
  bool celebrate = false,
  bool interactive = true,
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  dismissAppToast();

  final dark = isDarkOf(context);
  final surface = cardColorOf(context);
  final inkColor = inkOf(context);
  final reducedMotion = reduceMotion(context);
  final toneColor = accent ?? _toneColor(context, tone);
  final resolvedIcon = emoji == null ? (icon ?? _defaultIcon(tone)) : null;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _UnifiedAppToast(
      message: message,
      icon: resolvedIcon,
      emoji: emoji,
      accent: toneColor,
      surface: surface,
      inkColor: inkColor,
      dark: dark,
      position: position,
      duration: duration,
      interactive: interactive,
      reducedMotion: reducedMotion,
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

Color _toneColor(BuildContext context, AppToastTone tone) => switch (tone) {
  AppToastTone.brand => brandOf(context),
  AppToastTone.success => successOf(context),
  AppToastTone.warning => warningOf(context),
  AppToastTone.danger => dangerOf(context),
};

IconData _defaultIcon(AppToastTone tone) => switch (tone) {
  AppToastTone.brand => AppIcons.sparkle,
  AppToastTone.success => AppIcons.check,
  AppToastTone.warning => AppIcons.warning,
  AppToastTone.danger => AppIcons.warning,
};

class _UnifiedAppToast extends StatefulWidget {
  const _UnifiedAppToast({
    required this.message,
    required this.icon,
    required this.emoji,
    required this.accent,
    required this.surface,
    required this.inkColor,
    required this.dark,
    required this.position,
    required this.duration,
    required this.interactive,
    required this.reducedMotion,
    required this.onDone,
  });

  final String message;
  final IconData? icon;
  final String? emoji;
  final Color accent;
  final Color surface;
  final Color inkColor;
  final bool dark;
  final AppToastPosition position;
  final Duration duration;
  final bool interactive;
  final bool reducedMotion;
  final VoidCallback onDone;

  @override
  State<_UnifiedAppToast> createState() => _UnifiedAppToastState();
}

class _UnifiedAppToastState extends State<_UnifiedAppToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.reducedMotion ? 0 : 280),
    reverseDuration: Duration(milliseconds: widget.reducedMotion ? 0 : 210),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: widget.position == AppToastPosition.top
        ? const Offset(0, -0.35)
        : const Offset(0, 0.35),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.94,
    end: 1.0,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
  );

  Timer? _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    if (widget.reducedMotion) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
    _timer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissing) return;
    _dismissing = true;
    _timer?.cancel();
    if (mounted && !widget.reducedMotion) {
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
    final isTop = widget.position == AppToastPosition.top;
    final bg = widget.surface.withValues(alpha: widget.dark ? 0.92 : 0.95);
    final borderColor = widget.accent.withValues(
      alpha: widget.dark ? 0.34 : 0.22,
    );

    final pill = ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: borderColor, width: 1.25),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: widget.dark ? 0.40 : 0.12,
                ),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: widget.accent.withValues(
                  alpha: widget.dark ? 0.16 : 0.10,
                ),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.emoji != null || widget.icon != null) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        widget.accent.withValues(
                          alpha: widget.dark ? 0.28 : 0.20,
                        ),
                        widget.accent.withValues(
                          alpha: widget.dark ? 0.14 : 0.08,
                        ),
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.accent.withValues(alpha: 0.24),
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: widget.emoji != null
                      ? EmojiIcon(widget.emoji!, size: 20)
                      : Icon(widget.icon, color: widget.accent, size: 18),
                ),
                const SizedBox(width: 11),
              ],
              Flexible(
                child: Text(
                  widget.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: appFont,
                    color: widget.inkColor,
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
    );

    final body = widget.interactive
        ? GestureDetector(
            onTap: _dismiss,
            onVerticalDragEnd: (details) {
              final v = details.primaryVelocity ?? 0;
              if ((isTop && v < -120) || (!isTop && v > 120)) {
                _dismiss();
              }
            },
            child: pill,
          )
        : pill;

    final animated = FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(scale: _scale, child: body),
      ),
    );

    final aligned = SafeArea(
      child: Align(
        alignment: isTop ? Alignment.topCenter : Alignment.bottomCenter,
        child: Padding(
          padding: isTop
              ? const EdgeInsets.fromLTRB(16, 10, 16, 0)
              : const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Material(type: MaterialType.transparency, child: animated),
        ),
      ),
    );

    return widget.interactive ? aligned : IgnorePointer(child: aligned);
  }
}

/// Lightweight confetti overlay without extra packages.
void showConfettiBurst(BuildContext context) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  final brand = brandOf(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ConfettiBurst(
      brand: brand,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst({required this.brand, required this.onDone});

  final Color brand;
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
        widget.brand,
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
