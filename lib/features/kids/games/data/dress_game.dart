import 'dart:math' as math;

/// A customizable slot on the fashion doll. One piece per slot, or nothing.
enum DressSlot {
  hat,
  shirt,
  bottom,
  shoes,
  glasses,
  accessory,
  hair,
  color,
  scene,
}

extension DressSlotInfo on DressSlot {
  String get emoji => switch (this) {
    DressSlot.hat => '👑',
    DressSlot.shirt => '👗',
    DressSlot.bottom => '👖',
    DressSlot.shoes => '👟',
    DressSlot.glasses => '🕶️',
    DressSlot.accessory => '🦋',
    DressSlot.hair => '💇',
    DressSlot.color => '🎨',
    DressSlot.scene => '🏞️',
  };

  String label(bool arabic) => switch (this) {
    DressSlot.hat => arabic ? 'قبعات' : 'Hats',
    DressSlot.shirt => arabic ? 'لبس' : 'Tops',
    DressSlot.bottom => arabic ? 'سفلي' : 'Bottoms',
    DressSlot.shoes => arabic ? 'أحذية' : 'Shoes',
    DressSlot.glasses => arabic ? 'نظارات' : 'Glasses',
    DressSlot.accessory => arabic ? 'إكسسوار' : 'Extras',
    DressSlot.hair => arabic ? 'شعر' : 'Hair',
    DressSlot.color => arabic ? 'ألوان' : 'Colors',
    DressSlot.scene => arabic ? 'خلفيات' : 'Scenes',
  };
}

/// One piece a child can put on the doll or stage.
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

  /// Paint for color chips or scene preview swatches.
  final int? argb;

  String label(bool arabic) => arabic ? ar : en;
}

/// Curated ready-to-wear outfit theme ("أفكار تنسيق جاهزة").
class DressPreset {
  const DressPreset({
    required this.id,
    required this.emoji,
    required this.ar,
    required this.en,
    required this.isBoy,
    required this.outfit,
    required this.accentArgb,
  });

  final String id;
  final String emoji;
  final String ar;
  final String en;
  final bool isBoy;
  final DollOutfit outfit;
  final int accentArgb;

  String label(bool arabic) => arabic ? ar : en;
}

/// Natural skin tones the child can cycle through.
const dollSkinTones = <int>[
  0xFFFFDFC4, // Fair warm
  0xFFFFD1AE, // Light peach (default)
  0xFFE5AE84, // Warm olive / wheat
  0xFFB87B52, // Rich caramel
];

/// Natural hair colors the child can cycle through.
const dollHairColors = <int>[
  0xFF5D3A29, // Warm chestnut
  0xFF231B1A, // Deep espresso black
  0xFFB87333, // Golden auburn
  0xFFE2B15B, // Honey blonde
  0xFF6B2D5C, // Fantasy berry plum
];

// ---------------------------------------------------------------------------
// 1. HATS & HEADWEAR (10)
// ---------------------------------------------------------------------------
const dressHats = <DressPiece>[
  DressPiece(id: 'hat-top', slot: DressSlot.hat, emoji: '🎩', ar: 'قبعة كلاسيك', en: 'Top Hat'),
  DressPiece(id: 'hat-crown', slot: DressSlot.hat, emoji: '👑', ar: 'تاج ملكي', en: 'Crown'),
  DressPiece(id: 'hat-bow', slot: DressSlot.hat, emoji: '🎀', ar: 'فيونكة', en: 'Silk Bow'),
  DressPiece(id: 'hat-cap', slot: DressSlot.hat, emoji: '🧢', ar: 'كاب رياضي', en: 'Cap'),
  DressPiece(id: 'hat-tiara', slot: DressSlot.hat, emoji: '💎', ar: 'تيارا أميرة', en: 'Tiara'),
  DressPiece(id: 'hat-beret', slot: DressSlot.hat, emoji: '🥐', ar: 'بيريه فرنسي', en: 'Beret'),
  DressPiece(id: 'hat-beanie', slot: DressSlot.hat, emoji: '🧶', ar: 'آيس كاب', en: 'Beanie'),
  DressPiece(id: 'hat-sunhat', slot: DressSlot.hat, emoji: '👒', ar: 'قبعة شاطئ', en: 'Sun Hat'),
  DressPiece(id: 'hat-chef', slot: DressSlot.hat, emoji: '👨‍🍳', ar: 'طاقية شيف', en: 'Chef Hat'),
  DressPiece(id: 'hat-astro', slot: DressSlot.hat, emoji: '🪖', ar: 'خوذة فضاء', en: 'Space Helmet'),
];

// ---------------------------------------------------------------------------
// 2. TOPS & FULL DRESSES (10)
// ---------------------------------------------------------------------------
const dressShirts = <DressPiece>[
  DressPiece(id: 'shirt-tee', slot: DressSlot.shirt, emoji: '👕', ar: 'تيشيرت نجمة', en: 'Star Tee'),
  DressPiece(id: 'shirt-dress', slot: DressSlot.shirt, emoji: '👗', ar: 'فستان أميرة', en: 'Princess Dress'),
  DressPiece(id: 'shirt-blouse', slot: DressSlot.shirt, emoji: '👚', ar: 'بلوزة بياقة', en: 'Collar Blouse'),
  DressPiece(id: 'shirt-hoodie', slot: DressSlot.shirt, emoji: '🧥', ar: 'هودي شتوي', en: 'Cozy Hoodie'),
  DressPiece(id: 'shirt-ballgown', slot: DressSlot.shirt, emoji: '💃', ar: 'فستان حفلة', en: 'Ballgown'),
  DressPiece(id: 'shirt-jacket', slot: DressSlot.shirt, emoji: '🧥', ar: 'جاكيت ستايل', en: 'Cool Jacket'),
  DressPiece(id: 'shirt-suit', slot: DressSlot.shirt, emoji: '🤵', ar: 'بدلة ببابيون', en: 'Tuxedo'),
  DressPiece(id: 'shirt-doctor', slot: DressSlot.shirt, emoji: '🩺', ar: 'بالطو دكتور', en: 'Doctor Coat'),
  DressPiece(id: 'shirt-jersey', slot: DressSlot.shirt, emoji: '⚽', ar: 'تيشيرت كورة', en: 'Soccer Jersey'),
  DressPiece(id: 'shirt-overall', slot: DressSlot.shirt, emoji: '👖', ar: 'سالوبيت جينز', en: 'Overalls'),
];

// ---------------------------------------------------------------------------
// 3. BOTTOMS — SKIRTS & PANTS (6)
// ---------------------------------------------------------------------------
const dressBottoms = <DressPiece>[
  DressPiece(id: 'bottom-jeans', slot: DressSlot.bottom, emoji: '👖', ar: 'بنطلون جينز', en: 'Blue Jeans'),
  DressPiece(id: 'bottom-tutu', slot: DressSlot.bottom, emoji: '🩰', ar: 'جيبة توتو', en: 'Tutu Skirt'),
  DressPiece(id: 'bottom-pleated', slot: DressSlot.bottom, emoji: '👗', ar: 'جيبة بليسيه', en: 'Pleated Skirt'),
  DressPiece(id: 'bottom-shorts', slot: DressSlot.bottom, emoji: '🩳', ar: 'شورت صيفي', en: 'Shorts'),
  DressPiece(id: 'bottom-joggers', slot: DressSlot.bottom, emoji: '🏃', ar: 'بنطلون رياضي', en: 'Joggers'),
  DressPiece(id: 'bottom-striped', slot: DressSlot.bottom, emoji: '🧦', ar: 'بنطلون مخطط', en: 'Striped Pants'),
];

// ---------------------------------------------------------------------------
// 4. FOOTWEAR (7)
// ---------------------------------------------------------------------------
const dressShoes = <DressPiece>[
  DressPiece(id: 'shoes-heel', slot: DressSlot.shoes, emoji: '👠', ar: 'شوز أميرة', en: 'Party Shoes'),
  DressPiece(id: 'shoes-boot', slot: DressSlot.shoes, emoji: '👢', ar: 'بوت شتوي', en: 'Winter Boots'),
  DressPiece(id: 'shoes-sandal', slot: DressSlot.shoes, emoji: '👡', ar: 'صندل صيفي', en: 'Sandals'),
  DressPiece(id: 'shoes-sneaker', slot: DressSlot.shoes, emoji: '👟', ar: 'كوتشي', en: 'Sneakers'),
  DressPiece(id: 'shoes-ballet', slot: DressSlot.shoes, emoji: '🩰', ar: 'باليرينا', en: 'Ballet Flats'),
  DressPiece(id: 'shoes-rain', slot: DressSlot.shoes, emoji: '☔', ar: 'بوت مطر', en: 'Rain Boots'),
  DressPiece(id: 'shoes-loafer', slot: DressSlot.shoes, emoji: '👞', ar: 'حذاء كلاسيك', en: 'Classic Shoes'),
];

// ---------------------------------------------------------------------------
// 5. GLASSES (5)
// ---------------------------------------------------------------------------
const dressGlasses = <DressPiece>[
  DressPiece(id: 'glasses-round', slot: DressSlot.glasses, emoji: '👓', ar: 'نظارة دائرية', en: 'Round Glasses'),
  DressPiece(id: 'glasses-sun', slot: DressSlot.glasses, emoji: '🕶️', ar: 'نظارة شمس', en: 'Sunglasses'),
  DressPiece(id: 'glasses-heart', slot: DressSlot.glasses, emoji: '💕', ar: 'نظارة قلوب', en: 'Heart Shades'),
  DressPiece(id: 'glasses-star', slot: DressSlot.glasses, emoji: '⭐', ar: 'نظارة نجوم', en: 'Star Shades'),
  DressPiece(id: 'glasses-cat', slot: DressSlot.glasses, emoji: '✨', ar: 'نظارة أنيقة', en: 'Cat-Eye'),
];

// ---------------------------------------------------------------------------
// 6. ACCESSORIES & MAGIC PROPS (7)
// ---------------------------------------------------------------------------
const dressAccessories = <DressPiece>[
  DressPiece(id: 'acc-wings', slot: DressSlot.accessory, emoji: '🦋', ar: 'أجنحة فراشة', en: 'Fairy Wings'),
  DressPiece(id: 'acc-cape', slot: DressSlot.accessory, emoji: '🦸', ar: 'كاب بطل', en: 'Hero Cape'),
  DressPiece(id: 'acc-bag', slot: DressSlot.accessory, emoji: '👜', ar: 'شنطة يد', en: 'Handbag'),
  DressPiece(id: 'acc-backpack', slot: DressSlot.accessory, emoji: '🎒', ar: 'شنطة ضهر', en: 'Backpack'),
  DressPiece(id: 'acc-scarf', slot: DressSlot.accessory, emoji: '🧣', ar: 'كوفية دافية', en: 'Cozy Scarf'),
  DressPiece(id: 'acc-wand', slot: DressSlot.accessory, emoji: '🪄', ar: 'عصا سحرية', en: 'Magic Wand'),
  DressPiece(id: 'acc-necklace', slot: DressSlot.accessory, emoji: '📿', ar: 'عقد لؤلؤ', en: 'Pearl Necklace'),
];

// ---------------------------------------------------------------------------
// 7. HAIRSTYLES (6)
// ---------------------------------------------------------------------------
const dressHairs = <DressPiece>[
  DressPiece(id: 'hair-buns', slot: DressSlot.hair, emoji: '👧', ar: 'كحكتين كيوت', en: 'Twin Buns'),
  DressPiece(id: 'hair-long', slot: DressSlot.hair, emoji: '💁‍♀️', ar: 'شعر طويل', en: 'Long Waves'),
  DressPiece(id: 'hair-curly', slot: DressSlot.hair, emoji: '👩‍🦱', ar: 'شعر كيرلي', en: 'Fluffy Curls'),
  DressPiece(id: 'hair-braids', slot: DressSlot.hair, emoji: '🎀', ar: 'ضفيرتين', en: 'Twin Braids'),
  DressPiece(id: 'hair-short', slot: DressSlot.hair, emoji: '👦', ar: 'قصة كاجوال', en: 'Classic Short'),
  DressPiece(id: 'hair-spiky', slot: DressSlot.hair, emoji: '🧑', ar: 'شعر سبايكي', en: 'Cool Spiky'),
];

// ---------------------------------------------------------------------------
// 8. FASHION COLORS (10)
// ---------------------------------------------------------------------------
const dressColors = <DressPiece>[
  DressPiece(id: 'color-pink', slot: DressSlot.color, emoji: '💗', ar: 'بمبي', en: 'Rose Pink', argb: 0xFFEC5B8E),
  DressPiece(id: 'color-blue', slot: DressSlot.color, emoji: '💙', ar: 'أزرق سماوي', en: 'Sky Blue', argb: 0xFF4B9CE8),
  DressPiece(id: 'color-yellow', slot: DressSlot.color, emoji: '💛', ar: 'أصفر ذهبي', en: 'Sunshine', argb: 0xFFF5BE38),
  DressPiece(id: 'color-green', slot: DressSlot.color, emoji: '💚', ar: 'أخضر نعناعي', en: 'Mint Green', argb: 0xFF4EB87D),
  DressPiece(id: 'color-purple', slot: DressSlot.color, emoji: '💜', ar: 'بنفسجي', en: 'Lavender', argb: 0xFF9C6ADE),
  DressPiece(id: 'color-red', slot: DressSlot.color, emoji: '❤️', ar: 'أحمر ياقوتي', en: 'Ruby Red', argb: 0xFFDC3E4A),
  DressPiece(id: 'color-coral', slot: DressSlot.color, emoji: '🧡', ar: 'مرجاني', en: 'Coral', argb: 0xFFF2784B),
  DressPiece(id: 'color-teal', slot: DressSlot.color, emoji: '🩵', ar: 'تركواز', en: 'Turquoise', argb: 0xFF28A9B0),
  DressPiece(id: 'color-navy', slot: DressSlot.color, emoji: '🌌', ar: 'كحلي ملكي', en: 'Royal Navy', argb: 0xFF2E477A),
  DressPiece(id: 'color-gold', slot: DressSlot.color, emoji: '✨', ar: 'ذهبي ناعم', en: 'Rose Gold', argb: 0xFFD99A6C),
];

// ---------------------------------------------------------------------------
// 9. STUDIO BACKDROPS (6)
// ---------------------------------------------------------------------------
const dressScenes = <DressPiece>[
  DressPiece(id: 'scene-studio', slot: DressSlot.scene, emoji: '✨', ar: 'استوديو', en: 'Boutique', argb: 0xFFFCE7F3),
  DressPiece(id: 'scene-palace', slot: DressSlot.scene, emoji: '🏰', ar: 'قصر الأميرات', en: 'Royal Palace', argb: 0xFFE9D8FD),
  DressPiece(id: 'scene-park', slot: DressSlot.scene, emoji: '🌸', ar: 'حديقة ربيع', en: 'Spring Park', argb: 0xFFD4F5DD),
  DressPiece(id: 'scene-beach', slot: DressSlot.scene, emoji: '🏖️', ar: 'شاطئ البحر', en: 'Sunny Beach', argb: 0xFFCDEEFF),
  DressPiece(id: 'scene-space', slot: DressSlot.scene, emoji: '🚀', ar: 'الفضاء', en: 'Outer Space', argb: 0xFF1F274D),
  DressPiece(id: 'scene-runway', slot: DressSlot.scene, emoji: '🌟', ar: 'عرض أزياء', en: 'Runway', argb: 0xFF3A245B),
];

/// Pieces grouped by slot for fast wardrobe tab filtering.
List<DressPiece> dressPiecesFor(DressSlot slot) => switch (slot) {
  DressSlot.hat => dressHats,
  DressSlot.shirt => dressShirts,
  DressSlot.bottom => dressBottoms,
  DressSlot.shoes => dressShoes,
  DressSlot.glasses => dressGlasses,
  DressSlot.accessory => dressAccessories,
  DressSlot.hair => dressHairs,
  DressSlot.color => dressColors,
  DressSlot.scene => dressScenes,
};

const dressCatalog = <DressPiece>[
  ...dressHats,
  ...dressShirts,
  ...dressBottoms,
  ...dressShoes,
  ...dressGlasses,
  ...dressAccessories,
  ...dressHairs,
  ...dressColors,
  ...dressScenes,
];

DressPiece? dressPieceById(String? id) {
  if (id == null) return null;
  for (final piece in dressCatalog) {
    if (piece.id == id) return piece;
  }
  return null;
}

/// Curated complete looks so kids get instant fashion inspiration!
const dressPresets = <DressPreset>[
  DressPreset(
    id: 'preset-princess',
    emoji: '👑',
    ar: 'أميرة القصر',
    en: 'Royal Princess',
    isBoy: false,
    accentArgb: 0xFFEC5B8E,
    outfit: DollOutfit(
      hatId: 'hat-crown',
      shirtId: 'shirt-ballgown',
      shoesId: 'shoes-heel',
      accessoryId: 'acc-wand',
      hairId: 'hair-long',
      colorId: 'color-pink',
      sceneId: 'scene-palace',
    ),
  ),
  DressPreset(
    id: 'preset-fairy',
    emoji: '🦋',
    ar: 'جنية الفراشات',
    en: 'Garden Fairy',
    isBoy: false,
    accentArgb: 0xFF9C6ADE,
    outfit: DollOutfit(
      hatId: 'hat-tiara',
      shirtId: 'shirt-dress',
      shoesId: 'shoes-ballet',
      accessoryId: 'acc-wings',
      hairId: 'hair-curly',
      colorId: 'color-purple',
      sceneId: 'scene-park',
    ),
  ),
  DressPreset(
    id: 'preset-hero',
    emoji: '🦸',
    ar: 'بطل خارق',
    en: 'Super Hero',
    isBoy: true,
    accentArgb: 0xFFDC3E4A,
    outfit: DollOutfit(
      shirtId: 'shirt-tee',
      bottomId: 'bottom-joggers',
      shoesId: 'shoes-boot',
      glassesId: 'glasses-star',
      accessoryId: 'acc-cape',
      hairId: 'hair-spiky',
      colorId: 'color-red',
      sceneId: 'scene-runway',
    ),
  ),
  DressPreset(
    id: 'preset-doctor',
    emoji: '🩺',
    ar: 'دكتور صغير',
    en: 'Little Doctor',
    isBoy: true,
    accentArgb: 0xFF28A9B0,
    outfit: DollOutfit(
      shirtId: 'shirt-doctor',
      bottomId: 'bottom-jeans',
      shoesId: 'shoes-sneaker',
      glassesId: 'glasses-round',
      hairId: 'hair-short',
      colorId: 'color-teal',
      sceneId: 'scene-studio',
    ),
  ),
  DressPreset(
    id: 'preset-paris',
    emoji: '🥐',
    ar: 'ستايل فرنسي',
    en: 'Paris Chic',
    isBoy: false,
    accentArgb: 0xFFDC3E4A,
    outfit: DollOutfit(
      hatId: 'hat-beret',
      shirtId: 'shirt-blouse',
      bottomId: 'bottom-pleated',
      shoesId: 'shoes-ballet',
      glassesId: 'glasses-cat',
      accessoryId: 'acc-bag',
      hairId: 'hair-braids',
      colorId: 'color-red',
      sceneId: 'scene-runway',
    ),
  ),
  DressPreset(
    id: 'preset-soccer',
    emoji: '⚽',
    ar: 'نجم الكورة',
    en: 'Soccer Star',
    isBoy: true,
    accentArgb: 0xFF4EB87D,
    outfit: DollOutfit(
      hatId: 'hat-cap',
      shirtId: 'shirt-jersey',
      bottomId: 'bottom-shorts',
      shoesId: 'shoes-sneaker',
      hairId: 'hair-spiky',
      colorId: 'color-green',
      sceneId: 'scene-park',
    ),
  ),
  DressPreset(
    id: 'preset-astro',
    emoji: '🚀',
    ar: 'رائد فضاء',
    en: 'Space Explorer',
    isBoy: true,
    accentArgb: 0xFF4B9CE8,
    outfit: DollOutfit(
      hatId: 'hat-astro',
      shirtId: 'shirt-jacket',
      bottomId: 'bottom-joggers',
      shoesId: 'shoes-boot',
      accessoryId: 'acc-backpack',
      hairId: 'hair-short',
      colorId: 'color-blue',
      sceneId: 'scene-space',
    ),
  ),
  DressPreset(
    id: 'preset-beach',
    emoji: '🏖️',
    ar: 'يوم الشاطئ',
    en: 'Beach Day',
    isBoy: false,
    accentArgb: 0xFFF2784B,
    outfit: DollOutfit(
      hatId: 'hat-sunhat',
      shirtId: 'shirt-dress',
      shoesId: 'shoes-sandal',
      glassesId: 'glasses-heart',
      accessoryId: 'acc-necklace',
      hairId: 'hair-long',
      colorId: 'color-coral',
      sceneId: 'scene-beach',
    ),
  ),
  DressPreset(
    id: 'preset-winter',
    emoji: '❄️',
    ar: 'شياكة شتوي',
    en: 'Winter Cozy',
    isBoy: false,
    accentArgb: 0xFF2E477A,
    outfit: DollOutfit(
      hatId: 'hat-beanie',
      shirtId: 'shirt-hoodie',
      bottomId: 'bottom-jeans',
      shoesId: 'shoes-rain',
      accessoryId: 'acc-scarf',
      hairId: 'hair-buns',
      colorId: 'color-navy',
      sceneId: 'scene-park',
    ),
  ),
  DressPreset(
    id: 'preset-chef',
    emoji: '👨‍🍳',
    ar: 'شيف الحلويات',
    en: 'Master Chef',
    isBoy: true,
    accentArgb: 0xFFF5BE38,
    outfit: DollOutfit(
      hatId: 'hat-chef',
      shirtId: 'shirt-overall',
      shoesId: 'shoes-loafer',
      glassesId: 'glasses-round',
      hairId: 'hair-short',
      colorId: 'color-yellow',
      sceneId: 'scene-studio',
    ),
  ),
];

/// What the doll is wearing right now. Empty means casual defaults.
class DollOutfit {
  const DollOutfit({
    this.hatId,
    this.shirtId,
    this.bottomId,
    this.shoesId,
    this.glassesId,
    this.accessoryId,
    this.hairId,
    this.colorId,
    this.sceneId,
  });

  final String? hatId;
  final String? shirtId;
  final String? bottomId;
  final String? shoesId;
  final String? glassesId;
  final String? accessoryId;
  final String? hairId;
  final String? colorId;
  final String? sceneId;

  bool get hasAny =>
      hatId != null ||
      shirtId != null ||
      bottomId != null ||
      shoesId != null ||
      glassesId != null ||
      accessoryId != null ||
      hairId != null ||
      colorId != null ||
      sceneId != null;

  bool get isFullDress =>
      shirtId == 'shirt-dress' || shirtId == 'shirt-ballgown';

  String? idFor(DressSlot slot) => switch (slot) {
    DressSlot.hat => hatId,
    DressSlot.shirt => shirtId,
    DressSlot.bottom => bottomId,
    DressSlot.shoes => shoesId,
    DressSlot.glasses => glassesId,
    DressSlot.accessory => accessoryId,
    DressSlot.hair => hairId,
    DressSlot.color => colorId,
    DressSlot.scene => sceneId,
  };

  bool wearing(String id) =>
      hatId == id ||
      shirtId == id ||
      bottomId == id ||
      shoesId == id ||
      glassesId == id ||
      accessoryId == id ||
      hairId == id ||
      colorId == id ||
      sceneId == id;

  DressPiece? worn(DressSlot slot) => dressPieceById(idFor(slot));

  /// Puts [piece] on. Tapping the same piece again takes it off.
  /// A different piece in that slot replaces the previous one.
  DollOutfit toggle(DressPiece piece) {
    final next = idFor(piece.slot) == piece.id ? null : piece.id;
    return switch (piece.slot) {
      DressSlot.hat => copyWith(hatId: () => next),
      DressSlot.shirt => copyWith(shirtId: () => next),
      DressSlot.bottom => copyWith(bottomId: () => next),
      DressSlot.shoes => copyWith(shoesId: () => next),
      DressSlot.glasses => copyWith(glassesId: () => next),
      DressSlot.accessory => copyWith(accessoryId: () => next),
      DressSlot.hair => copyWith(hairId: () => next),
      DressSlot.color => copyWith(colorId: () => next),
      DressSlot.scene => copyWith(sceneId: () => next),
    };
  }

  DollOutfit copyWith({
    String? Function()? hatId,
    String? Function()? shirtId,
    String? Function()? bottomId,
    String? Function()? shoesId,
    String? Function()? glassesId,
    String? Function()? accessoryId,
    String? Function()? hairId,
    String? Function()? colorId,
    String? Function()? sceneId,
  }) {
    return DollOutfit(
      hatId: hatId != null ? hatId() : this.hatId,
      shirtId: shirtId != null ? shirtId() : this.shirtId,
      bottomId: bottomId != null ? bottomId() : this.bottomId,
      shoesId: shoesId != null ? shoesId() : this.shoesId,
      glassesId: glassesId != null ? glassesId() : this.glassesId,
      accessoryId: accessoryId != null ? accessoryId() : this.accessoryId,
      hairId: hairId != null ? hairId() : this.hairId,
      colorId: colorId != null ? colorId() : this.colorId,
      sceneId: sceneId != null ? sceneId() : this.sceneId,
    );
  }

  /// Generates a fun, coordinated surprise outfit for [isBoy].
  static DollOutfit random({required bool isBoy, math.Random? rng}) {
    final r = rng ?? math.Random();
    T pick<T>(List<T> items) => items[r.nextInt(items.length)];

    final boyShirts = const [
      'shirt-tee',
      'shirt-hoodie',
      'shirt-jacket',
      'shirt-suit',
      'shirt-doctor',
      'shirt-jersey',
      'shirt-overall',
    ];
    final girlShirts = const [
      'shirt-dress',
      'shirt-ballgown',
      'shirt-blouse',
      'shirt-tee',
      'shirt-hoodie',
      'shirt-jacket',
      'shirt-doctor',
      'shirt-overall',
    ];
    final boyHairs = const ['hair-short', 'hair-spiky', 'hair-curly'];
    final girlHairs = const ['hair-buns', 'hair-long', 'hair-curly', 'hair-braids'];

    final shirt = pick(isBoy ? boyShirts : girlShirts);
    final isDress = shirt == 'shirt-dress' || shirt == 'shirt-ballgown';
    return DollOutfit(
      hatId: r.nextDouble() < 0.78 ? pick(dressHats).id : null,
      shirtId: shirt,
      bottomId: isDress ? null : pick(dressBottoms).id,
      shoesId: pick(dressShoes).id,
      glassesId: r.nextDouble() < 0.45 ? pick(dressGlasses).id : null,
      accessoryId: r.nextDouble() < 0.72 ? pick(dressAccessories).id : null,
      hairId: pick(isBoy ? boyHairs : girlHairs),
      colorId: pick(dressColors).id,
      sceneId: pick(dressScenes).id,
    );
  }
}
