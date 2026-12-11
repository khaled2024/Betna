import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/ui/fancy.dart';
import '../../../../core/ui/ios_page.dart';
import '../../../../core/ui/motion.dart';
import '../../../settings/logic/app_language_provider.dart';
import '../../data/islamic_story.dart';
import 'islamic_story_screen.dart';

const _accent = Color(0xFF1F6F5B);
const _gold = Color(0xFFC4A15A);

const _ibrahimId = 'islamic_ibrahim';
const _ismailId = 'islamic_ismail';
const _ishaqId = 'islamic_ishaq';
const _yaqubId = 'islamic_yaqub';
const _yusufId = 'islamic_yusuf';
const _lutId = 'islamic_lut';
const _muhammadId = 'islamic_muhammad';

const _familyIds = <String>[
  _ibrahimId,
  _lutId,
  _ismailId,
  _ishaqId,
  _yaqubId,
  _yusufId,
];

const _storyIds = <String>[..._familyIds, _muhammadId];

/// Agreed father-to-son line from Adnan to Muhammad.
/// Generations between Ismail and Adnan stay unnamed.
const _nasab = <_NasabStep>[
  _NasabStep(
    ar: 'إسماعيل',
    en: 'Ismail',
    roleAr: 'ابن إبراهيم',
    roleEn: 'Ibrahim’s son',
    storyId: _ismailId,
  ),
  _NasabStep(
    ar: 'أجيال كتير لحد عدنان',
    en: 'Many generations until Adnan',
    bridge: true,
  ),
  _NasabStep(ar: 'عدنان', en: 'Adnan'),
  _NasabStep(ar: 'معد', en: 'Maad'),
  _NasabStep(ar: 'نزار', en: 'Nizar'),
  _NasabStep(ar: 'مضر', en: 'Mudar'),
  _NasabStep(ar: 'إلياس', en: 'Ilyas'),
  _NasabStep(ar: 'مدركة', en: 'Mudrika'),
  _NasabStep(ar: 'خزيمة', en: 'Khuzayma'),
  _NasabStep(ar: 'كنانة', en: 'Kinanah'),
  _NasabStep(ar: 'النضر', en: 'Al-Nadr'),
  _NasabStep(ar: 'مالك', en: 'Malik'),
  _NasabStep(ar: 'فهر', en: 'Fihr', roleAr: 'قريش', roleEn: 'Quraysh'),
  _NasabStep(ar: 'غالب', en: 'Ghalib'),
  _NasabStep(ar: 'لؤي', en: 'Luay'),
  _NasabStep(ar: 'كعب', en: 'Kab'),
  _NasabStep(ar: 'مرة', en: 'Murra'),
  _NasabStep(ar: 'كلاب', en: 'Kilab'),
  _NasabStep(ar: 'قصي', en: 'Qusay'),
  _NasabStep(ar: 'عبد مناف', en: 'Abd Manaf'),
  _NasabStep(ar: 'هاشم', en: 'Hashim'),
  _NasabStep(
    ar: 'عبد المطلب',
    en: 'Abd al-Muttalib',
    roleAr: 'جد محمد',
    roleEn: 'Muhammad’s grandfather',
  ),
  _NasabStep(
    ar: 'عبد الله',
    en: 'Abdullah',
    roleAr: 'أبو محمد',
    roleEn: 'Muhammad’s father',
  ),
  _NasabStep(
    ar: 'محمد',
    en: 'Muhammad',
    roleAr: 'آخر الأنبياء',
    roleEn: 'Last prophet',
    storyId: _muhammadId,
  ),
];

void openProphetFamily(BuildContext context) => Navigator.push(
  context,
  CupertinoPageRoute(builder: (_) => const ProphetFamilyScreen()),
);

/// Ibrahim at the top, his two sons under him, and Lut beside him as a nephew.
class ProphetFamilyScreen extends ConsumerStatefulWidget {
  const ProphetFamilyScreen({super.key});

  @override
  ConsumerState<ProphetFamilyScreen> createState() =>
      _ProphetFamilyScreenState();
}

class _ProphetFamilyScreenState extends ConsumerState<ProphetFamilyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1760),
  );

  Map<String, IslamicStory>? _stories;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) _draw.value = 1;
  }

  Future<void> _load() async {
    try {
      final catalog = await IslamicStoriesCatalog.load();
      final byId = {for (final story in catalog.stories) story.id: story};
      final picked = <String, IslamicStory>{};
      for (final id in _storyIds) {
        final story = byId[id];
        if (story == null) {
          _fail();
          return;
        }
        picked[id] = story;
      }
      if (!mounted) return;
      setState(() {
        _stories = picked;
        _ready = true;
      });
      _kickoffMotion();
    } catch (_) {
      _fail();
    }
  }

  void _fail() {
    if (!mounted) return;
    setState(() {
      _stories = null;
      _ready = true;
    });
  }

  void _kickoffMotion() {
    if (!mounted) return;
    if (reduceMotion(context)) {
      _draw.value = 1;
      return;
    }
    if (_draw.value == 0 && !_draw.isAnimating) _draw.forward();
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = ref.watch(appCopyProvider);
    final stories = _stories;

    return IosPage(
      title: copy.t('شجرة عيلة إبراهيم', 'Ibrahim’s family tree'),
      subtitle: copy.t('مين ابن مين', 'Who is whose son'),
      emoji: '🌳',
      pastel: Pastel.fromAccent(_accent),
      slivers: [
        if (!_ready)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CupertinoActivityIndicator()),
            ),
          )
        else if (stories == null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: Text(
                copy.t(
                  'مش قادرين نفتح الشجرة دلوقتي',
                  'The tree could not open',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: dangerColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: _FamilyCard(
              stories: stories,
              draw: _draw,
              caption: copy.t(
                'دوس على الاسم عشان الحكاية',
                'Tap a name to open the story',
              ),
              roles: {
                _ibrahimId: copy.t('الأب', 'Father'),
                _ismailId: copy.t('الابن الكبير', 'Older son'),
                _ishaqId: copy.t('الابن الأصغر', 'Younger son'),
                _yaqubId: copy.t('ابن إسحاق', 'Ishaq’s son'),
                _yusufId: copy.t('ابن يعقوب', 'Yaqub’s son'),
                _lutId: copy.t('ابن الأخ', 'Nephew'),
              },
              onOpen: (story) => openIslamicStory(context, story),
              nasabTitle: copy.t(
                'نسل إسماعيل لحد محمد',
                'Ismail’s line to Muhammad',
              ),
              nasabNote: copy.t(
                'من إسماعيل بن إبراهيم. ومن عدنان لتحت، كل اسم ابن اللي فوقه.',
                'From Ismail, Ibrahim’s son. From Adnan downward, each name is the son of the one above.',
              ),
              tr: copy.t,
            ),
          ),
      ],
    );
  }
}

class _FamilyCard extends StatelessWidget {
  const _FamilyCard({
    required this.stories,
    required this.draw,
    required this.roles,
    required this.caption,
    required this.onOpen,
    required this.nasabTitle,
    required this.nasabNote,
    required this.tr,
  });

  final Map<String, IslamicStory> stories;
  final Animation<double> draw;
  final Map<String, String> roles;
  final String caption;
  final ValueChanged<IslamicStory> onOpen;
  final String nasabTitle;
  final String nasabNote;
  final String Function(String arabic, String english) tr;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: cardColorOf(context),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: _gold.withValues(alpha: dark ? 0.45 : 0.55),
              ),
              boxShadow: softShadowOf(context),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      if (!width.isFinite || width < 8) {
                        return const SizedBox.shrink();
                      }
                      final rtl =
                          Directionality.of(context) == TextDirection.rtl;
                      final layout = _TreeLayout.of(width, rtl: rtl);
                      return _TreeCanvas(
                        layout: layout,
                        stories: stories,
                        roles: roles,
                        draw: draw,
                        onOpen: onOpen,
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  EntranceAnimation(
                    index: 6,
                    child: _NasabSpine(
                      title: nasabTitle,
                      note: nasabNote,
                      steps: [
                        for (final step in _nasab)
                          _NasabView(
                            name: tr(step.ar, step.en),
                            role: step.roleAr.isEmpty
                                ? ''
                                : tr(step.roleAr, step.roleEn),
                            bridge: step.bridge,
                            emoji: step.storyId == null
                                ? null
                                : stories[step.storyId]?.emoji,
                            onTap:
                                step.storyId == null ||
                                    stories[step.storyId] == null
                                ? null
                                : () => onOpen(stories[step.storyId]!),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 28),
                    color: _gold.withValues(alpha: 0.28),
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      caption,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: mutedInkOf(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TreeCanvas extends StatelessWidget {
  const _TreeCanvas({
    required this.layout,
    required this.stories,
    required this.roles,
    required this.draw,
    required this.onOpen,
  });

  final _TreeLayout layout;
  final Map<String, IslamicStory> stories;
  final Map<String, String> roles;
  final Animation<double> draw;
  final ValueChanged<IslamicStory> onOpen;

  @override
  Widget build(BuildContext context) {
    final narrow = layout.nodeWidth < 98;
    return SizedBox(
      width: layout.width,
      height: layout.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: draw,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _BranchPainter(
                      links: layout.links,
                      nephew: layout.nephew,
                      progress: draw.value,
                      accent: _accent,
                      gold: _gold,
                      surface: cardColorOf(context),
                      dark: isDarkOf(context),
                      stroke: layout.stroke,
                      signature: layout.signature,
                    ),
                  );
                },
              ),
            ),
          ),
          for (var i = 0; i < _familyIds.length; i++)
            _placedNode(context, index: i, id: _familyIds[i], narrow: narrow),
        ],
      ),
    );
  }

  Widget _placedNode(
    BuildContext context, {
    required int index,
    required String id,
    required bool narrow,
  }) {
    final story = stories[id];
    final center = layout.centers[id];
    if (story == null || center == null) return const SizedBox.shrink();
    final seat = _seatOf(id);
    final name = _shortName(story.title);
    final role = roles[id] ?? '';
    final left = center.dx - layout.nodeWidth / 2;
    return Positioned(
      left: left,
      top: center.dy - layout.circle / 2,
      width: layout.nodeWidth,
      child: EntranceAnimation(
        index: index.clamp(0, 8),
        child: _PersonNode(
          name: name,
          role: role,
          emoji: story.emoji,
          seat: seat,
          circle: layout.circle,
          narrow: narrow,
          onTap: () => onOpen(story),
        ),
      ),
    );
  }
}

enum _Seat { root, nephew, son }

_Seat _seatOf(String id) {
  if (id == _lutId) return _Seat.nephew;
  if (id == _ibrahimId) return _Seat.root;
  return _Seat.son;
}

class _PersonNode extends StatelessWidget {
  const _PersonNode({
    required this.name,
    required this.role,
    required this.emoji,
    required this.seat,
    required this.circle,
    required this.narrow,
    required this.onTap,
  });

  final String name;
  final String role;
  final String emoji;
  final _Seat seat;
  final double circle;
  final bool narrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final card = cardColorOf(context);
    final dark = isDarkOf(context);
    final ring = seat == _Seat.son ? _accent : _gold;
    final roleInk = seat == _Seat.son
        ? (dark ? const Color(0xFF8FD0BE) : _accent)
        : (dark ? const Color(0xFFE7C56A) : const Color(0xFF8A6A12));
    final nameSize = narrow ? 12.5 : 14.0;
    final roleSize = narrow ? 10.5 : 11.5;

    return Semantics(
      button: true,
      label: '$name, $role',
      onTap: onTap,
      child: ExcludeSemantics(
        child: Pressable(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: circle,
                height: circle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.35, -0.45),
                    radius: 1.05,
                    colors: [
                      Color.lerp(card, Colors.white, dark ? 0.08 : 0.62) ??
                          card,
                      Color.lerp(card, ring, dark ? 0.24 : 0.14) ?? card,
                    ],
                  ),
                  border: Border.all(
                    color: ring,
                    width: seat == _Seat.root ? 3.2 : 2.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ring.withValues(alpha: dark ? 0.32 : 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Center(child: EmojiIcon(emoji, size: circle * 0.44)),
              ),
              const SizedBox(height: _TreeLayout.belowCircle),
              SizedBox(
                height: _TreeLayout.nameH,
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: nameSize,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: inkOf(context),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: _TreeLayout.lineGap),
              SizedBox(
                height: _TreeLayout.roleH,
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: seat == _Seat.nephew
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: _gold.withValues(alpha: dark ? 0.18 : 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _gold.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1,
                            ),
                            child: Text(
                              role,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: roleSize,
                                height: 1,
                                fontWeight: FontWeight.w800,
                                color: roleInk,
                              ),
                            ),
                          ),
                        )
                      : Text(
                          role,
                          maxLines: 1,
                          softWrap: false,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: roleSize,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: roleInk,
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

class _Slots {
  const _Slots({
    required this.circle,
    required this.nodeWidth,
    required this.ismail,
    required this.ishaq,
    required this.ibrahim,
    required this.lut,
  });

  final double circle;
  final double nodeWidth;
  final double ismail;
  final double ishaq;
  final double ibrahim;
  final double lut;
}

class _DrawnLink {
  const _DrawnLink({
    required this.path,
    required this.begin,
    required this.end,
    required this.origin,
  });

  final Path path;
  final double begin;
  final double end;
  final Offset origin;
}

class _TreeLayout {
  const _TreeLayout({
    required this.width,
    required this.height,
    required this.circle,
    required this.nodeWidth,
    required this.centers,
    required this.links,
    required this.nephew,
    required this.stroke,
    required this.signature,
  });

  static const nameH = 20.0;
  static const roleH = 18.0;
  static const belowCircle = 6.0;
  static const lineGap = 2.0;
  static const stemGap = 5.0;
  static const curveGap = 38.0;
  static const topPad = 18.0;
  static const bottomPad = 8.0;

  static double get textBlock => belowCircle + nameH + lineGap + roleH;

  final double width;
  final double height;
  final double circle;
  final double nodeWidth;
  final Map<String, Offset> centers;
  final List<_DrawnLink> links;
  final Path nephew;
  final double stroke;
  final int signature;

  factory _TreeLayout.of(double width, {required bool rtl}) {
    final slots = _fit(width) ?? _squeeze(width);
    return _TreeLayout._assemble(width: width, rtl: rtl, slots: slots);
  }

  /// LTR: Lut at the outer left, Ismail just under Ibrahim, Ishaq’s line on
  /// the open side. RTL mirrors X, so the older son stays on the reading-start
  /// side and Lut stays beside Ibrahim, not above Yaqub.
  static _Slots? _fit(double width) {
    var circle = (width * 0.175).clamp(48.0, 72.0);
    var node = (width * 0.31).clamp(78.0, 118.0);
    const pad = 2.0;
    for (var attempt = 0; attempt < 14; attempt++) {
      final half = node / 2;
      final usable = width - pad * 2;
      final fatherGap = node + 14;
      final olderInset = node * 0.22;
      final youngerReach = node + 14 - olderInset;
      final needed = fatherGap + youngerReach + node;
      if (needed <= usable && circle + 14 <= node) {
        final spare = usable - needed;
        final fatherExtra = spare * 0.22;
        final side = (spare - fatherExtra) / 2;
        final lut = pad + half + side;
        final ibrahim = lut + fatherGap + fatherExtra;
        final ismail = ibrahim - olderInset;
        final ishaq = ibrahim + youngerReach;
        final inside =
            lut - half >= pad - 0.1 &&
            ishaq + half <= width - pad + 0.1 &&
            ismail > lut &&
            ishaq > ismail;
        if (inside) {
          return _Slots(
            circle: circle,
            nodeWidth: node,
            ismail: ismail,
            ishaq: ishaq,
            ibrahim: ibrahim,
            lut: lut,
          );
        }
      }
      node -= 4;
      if (node < circle + 14) circle = math.max(44.0, node - 14);
      if (node < 64) break;
    }
    return null;
  }

  static _Slots _squeeze(double width) {
    final node = math.min(88.0, math.max(52.0, (width - 4) / 2.4));
    final circle = math.min(48.0, math.max(40.0, node - 14));
    final half = node / 2;
    final hi = math.max(half, width - half);
    double clampX(double x) => x.clamp(half, hi);
    final lut = clampX(half + 1);
    final ibrahim = clampX(lut + node + 8);
    final ishaq = clampX(math.max(ibrahim + node * 0.45, width - half));
    return _Slots(
      circle: circle,
      nodeWidth: node,
      ismail: clampX(ibrahim - node * 0.2),
      ishaq: ishaq,
      ibrahim: ibrahim,
      lut: lut,
    );
  }

  factory _TreeLayout._assemble({
    required double width,
    required bool rtl,
    required _Slots slots,
  }) {
    double xOf(double ltr) => rtl ? width - ltr : ltr;
    final circle = slots.circle;
    final pitch = circle + textBlock + stemGap + curveGap;

    Offset at(double ltrX, int row) {
      return Offset(xOf(ltrX), topPad + circle / 2 + row * pitch);
    }

    final centers = <String, Offset>{
      _ibrahimId: at(slots.ibrahim, 0),
      _lutId: at(slots.lut, 0),
      _ismailId: at(slots.ismail, 1),
      _ishaqId: at(slots.ishaq, 1),
      _yaqubId: at(slots.ishaq, 2),
      _yusufId: at(slots.ishaq, 3),
    };

    Offset outOf(Offset center) =>
        Offset(center.dx, center.dy + circle / 2 + textBlock + stemGap);

    Offset into(Offset center) => Offset(center.dx, center.dy - circle / 2);

    Path childPath(Offset from, Offset to) {
      final midY = (from.dy + to.dy) / 2;
      final sameColumn = (to.dx - from.dx).abs() < 6;
      final bow = sameColumn ? 16.0 * (to.dx >= width / 2 ? 1 : -1) : 0.0;
      return Path()
        ..moveTo(from.dx, from.dy)
        ..cubicTo(from.dx + bow, midY, to.dx + bow, midY, to.dx, to.dy);
    }

    final ibrahim = centers[_ibrahimId]!;
    final ismail = centers[_ismailId]!;
    final ishaq = centers[_ishaqId]!;
    final yaqub = centers[_yaqubId]!;
    final yusuf = centers[_yusufId]!;
    final lut = centers[_lutId]!;
    final fromFather = outOf(ibrahim);

    final links = <_DrawnLink>[
      _DrawnLink(
        path: childPath(fromFather, into(ismail)),
        begin: 0.05,
        end: 0.46,
        origin: fromFather,
      ),
      _DrawnLink(
        path: childPath(fromFather, into(ishaq)),
        begin: 0.12,
        end: 0.54,
        origin: fromFather,
      ),
      _DrawnLink(
        path: childPath(outOf(ishaq), into(yaqub)),
        begin: 0.46,
        end: 0.76,
        origin: outOf(ishaq),
      ),
      _DrawnLink(
        path: childPath(outOf(yaqub), into(yusuf)),
        begin: 0.70,
        end: 1,
        origin: outOf(yaqub),
      ),
    ];

    final height = centers[_yusufId]!.dy + circle / 2 + textBlock + bottomPad;
    final signature = Object.hashAll([
      width.round(),
      (circle * 10).round(),
      rtl ? 1 : 0,
      for (final id in _familyIds) ...[
        (centers[id]!.dx * 10).round(),
        (centers[id]!.dy * 10).round(),
      ],
    ]);

    return _TreeLayout(
      width: width,
      height: height,
      circle: circle,
      nodeWidth: slots.nodeWidth,
      centers: centers,
      links: links,
      nephew: _nephewPath(ibrahim, lut, circle / 2),
      stroke: (circle * 0.072).clamp(3.2, 4.8),
      signature: signature,
    );
  }

  /// Shoulder arc. Lut is a nephew, so the line never drops like a son’s line.
  static Path _nephewPath(Offset ibrahim, Offset lut, double radius) {
    final toward = lut.dx < ibrahim.dx ? -1.0 : 1.0;
    final start = Offset(
      ibrahim.dx + toward * radius,
      ibrahim.dy - radius * 0.04,
    );
    final end = Offset(lut.dx - toward * radius, lut.dy - radius * 0.04);
    final gap = (end.dx - start.dx).abs();
    final lift = -math.min(gap * 0.42, radius * 0.85);
    final midX = (start.dx + end.dx) / 2;
    return Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(midX, start.dy + lift, midX, end.dy + lift, end.dx, end.dy);
  }
}

class _BranchPainter extends CustomPainter {
  const _BranchPainter({
    required this.links,
    required this.nephew,
    required this.progress,
    required this.accent,
    required this.gold,
    required this.surface,
    required this.dark,
    required this.stroke,
    required this.signature,
  });

  final List<_DrawnLink> links;
  final Path nephew;
  final double progress;
  final Color accent;
  final Color gold;
  final Color surface;
  final bool dark;
  final double stroke;
  final int signature;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [accent, gold],
      ).createShader(Offset.zero & size);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = dark ? Colors.white12 : const Color(0xFFE7D7A8);
    final side = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.2, stroke - 0.6)
      ..strokeCap = StrokeCap.round
      ..color = gold;
    final sideTrack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.2, stroke - 0.6)
      ..strokeCap = StrokeCap.round
      ..color = gold.withValues(alpha: dark ? 0.28 : 0.22);

    final nephewT = _span(progress, 0, 0.36);
    _dashed(canvas, nephew, 1, sideTrack);
    _dashed(canvas, nephew, nephewT, side);

    final beads = <Offset>[];
    for (final link in links) {
      final t = _span(progress, link.begin, link.end);
      _solid(canvas, link.path, 1, track);
      _solid(canvas, link.path, t, line);
      if (t <= 0.04) continue;
      if (beads.any((origin) => (origin - link.origin).distance < 1)) continue;
      beads.add(link.origin);
      canvas.drawCircle(link.origin, stroke * 0.95, Paint()..color = surface);
      canvas.drawCircle(link.origin, stroke * 0.58, Paint()..color = gold);
    }
  }

  void _solid(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    for (final metric in path.computeMetrics()) {
      final end = metric.length * t.clamp(0.0, 1.0);
      if (end <= 0) continue;
      canvas.drawPath(metric.extractPath(0, end), paint);
    }
  }

  void _dashed(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    final dash = math.max(5.0, stroke * 1.6);
    final gap = math.max(3.4, stroke * 1.1);
    for (final metric in path.computeMetrics()) {
      final limit = metric.length * t.clamp(0.0, 1.0);
      var start = 0.0;
      while (start < limit) {
        final end = math.min(start + dash, limit);
        canvas.drawPath(metric.extractPath(start, end), paint);
        start += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BranchPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.dark != dark ||
        oldDelegate.surface != surface ||
        oldDelegate.signature != signature;
  }
}

double _span(double t, double begin, double end) {
  if (t <= begin) return 0;
  if (t >= end) return 1;
  final local = (t - begin) / (end - begin);
  return Curves.easeOutCubic.transform(local);
}

class _NasabStep {
  const _NasabStep({
    required this.ar,
    required this.en,
    this.roleAr = '',
    this.roleEn = '',
    this.bridge = false,
    this.storyId,
  });

  final String ar;
  final String en;
  final String roleAr;
  final String roleEn;
  final bool bridge;
  final String? storyId;
}

class _NasabView {
  const _NasabView({
    required this.name,
    required this.role,
    required this.bridge,
    this.emoji,
    this.onTap,
  });

  final String name;
  final String role;
  final bool bridge;
  final String? emoji;
  final VoidCallback? onTap;
}

class _NasabSpine extends StatelessWidget {
  const _NasabSpine({
    required this.title,
    required this.note,
    required this.steps,
  });

  final String title;
  final String note;
  final List<_NasabView> steps;

  static const _dot = 32.0;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w800,
              color: dark ? const Color(0xFF8FD0BE) : _accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            note,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              fontWeight: FontWeight.w700,
              color: mutedInkOf(context),
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0)
              _NasabJoin(dashed: steps[i].bridge || steps[i - 1].bridge),
            _NasabRow(step: steps[i], last: i == steps.length - 1),
          ],
        ],
      ),
    );
  }
}

class _NasabJoin extends StatelessWidget {
  const _NasabJoin({required this.dashed});

  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: _NasabSpine._dot,
        height: 16,
        child: dashed
            ? Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 3.5,
                      height: 3.5,
                      decoration: const BoxDecoration(
                        color: _gold,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              )
            : Center(
                child: Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [_accent, _gold],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _NasabRow extends StatelessWidget {
  const _NasabRow({required this.step, required this.last});

  final _NasabView step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    if (step.bridge) {
      return SizedBox(
        height: 32,
        child: Row(
          children: [
            const SizedBox(width: _NasabSpine._dot),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                step.name,
                maxLines: 2,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: isDarkOf(context)
                      ? const Color(0xFFE7C56A)
                      : const Color(0xFF8A6A12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final dark = isDarkOf(context);
    final ring = last ? _gold : _accent;
    final circle = Container(
      width: _NasabSpine._dot,
      height: _NasabSpine._dot,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cardColorOf(context),
        border: Border.all(color: ring, width: last ? 2.6 : 2),
        boxShadow: [
          BoxShadow(
            color: ring.withValues(alpha: dark ? 0.28 : 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: step.emoji == null
            ? Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: _gold,
                  shape: BoxShape.circle,
                ),
              )
            : EmojiIcon(step.emoji!, size: 16),
      ),
    );

    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          step.name,
          maxLines: 1,
          softWrap: false,
          textAlign: TextAlign.start,
          style: TextStyle(
            fontSize: last ? 16 : 14.5,
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: inkOf(context),
          ),
        ),
        if (step.role.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            step.role,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.1,
              fontWeight: FontWeight.w700,
              color: last
                  ? (dark ? const Color(0xFFE7C56A) : const Color(0xFF8A6A12))
                  : (dark ? const Color(0xFF8FD0BE) : _accent),
            ),
          ),
        ],
      ],
    );

    final row = Row(
      children: [
        circle,
        const SizedBox(width: 10),
        Expanded(
          child: last
              ? Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _gold.withValues(alpha: dark ? 0.16 : 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _gold.withValues(alpha: 0.45)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: label,
                    ),
                  ),
                )
              : label,
        ),
      ],
    );

    if (step.onTap == null) return row;
    return Semantics(
      button: true,
      label: step.role.isEmpty ? step.name : '${step.name}, ${step.role}',
      onTap: step.onTap,
      child: ExcludeSemantics(
        child: Pressable(onTap: step.onTap, child: row),
      ),
    );
  }
}

String _shortName(String title) {
  final short = title
      .replaceAll('عليه السلام', '')
      .replaceAll('ﷺ', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return short.isEmpty ? title.trim() : short;
}
