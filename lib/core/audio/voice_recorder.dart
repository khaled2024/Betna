import 'dart:io';

import 'package:flutter/services.dart';

/// Lightweight offline audio recorder backed by native AVAudioRecorder (iOS)
/// and MediaRecorder (Android), writing AAC `.m4a` files for `just_audio`.
class NativeVoiceRecorder {
  static const _channel = MethodChannel('betna/voice_recorder');

  bool _recording = false;

  bool get isRecording => _recording;

  /// Requests microphone permission if needed and starts recording to [path].
  /// Returns `true` if recording started, `false` if permission was denied.
  Future<bool> start(String path) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    final ok = await _channel.invokeMethod<bool>('start', {'path': path});
    _recording = ok == true;
    return _recording;
  }

  /// Stops recording and returns the saved file path (or `null` if none).
  Future<String?> stop() async {
    _recording = false;
    return _channel.invokeMethod<String>('stop');
  }

  /// Stops recording and deletes the partial file.
  Future<void> cancel() async {
    _recording = false;
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {}
  }
}
