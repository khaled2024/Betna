import 'dart:math';

/// A paint a child can match by eye.
class KidPaint {
  const KidPaint({required this.argb, required this.ar, required this.en});

  final int argb;
  final String ar;
  final String en;

  String label(bool arabic) => arabic ? ar : en;
}

const kidPaints = <KidPaint>[
  KidPaint(argb: 0xFFE53935, ar: 'أحمر', en: 'red'),
  KidPaint(argb: 0xFF1E88E5, ar: 'أزرق', en: 'blue'),
  KidPaint(argb: 0xFFFBC02D, ar: 'أصفر', en: 'yellow'),
  KidPaint(argb: 0xFF43A047, ar: 'أخضر', en: 'green'),
  KidPaint(argb: 0xFF8E24AA, ar: 'موف', en: 'purple'),
  KidPaint(argb: 0xFFFB8C00, ar: 'برتقاني', en: 'orange'),
];

/// How many color buttons are on each level.
const colorChoiceCounts = [2, 3, 4];

const colorRoundsToClear = 4;

/// One color to copy, and the buttons that include it.
class ColorPuzzle {
  const ColorPuzzle({required this.target, required this.choices});

  final KidPaint target;
  final List<KidPaint> choices;

  bool correct(int index) =>
      index >= 0 &&
      index < choices.length &&
      choices[index].argb == target.argb;

  factory ColorPuzzle.deal({required int choices, Random? random}) {
    final rng = random ?? Random();
    final count = choices < 2
        ? 2
        : (choices > kidPaints.length ? kidPaints.length : choices);
    final paints = [...kidPaints]..shuffle(rng);
    final options = paints.take(count).toList();
    final target = options[rng.nextInt(options.length)];
    return ColorPuzzle(target: target, choices: options);
  }
}
