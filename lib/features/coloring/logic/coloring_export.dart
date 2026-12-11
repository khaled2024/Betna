import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/coloring_models.dart';

/// Render a coloring canvas to PNG bytes: base image + fill + free-hand strokes.
///
/// [base] is the original story art. [paint] is ARGB per pixel (0 = transparent)
/// of length width*height. Works offline; nothing is sent anywhere.
Future<Uint8List> renderColoringPng({
  required ui.Image base,
  required int width,
  required int height,
  required List<int> paint,
  List<ColoringStroke> strokes = const [],
  bool lineArt = false,
  bool whiteBackground = true,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = Size(width.toDouble(), height.toDouble());

  if (whiteBackground) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
  }

  canvas.drawImageRect(
    base,
    Rect.fromLTWH(0, 0, base.width.toDouble(), base.height.toDouble()),
    Offset.zero & size,
    Paint(),
  );

  // soften the source photo for the non-line-art case, matching the app
  if (!lineArt && whiteBackground) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0x55FFFFFF));
  }

  final overlay = await _paintOverlay(paint, width, height);
  if (overlay != null) {
    canvas.drawImageRect(
      overlay,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
    overlay.dispose();
  }

  _drawStrokes(canvas, strokes);

  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (data == null) throw StateError('could not encode PNG');
  return data.buffer.asUint8List();
}

/// Printable blank coloring sheet (original line art, no fills).
Future<Uint8List> renderBlankSheetPng({
  required ui.Image base,
  required int width,
  required int height,
  bool lineArt = true,
}) =>
    renderColoringPng(
      base: base,
      width: width,
      height: height,
      paint: List<int>.filled(width * height, 0),
      lineArt: lineArt,
    );

Future<ui.Image?> _paintOverlay(List<int> paint, int width, int height) async {
  final bytes = await Isolate.run(() => _buildPaintOverlayRgba(paint, width, height));
  if (bytes == null) return null;
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    bytes,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

Uint8List? _buildPaintOverlayRgba(List<int> paint, int width, int height) {
  var hasPaint = false;
  for (var i = 0; i < paint.length; i++) {
    if (paint[i] != 0) {
      hasPaint = true;
      break;
    }
  }
  if (!hasPaint) return null;
  final bytes = Uint8List(width * height * 4);
  for (var i = 0; i < paint.length; i++) {
    final argb = paint[i];
    if (argb == 0) continue;
    final o = i * 4;
    bytes[o] = (argb >> 16) & 0xFF;
    bytes[o + 1] = (argb >> 8) & 0xFF;
    bytes[o + 2] = argb & 0xFF;
    bytes[o + 3] = 214; // match on-screen translucent fill
  }
  return bytes;
}

void _drawStrokes(Canvas canvas, List<ColoringStroke> strokes) {
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (final s in strokes) {
    if (s.points.isEmpty) continue;
    paint
      ..color = Color(s.color)
      ..strokeWidth = s.width;
    final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
    for (final p in s.points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, paint);
    if (s.points.length == 1) {
      canvas.drawCircle(s.points.first, s.width / 2, paint..style = PaintingStyle.fill);
      paint.style = PaintingStyle.stroke;
    }
  }
}







/// Write PNG bytes to a file in [directory] (or temp dir) and return its path.
Future<String> writePngFile(Uint8List bytes, String fileName, {Directory? directory}) async {
  final dir = directory ?? await getTemporaryDirectory();
  if (!fileName.toLowerCase().endsWith('.png')) fileName = '$fileName.png';
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Save PNG to app documents (persists for the user), returns path.
Future<String> savePngToDocuments(Uint8List bytes, String fileName) async {
  final dir = await getApplicationDocumentsDirectory();
  final sub = Directory('${dir.path}/colorings');
  if (!sub.existsSync()) sub.createSync(recursive: true);
  return writePngFile(bytes, fileName, directory: sub);
}

/// Share a PNG file with other apps (family). Uses share_plus.
Future<void> sharePngFile(String path, {String? subject, Rect? sharePositionOrigin}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(path)],
      text: subject,
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
}
