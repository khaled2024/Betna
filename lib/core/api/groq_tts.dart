import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'api_keys.dart';
import 'groq.dart';

const groqArabicTtsModel = 'canopylabs/orpheus-arabic-saudi';

/// Soft female voices for bedtime stories.
const bedtimeVoices = ['noura', 'aisha', 'lulwa'];

/// Orpheus accepts at most 200 characters per request.
const _maxChars = 180;

bool isValidWav(Uint8List bytes) {
  if (bytes.length < 12) return false;
  return bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x41 &&
      bytes[10] == 0x56 &&
      bytes[11] == 0x45;
}

/// Accepts RIFF WAV, or wraps raw 16-bit mono PCM (24 kHz) as WAV.
Uint8List ensureWav(Uint8List bytes, {int sampleRate = 24000}) {
  if (isValidWav(bytes)) return bytes;
  final dataSize = bytes.length;
  final fileSize = 36 + dataSize;
  final out = BytesBuilder(copy: false);
  void writeString(String s) => out.add(s.codeUnits);
  void writeInt32(int v) =>
      out.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);
  void writeInt16(int v) => out.add([v & 0xff, (v >> 8) & 0xff]);
  writeString('RIFF');
  writeInt32(fileSize);
  writeString('WAVE');
  writeString('fmt ');
  writeInt32(16);
  writeInt16(1);
  writeInt16(1);
  writeInt32(sampleRate);
  writeInt32(sampleRate * 2);
  writeInt16(2);
  writeInt16(16);
  writeString('data');
  writeInt32(dataSize);
  out.add(bytes);
  return out.toBytes();
}

/// Turns Arabic text into WAV files under a cache folder, one chunk per file.
Future<List<File>> synthesizeArabicSpeech({
  required String apiKey,
  required String text,
  required String cacheKey,
  String voice = 'noura',
  void Function(int done, int total)? onProgress,
  http.Client? client,
}) async {
  if (apiKey.trim().isEmpty) throw missingGroqKey;
  final chunks = splitForTts(text);
  if (chunks.isEmpty) return const [];

  final dir = Directory(
    '${(await getApplicationDocumentsDirectory()).path}/tts/$cacheKey/$voice',
  );
  if (!dir.existsSync()) await dir.create(recursive: true);

  // Drop stale partial caches that no longer match this text length.
  final marker = File('${dir.path}/.chunks');
  final expected = '${chunks.length}:${chunks.map((c) => c.length).join(',')}';
  if (marker.existsSync() && await marker.readAsString() != expected) {
    for (final f in dir.listSync()) {
      if (f is File) await f.delete();
    }
  }

  final files = <File>[];
  final httpClient = client ?? http.Client();
  try {
    for (var i = 0; i < chunks.length; i++) {
      onProgress?.call(i, chunks.length);
      final file = File('${dir.path}/${i.toString().padLeft(3, '0')}.wav');
      var reuse = false;
      if (file.existsSync()) {
        reuse = file.lengthSync() > 500;
        if (!reuse) await file.delete();
      }
      if (!reuse) {
        final bytes = ensureWav(
          await _speechBytes(
            apiKey: apiKey.trim(),
            text: chunks[i],
            voice: voice,
            client: httpClient,
          ),
        );
        if (bytes.length < 500) {
          throw const ApiException('Groq رجّع ملف صوت مش سليم');
        }
        await file.writeAsBytes(bytes, flush: true);
        // Orpheus free-tier is tight; a tiny pause avoids bursting RPM.
        if (i < chunks.length - 1) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
        }
      }
      files.add(file);
      onProgress?.call(i + 1, chunks.length);
    }
    await marker.writeAsString(expected);
  } finally {
    if (client == null) httpClient.close();
  }
  return files;
}

Future<void> clearSpeechCache(String cacheKey) async {
  final docs = (await getApplicationDocumentsDirectory()).path;
  for (final folder in ['tts', 'tts_eg']) {
    final root = Directory('$docs/$folder/$cacheKey');
    if (root.existsSync()) await root.delete(recursive: true);
  }
}

Future<Uint8List> _speechBytes({
  required String apiKey,
  required String text,
  required String voice,
  required http.Client client,
}) async {
  late http.Response res;
  try {
    res = await client
        .post(
          Uri.https('api.groq.com', '/openai/v1/audio/speech'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': groqArabicTtsModel,
            'voice': voice,
            'input': text,
            'response_format': 'wav',
          }),
        )
        .timeout(const Duration(seconds: 60));
  } on TimeoutException {
    throw const ApiException('الصوت اتأخر، جربي تاني');
  } catch (e) {
    debugPrint('Orpheus network error: $e');
    throw const ApiException('مفيش نت أو النت ضعيف، جربي تاني');
  }

  if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
    debugPrint(
      'Orpheus ok: ${text.length} chars -> ${res.bodyBytes.length} bytes',
    );
    return res.bodyBytes;
  }

  Map<String, dynamic> body = const {};
  try {
    body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  } catch (_) {}
  final message = (body['error'] as Map?)?['message'] as String? ?? '';
  debugPrint('Orpheus fail ${res.statusCode}: $message');
  if (res.statusCode == 401) {
    throw const ApiException('مفتاح Groq مش صحيح', missingKey: true);
  }
  if (res.statusCode == 403) {
    throw const ApiException(
      'حساب Groq مش سامح بصوت Orpheus على الخطة دي. جربي من Console أو فعّلي Developer.',
      missingKey: true,
    );
  }
  if (res.statusCode == 404) {
    throw const ApiException('موديل الصوت مش متاح على المفتاح ده دلوقتي');
  }
  if (res.statusCode == 429) {
    throw const ApiException(
      'طلبات الصوت الواقعي خلصت دلوقتي، استني شوية وجربي تاني',
    );
  }
  throw ApiException(
    'مقدرناش نجهّز الصوت الواقعي (${res.statusCode})${message.isEmpty ? '' : '\n$message'}',
  );
}

/// Splits story text into Orpheus-sized chunks without cutting mid-word.
List<String> splitForTts(String text) {
  final cleaned = text
      .replaceAll('\u200f', '')
      .replaceAll('\u200e', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll('العبرة: ', 'والعبرة إن ')
      .trim();
  if (cleaned.isEmpty) return const [];
  if (cleaned.charactersLength <= _maxChars) return [cleaned];

  final pieces = <String>[];
  for (final paragraph in cleaned.split(RegExp(r'(?<=[.!?؟…،])\s+|\n+'))) {
    final p = paragraph.trim();
    if (p.isEmpty) continue;
    if (p.charactersLength <= _maxChars) {
      pieces.add(p);
      continue;
    }
    var start = 0;
    final runes = p.runes.toList();
    while (start < runes.length) {
      var end = (start + _maxChars).clamp(0, runes.length);
      if (end < runes.length) {
        // Prefer breaking on a space near the end.
        var space = -1;
        for (var i = end; i > start + 40; i--) {
          if (runes[i - 1] == 0x20) {
            space = i;
            break;
          }
        }
        if (space > 0) end = space;
      }
      pieces.add(String.fromCharCodes(runes.sublist(start, end)).trim());
      start = end;
      while (start < runes.length && runes[start] == 0x20) {
        start++;
      }
    }
  }

  final packed = <String>[];
  var buffer = '';
  for (final piece in pieces) {
    if (buffer.isEmpty) {
      buffer = piece;
    } else if ('$buffer $piece'.charactersLength <= _maxChars) {
      buffer = '$buffer $piece';
    } else {
      packed.add(buffer);
      buffer = piece;
    }
  }
  if (buffer.isNotEmpty) packed.add(buffer);
  return packed;
}

extension on String {
  /// Approximate spoken length; Orpheus counts Unicode characters, not UTF-16 units.
  int get charactersLength => runes.length;
}
