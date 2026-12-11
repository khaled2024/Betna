import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../cache/thumb_cache.dart';

/// Drop-in replacement for [Image.network] backed by [thumbCache].
class CachedImage extends StatelessWidget {
  const CachedImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit,
    this.gaplessPlayback = false,
    this.memCacheWidth,
    this.errorBuilder,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final bool gaplessPlayback;
  final int? memCacheWidth;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return errorBuilder?.call(context, Exception('empty'), null) ?? const SizedBox.shrink();
    }
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    final resolvedMemWidth = memCacheWidth ??
        (width != null && width!.isFinite && width! > 0
            ? (width! * dpr).round().clamp(120, 960)
            : 720);
    return CachedNetworkImage(
      imageUrl: url,
      cacheManager: thumbCache,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: resolvedMemWidth,
      useOldImageOnUrlChange: gaplessPlayback,
      // A fade replays even when the file is already on disk, so a swipe looks uncached.
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      errorWidget: errorBuilder == null ? null : (context, _, error) => errorBuilder!(context, error, null),
    );
  }
}

/// Still frame for a reel page: the wide picture shows at once, and the
/// portrait one covers it only after it is known to exist.
class YoutubeFrame extends StatefulWidget {
  const YoutubeFrame({super.key, required this.youtubeId, required this.isShort, this.width, this.height});

  final String youtubeId;
  final bool isShort;
  final double? width;
  final double? height;

  @override
  State<YoutubeFrame> createState() => _YoutubeFrameState();
}

class _YoutubeFrameState extends State<YoutubeFrame> {
  String? _portrait;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(YoutubeFrame old) {
    super.didUpdateWidget(old);
    if (old.youtubeId != widget.youtubeId || old.isShort != widget.isShort) {
      _portrait = null;
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final id = widget.youtubeId;
    if (!widget.isShort) return;
    final url = await cachedPortraitUrl(id);
    if (!mounted || id != widget.youtubeId || url == null) return;
    setState(() => _portrait = url);
  }

  @override
  Widget build(BuildContext context) {
    final wide = CachedImage(
      wideThumbUrl(widget.youtubeId),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF111111)),
    );
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: _portrait == null
          ? wide
          : Stack(
              fit: StackFit.expand,
              children: [
                wide,
                CachedImage(
                  _portrait!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ],
            ),
    );
  }
}
