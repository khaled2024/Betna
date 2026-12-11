import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Resolved source image + downscaled RGB plate used for region detection.
class ColoringPlate {
  ColoringPlate({required this.width, required this.height, required this.rgb, required this.lineArt});

  final int width;
  final int height;
  final Uint8List rgb; // 3 bytes per pixel
  final bool lineArt;
}

/// One undoable change to the paint buffer.
class PaintUndo {
  const PaintUndo(this.indexes, this.before);
  final List<int> indexes;
  final List<int> before;
}

Future<ui.Image> resolveImage(ImageProvider provider) {
  final completer = Completer<ui.Image>();
  final stream = provider.resolve(const ImageConfiguration());
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.complete(info.image);
    },
    onError: (error, stackTrace) {
      stream.removeListener(listener);
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    },
  );
  stream.addListener(listener);
  return completer.future;
}

Future<ui.Image> rgbaImage(Uint8List bytes, int width, int height) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(bytes, width, height, ui.PixelFormat.rgba8888, completer.complete);
  return completer.future;
}

Future<ColoringPlate> samplePlate(ui.Image image, {required bool lineArt}) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (data == null) throw StateError('empty image');
  final src = data.buffer.asUint8List();
  final srcW = image.width;
  final srcH = image.height;
  final dstW = lineArt ? 560 : 400;
  final dstH = (srcH * dstW / srcW).round().clamp(1, 4000);
  final rgb = await Isolate.run(
    () => _downsampleRgbaToRgb(src, srcW, srcH, dstW, dstH, lineArt),
  );
  return ColoringPlate(width: dstW, height: dstH, rgb: rgb, lineArt: lineArt);
}

Uint8List _downsampleRgbaToRgb(
  Uint8List src,
  int srcW,
  int srcH,
  int dstW,
  int dstH,
  bool lineArt,
) {
  final count = dstW * dstH;
  final rgb = Uint8List(count * 3);
  final stride = srcW * 4;
  for (var y = 0; y < dstH; y++) {
    final sy = (y * srcH / dstH).floor().clamp(0, srcH - 1);
    for (var x = 0; x < dstW; x++) {
      final sx = (x * srcW / dstW).floor().clamp(0, srcW - 1);
      final from = sy * stride + sx * 4;
      final to = (y * dstW + x) * 3;
      rgb[to] = src[from];
      rgb[to + 1] = src[from + 1];
      rgb[to + 2] = src[from + 2];
    }
  }
  if (!lineArt) _boxBlur(rgb, dstW, dstH);
  return rgb;
}

void _boxBlur(Uint8List rgb, int width, int height) {
  final copy = Uint8List.fromList(rgb);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      var r = 0, g = 0, b = 0, n = 0;
      for (var dy = -1; dy <= 1; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= height) continue;
        for (var dx = -1; dx <= 1; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= width) continue;
          final o = (yy * width + xx) * 3;
          r += copy[o];
          g += copy[o + 1];
          b += copy[o + 2];
          n++;
        }
      }
      final to = (y * width + x) * 3;
      rgb[to] = r ~/ n;
      rgb[to + 1] = g ~/ n;
      rgb[to + 2] = b ~/ n;
    }
  }
}

/// Flood fill. Mutates [paint]; returns undo info.
PaintUndo flood(ColoringPlate plate, Int32List paint, int start, int target) {
  final width = plate.width;
  final height = plate.height;
  final rgb = plate.rgb;
  final lineArt = plate.lineArt;
  bool ink(int index) {
    if (!lineArt) return false;
    final pixel = index * 3;
    return rgb[pixel] < 120 && rgb[pixel + 1] < 120 && rgb[pixel + 2] < 120;
  }

  if (lineArt && ink(start)) {
    final x0 = start % width;
    final y0 = start ~/ width;
    var found = -1;
    var best = 999;
    for (var dy = -8; dy <= 8; dy++) {
      for (var dx = -8; dx <= 8; dx++) {
        final x = x0 + dx;
        final y = y0 + dy;
        if (x < 0 || y < 0 || x >= width || y >= height) continue;
        final index = y * width + x;
        if (ink(index)) continue;
        final distance = dx.abs() + dy.abs();
        if (distance < best) {
          best = distance;
          found = index;
        }
      }
    }
    if (found < 0) return const PaintUndo([], []);
    start = found;
  }

  final seen = Uint8List(width * height);
  final queue = Int32List(width * height);
  var head = 0;
  var tail = 0;
  queue[tail++] = start;
  seen[start] = 1;
  final indexes = <int>[];
  final before = <int>[];
  while (head < tail) {
    final i = queue[head++];
    if (paint[i] != target) {
      indexes.add(i);
      before.add(paint[i]);
      paint[i] = target;
    }
    final x = i % width;
    final y = i ~/ width;
    final origin = i * 3;
    void consider(int j) {
      if (seen[j] != 0 || ink(j)) return;
      if (!lineArt) {
        final pixel = j * 3;
        var diff = (rgb[origin] - rgb[pixel]).abs();
        final green = (rgb[origin + 1] - rgb[pixel + 1]).abs();
        if (green > diff) diff = green;
        final blue = (rgb[origin + 2] - rgb[pixel + 2]).abs();
        if (blue > diff) diff = blue;
        if (diff > 11) return;
      }
      seen[j] = 1;
      queue[tail++] = j;
    }

    if (x > 0) consider(i - 1);
    if (x + 1 < width) consider(i + 1);
    if (y > 0) consider(i - width);
    if (y + 1 < height) consider(i + width);
  }
  return PaintUndo(indexes, before);
}

/// Auto-color on a background isolate so the UI stays 60/120fps.
Future<Int32List> autoColorPlateAsync(ColoringPlate plate, List<int> colors) {
  return Isolate.run(() => autoColorPlate(plate, colors));
}

/// Auto-color: detect every region on the plate and fill with [colors] round-robin.
/// Reuses a single BFS queue and visited buffer to avoid allocating per region.
Int32List autoColorPlate(ColoringPlate plate, List<int> colors) {
  final n = plate.width * plate.height;
  final out = Int32List(n);
  if (colors.isEmpty) return out;
  final width = plate.width;
  final height = plate.height;
  final rgb = plate.rgb;
  final lineArt = plate.lineArt;
  final done = Uint8List(n);
  final queue = Int32List(n);

  bool ink(int index) {
    if (!lineArt) return false;
    final pixel = index * 3;
    return rgb[pixel] < 120 && rgb[pixel + 1] < 120 && rgb[pixel + 2] < 120;
  }

  var colorIndex = 0;
  for (var start = 0; start < n; start++) {
    if (done[start] != 0 || ink(start)) continue;

    final color = colors[colorIndex % colors.length];
    colorIndex++;

    var head = 0;
    var tail = 0;
    queue[tail++] = start;
    done[start] = 1;
    while (head < tail) {
      final i = queue[head++];
      out[i] = color;
      final x = i % width;
      final y = i ~/ width;
      final origin = i * 3;
      void consider(int j) {
        if (done[j] != 0 || ink(j)) return;
        if (!lineArt) {
          final pixel = j * 3;
          var diff = (rgb[origin] - rgb[pixel]).abs();
          final green = (rgb[origin + 1] - rgb[pixel + 1]).abs();
          if (green > diff) diff = green;
          final blue = (rgb[origin + 2] - rgb[pixel + 2]).abs();
          if (blue > diff) diff = blue;
          if (diff > 11) return;
        }
        done[j] = 1;
        queue[tail++] = j;
      }

      if (x > 0) consider(i - 1);
      if (x + 1 < width) consider(i + 1);
      if (y > 0) consider(i - width);
      if (y + 1 < height) consider(i + width);
    }
  }
  return out;
}

Rect contain(Size space, double aspect) {
  var width = space.width;
  var height = width / aspect;
  if (height > space.height) {
    height = space.height;
    width = height * aspect;
  }
  return Rect.fromLTWH(0, 0, width, height);
}
