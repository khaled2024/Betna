import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import 'kid_style.dart';

export 'kid_style.dart';

enum ProfileId { kid, mom }

/// Avatar priority: picked photo, then suggested illustration ([preset]), then [emoji].
class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.emoji,
    this.imagePath,
    this.preset,
    this.kidGender = KidGender.girl,
    this.accentArgb,
  });

  final ProfileId id;
  final String name;
  final String emoji;
  final String? imagePath;

  /// Asset path of a suggested avatar illustration.
  final String? preset;

  /// Only meaningful for [ProfileId.kid].
  final KidGender kidGender;

  /// Custom kid accent as ARGB; null → gender default.
  final int? accentArgb;

  /// Resolved color for cards, chips, and kids UI.
  Color get accent {
    if (id != ProfileId.kid) return momColor;
    if (accentArgb != null) return Color(accentArgb!);
    return kidGender.defaultAccent;
  }

  bool get hasCustomAccent => accentArgb != null;

  Profile copyWith({
    String? name,
    String? emoji,
    String? imagePath,
    String? preset,
    KidGender? kidGender,
    int? accentArgb,
    bool clearImage = false,
    bool clearPreset = false,
    bool clearAccent = false,
  }) => Profile(
    id: id,
    name: name ?? this.name,
    emoji: emoji ?? this.emoji,
    imagePath: clearImage ? null : (imagePath ?? this.imagePath),
    preset: clearPreset ? null : (preset ?? this.preset),
    kidGender: kidGender ?? this.kidGender,
    accentArgb: clearAccent ? null : (accentArgb ?? this.accentArgb),
  );

  /// Applies gender and, when still on a stock color, flips to that gender's default.
  Profile withKidGender(KidGender gender) {
    final nextAccent = isStockKidAccent(accentArgb)
        ? gender.defaultAccent.toARGB32()
        : accentArgb;
    var next = copyWith(kidGender: gender, accentArgb: nextAccent);
    if (next.imagePath == null && next.preset == null) {
      next = next.copyWith(emoji: gender.defaultEmoji);
    }
    return next;
  }

  Map<String, dynamic> toJson() => {
    'id': id.name,
    'name': name,
    'emoji': emoji,
    'imagePath': imagePath,
    'preset': preset,
    'kidGender': kidGender.name,
    'accentArgb': accentArgb,
  };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    id: ProfileId.values.byName(j['id'] as String),
    name: j['name'] as String,
    emoji: j['emoji'] as String,
    imagePath: j['imagePath'] as String?,
    preset: j['preset'] as String?,
    kidGender: KidGender.fromStorage(j['kidGender']),
    accentArgb: (j['accentArgb'] as num?)?.toInt(),
  );

  static const defaults = {
    ProfileId.kid: Profile(
      id: ProfileId.kid,
      name: 'ليلوله',
      emoji: '👧',
      preset: 'assets/avatars/kid_1.svg',
      kidGender: KidGender.girl,
    ),
    ProfileId.mom: Profile(
      id: ProfileId.mom,
      name: 'مراميرو',
      emoji: '👩',
      preset: 'assets/avatars/mom_1.svg',
    ),
  };

  /// Second child. Saved data for the original child stays on [defaults].
  static const secondChild = Profile(
    id: ProfileId.kid,
    name: 'مروان',
    emoji: '👦',
    preset: 'assets/avatars/kid_7.svg',
    kidGender: KidGender.boy,
  );
}
