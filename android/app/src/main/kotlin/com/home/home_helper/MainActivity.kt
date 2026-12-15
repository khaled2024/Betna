package com.home.home_helper

import android.Manifest
import android.content.pm.PackageManager
import android.media.MediaRecorder
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
  private val channelName = "betna/voice_recorder"
  private val micPermissionCode = 4071
  private var recorder: MediaRecorder? = null
  private var recordingPath: String? = null
  private var pendingPath: String? = null
  private var pendingResult: MethodChannel.Result? = null
  private var ytdlpBridge: YtdlpBridge? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val bridge = YtdlpBridge(applicationContext)
    bridge.register(flutterEngine.dartExecutor.binaryMessenger)
    ytdlpBridge = bridge
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "start" -> {
            val path = call.argument<String>("path")
            if (path.isNullOrBlank()) {
              result.error("bad_args", "Missing path", null)
              return@setMethodCallHandler
            }
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO)
              == PackageManager.PERMISSION_GRANTED
            ) {
              startRecording(path, result)
            } else {
              pendingPath = path
              pendingResult = result
              ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                micPermissionCode
              )
            }
          }
          "stop" -> result.success(stopRecording(deleteFile = false))
          "cancel" -> {
            stopRecording(deleteFile = true)
            result.success(null)
          }
          else -> result.notImplemented()
        }
      }
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<out String>,
    grantResults: IntArray
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (requestCode == micPermissionCode) {
      val path = pendingPath
      val res = pendingResult
      pendingPath = null
      pendingResult = null
      if (path != null && res != null) {
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (granted) {
          startRecording(path, res)
        } else {
          res.success(false)
        }
      }
    }
  }

  private fun startRecording(path: String, result: MethodChannel.Result) {
    stopRecording(deleteFile = false)
    try {
      val file = File(path)
      file.parentFile?.mkdirs()
      val r = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        MediaRecorder(this)
      } else {
        @Suppress("DEPRECATION")
        MediaRecorder()
      }
      r.setAudioSource(MediaRecorder.AudioSource.MIC)
      r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
      r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
      r.setAudioEncodingBitRate(96000)
      r.setAudioSamplingRate(44100)
      r.setOutputFile(path)
      r.prepare()
      r.start()
      recorder = r
      recordingPath = path
      result.success(true)
    } catch (e: Exception) {
      stopRecording(deleteFile = true)
      result.error("record_error", e.message, null)
    }
  }

  private fun stopRecording(deleteFile: Boolean): String? {
    val r = recorder
    recorder = null
    val path = recordingPath
    recordingPath = null
    if (r != null) {
      try {
        r.stop()
      } catch (_: Exception) {
      }
      try {
        r.release()
      } catch (_: Exception) {
      }
    }
    if (deleteFile && path != null) {
      try {
        File(path).delete()
      } catch (_: Exception) {
      }
      return null
    }
    return path
  }

  override fun onDestroy() {
    stopRecording(deleteFile = false)
    super.onDestroy()
  }
}
