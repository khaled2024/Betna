import 'dart:math';

export 'letters_catalog_extra.dart';

/// Category tabs available in the Letters & Numbers tracing studio.
enum TraceCategory { arabic, english, numbers }

/// Numeral script when tracing numbers 0..100.
enum TraceNumeralStyle { arabicIndic, western }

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

/// A letter or number the child can trace.
class TraceLetter {
  const TraceLetter({
    required this.glyph,
    required this.nameAr,
    required this.nameEn,
    required this.strokes,
    this.strokeScale = 1.0,
    this.speakLocale = 'ar',
    this.wordAr,
    this.wordEn,
    this.wordEmoji,
  });

  final String glyph;
  final String nameAr;
  final String nameEn;
  final List<LetterStroke> strokes;

  /// Visual & hit-radius multiplier (1.0 for single glyphs, ~0.78 for 2-digit, ~0.62 for 3-digit).
  final double strokeScale;

  /// `'ar'` or `'en'` hint for speech.
  final String speakLocale;

  /// Optional animal/object example shown in the celebration popup (e.g. ب -> بقرة 🐄).
  final String? wordAr;
  final String? wordEn;
  final String? wordEmoji;

  List<LetterGuidePoint> get guide => [
    for (final stroke in strokes) ...stroke.points,
  ];
}

/// How close a finger has to be, in the same 0–1 space as the guide.
/// Forgiving enough for small hands while still requiring following the path.
const letterTraceHitRadius = 0.095;

/// Share of each stroke's guide points that must be touched.
const letterTraceNeeded = 0.86;

/// ا ب ت come first. The rest follow one at a time.
const traceStarterCount = 3;

/// Finger samples between [from] and [to], not including [from].
/// A fast swipe still lays down a continuous path.
List<LetterGuidePoint> traceSegment({
  required LetterGuidePoint from,
  required LetterGuidePoint to,
  double step = 0.016,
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

/// Fraction of [guide] touched by [finger].
double letterGuideCoverage({
  required List<LetterGuidePoint> guide,
  required List<LetterGuidePoint> finger,
  double radius = letterTraceHitRadius,
}) {
  if (guide.isEmpty) return 0;
  return coveredGuidePoints(guide: guide, finger: finger, radius: radius) /
      guide.length;
}

/// Returns true when a single stroke (line/curve or dot) has been properly traced.
/// For line/curve strokes, both endpoints (start & finish) AND at least [needed]
/// of the full path must be covered so the game never skips early mid-stroke.
bool letterStrokeComplete({
  required LetterStroke stroke,
  required List<LetterGuidePoint> finger,
  double radius = letterTraceHitRadius,
  double needed = letterTraceNeeded,
}) {
  if (stroke.points.isEmpty || finger.isEmpty) return false;
  if (stroke.dot) {
    final center = stroke.points.first;
    final dotRadius = max(radius, 0.10);
    final r2 = dotRadius * dotRadius;
    for (final sample in finger) {
      final dx = center.x - sample.x;
      final dy = center.y - sample.y;
      if (dx * dx + dy * dy <= r2) return true;
    }
    return false;
  }

  final coverage = letterGuideCoverage(
    guide: stroke.points,
    finger: finger,
    radius: radius,
  );
  if (coverage < needed) return false;

  final endRadius = radius * 1.15;
  final endR2 = endRadius * endRadius;
  final first = stroke.points.first;
  final last = stroke.points.last;
  var hitStart = false;
  var hitEnd = false;
  for (final sample in finger) {
    if (!hitStart) {
      final dx = first.x - sample.x;
      final dy = first.y - sample.y;
      if (dx * dx + dy * dy <= endR2) hitStart = true;
    }
    if (!hitEnd) {
      final dx = last.x - sample.x;
      final dy = last.y - sample.y;
      if (dx * dx + dy * dy <= endR2) hitEnd = true;
    }
    if (hitStart && hitEnd) return true;
  }
  return false;
}

/// Effective hit radius scaled gently for compact multi-digit numbers.
double effectiveTraceRadius(TraceLetter letter) =>
    (letterTraceHitRadius * (0.55 + 0.45 * letter.strokeScale)).clamp(
      0.068,
      letterTraceHitRadius,
    );

/// True when EVERY stroke (body + every dot) of [letter] has been completed.
bool letterAllStrokesComplete({
  required TraceLetter letter,
  required List<LetterGuidePoint> finger,
  double? radius,
  double needed = letterTraceNeeded,
}) {
  if (letter.strokes.isEmpty) return false;
  final r = radius ?? effectiveTraceRadius(letter);
  for (final stroke in letter.strokes) {
    if (!letterStrokeComplete(
      stroke: stroke,
      finger: finger,
      radius: r,
      needed: needed,
    )) {
      return false;
    }
  }
  return true;
}

/// Overall weighted progress (0..1) across every stroke and dot of [letter].
double letterOverallProgress({
  required TraceLetter letter,
  required List<LetterGuidePoint> finger,
  double? radius,
  double needed = letterTraceNeeded,
}) {
  if (letter.strokes.isEmpty || finger.isEmpty) return 0;
  final r = radius ?? effectiveTraceRadius(letter);
  var sum = 0.0;
  for (final stroke in letter.strokes) {
    if (stroke.dot) {
      sum += letterStrokeComplete(
        stroke: stroke,
        finger: finger,
        radius: r,
        needed: needed,
      )
          ? 1.0
          : 0.0;
    } else {
      final cov = letterGuideCoverage(
        guide: stroke.points,
        finger: finger,
        radius: r,
      );
      sum += (cov / needed).clamp(0.0, 1.0);
    }
  }
  return (sum / letter.strokes.length).clamp(0.0, 1.0);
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

int traceRoundTotal(int index) {
  final i = _cycleIndex(index);
  if (i < traceStarterCount) return traceStarterCount;
  return traceLetters.length - traceStarterCount;
}

int traceRoundFilled(int index) {
  final i = _cycleIndex(index);
  if (i < traceStarterCount) return i;
  return i - traceStarterCount;
}

bool traceLetterIsExtra(int index) => _cycleIndex(index) >= traceStarterCount;

// ---------------------------------------------------------------------------
// Geometry primitives (shared with letters_catalog_extra.dart)
// ---------------------------------------------------------------------------

LetterStroke traceDotStroke(double x, double y) {
  const spread = 0.022;
  return LetterStroke([
    LetterGuidePoint(x, y),
    LetterGuidePoint(x + spread, y),
    LetterGuidePoint(x - spread, y),
    LetterGuidePoint(x, y + spread),
    LetterGuidePoint(x, y - spread),
  ], dot: true);
}

List<LetterGuidePoint> traceLine(
  LetterGuidePoint a,
  LetterGuidePoint b, {
  double step = 0.036,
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

List<LetterGuidePoint> traceQuad(
  LetterGuidePoint a,
  LetterGuidePoint control,
  LetterGuidePoint b, {
  int steps = 16,
}) {
  return [
    for (var i = 0; i <= steps; i++) _quadAt(a, control, b, i / steps),
  ];
}

/// Elliptical arc centered at ([cx], [cy]) with radii ([rx], [ry]),
/// sweeping from [startAngle] to [endAngle] in radians.
List<LetterGuidePoint> traceArc({
  required double cx,
  required double cy,
  required double rx,
  required double ry,
  required double startAngle,
  required double endAngle,
  int steps = 20,
}) {
  return [
    for (var i = 0; i <= steps; i++)
      LetterGuidePoint(
        cx + cos(startAngle + (endAngle - startAngle) * i / steps) * rx,
        cy + sin(startAngle + (endAngle - startAngle) * i / steps) * ry,
      ),
  ];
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

List<LetterGuidePoint> traceJoin(List<List<LetterGuidePoint>> parts) {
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

// ---------------------------------------------------------------------------
// Complete 28 Arabic Alphabet Letters (أ — ي)
// ---------------------------------------------------------------------------

final List<TraceLetter> traceLetters = [
  // 1. ا — Alif
  TraceLetter(
    glyph: 'ا',
    nameAr: 'ألف',
    nameEn: 'Alif',
    wordAr: 'أسد',
    wordEn: 'Lion',
    wordEmoji: '🦁',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.50, 0.14),
          const LetterGuidePoint(0.50, 0.86),
        ),
      ),
    ],
  ),
  // 2. ب — Ba
  TraceLetter(
    glyph: 'ب',
    nameAr: 'باء',
    nameEn: 'Ba',
    wordAr: 'بقرة',
    wordEn: 'Cow',
    wordEmoji: '🐄',
    strokes: _withDots(const [LetterGuidePoint(0.50, 0.83)]),
  ),
  // 3. ت — Ta
  TraceLetter(
    glyph: 'ت',
    nameAr: 'تاء',
    nameEn: 'Ta',
    wordAr: 'تمساح',
    wordEn: 'Crocodile',
    wordEmoji: '🐊',
    strokes: _withDots(const [
      LetterGuidePoint(0.41, 0.28),
      LetterGuidePoint(0.59, 0.28),
    ]),
  ),
  // 4. ث — Tha
  TraceLetter(
    glyph: 'ث',
    nameAr: 'ثاء',
    nameEn: 'Tha',
    wordAr: 'ثعلب',
    wordEn: 'Fox',
    wordEmoji: '🦊',
    strokes: _withDots(const [
      LetterGuidePoint(0.39, 0.31),
      LetterGuidePoint(0.50, 0.20),
      LetterGuidePoint(0.61, 0.31),
    ]),
  ),
  // 5. ج — Jeem
  TraceLetter(
    glyph: 'ج',
    nameAr: 'جيم',
    nameEn: 'Jeem',
    wordAr: 'جمل',
    wordEn: 'Camel',
    wordEmoji: '🐪',
    strokes: [LetterStroke(_haa()), traceDotStroke(0.49, 0.57)],
  ),
  // 6. ح — Ha
  TraceLetter(
    glyph: 'ح',
    nameAr: 'حاء',
    nameEn: 'Ha',
    wordAr: 'حصان',
    wordEn: 'Horse',
    wordEmoji: '🐴',
    strokes: [LetterStroke(_haa())],
  ),
  // 7. خ — Kha
  TraceLetter(
    glyph: 'خ',
    nameAr: 'خاء',
    nameEn: 'Kha',
    wordAr: 'خروف',
    wordEn: 'Sheep',
    wordEmoji: '🐑',
    strokes: [LetterStroke(_haa()), traceDotStroke(0.54, 0.13)],
  ),
  // 8. د — Dal
  TraceLetter(
    glyph: 'د',
    nameAr: 'دال',
    nameEn: 'Dal',
    wordAr: 'دب',
    wordEn: 'Bear',
    wordEmoji: '🐻',
    strokes: [LetterStroke(_dal())],
  ),
  // 9. ذ — Dhal
  TraceLetter(
    glyph: 'ذ',
    nameAr: 'ذال',
    nameEn: 'Dhal',
    wordAr: 'ذئب',
    wordEn: 'Wolf',
    wordEmoji: '🐺',
    strokes: [LetterStroke(_dal()), traceDotStroke(0.56, 0.16)],
  ),
  // 10. ر — Ra
  TraceLetter(
    glyph: 'ر',
    nameAr: 'راء',
    nameEn: 'Ra',
    wordAr: 'راكون',
    wordEn: 'Raccoon',
    wordEmoji: '🦝',
    strokes: [LetterStroke(_raa())],
  ),
  // 11. ز — Zay
  TraceLetter(
    glyph: 'ز',
    nameAr: 'زاي',
    nameEn: 'Zay',
    wordAr: 'زرافة',
    wordEn: 'Giraffe',
    wordEmoji: '🦒',
    strokes: [LetterStroke(_raa()), traceDotStroke(0.62, 0.17)],
  ),
  // 12. س — Seen
  TraceLetter(
    glyph: 'س',
    nameAr: 'سين',
    nameEn: 'Seen',
    wordAr: 'سمكة',
    wordEn: 'Fish',
    wordEmoji: '🐟',
    strokes: [LetterStroke(_seen())],
  ),
  // 13. ش — Sheen
  TraceLetter(
    glyph: 'ش',
    nameAr: 'شين',
    nameEn: 'Sheen',
    wordAr: 'شمس',
    wordEn: 'Sun',
    wordEmoji: '☀️',
    strokes: [
      LetterStroke(_seen()),
      traceDotStroke(0.54, 0.22),
      traceDotStroke(0.64, 0.13),
      traceDotStroke(0.74, 0.22),
    ],
  ),
  // 14. ص — Sad
  TraceLetter(
    glyph: 'ص',
    nameAr: 'صاد',
    nameEn: 'Sad',
    wordAr: 'صقر',
    wordEn: 'Eagle',
    wordEmoji: '🦅',
    strokes: [LetterStroke(_sad())],
  ),
  // 15. ض — Dad
  TraceLetter(
    glyph: 'ض',
    nameAr: 'ضاد',
    nameEn: 'Dad',
    wordAr: 'ضفدع',
    wordEn: 'Frog',
    wordEmoji: '🐸',
    strokes: [LetterStroke(_sad()), traceDotStroke(0.66, 0.22)],
  ),
  // 16. ط — Taa
  TraceLetter(
    glyph: 'ط',
    nameAr: 'طاء',
    nameEn: 'Taa',
    wordAr: 'طاووس',
    wordEn: 'Peacock',
    wordEmoji: '🦚',
    strokes: _taa(),
  ),
  // 17. ظ — Zaa
  TraceLetter(
    glyph: 'ظ',
    nameAr: 'ظاء',
    nameEn: 'Zaa',
    wordAr: 'ظبي',
    wordEn: 'Deer',
    wordEmoji: '🦌',
    strokes: [..._taa(), traceDotStroke(0.66, 0.24)],
  ),
  // 18. ع — Ain
  TraceLetter(
    glyph: 'ع',
    nameAr: 'عين',
    nameEn: 'Ain',
    wordAr: 'عصفور',
    wordEn: 'Bird',
    wordEmoji: '🐦',
    strokes: [LetterStroke(_ain())],
  ),
  // 19. غ — Ghain
  TraceLetter(
    glyph: 'غ',
    nameAr: 'غين',
    nameEn: 'Ghain',
    wordAr: 'غوريلا',
    wordEn: 'Gorilla',
    wordEmoji: '🦍',
    strokes: [LetterStroke(_ain()), traceDotStroke(0.52, 0.12)],
  ),
  // 20. ف — Fa
  TraceLetter(
    glyph: 'ف',
    nameAr: 'فاء',
    nameEn: 'Fa',
    wordAr: 'فيل',
    wordEn: 'Elephant',
    wordEmoji: '🐘',
    strokes: [LetterStroke(_fa()), traceDotStroke(0.70, 0.21)],
  ),
  // 21. ق — Qaf
  TraceLetter(
    glyph: 'ق',
    nameAr: 'قاف',
    nameEn: 'Qaf',
    wordAr: 'قطة',
    wordEn: 'Cat',
    wordEmoji: '🐱',
    strokes: [
      LetterStroke(_qaf()),
      traceDotStroke(0.45, 0.20),
      traceDotStroke(0.63, 0.20),
    ],
  ),
  // 22. ك — Kaf
  TraceLetter(
    glyph: 'ك',
    nameAr: 'كاف',
    nameEn: 'Kaf',
    wordAr: 'كلب',
    wordEn: 'Dog',
    wordEmoji: '🐶',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.76, 0.16),
            const LetterGuidePoint(0.76, 0.72),
          ),
          traceQuad(
            const LetterGuidePoint(0.76, 0.72),
            const LetterGuidePoint(0.74, 0.80),
            const LetterGuidePoint(0.24, 0.78),
          ),
          traceQuad(
            const LetterGuidePoint(0.24, 0.78),
            const LetterGuidePoint(0.18, 0.76),
            const LetterGuidePoint(0.20, 0.64),
          ),
        ]),
      ),
      // Inner decorative small kaf/hamza mark
      LetterStroke(
        traceJoin([
          traceQuad(
            const LetterGuidePoint(0.56, 0.42),
            const LetterGuidePoint(0.42, 0.40),
            const LetterGuidePoint(0.44, 0.50),
          ),
          traceQuad(
            const LetterGuidePoint(0.44, 0.50),
            const LetterGuidePoint(0.58, 0.54),
            const LetterGuidePoint(0.42, 0.60),
          ),
        ]),
      ),
    ],
  ),
  // 23. ل — Lam
  TraceLetter(
    glyph: 'ل',
    nameAr: 'لام',
    nameEn: 'Lam',
    wordAr: 'ليمون',
    wordEn: 'Lemon',
    wordEmoji: '🍋',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.68, 0.14),
            const LetterGuidePoint(0.68, 0.66),
          ),
          traceQuad(
            const LetterGuidePoint(0.68, 0.66),
            const LetterGuidePoint(0.66, 0.88),
            const LetterGuidePoint(0.44, 0.86),
          ),
          traceQuad(
            const LetterGuidePoint(0.44, 0.86),
            const LetterGuidePoint(0.24, 0.84),
            const LetterGuidePoint(0.26, 0.60),
          ),
        ]),
      ),
    ],
  ),
  // 24. م — Meem
  TraceLetter(
    glyph: 'م',
    nameAr: 'ميم',
    nameEn: 'Meem',
    wordAr: 'موزة',
    wordEn: 'Banana',
    wordEmoji: '🍌',
    strokes: [
      LetterStroke(
        traceJoin([
          traceArc(
            cx: 0.62,
            cy: 0.38,
            rx: 0.13,
            ry: 0.13,
            startAngle: pi,
            endAngle: -pi * 0.85,
            steps: 18,
          ),
          traceLine(
            const LetterGuidePoint(0.50, 0.46),
            const LetterGuidePoint(0.36, 0.48),
          ),
          traceQuad(
            const LetterGuidePoint(0.36, 0.48),
            const LetterGuidePoint(0.30, 0.56),
            const LetterGuidePoint(0.30, 0.86),
          ),
        ]),
      ),
    ],
  ),
  // 25. ن — Noon
  TraceLetter(
    glyph: 'ن',
    nameAr: 'نون',
    nameEn: 'Noon',
    wordAr: 'نحلة',
    wordEn: 'Bee',
    wordEmoji: '🐝',
    strokes: [
      LetterStroke(
        traceJoin([
          traceQuad(
            const LetterGuidePoint(0.76, 0.40),
            const LetterGuidePoint(0.78, 0.84),
            const LetterGuidePoint(0.50, 0.84),
          ),
          traceQuad(
            const LetterGuidePoint(0.50, 0.84),
            const LetterGuidePoint(0.22, 0.84),
            const LetterGuidePoint(0.24, 0.40),
          ),
        ]),
      ),
      traceDotStroke(0.50, 0.46),
    ],
  ),
  // 26. ه — Ha (circle)
  TraceLetter(
    glyph: 'ه',
    nameAr: 'هاء',
    nameEn: 'Ha',
    wordAr: 'هدية',
    wordEn: 'Gift',
    wordEmoji: '🎁',
    strokes: [
      LetterStroke(
        traceArc(
          cx: 0.50,
          cy: 0.52,
          rx: 0.22,
          ry: 0.24,
          startAngle: -pi / 2,
          endAngle: 1.5 * pi,
          steps: 26,
        ),
      ),
    ],
  ),
  // 27. و — Waw
  TraceLetter(
    glyph: 'و',
    nameAr: 'واو',
    nameEn: 'Waw',
    wordAr: 'وردة',
    wordEn: 'Flower',
    wordEmoji: '🌸',
    strokes: [
      LetterStroke(
        traceJoin([
          traceArc(
            cx: 0.58,
            cy: 0.36,
            rx: 0.13,
            ry: 0.13,
            startAngle: 0.2,
            endAngle: 2 * pi + 0.1,
            steps: 20,
          ),
          traceQuad(
            const LetterGuidePoint(0.70, 0.40),
            const LetterGuidePoint(0.68, 0.78),
            const LetterGuidePoint(0.30, 0.82),
          ),
        ]),
      ),
    ],
  ),
  // 28. ي — Ya
  TraceLetter(
    glyph: 'ي',
    nameAr: 'ياء',
    nameEn: 'Ya',
    wordAr: 'يمامة',
    wordEn: 'Dove',
    wordEmoji: '🕊️',
    strokes: [
      LetterStroke(
        traceJoin([
          traceQuad(
            const LetterGuidePoint(0.68, 0.30),
            const LetterGuidePoint(0.46, 0.26),
            const LetterGuidePoint(0.50, 0.44),
          ),
          traceQuad(
            const LetterGuidePoint(0.50, 0.44),
            const LetterGuidePoint(0.78, 0.54),
            const LetterGuidePoint(0.62, 0.72),
          ),
          traceQuad(
            const LetterGuidePoint(0.62, 0.72),
            const LetterGuidePoint(0.30, 0.78),
            const LetterGuidePoint(0.24, 0.52),
          ),
        ]),
      ),
      traceDotStroke(0.42, 0.86),
      traceDotStroke(0.58, 0.86),
    ],
  ),
];

List<LetterStroke> _withDots(List<LetterGuidePoint> dots) => [
  LetterStroke(_bowl()),
  for (final dot in dots) traceDotStroke(dot.x, dot.y),
];

/// Clean symmetric Arabic boat bowl for ب / ت / ث (drawn right-to-left).
List<LetterGuidePoint> _bowl() => traceJoin([
  traceQuad(
    const LetterGuidePoint(0.82, 0.42),
    const LetterGuidePoint(0.82, 0.66),
    const LetterGuidePoint(0.50, 0.66),
  ),
  traceQuad(
    const LetterGuidePoint(0.50, 0.66),
    const LetterGuidePoint(0.18, 0.66),
    const LetterGuidePoint(0.18, 0.42),
  ),
]);

List<LetterGuidePoint> _haa() => traceJoin([
  traceQuad(
    const LetterGuidePoint(0.34, 0.28),
    const LetterGuidePoint(0.52, 0.18),
    const LetterGuidePoint(0.74, 0.28),
  ),
  traceQuad(
    const LetterGuidePoint(0.74, 0.28),
    const LetterGuidePoint(0.20, 0.48),
    const LetterGuidePoint(0.32, 0.76),
  ),
  traceQuad(
    const LetterGuidePoint(0.32, 0.76),
    const LetterGuidePoint(0.48, 0.88),
    const LetterGuidePoint(0.72, 0.78),
  ),
]);

List<LetterGuidePoint> _dal() => traceJoin([
  traceQuad(
    const LetterGuidePoint(0.56, 0.26),
    const LetterGuidePoint(0.74, 0.46),
    const LetterGuidePoint(0.66, 0.70),
  ),
  traceQuad(
    const LetterGuidePoint(0.66, 0.70),
    const LetterGuidePoint(0.52, 0.78),
    const LetterGuidePoint(0.28, 0.74),
  ),
]);

List<LetterGuidePoint> _raa() => traceQuad(
  const LetterGuidePoint(0.64, 0.28),
  const LetterGuidePoint(0.62, 0.72),
  const LetterGuidePoint(0.28, 0.80),
);

List<LetterGuidePoint> _seen() => traceJoin([
  _tooth(0.86, 0.70),
  _tooth(0.70, 0.54),
  _tooth(0.54, 0.38),
  traceQuad(
    const LetterGuidePoint(0.38, 0.48),
    const LetterGuidePoint(0.26, 0.82),
    const LetterGuidePoint(0.12, 0.54),
  ),
]);

List<LetterGuidePoint> _tooth(double right, double left) {
  final mid = (right + left) / 2;
  return traceJoin([
    traceLine(LetterGuidePoint(right, 0.48), LetterGuidePoint(mid, 0.30)),
    traceLine(LetterGuidePoint(mid, 0.30), LetterGuidePoint(left, 0.48)),
  ]);
}

List<LetterGuidePoint> _sad() => traceJoin([
  traceQuad(
    const LetterGuidePoint(0.46, 0.56),
    const LetterGuidePoint(0.66, 0.26),
    const LetterGuidePoint(0.84, 0.48),
  ),
  traceQuad(
    const LetterGuidePoint(0.84, 0.48),
    const LetterGuidePoint(0.76, 0.62),
    const LetterGuidePoint(0.44, 0.56),
  ),
  traceQuad(
    const LetterGuidePoint(0.44, 0.56),
    const LetterGuidePoint(0.36, 0.84),
    const LetterGuidePoint(0.14, 0.62),
  ),
]);

List<LetterStroke> _taa() => [
  LetterStroke(
    traceJoin([
      traceQuad(
        const LetterGuidePoint(0.42, 0.68),
        const LetterGuidePoint(0.62, 0.34),
        const LetterGuidePoint(0.84, 0.58),
      ),
      traceQuad(
        const LetterGuidePoint(0.84, 0.58),
        const LetterGuidePoint(0.76, 0.74),
        const LetterGuidePoint(0.22, 0.70),
      ),
    ]),
  ),
  LetterStroke(
    traceLine(
      const LetterGuidePoint(0.48, 0.16),
      const LetterGuidePoint(0.48, 0.68),
    ),
  ),
];

List<LetterGuidePoint> _ain() => traceJoin([
  traceQuad(
    const LetterGuidePoint(0.64, 0.24),
    const LetterGuidePoint(0.36, 0.22),
    const LetterGuidePoint(0.40, 0.38),
  ),
  traceQuad(
    const LetterGuidePoint(0.40, 0.38),
    const LetterGuidePoint(0.44, 0.48),
    const LetterGuidePoint(0.66, 0.46),
  ),
  traceQuad(
    const LetterGuidePoint(0.66, 0.46),
    const LetterGuidePoint(0.22, 0.56),
    const LetterGuidePoint(0.34, 0.80),
  ),
  traceQuad(
    const LetterGuidePoint(0.34, 0.80),
    const LetterGuidePoint(0.50, 0.90),
    const LetterGuidePoint(0.74, 0.80),
  ),
]);

List<LetterGuidePoint> _fa() => traceJoin([
  traceArc(
    cx: 0.70,
    cy: 0.40,
    rx: 0.11,
    ry: 0.11,
    startAngle: 0.3,
    endAngle: 2 * pi + 0.1,
    steps: 18,
  ),
  traceQuad(
    const LetterGuidePoint(0.80, 0.44),
    const LetterGuidePoint(0.82, 0.70),
    const LetterGuidePoint(0.50, 0.70),
  ),
  traceQuad(
    const LetterGuidePoint(0.50, 0.70),
    const LetterGuidePoint(0.18, 0.70),
    const LetterGuidePoint(0.18, 0.46),
  ),
]);

List<LetterGuidePoint> _qaf() => traceJoin([
  traceArc(
    cx: 0.66,
    cy: 0.36,
    rx: 0.11,
    ry: 0.11,
    startAngle: 0.3,
    endAngle: 2 * pi + 0.1,
    steps: 18,
  ),
  traceQuad(
    const LetterGuidePoint(0.76, 0.40),
    const LetterGuidePoint(0.78, 0.84),
    const LetterGuidePoint(0.48, 0.84),
  ),
  traceQuad(
    const LetterGuidePoint(0.48, 0.84),
    const LetterGuidePoint(0.20, 0.84),
    const LetterGuidePoint(0.22, 0.48),
  ),
]);
