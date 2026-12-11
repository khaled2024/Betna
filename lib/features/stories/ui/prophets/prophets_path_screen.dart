import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../data/islamic_story.dart';
import 'islamic_story_screen.dart';
import 'prophet_places_screen.dart';

void openProphetsPath(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const ProphetsPathScreen()),
);

/// Birth / lifetime order used to teach kids who came first.
/// Harun is before Musa because he was the older brother.
const _pathOrder = <_ProphetBeat>[
  _ProphetBeat('islamic_adam', 'أول إنسان', 'First person'),
  _ProphetBeat('islamic_idris', 'أول واحد كتب', 'First to write'),
  _ProphetBeat('islamic_nuh', 'السفينة', 'The ark'),
  _ProphetBeat('islamic_hud', 'الريح', 'The wind'),
  _ProphetBeat('islamic_salih', 'الناقة', 'The camel'),
  _ProphetBeat('islamic_ibrahim', 'خليل الله', 'Close to God'),
  _ProphetBeat('islamic_lut', 'ابن أخو إبراهيم', 'Ibrahim’s nephew'),
  _ProphetBeat('islamic_ismail', 'الابن الكبير', 'The older son'),
  _ProphetBeat('islamic_ishaq', 'الابن الأصغر', 'The younger son'),
  _ProphetBeat('islamic_yaqub', 'ابن إسحاق', 'Ishaq’s son'),
  _ProphetBeat('islamic_yusuf', 'ابن يعقوب', 'Yaqub’s son'),
  _ProphetBeat('islamic_ayyub', 'صبر كتير', 'Very patient'),
  _ProphetBeat('islamic_dhul_kifl', 'كان صابر', 'He stayed patient'),
  _ProphetBeat('islamic_shuaib', 'قبل موسى', 'Before Musa'),
  _ProphetBeat('islamic_harun', 'الأخ الكبير', 'The older brother'),
  _ProphetBeat('islamic_musa', 'العصا', 'The staff'),
  _ProphetBeat('islamic_dawud', 'صوت حلو', 'A beautiful voice'),
  _ProphetBeat('islamic_sulaiman', 'ابن داود', 'Dawud’s son'),
  _ProphetBeat('islamic_ilyas', 'دعا قومه', 'He called his people'),
  _ProphetBeat('islamic_alyasa', 'بعد إلياس', 'After Ilyas'),
  _ProphetBeat('islamic_yunus', 'الحوت', 'The whale'),
  _ProphetBeat('islamic_zakariyya', 'أبو يحيى', 'Yahya’s father'),
  _ProphetBeat('islamic_yahya', 'ابن زكريا', 'Zakariyya’s son'),
  _ProphetBeat('islamic_isa', 'ابن مريم', 'Maryam’s son'),
  _ProphetBeat('islamic_muhammad', 'آخر الأنبياء', 'Last prophet'),
];

class _ProphetBeat {
  const _ProphetBeat(this.id, this.hintAr, this.hintEn);

  final String id;
  final String hintAr;
  final String hintEn;

  String hint(bool arabic) => arabic ? hintAr : hintEn;
}

class _Stop {
  const _Stop(this.story, this.beat);

  final IslamicStory story;
  final _ProphetBeat beat;
}

class ProphetsPathScreen extends ConsumerStatefulWidget {
  const ProphetsPathScreen({super.key});

  @override
  ConsumerState<ProphetsPathScreen> createState() => _ProphetsPathScreenState();
}

class _ProphetsPathScreenState extends ConsumerState<ProphetsPathScreen>
    with TickerProviderStateMixin {
  final _scroll = ScrollController();
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _walk = AnimationController(vsync: this);

  List<_Stop> _stops = const [];
  List<GlobalKey> _keys = const [];
  Object? _error;
  var _ready = false;
  var _playing = false;
  var _holdScroll = false;
  var _finished = false;
  var _focus = 0;
  var _booted = false;

  @override
  void initState() {
    super.initState();
    _walk.addListener(_onWalkTick);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_booted) return;
    _booted = true;
    if (reduceMotion(context)) {
      _draw.value = 1;
    } else {
      _draw.forward();
    }
  }

  Future<void> _load() async {
    try {
      final catalog = await IslamicStoriesCatalog.load();
      final byId = {for (final story in catalog.prophets) story.id: story};
      final stops = [
        for (final beat in _pathOrder)
          if (byId[beat.id] != null) _Stop(byId[beat.id]!, beat),
      ];
      if (!mounted) return;
      setState(() {
        _stops = stops;
        _keys = [for (var i = 0; i < stops.length; i++) GlobalKey()];
        _ready = true;
        _error = null;
        _walk.duration = Duration(
          milliseconds: 1150 * math.max(stops.length, 1),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _ready = true;
      });
    }
  }

  void _onWalkTick() {
    final count = _stops.length;
    if (count == 0) return;
    final index = (_walk.value * (count - 1)).round().clamp(0, count - 1);
    final done = _walk.isCompleted;
    final changed = index != _focus;
    if (!changed && done == _finished) return;
    setState(() {
      _focus = index;
      _finished = done;
      if (done) _playing = false;
    });
    if (!changed) return;
    HapticFeedback.selectionClick();
    _reveal(index);
  }

  void _reveal(int index) {
    if (_holdScroll) return;
    if (index < 0 || index >= _keys.length) return;
    final node = _keys[index].currentContext;
    if (node == null) return;
    Scrollable.ensureVisible(
      node,
      alignment: 0.38,
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 420),
      curve: Curves.easeOutCubic,
    );
  }

  void _haltWalk() {
    _holdScroll = true;
    _walk.stop();
    if (_scroll.hasClients) {
      _scroll.jumpTo(_scroll.offset);
    }
    _holdScroll = false;
    if (!_playing) return;
    setState(() => _playing = false);
  }

  void _toggleWalk() {
    if (_stops.isEmpty) return;
    if (_playing) {
      _haltWalk();
      return;
    }
    setState(() {
      _playing = true;
      _finished = false;
      _focus = 0;
    });
    if (reduceMotion(context)) {
      _walk.duration = Duration(milliseconds: 280 * _stops.length);
    }
    _walk.forward(from: 0);
    _reveal(0);
  }

  void _open(int index) {
    final stop = _stops[index];
    if (_playing) {
      _haltWalk();
    } else {
      setState(() => _focus = index);
    }
    openIslamicStory(context, stop.story);
  }

  @override
  void dispose() {
    _walk.removeListener(_onWalkTick);
    _draw.dispose();
    _walk.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final accent = const Color(0xFF1F6F5B);
    final gold = const Color(0xFFC4A15A);
    final stop = _focus >= 0 && _focus < _stops.length ? _stops[_focus] : null;

    return Scaffold(
      backgroundColor: pageBgOf(context),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              controller: _scroll,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: ScreenHeader(
                    title: copy.prophetsPathTitle,
                    subtitle: copy.prophetsPathSubtitle,
                    emoji: '🌙',
                    pastel: Pastel.fromAccent(accent),
                  ),
                ),
                if (_error != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        '$_error',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: dangerColor),
                      ),
                    ),
                  )
                else if (!_ready)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CupertinoActivityIndicator()),
                    ),
                  )
                else
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _PathMap(
                            stops: _stops,
                            keys: _keys,
                            draw: _draw,
                            walk: _walk,
                            playing: _playing,
                            focus: _focus,
                            arabic: copy.isArabic,
                            accent: accent,
                            gold: gold,
                            onOpen: _open,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _WalkButton(
              label: _playing
                  ? copy.prophetsPathStop
                  : _finished
                  ? copy.prophetsPathAgain
                  : copy.prophetsPathWalk,
              hint: copy.prophetsPathTap,
              playing: _playing,
              accent: accent,
              gold: gold,
              onTap: _ready && _stops.isNotEmpty ? _toggleWalk : null,
            ),
          ),
          if (stop != null)
            _NowCard(
              title: stop.story.title,
              hint: stop.beat.hint(copy.isArabic),
              emoji: stop.story.emoji,
              countLabel: copy.prophetsPathCount(_focus + 1, _stops.length),
              openLabel: copy.prophetsPathOpen,
              last: _focus == _stops.length - 1,
              accent: accent,
              gold: gold,
              onOpen: () => _open(_focus),
            ),
        ],
      ),
    );
  }
}

class _WalkButton extends StatelessWidget {
  const _WalkButton({
    required this.label,
    required this.hint,
    required this.playing,
    required this.accent,
    required this.gold,
    required this.onTap,
  });

  final String label;
  final String hint;
  final bool playing;
  final Color accent;
  final Color gold;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: playing ? accent : cardColorOf(context),
          borderRadius: BorderRadius.circular(22),
          boxShadow: softShadowOf(context),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [accent, gold]),
                shape: BoxShape.circle,
              ),
              child: Icon(
                playing ? AppIcons.pause : AppIcons.play,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: playing ? Colors.white : inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: playing
                          ? Colors.white.withValues(alpha: 0.86)
                          : mutedInkOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PathMap extends StatelessWidget {
  const _PathMap({
    required this.stops,
    required this.keys,
    required this.draw,
    required this.walk,
    required this.playing,
    required this.focus,
    required this.arabic,
    required this.accent,
    required this.gold,
    required this.onOpen,
  });

  final List<_Stop> stops;
  final List<GlobalKey> keys;
  final Animation<double> draw;
  final Animation<double> walk;
  final bool playing;
  final int focus;
  final bool arabic;
  final Color accent;
  final Color gold;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _RoadLayout.of(constraints.maxWidth, stops.length);
        final calm = reduceMotion(context);
        return SizedBox(
          height: layout.height,
          width: constraints.maxWidth,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([draw, walk]),
                    builder: (context, _) {
                      final progress = playing || walk.value > 0
                          ? walk.value
                          : draw.value;
                      return CustomPaint(
                        painter: _RoadPainter(
                          path: layout.path,
                          progress: progress,
                          accent: accent,
                          gold: gold,
                          dark: isDarkOf(context),
                        ),
                      );
                    },
                  ),
                ),
              ),
              for (var i = 0; i < stops.length; i++)
                _Station(
                  key: keys[i],
                  stop: stops[i],
                  index: i,
                  center: layout.points[i],
                  width: constraints.maxWidth,
                  active: i == focus,
                  dim: playing && i > focus,
                  arabic: arabic,
                  accent: accent,
                  gold: gold,
                  last: i == stops.length - 1,
                  onTap: () => onOpen(i),
                ),
              AnimatedBuilder(
                animation: walk,
                builder: (context, child) {
                  if (!playing && walk.value == 0) {
                    return const SizedBox.shrink();
                  }
                  final metric = _firstMetric(layout.path);
                  if (metric == null || metric.length == 0) {
                    return const SizedBox.shrink();
                  }
                  final distance = metric.length * walk.value.clamp(0.0, 1.0);
                  final tangent = metric.getTangentForOffset(distance);
                  if (tangent == null) return const SizedBox.shrink();
                  final bob = calm
                      ? 0.0
                      : math.sin(walk.value * math.pi * 18) * 3;
                  return Positioned(
                    left: tangent.position.dx - 18,
                    top: tangent.position.dy - 22 + bob,
                    child: child!,
                  );
                },
                child: _Walker(gold: gold, accent: accent),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Station extends StatelessWidget {
  const _Station({
    super.key,
    required this.stop,
    required this.index,
    required this.center,
    required this.width,
    required this.active,
    required this.dim,
    required this.arabic,
    required this.accent,
    required this.gold,
    required this.last,
    required this.onTap,
  });

  final _Stop stop;
  final int index;
  final Offset center;
  final double width;
  final bool active;
  final bool dim;
  final bool arabic;
  final Color accent;
  final Color gold;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const circle = 64.0;
    final name = _shortName(stop.story.title);
    final number = arabic ? _arabicDigits(index + 1) : '${index + 1}';
    final ring = last ? gold : accent;
    final place = prophetPlace(stop.story.id, arabic: arabic);

    return Positioned(
      left: 0,
      top: center.dy - circle / 2,
      width: width,
      height: circle + 8,
      child: EntranceAnimation(
        index: index.clamp(0, 12),
        child: AnimatedOpacity(
          opacity: dim ? 0.4 : 1,
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 240),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: center.dx - circle / 2,
                top: 0,
                child: Pressable(
                  onTap: onTap,
                  child: AnimatedContainer(
                    duration: Duration(
                      milliseconds: reduceMotion(context) ? 0 : 220,
                    ),
                    width: circle,
                    height: circle,
                    decoration: BoxDecoration(
                      color: cardColorOf(context),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: active ? ring : ring.withValues(alpha: 0.35),
                        width: active ? 3.5 : 2,
                      ),
                      boxShadow: active ? softShadowOf(context) : const [],
                    ),
                    child: Center(child: EmojiIcon(stop.story.emoji, size: 30)),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: width - center.dx + circle / 2 + 12,
                top: 6,
                child: Pressable(
                  onTap: onTap,
                  child: Column(
                    textDirection: TextDirection.ltr,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$number  $name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: Directionality.of(context),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: active ? 17 : 15,
                          fontWeight: FontWeight.w800,
                          color: last
                              ? (isDarkOf(context)
                                    ? const Color(0xFFE7C56A)
                                    : const Color(0xFF8A6A12))
                              : inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        stop.beat.hint(arabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: Directionality.of(context),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: mutedInkOf(context),
                        ),
                      ),
                      if (place.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: Directionality.of(context),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isDarkOf(context)
                                ? const Color(0xFFE7C56A)
                                : const Color(0xFFC4A15A),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Walker extends StatelessWidget {
  const _Walker({required this.gold, required this.accent});

  final Color gold;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [gold, accent]),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: const Icon(AppIcons.star, color: Colors.white, size: 18),
    );
  }
}

class _NowCard extends StatelessWidget {
  const _NowCard({
    required this.title,
    required this.hint,
    required this.emoji,
    required this.countLabel,
    required this.openLabel,
    required this.last,
    required this.accent,
    required this.gold,
    required this.onOpen,
  });

  final String title;
  final String hint;
  final String emoji;
  final String countLabel;
  final String openLabel;
  final bool last;
  final Color accent;
  final Color gold;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cardColorOf(context),
      elevation: 8,
      shadowColor: const Color(0x22000000),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: (last ? gold : accent).withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Center(child: EmojiIcon(emoji, size: 28)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      countLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: mutedInkOf(context),
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: inkOf(context),
                      ),
                    ),
                    Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: last
                            ? (isDarkOf(context)
                                  ? const Color(0xFFE7C56A)
                                  : const Color(0xFF8A6A12))
                            : accent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Pressable(
                onTap: onOpen,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    openLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoadLayout {
  const _RoadLayout(this.points, this.path, this.height);

  final List<Offset> points;
  final Path path;
  final double height;

  static const step = 118.0;
  static const top = 40.0;

  factory _RoadLayout.of(double width, int count) {
    if (count == 0) {
      return _RoadLayout(const [], Path(), 0);
    }
    final points = <Offset>[
      for (var i = 0; i < count; i++)
        Offset(width - 78 + math.sin(i * 0.85) * 14, top + i * step),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final midY = (a.dy + b.dy) / 2;
      path.cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
    }
    return _RoadLayout(points, path, points.last.dy + 56);
  }
}

class _RoadPainter extends CustomPainter {
  const _RoadPainter({
    required this.path,
    required this.progress,
    required this.accent,
    required this.gold,
    required this.dark,
  });

  final Path path;
  final double progress;
  final Color accent;
  final Color gold;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = dark ? Colors.white12 : const Color(0xFFE7D7A8);
    canvas.drawPath(path, track);

    final metric = _firstMetric(path);
    if (metric == null) return;
    final drawn = metric.extractPath(
      0,
      metric.length * progress.clamp(0.0, 1.0),
    );
    final road = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [accent, gold],
      ).createShader(Offset.zero & size);
    canvas.drawPath(drawn, road);
  }

  @override
  bool shouldRepaint(covariant _RoadPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.path != path ||
        oldDelegate.dark != dark;
  }
}

ui.PathMetric? _firstMetric(Path path) {
  for (final metric in path.computeMetrics()) {
    return metric;
  }
  return null;
}

String _shortName(String title) {
  return title
      .replaceAll('عليه السلام', '')
      .replaceAll('ﷺ', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _arabicDigits(int value) {
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return '$value'.split('').map((char) {
    final n = int.tryParse(char);
    return n == null ? char : digits[n];
  }).join();
}
