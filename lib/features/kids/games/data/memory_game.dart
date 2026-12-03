import 'dart:math';

/// A picture the child can match, with a short word to say out loud.
class MemoryFace {
  const MemoryFace({required this.emoji, required this.ar, required this.en});

  final String emoji;
  final String ar;
  final String en;

  String spoken(bool arabic) => arabic ? ar : en;
}

const memoryFaces = <MemoryFace>[
  MemoryFace(emoji: '🐱', ar: 'قطة', en: 'cat'),
  MemoryFace(emoji: '🐶', ar: 'كلب', en: 'dog'),
  MemoryFace(emoji: '🍎', ar: 'تفاحة', en: 'apple'),
  MemoryFace(emoji: '🍌', ar: 'موزة', en: 'banana'),
  MemoryFace(emoji: '🚗', ar: 'عربية', en: 'car'),
  MemoryFace(emoji: '🌸', ar: 'وردة', en: 'flower'),
  MemoryFace(emoji: '🐟', ar: 'سمكة', en: 'fish'),
  MemoryFace(emoji: '🌙', ar: 'قمر', en: 'moon'),
  MemoryFace(emoji: '🎈', ar: 'بالونة', en: 'balloon'),
  MemoryFace(emoji: '🐻', ar: 'دب', en: 'bear'),
  MemoryFace(emoji: '🍓', ar: 'فراولة', en: 'strawberry'),
  MemoryFace(emoji: '⭐', ar: 'نجمة', en: 'star'),
  MemoryFace(emoji: '🦊', ar: 'ثعلب', en: 'fox'),
  MemoryFace(emoji: '🐸', ar: 'ضفدعة', en: 'frog'),
  MemoryFace(emoji: '🐷', ar: 'خنزير', en: 'pig'),
  MemoryFace(emoji: '🐵', ar: 'قرد', en: 'monkey'),
  MemoryFace(emoji: '🐰', ar: 'أرنب', en: 'rabbit'),
  MemoryFace(emoji: '🦆', ar: 'بطة', en: 'duck'),
  MemoryFace(emoji: '🐧', ar: 'بطريق', en: 'penguin'),
  MemoryFace(emoji: '🦋', ar: 'فراشة', en: 'butterfly'),
  MemoryFace(emoji: '🦁', ar: 'أسد', en: 'lion'),
  MemoryFace(emoji: '🐯', ar: 'نمر', en: 'tiger'),
  MemoryFace(emoji: '🐢', ar: 'سلحفاة', en: 'turtle'),
  MemoryFace(emoji: '🐝', ar: 'نحلة', en: 'bee'),
  MemoryFace(emoji: '🌈', ar: 'قوس قزح', en: 'rainbow'),
  MemoryFace(emoji: '🎁', ar: 'هدية', en: 'gift'),
  MemoryFace(emoji: '🚀', ar: 'صاروخ', en: 'rocket'),
  MemoryFace(emoji: '🍦', ar: 'آيس كريم', en: 'ice cream'),
  MemoryFace(emoji: '🍩', ar: 'دونات', en: 'donut'),
  MemoryFace(emoji: '⚽', ar: 'كرة', en: 'ball'),
  MemoryFace(emoji: '🎂', ar: 'تورتة', en: 'cake'),
];

/// Pair counts for level 0, 1 and 2 (12, 16 and 20 cards).
const memoryPairCounts = [6, 8, 10];

const memoryLevelEmoji = ['🌱', '🌼', '🌟'];

/// More cards use more columns so the board stays dense on a phone.
int memoryGridColumns(double width, [int cards = 0]) {
  if (width >= 900) return 5;
  if (width >= 600) return 4;
  if (cards >= 12) return 4;
  if (cards >= 8) return 3;
  return 2;
}

/// [level] is 0-based. Clearing a level stores `level + 1` in progress.
bool memoryLevelUnlocked({required int level, required int cleared}) =>
    level >= 0 && level < memoryPairCounts.length && level <= cleared;

class MemoryCard {
  const MemoryCard({required this.pair, required this.face});

  final int pair;
  final MemoryFace face;
}

/// Face-down deck. [matched] holds pair ids. [up] holds the open card indexes.
class MemoryBoard {
  const MemoryBoard({
    required this.cards,
    this.matched = const {},
    this.up = const [],
  });

  final List<MemoryCard> cards;
  final Set<int> matched;
  final List<int> up;

  bool get pendingMismatch =>
      up.length == 2 && cards[up[0]].pair != cards[up[1]].pair;

  bool get won =>
      cards.isNotEmpty &&
      matched.length == cards.map((c) => c.pair).toSet().length;

  bool isFaceUp(int index) =>
      matched.contains(cards[index].pair) || up.contains(index);

  /// Opens [index]. Returns this board when the tap should do nothing.
  MemoryBoard flip(int index) {
    if (index < 0 || index >= cards.length) return this;
    if (up.length == 2) return this;
    if (matched.contains(cards[index].pair) || up.contains(index)) return this;
    final nextUp = [...up, index];
    if (nextUp.length == 2 && cards[nextUp[0]].pair == cards[nextUp[1]].pair) {
      return MemoryBoard(
        cards: cards,
        matched: {...matched, cards[index].pair},
      );
    }
    return MemoryBoard(cards: cards, matched: matched, up: nextUp);
  }

  MemoryBoard hideMismatch() {
    if (!pendingMismatch) return this;
    return MemoryBoard(cards: cards, matched: matched);
  }

  factory MemoryBoard.deal({required int pairs, Random? random}) {
    final rng = random ?? Random();
    final count = pairs < 1
        ? 1
        : (pairs > memoryFaces.length ? memoryFaces.length : pairs);
    final faces = [...memoryFaces]..shuffle(rng);
    final chosen = faces.take(count).toList();
    final cards = <MemoryCard>[
      for (var pair = 0; pair < chosen.length; pair++) ...[
        MemoryCard(pair: pair, face: chosen[pair]),
        MemoryCard(pair: pair, face: chosen[pair]),
      ],
    ]..shuffle(rng);
    return MemoryBoard(cards: cards);
  }
}
