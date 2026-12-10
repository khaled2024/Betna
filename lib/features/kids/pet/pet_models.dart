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
  });

  final PetSpecies species;
  final String name;
  final int xp;
  final int treats;
  final int happiness;
  final int feedsToday;
  final String lastFedDate;
  final String lastRewardReason;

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
  }) => PetState(
    species: species ?? this.species,
    name: name ?? this.name,
    xp: xp ?? this.xp,
    treats: treats ?? this.treats,
    happiness: happiness ?? this.happiness,
    feedsToday: feedsToday ?? this.feedsToday,
    lastFedDate: lastFedDate ?? this.lastFedDate,
    lastRewardReason: lastRewardReason ?? this.lastRewardReason,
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
    );
  }
}
