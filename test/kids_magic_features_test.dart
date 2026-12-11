import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/features/kids/games/data/scavenger_game.dart';
import 'package:home_helper/features/kids/pet/data/pet_models.dart';
import 'package:home_helper/features/stories/logic/parent_voice_store.dart';

void main() {
  group('Virtual Pet', () {
    test('grows through stages 1 to 5 based on XP', () {
      expect(const PetState(xp: 0).stage, 1);
      expect(const PetState(xp: 30).stage, 2);
      expect(const PetState(xp: 80).stage, 3);
      expect(const PetState(xp: 150).stage, 4);
      expect(const PetState(xp: 250).stage, 5);
    });

    test('serializes and restores cleanly', () {
      const state = PetState(
        species: PetSpecies.plant,
        name: 'فلفلة',
        xp: 95,
        treats: 4,
        happiness: 90,
      );
      final roundtrip = PetState.fromJson(state.toJson());
      expect(roundtrip.species, PetSpecies.plant);
      expect(roundtrip.name, 'فلفلة');
      expect(roundtrip.xp, 95);
      expect(roundtrip.stage, 3);
      expect(roundtrip.treats, 4);
    });
  });

  group('Parent Voice Recording', () {
    test('formats duration and role labels', () {
      final rec = ParentVoiceRecording(
        storyId: 's1',
        filePath: '/tmp/s1.m4a',
        role: ParentVoiceRole.dad,
        durationSeconds: 125,
        recordedAt: DateTime(2026, 12, 9),
      );
      expect(rec.formattedDuration, '2:05');
      expect(rec.label(arabic: true), 'بصوت بابا');
      expect(rec.label(arabic: false), 'Dad’s voice');
      final roundtrip = ParentVoiceRecording.fromJson(rec.toJson());
      expect(roundtrip.storyId, 's1');
      expect(roundtrip.role, ParentVoiceRole.dad);
    });
  });

  group('Scavenger Hunt', () {
    test('nextScavengerMission excludes previous mission id', () {
      final first = scavengerMissions.first;
      for (var i = 0; i < 20; i++) {
        final next = nextScavengerMission(first.id);
        expect(next.id, isNot(first.id));
      }
    });
  });
}
