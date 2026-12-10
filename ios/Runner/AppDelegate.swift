import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var voiceRecorder: AVAudioRecorder?
  private var voiceRecordingPath: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "betna/voice_recorder",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "start":
        guard let args = call.arguments as? [String: Any],
              let path = args["path"] as? String else {
          result(FlutterError(code: "bad_args", message: "Missing path", details: nil))
          return
        }
        self.startVoiceRecording(path: path, result: result)
      case "stop":
        result(self.stopVoiceRecording(deleteFile: false))
      case "cancel":
        _ = self.stopVoiceRecording(deleteFile: true)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func startVoiceRecording(path: String, result: @escaping FlutterResult) {
    let session = AVAudioSession.sharedInstance()
    session.requestRecordPermission { [weak self] granted in
      DispatchQueue.main.async {
        guard let self = self else { return }
        if !granted {
          result(false)
          return
        }
        do {
          try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
          try session.setActive(true)
          let url = URL(fileURLWithPath: path)
          let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
          ]
          self.voiceRecorder?.stop()
          let recorder = try AVAudioRecorder(url: url, settings: settings)
          recorder.prepareToRecord()
          let started = recorder.record()
          self.voiceRecorder = started ? recorder : nil
          self.voiceRecordingPath = started ? path : nil
          result(started)
        } catch {
          result(FlutterError(code: "record_error", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private func stopVoiceRecording(deleteFile: Bool) -> String? {
    voiceRecorder?.stop()
    voiceRecorder = nil
    let path = voiceRecordingPath
    voiceRecordingPath = nil
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.playback, mode: .default, options: [.defaultToSpeaker])
    try? session.setActive(true)
    if deleteFile, let path = path {
      try? FileManager.default.removeItem(atPath: path)
      return nil
    }
    if let path = path, FileManager.default.fileExists(atPath: path) {
      return path
    }
    return nil
  }
}
