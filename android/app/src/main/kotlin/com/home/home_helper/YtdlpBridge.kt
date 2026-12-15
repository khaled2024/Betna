package com.home.home_helper

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.yausername.ffmpeg.FFmpeg
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import com.yausername.youtubedl_android.mapper.VideoFormat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class YtdlpBridge(private val appContext: Context) : MethodChannel.MethodCallHandler {
  companion object {
    private const val METHOD_CHANNEL = "betna/ytdlp"
    private const val PROGRESS_CHANNEL = "betna/ytdlp_progress"
  }

  private val executor = Executors.newCachedThreadPool()
  private val mainHandler = Handler(Looper.getMainLooper())
  private val initLock = Any()
  @Volatile private var initialized = false
  private val updateTriggered = AtomicBoolean(false)

  @Volatile private var progressSink: EventChannel.EventSink? = null

  fun register(messenger: BinaryMessenger) {
    MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler(this)
    EventChannel(messenger, PROGRESS_CHANNEL).setStreamHandler(object : EventChannel.StreamHandler {
      override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        progressSink = events
      }

      override fun onCancel(arguments: Any?) {
        progressSink = null
      }
    })
  }

  private fun ensureInitialized() {
    if (initialized) return
    synchronized(initLock) {
      if (initialized) return
      YoutubeDL.getInstance().init(appContext)
      try {
        FFmpeg.getInstance().init(appContext)
      } catch (_: Exception) {
        // Continue even if ffmpeg init fails; muxed streams still work.
      }
      initialized = true
      if (updateTriggered.compareAndSet(false, true)) {
        // Silently keep on-device yt-dlp up to date in the background.
        executor.execute {
          try {
            YoutubeDL.getInstance().updateYoutubeDL(appContext, YoutubeDL.UpdateChannel.STABLE)
          } catch (_: Exception) {
          }
        }
      }
    }
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "getSizes" -> {
        val videoId = call.argument<String>("id")?.trim().orEmpty()
        if (videoId.isEmpty()) {
          result.success(emptyMap<String, Long>())
          return
        }
        executor.execute {
          try {
            ensureInitialized()
            val sizes = fetchSizes(videoId)
            mainHandler.post { result.success(sizes) }
          } catch (_: Throwable) {
            mainHandler.post { result.success(emptyMap<String, Long>()) }
          }
        }
      }

      "download" -> {
        val videoId = call.argument<String>("id")?.trim().orEmpty()
        val quality = call.argument<Int>("quality") ?: 720
        val outputPath = call.argument<String>("outputPath")?.trim().orEmpty()
        val processId = call.argument<String>("processId")?.trim().orEmpty()
        if (videoId.isEmpty() || outputPath.isEmpty()) {
          result.error("bad_args", "Missing id or outputPath", null)
          return
        }
        executor.execute {
          try {
            ensureInitialized()
            val finalSize = runDownload(
              videoId = videoId,
              maxHeight = quality,
              outputPath = outputPath,
              processId = processId.ifEmpty { "yt_$videoId" }
            )
            mainHandler.post { result.success(finalSize) }
          } catch (e: Throwable) {
            mainHandler.post {
              result.error("ytdlp_error", e.message ?: "yt-dlp failed", null)
            }
          }
        }
      }

      "cancel" -> {
        val processId = call.argument<String>("processId")?.trim().orEmpty()
        if (processId.isNotEmpty()) {
          executor.execute {
            try {
              YoutubeDL.getInstance().destroyProcessById(processId)
            } catch (_: Exception) {
            }
          }
        }
        result.success(null)
      }

      else -> result.notImplemented()
    }
  }

  private fun fetchSizes(videoId: String): Map<String, Long> {
    val url = "https://www.youtube.com/watch?v=$videoId"
    val info = YoutubeDL.getInstance().getInfo(url)
    val duration = info.duration.toDouble()
    val formats = info.formats ?: return emptyMap()

    fun estimateSize(f: VideoFormat): Long {
      if (f.fileSize > 0) return f.fileSize
      if (f.fileSizeApproximate > 0) return f.fileSizeApproximate
      val tbr = f.tbr
      if (tbr > 0 && duration > 0) {
        return (tbr * 1000.0 / 8.0 * duration).toLong()
      }
      return 0L
    }

    val audioSize = formats
      .filter { it.ext == "m4a" && (it.vcodec == null || it.vcodec == "none") && it.acodec != null && it.acodec != "none" }
      .maxOfOrNull { estimateSize(it) } ?: 0L

    val out = mutableMapOf<String, Long>()
    for (targetH in listOf(360, 480, 720, 1080)) {
      val bestVideo = formats
        .filter {
          it.ext == "mp4" &&
            (it.vcodec ?: "").startsWith("avc1") &&
            (it.acodec == null || it.acodec == "none") &&
            it.height in 1..targetH
        }
        .maxWithOrNull(compareBy<VideoFormat> { it.height }.thenBy { estimateSize(it) })

      if (bestVideo != null) {
        val total = estimateSize(bestVideo) + audioSize
        if (total > 0) {
          out[targetH.toString()] = total
          continue
        }
      }

      val bestMuxed = formats
        .filter {
          it.ext == "mp4" &&
            it.vcodec != null && it.vcodec != "none" &&
            it.acodec != null && it.acodec != "none" &&
            it.height in 1..targetH
        }
        .maxWithOrNull(compareBy<VideoFormat> { it.height }.thenBy { estimateSize(it) })

      if (bestMuxed != null) {
        val total = estimateSize(bestMuxed)
        if (total > 0) out[targetH.toString()] = total
      }
    }
    return out
  }

  private fun runDownload(
    videoId: String,
    maxHeight: Int,
    outputPath: String,
    processId: String
  ): Long {
    val tmpDir = File(appContext.cacheDir, "baitna_yt_${videoId}_${System.currentTimeMillis()}")
    tmpDir.mkdirs()
    try {
      val url = "https://www.youtube.com/watch?v=$videoId"
      val fmt = "bv*[ext=mp4][vcodec^=avc1][height<=$maxHeight]+ba[ext=m4a]/b[ext=mp4][height<=$maxHeight]/b[ext=mp4]/best"
      val request = YoutubeDLRequest(url).apply {
        addOption("--no-playlist")
        addOption("--no-warnings")
        addOption("--restrict-filenames")
        addOption("-f", fmt)
        addOption("--merge-output-format", "mp4")
        addOption("-o", File(tmpDir, "%(id)s.%(ext)s").absolutePath)
      }

      var streamIndex = 0
      var lastRaw = 0f
      emitProgress(videoId, 0.02)

      YoutubeDL.getInstance().execute(request, processId) { progress, _, line ->
        val trimmed = line.orEmpty()
        if (trimmed.contains("[Merger]") || trimmed.contains("Merging formats")) {
          emitProgress(videoId, 0.94)
          return@execute
        }
        if (progress >= 0f) {
          if (progress < lastRaw - 30f) {
            streamIndex = minOf(streamIndex + 1, 1)
          }
          lastRaw = progress
          val overall = if (streamIndex == 0) {
            0.05 + (progress / 100.0) * 0.75
          } else {
            0.80 + (progress / 100.0) * 0.13
          }
          emitProgress(videoId, overall.coerceIn(0.02, 0.95))
        }
      }

      val produced = tmpDir.listFiles()
        ?.filter { it.isFile && (it.name.endsWith(".mp4") || !it.name.endsWith(".part")) }
        ?.maxByOrNull { it.length() }
        ?: throw IllegalStateException("Output file missing")

      val targetFile = File(outputPath)
      targetFile.parentFile?.mkdirs()
      if (targetFile.exists()) targetFile.delete()
      if (!produced.renameTo(targetFile)) {
        produced.copyTo(targetFile, overwrite = true)
      }
      emitProgress(videoId, 1.0)
      return targetFile.length()
    } finally {
      tmpDir.deleteRecursively()
    }
  }

  private fun emitProgress(videoId: String, progress: Double) {
    val sink = progressSink ?: return
    mainHandler.post {
      try {
        sink.success(mapOf("id" to videoId, "progress" to progress))
      } catch (_: Exception) {
      }
    }
  }
}
