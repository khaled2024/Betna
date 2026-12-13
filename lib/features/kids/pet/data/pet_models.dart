import 'package:flutter/material.dart';

/// Available virtual companions a child can raise with good habits.
enum PetSpecies { cat, bear, plant }

extension PetSpeciesInfo on PetSpecies {
  String defaultName({required bool arabic}) => switch (this) {
    PetSpecies.cat => arabic ? 'قطقوط' : 'Mochi',
    PetSpecies.bear => arabic ? 'دبدوب' : 'Teddy',
    PetSpecies.plant => arabic ? 'نبتة' : 'Sprout',
  };

  String speciesLabel({required bool arabic}) => switch (this) {
    PetSpecies.cat => arabic ? 'قطة لطيفة' : 'Sweet Kitty',
    PetSpecies.bear => arabic ? 'دبدوب حنون' : 'Cuddly Bear',
    PetSpecies.plant => arabic ? 'نبتة سحرية' : 'Magic Plant',
  };

  String treatEmoji() => switch (this) {
    PetSpecies.cat => '🐟',
    PetSpecies.bear => '🍯',
    PetSpecies.plant => '💧',
  };

  String treatLabel({required bool arabic}) => switch (this) {
    PetSpecies.cat => arabic ? 'سمكة لذيذة' : 'Yummy fish',
    PetSpecies.bear => arabic ? 'عسل حلو' : 'Sweet honey',
    PetSpecies.plant => arabic ? 'مية صافية' : 'Fresh water',
  };

  Color accent() => switch (this) {
    PetSpecies.cat => const Color(0xFFFF7AA2),
    PetSpecies.bear => const Color(0xFFE08A2E),
    PetSpecies.plant => const Color(0xFF2FA86E),
  };

  Color wash() => switch (this) {
    PetSpecies.cat => const Color(0xFFFFE4EE),
    PetSpecies.bear => const Color(0xFFFFEBD2),
    PetSpecies.plant => const Color(0xFFDBF7E8),
  };

  /// Emoji evolves as the pet grows through stages 1..5. Always a single
  /// glyph so it never wraps; stage 5 gets a crown overlay via [PetGlyph].
  String emojiForStage(int stage) => switch (this) {
    PetSpecies.cat => switch (stage) {
      1 => '🐱',
      2 => '😸',
      3 => '😻',
      4 => '🦁',
      _ => '🐱',
    },
    PetSpecies.bear => switch (stage) {
      1 => '🧸',
      2 => '🐻',
      3 => '🐼',
      4 => '🐻‍❄️',
      _ => '🐻',
    },
    PetSpecies.plant => switch (stage) {
      1 => '🌱',
      2 => '🌿',
      3 => '🌷',
      4 => '🌻',
      _ => '🌳',
    },
  };
}

/// Slots available in the Virtual Pet Star Shop.
enum PetShopSlot { hat, toy, decor, treatPack }

class PetShopItem {
  const PetShopItem({
    required this.id,
    required this.emoji,
    required this.titleAr,
    required this.titleEn,
    required this.cost,
    required this.slot,
  });

  final String id;
  final String emoji;
  final String titleAr;
  final String titleEn;
  final int cost;
  final PetShopSlot slot;

  String title(bool arabic) => arabic ? titleAr : titleEn;
}

const petShopCatalog = <PetShopItem>[
  // Hats & accessories
  PetShopItem(id: 'hat_crown', emoji: '👑', titleAr: 'تاج ذهبي', titleEn: 'Gold Crown', cost: 3, slot: PetShopSlot.hat),
  PetShopItem(id: 'hat_bow', emoji: '🎀', titleAr: 'فيونكة حلوة', titleEn: 'Pink Bow', cost: 2, slot: PetShopSlot.hat),
  PetShopItem(id: 'hat_magic', emoji: '🎩', titleAr: 'قبعة الساحر', titleEn: 'Magic Hat', cost: 2, slot: PetShopSlot.hat),
  PetShopItem(id: 'hat_cap', emoji: '🧢', titleAr: 'كاب رياضي', titleEn: 'Sport Cap', cost: 2, slot: PetShopSlot.hat),
  // Toys
  PetShopItem(id: 'toy_ball', emoji: '⚽', titleAr: 'كرة قدم', titleEn: 'Soccer Ball', cost: 2, slot: PetShopSlot.toy),
  PetShopItem(id: 'toy_bear', emoji: '🧸', titleAr: 'دبدوب صغير', titleEn: 'Mini Teddy', cost: 3, slot: PetShopSlot.toy),
  PetShopItem(id: 'toy_balloon', emoji: '🎈', titleAr: 'بالونة طايرة', titleEn: 'Balloon', cost: 1, slot: PetShopSlot.toy),
  PetShopItem(id: 'toy_guitar', emoji: '🎸', titleAr: 'جيتار موسيقى', titleEn: 'Guitar', cost: 4, slot: PetShopSlot.toy),
  // Room decor
  PetShopItem(id: 'decor_rainbow', emoji: '🌈', titleAr: 'قوس قزح', titleEn: 'Rainbow', cost: 3, slot: PetShopSlot.decor),
  PetShopItem(id: 'decor_plant', emoji: '🪴', titleAr: 'نبتة زينة', titleEn: 'Cozy Plant', cost: 2, slot: PetShopSlot.decor),
  PetShopItem(id: 'decor_stars', emoji: '✨', titleAr: 'نجوم مضيئة', titleEn: 'Fairy Stars', cost: 3, slot: PetShopSlot.decor),
  // Consumable treat pack
  PetShopItem(id: 'pack_treats', emoji: '🍰', titleAr: '٣ وجبات لذيذة', titleEn: '3 Yummy Treats', cost: 1, slot: PetShopSlot.treatPack),
];

PetShopItem? petShopItemById(String? id) {
  if (id == null) return null;
  for (final item in petShopCatalog) {
    if (item.id == id) return item;
  }
  return null;
}

/// Persistent state of a child's virtual pet.
class PetState {
  const PetState({
    this.species = PetSpecies.cat,
    this.name = '',
    this.xp = 0,
    this.treats = 2,
    this.happiness = 80,
    this.feedsToday = 0,
    this.lastFedDate = '',
    this.lastRewardReason = '',
    this.spentStars = 0,
    this.ownedItems = const [],
    this.equippedHat,
    this.equippedToy,
    this.equippedDecor,
  });

  final PetSpecies species;
  final String name;
  final int xp;
  final int treats;
  final int happiness;
  final int feedsToday;
  final String lastFedDate;
  final String lastRewardReason;
  final int spentStars;
  final List<String> ownedItems;
  final String? equippedHat;
  final String? equippedToy;
  final String? equippedDecor;

  /// Growth stage 1..5 based on total XP.
  int get stage {
    if (xp >= 250) return 5;
    if (xp >= 150) return 4;
    if (xp >= 80) return 3;
    if (xp >= 30) return 2;
    return 1;
  }

  int get stageMinXp => switch (stage) {
    1 => 0,
    2 => 30,
    3 => 80,
    4 => 150,
    _ => 250,
  };

  int get nextStageXp => switch (stage) {
    1 => 30,
    2 => 80,
    3 => 150,
    4 => 250,
    _ => 250,
  };

  double get stageProgress {
    if (stage >= 5) return 1;
    final span = nextStageXp - stageMinXp;
    return ((xp - stageMinXp) / span).clamp(0.0, 1.0);
  }

  String stageTitle({required bool arabic}) => switch (stage) {
    1 => arabic ? 'بيبي صغير' : 'Little Baby',
    2 => arabic ? 'بيكبر معاك' : 'Growing Buddy',
    3 => arabic ? 'نشيط وشطور' : 'Playful Pal',
    4 => arabic ? 'بطل كبير' : 'Super Buddy',
    _ => arabic ? 'نجم لامع' : 'Shining Star',
  };

  String displayName({required bool arabic}) =>
      name.trim().isEmpty ? species.defaultName(arabic: arabic) : name.trim();

  String get emoji => species.emojiForStage(stage);

  /// Top stage shows a crown on top of the pet.
  bool get crowned => stage >= 5;

  PetState copyWith({
    PetSpecies? species,
    String? name,
    int? xp,
    int? treats,
    int? happiness,
    int? feedsToday,
    String? lastFedDate,
    String? lastRewardReason,
    int? spentStars,
    List<String>? ownedItems,
    String? Function()? equippedHat,
    String? Function()? equippedToy,
    String? Function()? equippedDecor,
  }) => PetState(
    species: species ?? this.species,
    name: name ?? this.name,
    xp: xp ?? this.xp,
    treats: treats ?? this.treats,
    happiness: happiness ?? this.happiness,
    feedsToday: feedsToday ?? this.feedsToday,
    lastFedDate: lastFedDate ?? this.lastFedDate,
    lastRewardReason: lastRewardReason ?? this.lastRewardReason,
    spentStars: spentStars ?? this.spentStars,
    ownedItems: ownedItems ?? this.ownedItems,
    equippedHat: equippedHat != null ? equippedHat() : this.equippedHat,
    equippedToy: equippedToy != null ? equippedToy() : this.equippedToy,
    equippedDecor: equippedDecor != null ? equippedDecor() : this.equippedDecor,
  );

  Map<String, dynamic> toJson() => {
    'species': species.name,
    'name': name,
    'xp': xp,
    'treats': treats,
    'happiness': happiness,
    'feedsToday': feedsToday,
    'lastFedDate': lastFedDate,
    'lastRewardReason': lastRewardReason,
    'spentStars': spentStars,
    'ownedItems': ownedItems,
    'equippedHat': equippedHat,
    'equippedToy': equippedToy,
    'equippedDecor': equippedDecor,
  };

  factory PetState.fromJson(Map<String, dynamic> j) {
    final spName = j['species'] as String? ?? PetSpecies.cat.name;
    final species =
        PetSpecies.values.asNameMap()[spName] ?? PetSpecies.cat;
    return PetState(
      species: species,
      name: j['name'] as String? ?? '',
      xp: (j['xp'] as num?)?.toInt() ?? 0,
      treats: (j['treats'] as num?)?.toInt() ?? 2,
      happiness: ((j['happiness'] as num?)?.toInt() ?? 80).clamp(10, 100),
      feedsToday: (j['feedsToday'] as num?)?.toInt() ?? 0,
      lastFedDate: j['lastFedDate'] as String? ?? '',
      lastRewardReason: j['lastRewardReason'] as String? ?? '',
      spentStars: (j['spentStars'] as num?)?.toInt() ?? 0,
      ownedItems: List<String>.from(j['ownedItems'] as List? ?? const []),
      equippedHat: j['equippedHat'] as String?,
      equippedToy: j['equippedToy'] as String?,
      equippedDecor: j['equippedDecor'] as String?,
    );
  }
}
