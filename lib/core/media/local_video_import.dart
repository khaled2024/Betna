import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

/// Result of importing a video file from the device gallery into app storage.
class ImportedLocalVideo {
  const ImportedLocalVideo({
    required this.id,
    required this.mediaKey,
    required this.localPath,
    required this.suggestedTitle,
    required this.isShort,
  });

  final String id;
  final String mediaKey;
  final String localPath;
  final String suggestedTitle;
  final bool isShort;
}

/// Directory inside app documents where gallery-imported kid videos live.
Future<Directory> localKidVideosDirectory() async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/kid_local_videos');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}

/// Lets the parent pick a video from the phone gallery, copies it safely into
/// app storage so it remains playable offline, and detects whether it is a
/// vertical reel (`isShort`) or landscape video.
Future<ImportedLocalVideo?> pickAndImportLocalVideo({
  required String fallbackTitle,
}) async {
  final picker = ImagePicker();
  final picked = await picker.pickVideo(source: ImageSource.gallery);
  if (picked == null) return null;

  final dir = await localKidVideosDirectory();
  final stamp = DateTime.now().microsecondsSinceEpoch.toString();
  final ext = _extensionOf(picked.path);
  final destPath = '${dir.path}/local_$stamp.$ext';
  await File(picked.path).copy(destPath);

  var isShort = true;
  VideoPlayerController? probe;
  try {
    probe = VideoPlayerController.file(File(destPath));
    await probe.initialize();
    final size = probe.value.size;
    if (size.width > 0 && size.height > 0) {
      isShort = size.height >= size.width;
    }
  } catch (_) {
    isShort = true;
  } finally {
    await probe?.dispose();
  }

  final rawName = picked.name.trim();
  final cleanName = rawName.isEmpty
      ? fallbackTitle
      : rawName.replaceAll(RegExp(r'\.[^.]+$'), '').replaceAll('_', ' ').trim();

  return ImportedLocalVideo(
    id: stamp,
    mediaKey: 'local_$stamp',
    localPath: destPath,
    suggestedTitle: cleanName.isEmpty ? fallbackTitle : cleanName,
    isShort: isShort,
  );
}

/// Deletes a previously imported local video file if it exists.
Future<void> deleteLocalVideoFile(String? localPath) async {
  if (localPath == null || localPath.isEmpty) return;
  try {
    final f = File(localPath);
    if (await f.exists()) await f.delete();
  } catch (_) {}
}

String _extensionOf(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0 || dot == path.length - 1) return 'mp4';
  final ext = path.substring(dot + 1).toLowerCase();
  if (ext.length > 5 || !RegExp(r'^[a-z0-9]+$').hasMatch(ext)) return 'mp4';
  return ext;
}
