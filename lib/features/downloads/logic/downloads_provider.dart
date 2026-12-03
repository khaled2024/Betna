import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../../core/storage/storage.dart';
import '../../kids/data/kid_models.dart';
import '../data/download_item.dart';

export '../data/download_item.dart';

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

  final _running = <String, _Job>{};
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
      for (final job in _running.values) {
        job.cancel();
      }
    });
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

  void download(KidVideo video) {
    final existing = state[video.youtubeId];
    if (existing != null && (existing.isActive || existing.isDone)) return;
    _put(DownloadItem(youtubeId: video.youtubeId, title: video.title, isShort: video.isShort, addedAt: DateTime.now()));
    _pump();
  }

  void downloadAll(Iterable<KidVideo> videos) {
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
      final streams = job.yt.videos.streamsClient;
      final manifest = await streams.getManifest(id);
      if (job.cancelled) return;
      final muxed = manifest.muxed;
      if (muxed.isEmpty) throw const _NoStream();
      // mp4 plays everywhere; iOS cannot play webm.
      final mp4 = muxed.where((s) => s.container == StreamContainer.mp4);
      final stream = (mp4.isNotEmpty ? mp4 : muxed).bestQuality;
      final total = stream.size.totalBytes;

      unawaited(_saveThumb(id, dir));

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
                    current.copyWith(received: received, total: total, quality: stream.qualityLabel),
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
      if (job.cancelled) return;
      if (total > 0 && received < total * 0.98) throw const _Incomplete();
      await part.rename('${dir.path}/${item.videoFile}');
      final current = state[id];
      if (current != null) {
        _put(current.copyWith(status: DownloadStatus.done, received: received, total: received));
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

  Future<void> _saveThumb(String id, Directory dir) async {
    try {
      final res = await http.get(Uri.parse('https://i.ytimg.com/vi/$id/hqdefault.jpg'));
      if (res.statusCode == 200) await File('${dir.path}/$id.jpg').writeAsBytes(res.bodyBytes);
    } catch (_) {}
  }

  String _message(Object e) {
    if (e is _NoStream) return 'الفيديو ده مش متاح للتحميل';
    if (e is _Incomplete) return 'التحميل وقف في النص';
    if (e is VideoUnplayableException || e is VideoUnavailableException) return 'يوتيوب مش سامح بتحميله';
    if (e is SocketException || e is http.ClientException || e is TimeoutException) return 'النت فصل';
    return 'حصلت مشكلة، جربي تاني';
  }
}

/// One running download and the means to stop it from outside.
class _Job {
  final yt = YoutubeExplode();
  final done = Completer<void>();
  StreamSubscription<List<int>>? sub;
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
    finish();
    yt.close();
  }

  void close() {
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
