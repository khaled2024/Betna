import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/dates.dart';
import '../../../../core/storage/storage.dart';
import '../../../profiles/logic/profiles_provider.dart';
import '../data/pet_models.dart';

final petProvider = NotifierProvider<PetNotifier, PetState>(PetNotifier.new);

class PetNotifier extends Notifier<PetState> {
  int _child = 0;

  @override
  PetState build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw =
        Storage.read(storageKeyForChild(StorageKeys.kidPet, _child)) as Map?;
    if (raw == null) return const PetState();
    return PetState.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> _set(PetState next) {
    state = next;
    return Storage.write(
      storageKeyForChild(StorageKeys.kidPet, _child),
      next.toJson(),
    );
  }

  Future<void> chooseSpecies(PetSpecies species) =>
      _set(state.copyWith(species: species));

  Future<void> rename(String name) => _set(state.copyWith(name: name.trim()));

  /// Called automatically when the child finishes a morning job, prophet story,
  /// earns a star, wins a scavenger hunt, or creates a hero story.
  Future<void> reward({
    int treats = 1,
    int xp = 10,
    String reason = '',
  }) => _set(
    state.copyWith(
      treats: state.treats + treats,
      xp: state.xp + xp,
      happiness: (state.happiness + 8).clamp(10, 100),
      lastRewardReason: reason,
    ),
  );

  /// Feeds the pet one treat to boost XP and happiness. Returns `true` if fed.
  Future<bool> feed() async {
    if (state.treats <= 0) return false;
    final today = dateKey(DateTime.now());
    final feeds = state.lastFedDate == today ? state.feedsToday + 1 : 1;
    await _set(
      state.copyWith(
        treats: state.treats - 1,
        xp: state.xp + 12,
        happiness: (state.happiness + 15).clamp(10, 100),
        feedsToday: feeds,
        lastFedDate: today,
      ),
    );
    return true;
  }

  /// Gentle cuddle/pet interaction.
  Future<void> cuddle() =>
      _set(state.copyWith(happiness: (state.happiness + 5).clamp(10, 100)));

  /// Buys (using available stars) or equips/toggles a shop item for the pet!
  /// Returns `true` when purchased or toggled, `false` if not enough stars.
  Future<bool> buyOrEquip(
    PetShopItem item, {
    required int totalStarsEarned,
  }) async {
    final available = (totalStarsEarned - state.spentStars).clamp(0, 99999);
    final isOwned =
        item.slot != PetShopSlot.treatPack &&
        state.ownedItems.contains(item.id);

    if (isOwned) {
      await _set(_toggleEquip(state, item));
      return true;
    }

    if (available < item.cost) return false;

    if (item.slot == PetShopSlot.treatPack) {
      await _set(
        state.copyWith(
          spentStars: state.spentStars + item.cost,
          treats: state.treats + 3,
          xp: state.xp + 10,
          happiness: (state.happiness + 10).clamp(10, 100),
        ),
      );
      return true;
    }

    final nextOwned = [...state.ownedItems, item.id];
    var next = state.copyWith(
      spentStars: state.spentStars + item.cost,
      ownedItems: nextOwned,
      happiness: (state.happiness + 12).clamp(10, 100),
    );
    next = _toggleEquip(next, item, forceOn: true);
    await _set(next);
    return true;
  }

  PetState _toggleEquip(
    PetState base,
    PetShopItem item, {
    bool forceOn = false,
  }) {
    switch (item.slot) {
      case PetShopSlot.hat:
        final nextVal = (!forceOn && base.equippedHat == item.id)
            ? null
            : item.id;
        return base.copyWith(equippedHat: () => nextVal);
      case PetShopSlot.toy:
        final nextVal = (!forceOn && base.equippedToy == item.id)
            ? null
            : item.id;
        return base.copyWith(equippedToy: () => nextVal);
      case PetShopSlot.decor:
        final nextVal = (!forceOn && base.equippedDecor == item.id)
            ? null
            : item.id;
        return base.copyWith(equippedDecor: () => nextVal);
      case PetShopSlot.treatPack:
        return base;
    }
  }
}
