import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

bool reduceMotion(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Shrinks slightly while pressed, like iOS buttons and cards.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, required this.onTap, this.scale = 0.96});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  var _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        // Quick squish on press, softer springy release.
        duration: Duration(milliseconds: reduceMotion(context) ? 0 : (_pressed ? 100 : 240)),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Fades and slides the child up once, delayed by [index] for a staggered list.
class EntranceAnimation extends StatefulWidget {
  const EntranceAnimation({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<EntranceAnimation> createState() => _EntranceAnimationState();
}

class _EntranceAnimationState extends State<EntranceAnimation> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  late final _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  late final _slide = Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(_curve);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (reduceMotion(context)) {
      _controller.value = 1;
    } else {
      Future.delayed(Duration(milliseconds: 70 * widget.index), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Gentle up-and-down float for avatars.
class FloatingMotion extends StatefulWidget {
  const FloatingMotion({super.key, required this.child, this.distance = 6, this.delay = Duration.zero});

  final Widget child;
  final double distance;
  final Duration delay;

  @override
  State<FloatingMotion> createState() => _FloatingMotionState();
}

class _FloatingMotionState extends State<FloatingMotion> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final _curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      Future.delayed(widget.delay, () {
        if (mounted && !reduceMotion(context)) _controller.repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, -widget.distance * _curve.value),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// Emoji glyphs need an explicit color-emoji fallback on some iOS builds.
/// Prefer [EmojiIcon], since glyphs still render as boxes on some simulators.
TextStyle emojiStyle(double size) =>
    TextStyle(fontSize: size, fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji']);

/// Draws an emoji from the bundled Twemoji SVGs. Falls back to the text glyph
/// when the emoji has no bundled asset.
class EmojiIcon extends StatelessWidget {
  const EmojiIcon(this.emoji, {super.key, required this.size});

  final String emoji;
  final double size;

  static Set<String>? _bundledEmojiAssets;
  static final Map<String, String?> _resolvedCache = {};

  /// Preloads the set of bundled emoji SVG paths once so [EmojiIcon] never
  /// triggers failed asset-load retries during widget builds.
  static Future<void> warmAssetManifest() async {
    if (_bundledEmojiAssets != null) return;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _bundledEmojiAssets = manifest
          .listAssets()
          .where((a) => a.startsWith('assets/emoji/'))
          .toSet();
      _resolvedCache.clear();
    } catch (_) {
      // Fall back quietly to lazy resolution (e.g. headless unit tests).
    }
  }

  /// Twemoji file names drop U+FE0F unless the emoji is a ZWJ sequence.
  static String assetFor(String emoji, {bool keepVariation = false}) {
    var codes = emoji.runes.toList();
    if (!keepVariation && !codes.contains(0x200d)) {
      codes = codes.where((c) => c != 0xfe0f).toList();
    }
    return 'assets/emoji/${codes.map((c) => c.toRadixString(16)).join('-')}.svg';
  }

  /// Resolves the bundled emoji asset path via the preloaded manifest when
  /// available (`''` means confirmed missing; `null` means manifest not loaded).
  static String? resolveAssetIfKnown(String emoji) {
    final assets = _bundledEmojiAssets;
    if (assets == null) return null;
    return _resolvedCache.putIfAbsent(emoji, () {
      final primary = assetFor(emoji);
      if (assets.contains(primary)) return primary;
      final withFe0f = assetFor(emoji, keepVariation: true);
      if (withFe0f != primary && assets.contains(withFe0f)) return withFe0f;
      return '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final cached = resolveAssetIfKnown(emoji);
    if (cached != null) {
      if (cached.isEmpty) {
        return _EmojiGlyphFallback(emoji: emoji, size: size);
      }
      return SvgPicture.asset(
        cached,
        width: size,
        height: size,
        errorBuilder: (_, _, _) => _EmojiGlyphFallback(emoji: emoji, size: size),
      );
    }

    final primary = assetFor(emoji);
    final withFe0f = assetFor(emoji, keepVariation: true);
    return SvgPicture.asset(
      primary,
      width: size,
      height: size,
      errorBuilder: (_, _, _) {
        if (withFe0f != primary) {
          return SvgPicture.asset(
            withFe0f,
            width: size,
            height: size,
            errorBuilder: (_, _, _) => _EmojiGlyphFallback(emoji: emoji, size: size),
          );
        }
        return _EmojiGlyphFallback(emoji: emoji, size: size);
      },
    );
  }
}

class _EmojiGlyphFallback extends StatelessWidget {
  const _EmojiGlyphFallback({required this.emoji, required this.size});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          emoji,
          textAlign: TextAlign.center,
          style: emojiStyle(size * 0.85),
        ),
      ),
    );
  }
}
