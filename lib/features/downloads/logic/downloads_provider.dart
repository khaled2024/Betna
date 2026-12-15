import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../../core/storage/storage.dart';
import '../../kids/data/kid_models.dart';
import '../data/download_item.dart';

export '../data/download_item.dart';

/// Selectable target video quality before starting a download.
enum DownloadQuality {
  p360(360, '360p', 'خفيفة · توفير مساحة', 'Light · saves space'),
  p480(480, '480p', 'متوسطة · متوازنة', 'Medium · balanced'),
  p720(720, '720p', 'عالية HD · موصى بها', 'High HD · recommended'),
  p1080(1080, '1080p', 'فائقة Full HD · حجم أكبر', 'Full HD · larger file');

  const DownloadQuality(this.height, this.label, this.arSub, this.enSub);

  final int height;
  final String label;
  final String arSub;
  final String enSub;

  static DownloadQuality fromLabel(String? raw) => switch (raw?.trim()) {
    '360p' => p360,
    '480p' => p480,
    '1080p' => p1080,
    _ => p720,
  };
}

final downloadsProvider = NotifierProvider<DownloadsNotifier, Map<String, DownloadItem>>(DownloadsNotifier.new);

/// Resolved once; every file lives in `<documents>/downloads`.
final downloadsDirProvider = FutureProvider<Directory>((ref) => downloadsDirectory());

Future<Directory> downloadsDirectory() async {
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/downloads');
  if (!dir.existsSync()) await dir.create(recursive: true);
  return dir;
}

/// Downloads approved videos for offline watching, two at a time, keeping
/// the queue across app restarts.
class DownloadsNotifier extends Notifier<Map<String, DownloadItem>> {
  static const _parallel = 2;
  static const _nativeYtdlp = MethodChannel('betna/ytdlp');
  static const _nativeYtdlpProgress = EventChannel('betna/ytdlp_progress');

  /// Optional free 24/7 cloud server URL (e.g. Render.com or Hugging Face Spaces).
  /// Works from any network (4G / other Wi-Fi) even when your Mac is off.
  /// Example: 'https://baitna-yt-downloader.onrender.com'
  static const _cloudBridgeUrl = '';

  /// Local Mac yt-dlp bridge candidates (used first on iOS/macOS when at home on Wi-Fi):
  /// - 127.0.0.1: iOS Simulator / macOS
  /// - 192.168.1.3: physical iPhone on the same home Wi-Fi
  /// - 10.0.2.2: Android Emulator fallback
  static const _localBridgeUrls = [
    'http://127.0.0.1:8787',
    'http://192.168.1.3:8787',
    'http://10.0.2.2:8787',
  ];

  final _running = <String, _Job>{};
  StreamSubscription<dynamic>? _nativeProgressSub;
  Directory? _dir;

  @override
  Map<String, DownloadItem> build() {
    final raw = Storage.read(StorageKeys.downloads) as List? ?? const [];
    final items = {
      for (final j in raw)
        if (DownloadItem.fromJson(Map<String, dynamic>.from(j as Map)) case final item)
          // Anything cut off by closing the app goes back in the queue.
          item.youtubeId: item.isActive ? item.copyWith(status: DownloadStatus.queued, received: 0) : item,
    };
    ref.onDispose(() {
      _nativeProgressSub?.cancel();
      for (final job in _running.values) {
        job.cancel();
      }
    });
    if (!kIsWeb && Platform.isAndroid) {
      _nativeProgressSub = _nativeYtdlpProgress.receiveBroadcastStream().listen((event) {
        if (event is! Map) return;
        final id = event['id'] as String?;
        final pct = (event['progress'] as num?)?.toDouble();
        if (id == null || pct == null) return;
        final current = state[id];
        if (current == null || current.status != DownloadStatus.downloading) return;
        final scaled = (pct.clamp(0.01, 0.99) * 1000).round();
        _put(current.copyWith(received: scaled, total: 1000), persist: false);
      }, onError: (_) {});
    }
    Future.microtask(_start);
    return items;
  }

  Future<void> _start() async {
    _dir = await downloadsDirectory();
    // Drop finished entries whose file was removed by the system.
    final missing = [
      for (final item in state.values)
        if (item.isDone && !File('${_dir!.path}/${item.videoFile}').existsSync()) item.youtubeId,
    ];
    if (missing.isNotEmpty) {
      state = {...state}..removeWhere((id, _) => missing.contains(id));
      await _save();
    }
    _pump();
  }

  Future<void> _save() => Storage.write(StorageKeys.downloads, [for (final i in state.values) i.toJson()]);

  void _put(DownloadItem item, {bool persist = true}) {
    state = {...state, item.youtubeId: item};
    if (persist) _save();
  }

  bool isDownloaded(String youtubeId) => state[youtubeId]?.isDone ?? false;

  int get usedBytes => state.values.where((i) => i.isDone).fold(0, (sum, i) => sum + i.total);

  void download(KidVideo video, {DownloadQuality quality = DownloadQuality.p720}) {
    final existing = state[video.youtubeId];
    if (existing != null && (existing.isActive || existing.isDone)) return;
    _put(
      DownloadItem(
        youtubeId: video.youtubeId,
        title: video.title,
        isShort: video.isShort,
        addedAt: DateTime.now(),
        quality: quality.label,
      ),
    );
    _pump();
  }

  void downloadAll(
    Iterable<KidVideo> videos, {
    DownloadQuality quality = DownloadQuality.p720,
  }) {
    for (final v in videos) {
      final existing = state[v.youtubeId];
      if (existing == null || existing.status == DownloadStatus.failed) {
        state = {
          ...state,
          v.youtubeId: DownloadItem(
            youtubeId: v.youtubeId,
            title: v.title,
            isShort: v.isShort,
            addedAt: DateTime.now(),
            quality: quality.label,
          ),
        };
      }
    }
    _save();
    _pump();
  }

  void retry(String youtubeId) {
    final item = state[youtubeId];
    if (item == null || item.status != DownloadStatus.failed) return;
    _put(item.copyWith(status: DownloadStatus.queued, received: 0, clearError: true));
    _pump();
  }

  /// Stops a running download, or deletes a finished one, and frees its files.
  Future<void> remove(String youtubeId) async {
    _running.remove(youtubeId)?.cancel();
    final item = state[youtubeId];
    state = {...state}..remove(youtubeId);
    await _save();
    if (item != null) await _deleteFiles(item);
    _pump();
  }

  Future<void> removeAll() async {
    for (final id in state.keys.toList()) {
      await remove(id);
    }
  }

  Future<void> _deleteFiles(DownloadItem item) async {
    final dir = _dir ?? await downloadsDirectory();
    for (final name in [item.videoFile, item.partFile, item.thumbFile]) {
      final f = File('${dir.path}/$name');
      if (f.existsSync()) await f.delete();
    }
  }

  void _pump() {
    if (_dir == null) return;
    final waiting = state.values.where((i) => i.status == DownloadStatus.queued).toList()
      ..sort((a, b) => a.addedAt.compareTo(b.addedAt));
    for (final item in waiting) {
      if (_running.length >= _parallel) return;
      if (_running.containsKey(item.youtubeId)) continue;
      _run(item);
    }
  }

  Future<void> _run(DownloadItem item) async {
    final id = item.youtubeId;
    final dir = _dir!;
    // Registered before the first await so _pump never starts it twice.
    final job = _Job();
    _running[id] = job;
    _put(item.copyWith(status: DownloadStatus.downloading, received: 0, clearError: true), persist: false);
    final part = File('${dir.path}/${item.partFile}');

    try {
      unawaited(_saveThumb(id, dir));

      if (!kIsWeb && Platform.isAndroid) {
        await _downloadViaAndroidNative(
          id: id,
          targetQuality: DownloadQuality.fromLabel(item.quality),
          part: part,
          job: job,
        );
      } else {
        final bridgeBase = await _findLocalBridge();
        if (job.cancelled) return;

        if (bridgeBase != null) {
          await _downloadViaLocalBridge(
            baseUrl: bridgeBase,
            id: id,
            targetQuality: DownloadQuality.fromLabel(item.quality),
            part: part,
            job: job,
          );
        } else {
          await _downloadViaYoutubeExplode(id: id, part: part, job: job);
        }
      }

      if (job.cancelled) return;
      final finalSize = part.existsSync() ? part.lengthSync() : 0;
      if (finalSize <= 0) throw const _Incomplete();
      await part.rename('${dir.path}/${item.videoFile}');
      final current = state[id];
      if (current != null) {
        _put(
          current.copyWith(
            status: DownloadStatus.done,
            received: finalSize,
            total: finalSize,
          ),
        );
      }
    } catch (e) {
      if (job.cancelled) return;
      debugPrint('Download $id failed: $e');
      final current = state[id];
      if (current != null) _put(current.copyWith(status: DownloadStatus.failed, error: _message(e)));
    } finally {
      if (part.existsSync()) await part.delete();
      if (_running[id] == job) _running.remove(id);
      job.close();
      _pump();
    }
  }

  /// Fetches approximate MP4 file sizes (in bytes) for each quality.
  /// On Android runs directly on-device via embedded yt-dlp; on iOS/macOS uses the bridge.
  Future<Map<DownloadQuality, int>> fetchQualitySizes(String youtubeId) async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final raw = await _nativeYtdlp
            .invokeMapMethod<String, dynamic>('getSizes', {'id': youtubeId})
            .timeout(const Duration(seconds: 20));
        if (raw != null && raw.isNotEmpty) {
          final out = <DownloadQuality, int>{};
          for (final q in DownloadQuality.values) {
            final v = raw['${q.height}'];
            if (v is num && v > 0) out[q] = v.toInt();
          }
          if (out.isNotEmpty) return out;
        }
      } catch (_) {}
    }

    final base = await _findLocalBridge();
    if (base == null) return const {};
    try {
      final res = await http
          .get(
            Uri.parse(
              '$base/sizes?id=${Uri.encodeQueryComponent(youtubeId)}',
            ),
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return const {};
      final decoded = jsonDecode(res.body);
      if (decoded is! Map || decoded['sizes'] is! Map) return const {};
      final raw = decoded['sizes'] as Map;
      final out = <DownloadQuality, int>{};
      for (final q in DownloadQuality.values) {
        final v = raw['${q.height}'];
        if (v is num && v > 0) out[q] = v.toInt();
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  Future<void> _downloadViaAndroidNative({
    required String id,
    required DownloadQuality targetQuality,
    required File part,
    required _Job job,
  }) async {
    final processId = 'yt_${id}_${DateTime.now().millisecondsSinceEpoch}';
    job.onNativeCancel = () {
      _nativeYtdlp.invokeMethod<void>('cancel', {'processId': processId}).catchError((_) {});
    };
    try {
      await _nativeYtdlp.invokeMethod<dynamic>('download', {
        'id': id,
        'quality': targetQuality.height,
        'outputPath': part.path,
        'processId': processId,
      });
    } finally {
      job.onNativeCancel = null;
    }
  }

  Future<String?> _findLocalBridge() async {
    final checks = _localBridgeUrls.map((base) async {
      try {
        final res = await http
            .get(Uri.parse('$base/health'))
            .timeout(const Duration(milliseconds: 1600));
        if (res.statusCode == 200) return base;
      } catch (_) {}
      return null;
    });
    final results = await Future.wait(checks);
    for (final found in results) {
      if (found != null) return found;
    }

    // Fallback to free 24/7 cloud bridge (Render / Hugging Face Spaces) when away from Mac.
    final cloud = _cloudBridgeUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cloud.isNotEmpty) {
      try {
        final res = await http
            .get(Uri.parse('$cloud/health'))
            .timeout(const Duration(seconds: 28));
        if (res.statusCode == 200) return cloud;
      } catch (_) {}
    }
    return null;
  }

  Future<void> _downloadViaLocalBridge({
    required String baseUrl,
    required String id,
    required DownloadQuality targetQuality,
    required File part,
    required _Job job,
  }) async {
    final client = http.Client();
    job.httpClient = client;

    // Poll live yt-dlp download progress (0% -> 95%) while the Mac downloads & merges MP4.
    var streamingStarted = false;
    final pollTimer = Timer.periodic(const Duration(milliseconds: 500), (_) async {
      if (job.cancelled || streamingStarted) return;
      try {
        final res = await http
            .get(Uri.parse('$baseUrl/progress?id=${Uri.encodeQueryComponent(id)}'))
            .timeout(const Duration(milliseconds: 800));
        if (job.cancelled || streamingStarted || res.statusCode != 200) return;
        final decoded = jsonDecode(res.body);
        if (decoded is! Map) return;
        final pct = (decoded['percent'] as num?)?.toDouble() ?? 0.0;
        if (pct > 0) {
          final current = state[id];
          if (current != null) {
            // Keep progress between 1% and 95% until the MP4 stream bytes arrive.
            final scaled = (pct.clamp(0.01, 0.95) * 1000).round();
            _put(
              current.copyWith(
                received: scaled,
                total: 1000,
                quality: targetQuality.label,
              ),
              persist: false,
            );
          }
        }
      } catch (_) {}
    });

    try {
      final req = http.Request(
        'GET',
        Uri.parse(
          '$baseUrl/download?id=${Uri.encodeQueryComponent(id)}&quality=${targetQuality.height}',
        ),
      );
      final res = await client.send(req).timeout(const Duration(seconds: 310));
      streamingStarted = true;
      pollTimer.cancel();

      if (res.statusCode != 200) {
        final body = await res.stream.bytesToString();
        throw Exception('Local bridge HTTP ${res.statusCode}: $body');
      }
      final total = res.contentLength ?? 0;
      final quality = res.headers['x-quality'] ?? targetQuality.label;
      final sink = part.openWrite();
      var received = 0;
      var lastPaint = DateTime.now();

      job.sub = res.stream.listen(
        (chunk) {
          sink.add(chunk);
          received += chunk.length;
          final now = DateTime.now();
          if (now.difference(lastPaint).inMilliseconds > 200) {
            lastPaint = now;
            final current = state[id];
            if (current != null) {
              // Map final local transfer from 95% -> 100% smoothly.
              final transferRatio = total > 0 ? (received / total).clamp(0.0, 1.0) : 1.0;
              final displayReceived = total > 0
                  ? (total * (0.95 + transferRatio * 0.05)).round()
                  : received;
              _put(
                current.copyWith(
                  received: displayReceived,
                  total: total > 0 ? total : received,
                  quality: quality,
                ),
                persist: false,
              );
            }
          }
        },
        onError: job.fail,
        onDone: job.finish,
        cancelOnError: true,
      );

      try {
        await job.done.future;
      } finally {
        await sink.flush();
        await sink.close();
      }
      if (total > 0 && received < total * 0.98) throw const _Incomplete();
    } finally {
      pollTimer.cancel();
      client.close();
      job.httpClient = null;
    }
  }

  Future<void> _downloadViaYoutubeExplode({
    required String id,
    required File part,
    required _Job job,
  }) async {
    final streams = job.yt.videos.streamsClient;
    final manifest = await _fetchManifest(streams, id);
    if (job.cancelled) return;
    final muxed = manifest.muxed;
    if (muxed.isEmpty) throw const _NoStream();
    // mp4 plays everywhere; iOS cannot play webm.
    final mp4 = muxed.where((s) => s.container == StreamContainer.mp4);
    final stream = (mp4.isNotEmpty ? mp4 : muxed).bestQuality;
    final total = stream.size.totalBytes;

    final sink = part.openWrite();
    var received = 0;
    var lastPaint = DateTime.now();

    job.sub = streams
        .get(stream)
        .listen(
          (chunk) {
            sink.add(chunk);
            received += chunk.length;
            final now = DateTime.now();
            // Repainting on every chunk would rebuild the lists hundreds of times a second.
            if (now.difference(lastPaint).inMilliseconds > 250) {
              lastPaint = now;
              final current = state[id];
              if (current != null) {
                _put(
                  current.copyWith(
                    received: received,
                    total: total,
                    quality: stream.qualityLabel,
                  ),
                  persist: false,
                );
              }
            }
          },
          onError: job.fail,
          onDone: job.finish,
          cancelOnError: true,
        );

    try {
      await job.done.future;
    } finally {
      await sink.flush();
      await sink.close();
    }
    if (total > 0 && received < total * 0.98) throw const _Incomplete();
  }

  /// Tries multiple YouTube Innertube clients in order because YouTube
  /// periodically blocks individual clients (403 / empty manifest).
  Future<StreamManifest> _fetchManifest(StreamClient streams, String id) async {
    Object? lastError;
    final attempts = <List<YoutubeApiClient>?>[
      null, // default package clients
      const [YoutubeApiClient.androidVr],
      [YoutubeApiClient.ios],
      const [YoutubeApiClient.safari, YoutubeApiClient.tv],
    ];
    for (final clients in attempts) {
      try {
        final manifest = clients == null
            ? await streams.getManifest(id)
            : await streams.getManifest(
                id,
                ytClients: clients,
                requireWatchPage: false,
              );
        if (manifest.muxed.isNotEmpty) return manifest;
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError != null) throw lastError;
    throw const _NoStream();
  }

  Future<void> _saveThumb(String id, Directory dir) async {
    try {
      final res = await http.get(Uri.parse('https://i.ytimg.com/vi/$id/hqdefault.jpg'));
      if (res.statusCode == 200) await File('${dir.path}/$id.jpg').writeAsBytes(res.bodyBytes);
    } catch (_) {}
  }

  String _message(Object e) {
    final raw = '$e';
    if (e is _NoStream) return 'الفيديو مش متاح للتحميل';
    if (e is _Incomplete) return 'التحميل وقف في النص';
    if (e is TimeoutException) return 'انتهى وقت التحميل — جرب جودة أقل';
    if (e is PlatformException) {
      final msg = (e.message ?? '').toLowerCase();
      if (msg.contains('private') || msg.contains('unavailable')) {
        return 'الفيديو خاص أو غير متاح على يوتيوب';
      }
      if (msg.contains('network') || msg.contains('unable to resolve')) {
        return 'مفيش اتصال بالإنترنت';
      }
      return 'تعذر تحميل الفيديو — جرب جودة أقل أو حاول تاني';
    }
    if (e is VideoUnplayableException || e is VideoUnavailableException) {
      return 'الفيديو محظور أو غير متاح على يوتيوب';
    }
    if (raw.contains('Local bridge HTTP')) {
      return 'سيرفر الماك معرفش يسحب الفيديو ده';
    }
    if (e is YoutubeExplodeException ||
        e is ArgumentError ||
        raw.contains('403')) {
      return 'سيرفر الماك مقفول — شغّله أو استورد من الموبايل';
    }
    if (e is SocketException || e is http.ClientException) {
      return 'مفيش نت أو السيرفر فصل';
    }
    return 'فشل التحميل — جرب تاني';
  }
}

/// One running download and the means to stop it from outside.
class _Job {
  final yt = YoutubeExplode();
  final done = Completer<void>();
  StreamSubscription<List<int>>? sub;
  http.Client? httpClient;
  VoidCallback? onNativeCancel;
  bool cancelled = false;

  void finish() {
    if (!done.isCompleted) done.complete();
  }

  void fail(Object error) {
    if (!done.isCompleted) done.completeError(error);
  }

  void cancel() {
    cancelled = true;
    sub?.cancel();
    httpClient?.close();
    onNativeCancel?.call();
    finish();
    yt.close();
  }

  void close() {
    httpClient?.close();
    if (!cancelled) yt.close();
  }
}

class _NoStream implements Exception {
  const _NoStream();
}

class _Incomplete implements Exception {
  const _Incomplete();
}

/// Quick reachability check, used to open the offline player automatically.
Future<bool> hasInternet() async {
  try {
    final result = await InternetAddress.lookup('www.youtube.com').timeout(const Duration(seconds: 2));
    return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
  } catch (_) {
    return false;
  }
}
