import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';

/// Picks a photo and returns a JPEG base64 string small enough for Groq vision.
Future<String?> pickJpegBase64({
  ImageSource source = ImageSource.camera,
}) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1280,
    imageQuality: 72,
  );
  if (file == null) return null;
  return base64Encode(await File(file.path).readAsBytes());
}
