import 'dart:math';

import 'letters_game.dart';

// ---------------------------------------------------------------------------
// Complete 26 English Uppercase Alphabet Letters (A — Z)
// ---------------------------------------------------------------------------

final List<TraceLetter> traceEnglishLetters = [
  // A
  TraceLetter(
    glyph: 'A',
    nameAr: 'حرف A',
    nameEn: 'A',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.50, 0.15),
          const LetterGuidePoint(0.20, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.50, 0.15),
          const LetterGuidePoint(0.80, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.31, 0.60),
          const LetterGuidePoint(0.69, 0.60),
        ),
      ),
    ],
  ),
  // B
  TraceLetter(
    glyph: 'B',
    nameAr: 'حرف B',
    nameEn: 'B',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.28, 0.85),
        ),
      ),
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.28, 0.15),
            const LetterGuidePoint(0.54, 0.15),
          ),
          traceQuad(
            const LetterGuidePoint(0.54, 0.15),
            const LetterGuidePoint(0.76, 0.18),
            const LetterGuidePoint(0.74, 0.33),
          ),
          traceQuad(
            const LetterGuidePoint(0.74, 0.33),
            const LetterGuidePoint(0.74, 0.48),
            const LetterGuidePoint(0.28, 0.49),
          ),
          traceLine(
            const LetterGuidePoint(0.28, 0.49),
            const LetterGuidePoint(0.58, 0.49),
          ),
          traceQuad(
            const LetterGuidePoint(0.58, 0.49),
            const LetterGuidePoint(0.80, 0.52),
            const LetterGuidePoint(0.78, 0.67),
          ),
          traceQuad(
            const LetterGuidePoint(0.78, 0.67),
            const LetterGuidePoint(0.76, 0.85),
            const LetterGuidePoint(0.28, 0.85),
          ),
        ]),
      ),
    ],
  ),
  // C
  TraceLetter(
    glyph: 'C',
    nameAr: 'حرف C',
    nameEn: 'C',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceArc(
          cx: 0.54,
          cy: 0.50,
          rx: 0.30,
          ry: 0.34,
          startAngle: -0.68,
          endAngle: -2 * pi + 0.68,
          steps: 28,
        ),
      ),
    ],
  ),
  // D
  TraceLetter(
    glyph: 'D',
    nameAr: 'حرف D',
    nameEn: 'D',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.26, 0.15),
          const LetterGuidePoint(0.26, 0.85),
        ),
      ),
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.26, 0.15),
            const LetterGuidePoint(0.48, 0.15),
          ),
          traceArc(
            cx: 0.48,
            cy: 0.50,
            rx: 0.30,
            ry: 0.35,
            startAngle: -pi / 2,
            endAngle: pi / 2,
            steps: 22,
          ),
          traceLine(
            const LetterGuidePoint(0.48, 0.85),
            const LetterGuidePoint(0.26, 0.85),
          ),
        ]),
      ),
    ],
  ),
  // E
  TraceLetter(
    glyph: 'E',
    nameAr: 'حرف E',
    nameEn: 'E',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.28, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.76, 0.15),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.50),
          const LetterGuidePoint(0.68, 0.50),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.85),
          const LetterGuidePoint(0.76, 0.85),
        ),
      ),
    ],
  ),
  // F
  TraceLetter(
    glyph: 'F',
    nameAr: 'حرف F',
    nameEn: 'F',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.28, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.76, 0.15),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.50),
          const LetterGuidePoint(0.68, 0.50),
        ),
      ),
    ],
  ),
  // G
  TraceLetter(
    glyph: 'G',
    nameAr: 'حرف G',
    nameEn: 'G',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceArc(
            cx: 0.52,
            cy: 0.50,
            rx: 0.30,
            ry: 0.34,
            startAngle: -0.58,
            endAngle: -2 * pi + 0.12,
            steps: 28,
          ),
          traceLine(
            const LetterGuidePoint(0.81, 0.54),
            const LetterGuidePoint(0.54, 0.54),
          ),
        ]),
      ),
    ],
  ),
  // H
  TraceLetter(
    glyph: 'H',
    nameAr: 'حرف H',
    nameEn: 'H',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.26, 0.15),
          const LetterGuidePoint(0.26, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.74, 0.15),
          const LetterGuidePoint(0.74, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.26, 0.50),
          const LetterGuidePoint(0.74, 0.50),
        ),
      ),
    ],
  ),
  // I
  TraceLetter(
    glyph: 'I',
    nameAr: 'حرف I',
    nameEn: 'I',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.50, 0.15),
          const LetterGuidePoint(0.50, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.32, 0.15),
          const LetterGuidePoint(0.68, 0.15),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.32, 0.85),
          const LetterGuidePoint(0.68, 0.85),
        ),
      ),
    ],
  ),
  // J
  TraceLetter(
    glyph: 'J',
    nameAr: 'حرف J',
    nameEn: 'J',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.64, 0.15),
            const LetterGuidePoint(0.64, 0.64),
          ),
          traceArc(
            cx: 0.44,
            cy: 0.64,
            rx: 0.20,
            ry: 0.21,
            startAngle: 0,
            endAngle: pi,
            steps: 18,
          ),
        ]),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.42, 0.15),
          const LetterGuidePoint(0.78, 0.15),
        ),
      ),
    ],
  ),
  // K
  TraceLetter(
    glyph: 'K',
    nameAr: 'حرف K',
    nameEn: 'K',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.28, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.74, 0.15),
          const LetterGuidePoint(0.30, 0.52),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.36, 0.47),
          const LetterGuidePoint(0.76, 0.85),
        ),
      ),
    ],
  ),
  // L
  TraceLetter(
    glyph: 'L',
    nameAr: 'حرف L',
    nameEn: 'L',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.28, 0.15),
            const LetterGuidePoint(0.28, 0.85),
          ),
          traceLine(
            const LetterGuidePoint(0.28, 0.85),
            const LetterGuidePoint(0.76, 0.85),
          ),
        ]),
      ),
    ],
  ),
  // M
  TraceLetter(
    glyph: 'M',
    nameAr: 'حرف M',
    nameEn: 'M',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.20, 0.85),
          const LetterGuidePoint(0.20, 0.15),
        ),
      ),
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.20, 0.15),
            const LetterGuidePoint(0.50, 0.56),
          ),
          traceLine(
            const LetterGuidePoint(0.50, 0.56),
            const LetterGuidePoint(0.80, 0.15),
          ),
        ]),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.80, 0.15),
          const LetterGuidePoint(0.80, 0.85),
        ),
      ),
    ],
  ),
  // N
  TraceLetter(
    glyph: 'N',
    nameAr: 'حرف N',
    nameEn: 'N',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.24, 0.85),
          const LetterGuidePoint(0.24, 0.15),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.24, 0.15),
          const LetterGuidePoint(0.76, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.76, 0.85),
          const LetterGuidePoint(0.76, 0.15),
        ),
      ),
    ],
  ),
  // O
  TraceLetter(
    glyph: 'O',
    nameAr: 'حرف O',
    nameEn: 'O',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceArc(
          cx: 0.50,
          cy: 0.50,
          rx: 0.30,
          ry: 0.35,
          startAngle: -pi / 2,
          endAngle: -2.5 * pi,
          steps: 30,
        ),
      ),
    ],
  ),
  // P
  TraceLetter(
    glyph: 'P',
    nameAr: 'حرف P',
    nameEn: 'P',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.28, 0.85),
        ),
      ),
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.28, 0.15),
            const LetterGuidePoint(0.56, 0.15),
          ),
          traceArc(
            cx: 0.56,
            cy: 0.34,
            rx: 0.21,
            ry: 0.19,
            startAngle: -pi / 2,
            endAngle: pi / 2,
            steps: 18,
          ),
          traceLine(
            const LetterGuidePoint(0.56, 0.53),
            const LetterGuidePoint(0.28, 0.53),
          ),
        ]),
      ),
    ],
  ),
  // Q
  TraceLetter(
    glyph: 'Q',
    nameAr: 'حرف Q',
    nameEn: 'Q',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceArc(
          cx: 0.50,
          cy: 0.48,
          rx: 0.29,
          ry: 0.33,
          startAngle: -pi / 2,
          endAngle: -2.5 * pi,
          steps: 30,
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.56, 0.64),
          const LetterGuidePoint(0.80, 0.88),
        ),
      ),
    ],
  ),
  // R
  TraceLetter(
    glyph: 'R',
    nameAr: 'حرف R',
    nameEn: 'R',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.28, 0.15),
          const LetterGuidePoint(0.28, 0.85),
        ),
      ),
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.28, 0.15),
            const LetterGuidePoint(0.56, 0.15),
          ),
          traceArc(
            cx: 0.56,
            cy: 0.33,
            rx: 0.20,
            ry: 0.18,
            startAngle: -pi / 2,
            endAngle: pi / 2,
            steps: 18,
          ),
          traceLine(
            const LetterGuidePoint(0.56, 0.51),
            const LetterGuidePoint(0.28, 0.51),
          ),
        ]),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.50, 0.51),
          const LetterGuidePoint(0.76, 0.85),
        ),
      ),
    ],
  ),
  // S
  TraceLetter(
    glyph: 'S',
    nameAr: 'حرف S',
    nameEn: 'S',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceArc(
            cx: 0.50,
            cy: 0.32,
            rx: 0.24,
            ry: 0.17,
            startAngle: -0.35,
            endAngle: -1.5 * pi,
            steps: 18,
          ),
          traceArc(
            cx: 0.50,
            cy: 0.67,
            rx: 0.25,
            ry: 0.18,
            startAngle: -pi / 2,
            endAngle: pi - 0.2,
            steps: 18,
          ),
        ]),
      ),
    ],
  ),
  // T
  TraceLetter(
    glyph: 'T',
    nameAr: 'حرف T',
    nameEn: 'T',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.20, 0.16),
          const LetterGuidePoint(0.80, 0.16),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.50, 0.16),
          const LetterGuidePoint(0.50, 0.85),
        ),
      ),
    ],
  ),
  // U
  TraceLetter(
    glyph: 'U',
    nameAr: 'حرف U',
    nameEn: 'U',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.24, 0.15),
            const LetterGuidePoint(0.24, 0.58),
          ),
          traceArc(
            cx: 0.50,
            cy: 0.58,
            rx: 0.26,
            ry: 0.27,
            startAngle: pi,
            endAngle: 0,
            steps: 20,
          ),
          traceLine(
            const LetterGuidePoint(0.76, 0.58),
            const LetterGuidePoint(0.76, 0.15),
          ),
        ]),
      ),
    ],
  ),
  // V
  TraceLetter(
    glyph: 'V',
    nameAr: 'حرف V',
    nameEn: 'V',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.20, 0.15),
            const LetterGuidePoint(0.50, 0.85),
          ),
          traceLine(
            const LetterGuidePoint(0.50, 0.85),
            const LetterGuidePoint(0.80, 0.15),
          ),
        ]),
      ),
    ],
  ),
  // W
  TraceLetter(
    glyph: 'W',
    nameAr: 'حرف W',
    nameEn: 'W',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.14, 0.16),
            const LetterGuidePoint(0.32, 0.84),
          ),
          traceLine(
            const LetterGuidePoint(0.32, 0.84),
            const LetterGuidePoint(0.50, 0.42),
          ),
          traceLine(
            const LetterGuidePoint(0.50, 0.42),
            const LetterGuidePoint(0.68, 0.84),
          ),
          traceLine(
            const LetterGuidePoint(0.68, 0.84),
            const LetterGuidePoint(0.86, 0.16),
          ),
        ]),
      ),
    ],
  ),
  // X
  TraceLetter(
    glyph: 'X',
    nameAr: 'حرف X',
    nameEn: 'X',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.22, 0.15),
          const LetterGuidePoint(0.78, 0.85),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.78, 0.15),
          const LetterGuidePoint(0.22, 0.85),
        ),
      ),
    ],
  ),
  // Y
  TraceLetter(
    glyph: 'Y',
    nameAr: 'حرف Y',
    nameEn: 'Y',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.22, 0.15),
          const LetterGuidePoint(0.50, 0.52),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.78, 0.15),
          const LetterGuidePoint(0.50, 0.52),
        ),
      ),
      LetterStroke(
        traceLine(
          const LetterGuidePoint(0.50, 0.52),
          const LetterGuidePoint(0.50, 0.85),
        ),
      ),
    ],
  ),
  // Z
  TraceLetter(
    glyph: 'Z',
    nameAr: 'حرف Z',
    nameEn: 'Z',
    speakLocale: 'en',
    strokes: [
      LetterStroke(
        traceJoin([
          traceLine(
            const LetterGuidePoint(0.22, 0.16),
            const LetterGuidePoint(0.78, 0.16),
          ),
          traceLine(
            const LetterGuidePoint(0.78, 0.16),
            const LetterGuidePoint(0.22, 0.84),
          ),
          traceLine(
            const LetterGuidePoint(0.22, 0.84),
            const LetterGuidePoint(0.78, 0.84),
          ),
        ]),
      ),
    ],
  ),
];

// ---------------------------------------------------------------------------
// Parametric Numbers 0..100 (Both Arabic-Indic ٠..١٠٠ and Western 0..100!)
// ---------------------------------------------------------------------------

final List<TraceLetter> traceNumbersArabic = List.unmodifiable([
  for (var n = 0; n <= 100; n++)
    composeTraceNumber(n, style: TraceNumeralStyle.arabicIndic),
]);

final List<TraceLetter> traceNumbersWestern = List.unmodifiable([
  for (var n = 0; n <= 100; n++)
    composeTraceNumber(n, style: TraceNumeralStyle.western),
]);

/// Formats [n] as Arabic-Indic digits (`١٢٣`) or Western digits (`123`).
String formatTraceNumber(int n, TraceNumeralStyle style) {
  final s = '$n';
  if (style == TraceNumeralStyle.western) return s;
  const map = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return String.fromCharCodes([
    for (final c in s.codeUnits)
      (c >= 48 && c <= 57) ? map[c - 48].codeUnitAt(0) : c,
  ]);
}

/// Composes clean multi-digit tracing strokes for ANY integer 0..100!
TraceLetter composeTraceNumber(
  int n, {
  required TraceNumeralStyle style,
}) {
  final clamped = n.clamp(0, 100);
  final raw = '$clamped';
  final digits = [for (final c in raw.codeUnits) c - 48];
  final count = digits.length;

  final strokes = <LetterStroke>[];
  late final double boxW;
  late final double boxH;
  late final double gap;
  late final double strokeScale;

  if (count == 1) {
    boxW = 0.72;
    boxH = 0.76;
    gap = 0.0;
    strokeScale = 1.0;
  } else if (count == 2) {
    boxW = 0.40;
    boxH = 0.66;
    gap = 0.06;
    strokeScale = 0.78;
  } else {
    boxW = 0.28;
    boxH = 0.56;
    gap = 0.04;
    strokeScale = 0.62;
  }

  final totalW = boxW * count + gap * (count - 1);
  final startX = (1.0 - totalW) / 2.0;
  final startY = (1.0 - boxH) / 2.0;

  for (var i = 0; i < count; i++) {
    final dx = startX + i * (boxW + gap);
    final template = style == TraceNumeralStyle.arabicIndic
        ? _arabicDigitTemplate(digits[i])
        : _westernDigitTemplate(digits[i]);
    for (final s in template) {
      strokes.add(
        LetterStroke(
          [
            for (final pt in s.points)
              LetterGuidePoint(dx + pt.x * boxW, startY + pt.y * boxH),
          ],
          dot: s.dot,
        ),
      );
    }
  }

  return TraceLetter(
    glyph: formatTraceNumber(clamped, style),
    nameAr: arabicNumberWord(clamped),
    nameEn: englishNumberWord(clamped),
    strokes: strokes,
    strokeScale: strokeScale,
    speakLocale: style == TraceNumeralStyle.arabicIndic ? 'ar' : 'en',
  );
}

/// Digit templates in unit box [0..1] x [0..1] (Western 0..9).
List<LetterStroke> _westernDigitTemplate(int d) => switch (d) {
  0 => [
    LetterStroke(
      traceArc(
        cx: 0.50,
        cy: 0.50,
        rx: 0.36,
        ry: 0.44,
        startAngle: -pi / 2,
        endAngle: -2.5 * pi,
        steps: 26,
      ),
    ),
  ],
  1 => [
    LetterStroke(
      traceJoin([
        traceLine(
          const LetterGuidePoint(0.28, 0.24),
          const LetterGuidePoint(0.54, 0.06),
        ),
        traceLine(
          const LetterGuidePoint(0.54, 0.06),
          const LetterGuidePoint(0.54, 0.94),
        ),
      ]),
    ),
  ],
  2 => [
    LetterStroke(
      traceJoin([
        traceArc(
          cx: 0.50,
          cy: 0.29,
          rx: 0.34,
          ry: 0.23,
          startAngle: pi + 0.25,
          endAngle: 0.25,
          steps: 18,
        ),
        traceLine(
          const LetterGuidePoint(0.82, 0.36),
          const LetterGuidePoint(0.16, 0.94),
        ),
        traceLine(
          const LetterGuidePoint(0.16, 0.94),
          const LetterGuidePoint(0.86, 0.94),
        ),
      ]),
    ),
  ],
  3 => [
    LetterStroke(
      traceJoin([
        traceArc(
          cx: 0.48,
          cy: 0.28,
          rx: 0.33,
          ry: 0.22,
          startAngle: -pi + 0.3,
          endAngle: pi / 2,
          steps: 16,
        ),
        traceArc(
          cx: 0.48,
          cy: 0.72,
          rx: 0.35,
          ry: 0.22,
          startAngle: -pi / 2,
          endAngle: pi - 0.25,
          steps: 16,
        ),
      ]),
    ),
  ],
  4 => [
    LetterStroke(
      traceJoin([
        traceLine(
          const LetterGuidePoint(0.66, 0.06),
          const LetterGuidePoint(0.14, 0.66),
        ),
        traceLine(
          const LetterGuidePoint(0.14, 0.66),
          const LetterGuidePoint(0.88, 0.66),
        ),
      ]),
    ),
    LetterStroke(
      traceLine(
        const LetterGuidePoint(0.68, 0.06),
        const LetterGuidePoint(0.68, 0.94),
      ),
    ),
  ],
  5 => [
    LetterStroke(
      traceJoin([
        traceLine(
          const LetterGuidePoint(0.24, 0.08),
          const LetterGuidePoint(0.22, 0.48),
        ),
        traceArc(
          cx: 0.50,
          cy: 0.68,
          rx: 0.34,
          ry: 0.26,
          startAngle: -pi + 0.55,
          endAngle: pi - 0.25,
          steps: 20,
        ),
      ]),
    ),
    LetterStroke(
      traceLine(
        const LetterGuidePoint(0.24, 0.08),
        const LetterGuidePoint(0.82, 0.08),
      ),
    ),
  ],
  6 => [
    LetterStroke(
      traceJoin([
        traceQuad(
          const LetterGuidePoint(0.76, 0.12),
          const LetterGuidePoint(0.20, 0.18),
          const LetterGuidePoint(0.18, 0.68),
        ),
        traceArc(
          cx: 0.50,
          cy: 0.70,
          rx: 0.32,
          ry: 0.24,
          startAngle: pi,
          endAngle: -pi,
          steps: 22,
        ),
      ]),
    ),
  ],
  7 => [
    LetterStroke(
      traceJoin([
        traceLine(
          const LetterGuidePoint(0.16, 0.08),
          const LetterGuidePoint(0.84, 0.08),
        ),
        traceLine(
          const LetterGuidePoint(0.84, 0.08),
          const LetterGuidePoint(0.36, 0.94),
        ),
      ]),
    ),
  ],
  8 => [
    LetterStroke(
      traceJoin([
        traceArc(
          cx: 0.50,
          cy: 0.28,
          rx: 0.29,
          ry: 0.21,
          startAngle: pi / 2,
          endAngle: -1.5 * pi,
          steps: 18,
        ),
        traceArc(
          cx: 0.50,
          cy: 0.72,
          rx: 0.34,
          ry: 0.22,
          startAngle: -pi / 2,
          endAngle: 1.5 * pi,
          steps: 18,
        ),
      ]),
    ),
  ],
  _ => [
    // 9
    LetterStroke(
      traceJoin([
        traceArc(
          cx: 0.50,
          cy: 0.30,
          rx: 0.32,
          ry: 0.23,
          startAngle: 0,
          endAngle: -2 * pi,
          steps: 22,
        ),
        traceQuad(
          const LetterGuidePoint(0.82, 0.30),
          const LetterGuidePoint(0.80, 0.80),
          const LetterGuidePoint(0.28, 0.92),
        ),
      ]),
    ),
  ],
};

/// Digit templates in unit box [0..1] x [0..1] (Arabic-Indic ٠..٩).
List<LetterStroke> _arabicDigitTemplate(int d) => switch (d) {
  0 => [traceDotStroke(0.50, 0.52)],
  1 => [
    LetterStroke(
      traceLine(
        const LetterGuidePoint(0.50, 0.08),
        const LetterGuidePoint(0.50, 0.92),
      ),
    ),
  ],
  2 => [
    LetterStroke(
      traceJoin([
        traceQuad(
          const LetterGuidePoint(0.82, 0.16),
          const LetterGuidePoint(0.56, 0.28),
          const LetterGuidePoint(0.34, 0.16),
        ),
        traceLine(
          const LetterGuidePoint(0.34, 0.16),
          const LetterGuidePoint(0.34, 0.92),
        ),
      ]),
    ),
  ],
  3 => [
    LetterStroke(
      traceJoin([
        traceQuad(
          const LetterGuidePoint(0.88, 0.14),
          const LetterGuidePoint(0.74, 0.32),
          const LetterGuidePoint(0.58, 0.16),
        ),
        traceQuad(
          const LetterGuidePoint(0.58, 0.16),
          const LetterGuidePoint(0.44, 0.32),
          const LetterGuidePoint(0.28, 0.16),
        ),
        traceLine(
          const LetterGuidePoint(0.28, 0.16),
          const LetterGuidePoint(0.28, 0.92),
        ),
      ]),
    ),
  ],
  4 => [
    LetterStroke(
      traceJoin([
        traceQuad(
          const LetterGuidePoint(0.76, 0.12),
          const LetterGuidePoint(0.22, 0.22),
          const LetterGuidePoint(0.28, 0.44),
        ),
        traceQuad(
          const LetterGuidePoint(0.28, 0.44),
          const LetterGuidePoint(0.42, 0.52),
          const LetterGuidePoint(0.72, 0.48),
        ),
        traceQuad(
          const LetterGuidePoint(0.72, 0.48),
          const LetterGuidePoint(0.18, 0.62),
          const LetterGuidePoint(0.28, 0.84),
        ),
        traceQuad(
          const LetterGuidePoint(0.28, 0.84),
          const LetterGuidePoint(0.46, 0.94),
          const LetterGuidePoint(0.78, 0.88),
        ),
      ]),
    ),
  ],
  5 => [
    LetterStroke(
      traceArc(
        cx: 0.50,
        cy: 0.50,
        rx: 0.35,
        ry: 0.40,
        startAngle: -pi / 2,
        endAngle: 1.5 * pi,
        steps: 26,
      ),
    ),
  ],
  6 => [
    LetterStroke(
      traceJoin([
        traceLine(
          const LetterGuidePoint(0.20, 0.16),
          const LetterGuidePoint(0.74, 0.16),
        ),
        traceLine(
          const LetterGuidePoint(0.74, 0.16),
          const LetterGuidePoint(0.74, 0.92),
        ),
      ]),
    ),
  ],
  7 => [
    LetterStroke(
      traceJoin([
        traceLine(
          const LetterGuidePoint(0.16, 0.12),
          const LetterGuidePoint(0.50, 0.90),
        ),
        traceLine(
          const LetterGuidePoint(0.50, 0.90),
          const LetterGuidePoint(0.84, 0.12),
        ),
      ]),
    ),
  ],
  8 => [
    LetterStroke(
      traceJoin([
        traceLine(
          const LetterGuidePoint(0.16, 0.90),
          const LetterGuidePoint(0.50, 0.12),
        ),
        traceLine(
          const LetterGuidePoint(0.50, 0.12),
          const LetterGuidePoint(0.84, 0.90),
        ),
      ]),
    ),
  ],
  _ => [
    // ٩
    LetterStroke(
      traceJoin([
        traceArc(
          cx: 0.48,
          cy: 0.28,
          rx: 0.26,
          ry: 0.20,
          startAngle: 0,
          endAngle: -2 * pi,
          steps: 20,
        ),
        traceLine(
          const LetterGuidePoint(0.74, 0.28),
          const LetterGuidePoint(0.74, 0.92),
        ),
      ]),
    ),
  ],
};

// ---------------------------------------------------------------------------
// Accurate Arabic & English Number Names (0..100)
// ---------------------------------------------------------------------------

String arabicNumberWord(int n) {
  const ones = [
    'صفر',
    'واحد',
    'اثنان',
    'ثلاثة',
    'أربعة',
    'خمسة',
    'ستة',
    'سبعة',
    'ثمانية',
    'تسعة',
    'عشرة',
    'أحد عشر',
    'اثنا عشر',
    'ثلاثة عشر',
    'أربعة عشر',
    'خمسة عشر',
    'ستة عشر',
    'سبعة عشر',
    'ثمانية عشر',
    'تسعة عشر',
  ];
  const tens = [
    '',
    '',
    'عشرون',
    'ثلاثون',
    'أربعون',
    'خمسون',
    'ستون',
    'سبعون',
    'ثمانون',
    'تسعون',
  ];
  if (n < 0) return ones[0];
  if (n <= 19) return ones[n];
  if (n == 100) return 'مائة';
  final t = n ~/ 10;
  final o = n % 10;
  if (o == 0) return tens[t];
  return '${ones[o]} و${tens[t]}';
}

String englishNumberWord(int n) {
  const ones = [
    'Zero',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];
  const tens = [
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];
  if (n < 0) return ones[0];
  if (n <= 19) return ones[n];
  if (n == 100) return 'One Hundred';
  final t = n ~/ 10;
  final o = n % 10;
  if (o == 0) return tens[t];
  return '${tens[t]}-${ones[o]}';
}
