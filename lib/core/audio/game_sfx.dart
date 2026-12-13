import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../storage/storage.dart';

/// Instrument timbres available for the 8-note C-major scale.
enum SfxInstrument { piano, marimba, musicBox }

/// Lightweight, test-safe polyphonic game sound effects player with a 6-channel
/// round-robin pool so chords, piano melodies, and balloon pops overlap smoothly
/// without clipping each other's reverb tails.
abstract final class GameSfx {
  static final List<AudioPlayer?> _pool = List<AudioPlayer?>.filled(6, null);
  static var _cursor = 0;

  static bool get isEnabled =>
      !Storage.isReady || Storage.read(StorageKeys.gameSfxEnabled) != false;

  static void pop() => _play('assets/audio/sfx/pop.m4a', volume: 0.72);
  static void snap() => _play('assets/audio/sfx/snap.m4a', volume: 0.80);
  static void wrong() => _play('assets/audio/sfx/wrong.m4a', volume: 0.60);
  static void balloonPop() =>
      _play('assets/audio/sfx/balloon_pop.m4a', volume: 0.80);
  static void sizzle() => _play('assets/audio/sfx/sizzle.m4a', volume: 0.75);
  static void win() => _play('assets/audio/sfx/win.m4a', volume: 0.85);

  /// Plays one of the 8 C-major scale notes (0..7) using the selected studio instrument.
  static void note(
    int index, {
    SfxInstrument instrument = SfxInstrument.piano,
  }) {
    final i = index.clamp(0, 7);
    final prefix = switch (instrument) {
      SfxInstrument.piano => 'note',
      SfxInstrument.marimba => 'marimba',
      SfxInstrument.musicBox => 'bell',
    };
    _play('assets/audio/sfx/${prefix}_$i.m4a', volume: 0.88);
  }

  /// Plays a synthesized acoustic animal vocalization (cat, dog, duck, cow,
  /// sheep, lion, frog, rooster) without using robotic TTS.
  static void animal(String id) =>
      _play('assets/audio/sfx/animal_$id.m4a', volume: 0.92);

  static void _play(String asset, {double volume = 0.78}) {
    if (!isEnabled) return;
    unawaited(_playAsync(asset, volume));
  }

  static Future<void> _playAsync(String asset, double volume) async {
    try {
      final slot = _cursor % _pool.length;
      _cursor++;
      var player = _pool[slot];
      if (player == null) {
        player = AudioPlayer();
        _pool[slot] = player;
      }
      await player.setAsset(asset);
      await player.setVolume(volume);
      await player.seek(Duration.zero);
      unawaited(player.play());
    } catch (_) {
      // Silently ignore on headless tests or platforms without audio plugin.
    }
  }
}
