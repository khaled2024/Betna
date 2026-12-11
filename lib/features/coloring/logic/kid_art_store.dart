import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/storage.dart';
import '../../profiles/logic/profiles_provider.dart';

/// Where a fridge drawing came from.
enum KidArtSource { studio, numbers }

/// One finished drawing on a child's "fridge".
class KidArt {
  const KidArt({
    required this.id,
    required this.key,
    required this.title,
    required this.source,
    required this.fileName,
    required this.createdAt,
  });

  /// Unique per saved PNG (changes when the same picture is re-finished).
  final String id;

  /// Stable id of the picture, so finishing it again replaces the old copy.
  final String key;
  final String title;
  final KidArtSource source;
  final String fileName;
  final int createdAt;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(createdAt);

  Map<String, dynamic> toJson() => {
    'id': id,
    'key': key,
    'title': title,
    'source': source.name,
    'fileName': fileName,
    'createdAt': createdAt,
  };

  factory KidArt.fromJson(Map<String, dynamic> j) => KidArt(
    id: j['id'] as String? ?? '',
    key: j['key'] as String? ?? '',
    title: j['title'] as String? ?? '',
    source:
        KidArtSource.values.asNameMap()[j['source']] ?? KidArtSource.studio,
    fileName: j['fileName'] as String? ?? '',
    createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
  );
}

/// Folder that holds every fridge PNG. Paths are rebuilt from this at runtime
/// because the app container path can change between installs on iOS.
final kidArtDirProvider = FutureProvider<Directory>((ref) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/kid_art');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
});

/// Drawings of the active child, newest first.
final kidArtProvider = NotifierProvider<KidArtNotifier, List<KidArt>>(
  KidArtNotifier.new,
);

class KidArtNotifier extends Notifier<List<KidArt>> {
  int _child = 0;

  String get _storageKey => storageKeyForChild(StorageKeys.kidArt, _child);

  @override
  List<KidArt> build() {
    _child = ref.watch(activeChildIndexProvider);
    final raw = Storage.read(_storageKey);
    if (raw is! List) return const [];
    final items = [
      for (final item in raw)
        if (item is Map) KidArt.fromJson(Map<String, dynamic>.from(item)),
    ]..removeWhere((a) => a.fileName.isEmpty);
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> _write(List<KidArt> next) {
    state = next;
    return Storage.write(_storageKey, [for (final a in next) a.toJson()]);
  }

  /// Puts [png] on the fridge. Finishing the same [key] again replaces it.
  Future<void> save({
    required Uint8List png,
    required String key,
    required String title,
    required KidArtSource source,
  }) async {
    final dir = await ref.read(kidArtDirProvider.future);
    final now = DateTime.now().millisecondsSinceEpoch;
    final safe = key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'c${_child}_${safe}_$now.png';
    await File('${dir.path}/$fileName').writeAsBytes(png, flush: true);

    final old = [for (final a in state) if (a.key == key) a];
    await _write([
      KidArt(
        id: '$now',
        key: key,
        title: title,
        source: source,
        fileName: fileName,
        createdAt: now,
      ),
      for (final a in state) if (a.key != key) a,
    ]);
    for (final a in old) {
      await _deleteFile(dir, a.fileName);
    }
  }

  Future<void> delete(KidArt art) async {
    await _write([for (final a in state) if (a.id != art.id) a]);
    final dir = await ref.read(kidArtDirProvider.future);
    await _deleteFile(dir, art.fileName);
  }

  Future<void> _deleteFile(Directory dir, String name) async {
    try {
      final f = File('${dir.path}/$name');
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}

/// Snapshots whatever is painted inside the [RepaintBoundary] behind [key].
Future<Uint8List?> captureBoundaryPng(
  GlobalKey key, {
  double pixelRatio = 2.5,
}) async {
  final boundary = key.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return null;
  try {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}
