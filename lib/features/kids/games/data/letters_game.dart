import 'dart:math';

/// A point on the letter guide or on the finger path.
/// Coordinates are normalized: 0 is the top-left of the letter square, 1 the bottom-right.
class LetterGuidePoint {
  const LetterGuidePoint(this.x, this.y);

  final double x;
  final double y;
}

/// One continuous part of a letter. A dot is a nuqta, not a line to the body.
class LetterStroke {
  const LetterStroke(this.points, {this.dot = false});

  final List<LetterGuidePoint> points;
  final bool dot;
}

/// A letter the child can trace, in order.
class TraceLetter {
  const TraceLetter({
    required this.glyph,
    required this.nameAr,
    required this.nameEn,
    required this.strokes,
  });

  final String glyph;
  final String nameAr;
  final String nameEn;
  final List<LetterStroke> strokes;

  List<LetterGuidePoint> get guide => [
    for (final stroke in strokes) ...stroke.points,
  ];
}

/// How close a finger has to be, in the same 0–1 space as the guide.
/// Large on purpose: a small child does not trace a thin line.
const letterTraceHitRadius = 0.12;

/// Share of the guide that has to be touched. No clock and no fail state.
const letterTraceNeeded = 0.62;

/// ا ب ت come first. The rest follow one at a time.
const traceStarterCount = 3;

/// Finger samples between [from] and [to], not including [from].
/// A fast swipe still lays down a continuous path.
List<LetterGuidePoint> traceSegment({
  required LetterGuidePoint from,
  required LetterGuidePoint to,
  double step = 0.02,
}) {
  final dx = to.x - from.x;
  final dy = to.y - from.y;
  final distance = sqrt(dx * dx + dy * dy);
  if (distance == 0 || step <= 0) return const [];
  final steps = max(1, (distance / step).ceil());
  return [
    for (var i = 1; i <= steps; i++)
      LetterGuidePoint(from.x + dx * i / steps, from.y + dy * i / steps),
  ];
}

/// How many guide points have a finger sample within [radius].
/// A sample far from every guide point adds nothing, and extra samples on
/// the same spot do not cover the rest of the letter.
int coveredGuidePoints({
  required List<LetterGuidePoint> guide,
  required List<LetterGuidePoint> finger,
  double radius = letterTraceHitRadius,
}) {
  if (guide.isEmpty || finger.isEmpty || radius < 0) return 0;
  final radius2 = radius * radius;
  var covered = 0;
  for (final spot in guide) {
    for (final sample in finger) {
      final dx = spot.x - sample.x;
      final dy = spot.y - sample.y;
      if (dx * dx + dy * dy <= radius2) {
        covered++;
        break;
      }
    }
  }
  return covered;
}

/// Fraction of [guide] touched by [finger]. This is the coverage check.
double letterGuideCoverage({
  required List<LetterGuidePoint> guide,
  required List<LetterGuidePoint> finger,
  double radius = letterTraceHitRadius,
}) {
  if (guide.isEmpty) return 0;
  return coveredGuidePoints(guide: guide, finger: finger, radius: radius) /
      guide.length;
}

/// True when the finger has covered enough of the guide.
bool letterTraceComplete({
  required List<LetterGuidePoint> guide,
  required List<LetterGuidePoint> finger,
  double radius = letterTraceHitRadius,
  double needed = letterTraceNeeded,
}) {
  if (guide.isEmpty || needed <= 0) return false;
  return letterGuideCoverage(guide: guide, finger: finger, radius: radius) >=
      needed;
}

int _cycleIndex(int index) {
  final count = traceLetters.length;
  if (count == 0) return 0;
  if (index < 0) return 0;
  return index % count;
}

TraceLetter traceLetterAt(int index) => traceLetters[_cycleIndex(index)];

/// Dot count for the opening three, then for the extra letters.
int traceRoundTotal(int index) {
  final i = _cycleIndex(index);
  if (i < traceStarterCount) return traceStarterCount;
  return traceLetters.length - traceStarterCount;
}

/// How many letters in the current group are already done.
int traceRoundFilled(int index) {
  final i = _cycleIndex(index);
  if (i < traceStarterCount) return i;
  return i - traceStarterCount;
}

bool traceLetterIsExtra(int index) => _cycleIndex(index) >= traceStarterCount;

final List<TraceLetter> traceLetters = [
  TraceLetter(
    glyph: 'ا',
    nameAr: 'ألف',
    nameEn: 'alif',
    strokes: [
      LetterStroke(
        _line(
          const LetterGuidePoint(0.50, 0.14),
          const LetterGuidePoint(0.50, 0.86),
        ),
      ),
    ],
  ),
  TraceLetter(
    glyph: 'ب',
    nameAr: 'باء',
    nameEn: 'ba',
    strokes: _withDots(const [LetterGuidePoint(0.52, 0.88)]),
  ),
  TraceLetter(
    glyph: 'ت',
    nameAr: 'تاء',
    nameEn: 'ta',
    strokes: _withDots(const [
      LetterGuidePoint(0.42, 0.16),
      LetterGuidePoint(0.64, 0.16),
    ]),
  ),
  TraceLetter(
    glyph: 'ث',
    nameAr: 'ثاء',
    nameEn: 'tha',
    strokes: _withDots(const [
      LetterGuidePoint(0.40, 0.22),
      LetterGuidePoint(0.56, 0.14),
      LetterGuidePoint(0.72, 0.22),
    ]),
  ),
  TraceLetter(
    glyph: 'ج',
    nameAr: 'جيم',
    nameEn: 'jeem',
    strokes: [LetterStroke(_haa()), _dot(0.48, 0.44)],
  ),
  TraceLetter(
    glyph: 'ح',
    nameAr: 'حاء',
    nameEn: 'ha',
    strokes: [LetterStroke(_haa())],
  ),
  TraceLetter(
    glyph: 'د',
    nameAr: 'دال',
    nameEn: 'dal',
    strokes: [
      LetterStroke(
        _join([
          _line(
            const LetterGuidePoint(0.74, 0.32),
            const LetterGuidePoint(0.44, 0.32),
          ),
          _quad(
            const LetterGuidePoint(0.44, 0.32),
            const LetterGuidePoint(0.40, 0.58),
            const LetterGuidePoint(0.26, 0.76),
          ),
        ]),
      ),
    ],
  ),
  TraceLetter(
    glyph: 'ر',
    nameAr: 'راء',
    nameEn: 'ra',
    strokes: [
      LetterStroke(
        _quad(
          const LetterGuidePoint(0.62, 0.34),
          const LetterGuidePoint(0.56, 0.72),
          const LetterGuidePoint(0.30, 0.78),
        ),
      ),
    ],
  ),
  TraceLetter(
    glyph: 'س',
    nameAr: 'سين',
    nameEn: 'seen',
    strokes: [
      LetterStroke(
        _join([
          _tooth(0.84, 0.68),
          _tooth(0.68, 0.52),
          _tooth(0.52, 0.36),
          _quad(
            const LetterGuidePoint(0.36, 0.46),
            const LetterGuidePoint(0.24, 0.80),
            const LetterGuidePoint(0.10, 0.52),
          ),
        ]),
      ),
    ],
  ),
];

List<LetterStroke> _withDots(List<LetterGuidePoint> dots) => [
  LetterStroke(_bowl()),
  for (final dot in dots) _dot(dot.x, dot.y),
];

List<LetterGuidePoint> _bowl() => _join([
  _quad(
    const LetterGuidePoint(0.78, 0.38),
    const LetterGuidePoint(0.72, 0.74),
    const LetterGuidePoint(0.46, 0.60),
  ),
  _quad(
    const LetterGuidePoint(0.46, 0.60),
    const LetterGuidePoint(0.20, 0.48),
    const LetterGuidePoint(0.14, 0.28),
  ),
]);

List<LetterGuidePoint> _haa() => _join([
  _line(const LetterGuidePoint(0.76, 0.26), const LetterGuidePoint(0.58, 0.24)),
  _quad(
    const LetterGuidePoint(0.58, 0.24),
    const LetterGuidePoint(0.86, 0.82),
    const LetterGuidePoint(0.42, 0.68),
  ),
  _quad(
    const LetterGuidePoint(0.42, 0.68),
    const LetterGuidePoint(0.10, 0.56),
    const LetterGuidePoint(0.22, 0.24),
  ),
]);

List<LetterGuidePoint> _tooth(double right, double left) {
  final mid = (right + left) / 2;
  return _join([
    _line(LetterGuidePoint(right, 0.46), LetterGuidePoint(mid, 0.26)),
    _line(LetterGuidePoint(mid, 0.26), LetterGuidePoint(left, 0.46)),
  ]);
}

LetterStroke _dot(double x, double y) {
  const spread = 0.028;
  return LetterStroke([
    LetterGuidePoint(x, y),
    LetterGuidePoint(x + spread, y),
    LetterGuidePoint(x - spread, y),
    LetterGuidePoint(x, y + spread),
    LetterGuidePoint(x, y - spread),
  ], dot: true);
}

List<LetterGuidePoint> _line(
  LetterGuidePoint a,
  LetterGuidePoint b, {
  double step = 0.04,
}) {
  final dx = b.x - a.x;
  final dy = b.y - a.y;
  final length = sqrt(dx * dx + dy * dy);
  final count = max(1, (length / step).ceil());
  return [
    for (var i = 0; i <= count; i++)
      LetterGuidePoint(a.x + dx * i / count, a.y + dy * i / count),
  ];
}

List<LetterGuidePoint> _quad(
  LetterGuidePoint a,
  LetterGuidePoint control,
  LetterGuidePoint b, {
  int steps = 16,
}) {
  return [for (var i = 0; i <= steps; i++) _quadAt(a, control, b, i / steps)];
}

LetterGuidePoint _quadAt(
  LetterGuidePoint a,
  LetterGuidePoint control,
  LetterGuidePoint b,
  double t,
) {
  final u = 1 - t;
  return LetterGuidePoint(
    u * u * a.x + 2 * u * t * control.x + t * t * b.x,
    u * u * a.y + 2 * u * t * control.y + t * t * b.y,
  );
}

List<LetterGuidePoint> _join(List<List<LetterGuidePoint>> parts) {
  final out = <LetterGuidePoint>[];
  for (final part in parts) {
    if (part.isEmpty) continue;
    if (out.isEmpty) {
      out.addAll(part);
      continue;
    }
    final last = out.last;
    final first = part.first;
    final same =
        (last.x - first.x).abs() < 0.0001 && (last.y - first.y).abs() < 0.0001;
    out.addAll(same ? part.skip(1) : part);
  }
  return out;
}
