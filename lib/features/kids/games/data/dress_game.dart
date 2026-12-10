/// A slot on the paper doll. One piece per slot, or nothing.
enum DressSlot { hat, shirt, shoes, color }

/// One thing a child can put on the doll.
class DressPiece {
  const DressPiece({
    required this.id,
    required this.slot,
    required this.emoji,
    required this.ar,
    required this.en,
    this.argb,
  });

  final String id;
  final DressSlot slot;
  final String emoji;
  final String ar;
  final String en;

  /// Paint for a color chip. Clothes leave this empty and use [emoji].
  final int? argb;

  String label(bool arabic) => arabic ? ar : en;
}

const dressHats = <DressPiece>[
  DressPiece(
    id: 'hat-top',
    slot: DressSlot.hat,
    emoji: '🎩',
    ar: 'قبعة',
    en: 'hat',
  ),
  DressPiece(
    id: 'hat-crown',
    slot: DressSlot.hat,
    emoji: '👑',
    ar: 'تاج',
    en: 'crown',
  ),
  DressPiece(
    id: 'hat-bow',
    slot: DressSlot.hat,
    emoji: '🎀',
    ar: 'فيونكة',
    en: 'bow',
  ),
  DressPiece(
    id: 'hat-cap',
    slot: DressSlot.hat,
    emoji: '🧢',
    ar: 'كاب',
    en: 'cap',
  ),
];

const dressShirts = <DressPiece>[
  DressPiece(
    id: 'shirt-tee',
    slot: DressSlot.shirt,
    emoji: '👕',
    ar: 'تيشيرت',
    en: 'shirt',
  ),
  DressPiece(
    id: 'shirt-dress',
    slot: DressSlot.shirt,
    emoji: '👗',
    ar: 'فستان',
    en: 'dress',
  ),
  DressPiece(
    id: 'shirt-blouse',
    slot: DressSlot.shirt,
    emoji: '👚',
    ar: 'بلوزة',
    en: 'blouse',
  ),
  DressPiece(
    id: 'shirt-hoodie',
    slot: DressSlot.shirt,
    emoji: '🧥',
    ar: 'هودي',
    en: 'hoodie',
  ),
];

const dressShoes = <DressPiece>[
  DressPiece(
    id: 'shoes-heel',
    slot: DressSlot.shoes,
    emoji: '👠',
    ar: 'كعب',
    en: 'heels',
  ),
  DressPiece(
    id: 'shoes-boot',
    slot: DressSlot.shoes,
    emoji: '👢',
    ar: 'بوت',
    en: 'boot',
  ),
  DressPiece(
    id: 'shoes-sandal',
    slot: DressSlot.shoes,
    emoji: '👡',
    ar: 'صندل',
    en: 'sandal',
  ),
  DressPiece(
    id: 'shoes-sneaker',
    slot: DressSlot.shoes,
    emoji: '👟',
    ar: 'كوتشي',
    en: 'sneaker',
  ),
];

const dressColors = <DressPiece>[
  DressPiece(
    id: 'color-pink',
    slot: DressSlot.color,
    emoji: '💗',
    ar: 'بمبي',
    en: 'pink',
    argb: 0xFFF48FB1,
  ),
  DressPiece(
    id: 'color-blue',
    slot: DressSlot.color,
    emoji: '💙',
    ar: 'أزرق',
    en: 'blue',
    argb: 0xFF64B5F6,
  ),
  DressPiece(
    id: 'color-yellow',
    slot: DressSlot.color,
    emoji: '💛',
    ar: 'أصفر',
    en: 'yellow',
    argb: 0xFFFFD54F,
  ),
  DressPiece(
    id: 'color-green',
    slot: DressSlot.color,
    emoji: '💚',
    ar: 'أخضر',
    en: 'green',
    argb: 0xFF81C784,
  ),
  DressPiece(
    id: 'color-purple',
    slot: DressSlot.color,
    emoji: '💜',
    ar: 'بنفسجي',
    en: 'purple',
    argb: 0xFFB388FF,
  ),
];

const dressCatalog = <DressPiece>[
  ...dressHats,
  ...dressShirts,
  ...dressShoes,
  ...dressColors,
];

DressPiece? dressPieceById(String? id) {
  if (id == null) return null;
  for (final piece in dressCatalog) {
    if (piece.id == id) return piece;
  }
  return null;
}

/// What the doll is wearing right now. Empty means bare.
class DollOutfit {
  const DollOutfit({this.hatId, this.shirtId, this.shoesId, this.colorId});

  final String? hatId;
  final String? shirtId;
  final String? shoesId;
  final String? colorId;

  String? idFor(DressSlot slot) => switch (slot) {
    DressSlot.hat => hatId,
    DressSlot.shirt => shirtId,
    DressSlot.shoes => shoesId,
    DressSlot.color => colorId,
  };

  bool wearing(String id) =>
      hatId == id || shirtId == id || shoesId == id || colorId == id;

  DressPiece? worn(DressSlot slot) => dressPieceById(idFor(slot));

  /// Puts [piece] on. The same piece again comes off.
  /// A different piece in that slot takes the previous one's place.
  DollOutfit toggle(DressPiece piece) {
    final next = idFor(piece.slot) == piece.id ? null : piece.id;
    return switch (piece.slot) {
      DressSlot.hat => DollOutfit(
        hatId: next,
        shirtId: shirtId,
        shoesId: shoesId,
        colorId: colorId,
      ),
      DressSlot.shirt => DollOutfit(
        hatId: hatId,
        shirtId: next,
        shoesId: shoesId,
        colorId: colorId,
      ),
      DressSlot.shoes => DollOutfit(
        hatId: hatId,
        shirtId: shirtId,
        shoesId: next,
        colorId: colorId,
      ),
      DressSlot.color => DollOutfit(
        hatId: hatId,
        shirtId: shirtId,
        shoesId: shoesId,
        colorId: next,
      ),
    };
  }
}
