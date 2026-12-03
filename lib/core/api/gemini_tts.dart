import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'api_keys.dart';
import 'groq_tts.dart' show ensureWav, splitForTts;

const geminiTtsModel = 'gemini-3.8-flash-lite-tts';

/// Youthful soft voice that fits bedtime stories.
const egyptianStoryVoice = 'Leda';

/// Gemini can narrate longer than Orpheus; keep chunks readable and under timeouts.
const _geminiMaxChars = 1200;

/// Egyptian-Arabic bedtime narration via Gemini TTS.
Future<List<File>> synthesizeEgyptianSpeech({
  required String apiKey,
  required String text,
  required String cacheKey,
  String voice = egyptianStoryVoice,
  void Function(int done, int total)? onProgress,
  http.Client? client,
}) async {
  if (apiKey.trim().isEmpty) {
    throw const ApiException(
      'محتاجة تحطي مفتاح Gemini في الإعدادات عشان الصوت المصري',
      missingKey: true,
    );
  }

  // Reuse the same splitter, but with larger packs for Gemini.
  final chunks = _pack(
    splitForTts(text.replaceAll(RegExp(r'\s+'), ' ').trim()),
  );
  if (chunks.isEmpty) return const [];

  final dir = Directory(
    '${(await getApplicationDocumentsDirectory()).path}/tts_eg/$cacheKey/$voice',
  );
  if (!dir.existsSync()) await dir.create(recursive: true);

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
          throw const ApiException('Gemini رجّع ملف صوت مش سليم');
        }
        await file.writeAsBytes(bytes, flush: true);
        if (i < chunks.length - 1) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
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

List<String> _pack(List<String> pieces) {
  if (pieces.isEmpty) return const [];
  // splitForTts uses Orpheus size; re-pack up to Gemini's larger window.
  final packed = <String>[];
  var buffer = '';
  for (final piece in pieces) {
    if (buffer.isEmpty) {
      buffer = piece;
    } else if ('$buffer $piece'.runes.length <= _geminiMaxChars) {
      buffer = '$buffer $piece';
    } else {
      packed.add(buffer);
      buffer = piece;
    }
  }
  if (buffer.isNotEmpty) packed.add(buffer);
  return packed;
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
          Uri.https(
            'generativelanguage.googleapis.com',
            '/v1beta/models/$geminiTtsModel:generateContent',
            {'key': apiKey},
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {
                    'text': text,
                    'speechMetadata': {
                      'style': 'عربية فصحى مبسّطة دافية مع لمسة عامية خفيفة، بصوت ماما تحكي حدوتة قبل النوم لطفلة، هادئة وواضحة من غير صراخ',
                    },
                  },
                ],
              },
            ],
            'generationConfig': {
              'responseModalities': ['AUDIO'],
              'speechConfig': {
                'languageCode': 'ar-EG',
                'voiceConfig': {
                  'prebuiltVoiceConfig': {'voiceName': voice},
                },
              },
            },
          }),
        )
        .timeout(const Duration(seconds: 90));
  } on TimeoutException {
    throw const ApiException('الصوت المصري اتأخر، جربي تاني');
  } catch (e) {
    debugPrint('Gemini TTS network error: $e');
    throw const ApiException('مفيش نت أو النت ضعيف، جربي تاني');
  }

  Map<String, dynamic> body = const {};
  try {
    body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  } catch (_) {}

  if (res.statusCode == 200) {
    final parts =
        (body['candidates'] as List?)?.firstOrNull?['content']?['parts']
            as List? ??
        const [];
    for (final part in parts) {
      final data =
          (part as Map?)?['inlineData']?['data'] as String? ??
          (part?['inline_data']?['data'] as String?);
      if (data != null && data.isNotEmpty) {
        final bytes = base64Decode(data);
        debugPrint(
          'Gemini TTS ok: ${text.length} chars -> ${bytes.length} bytes',
        );
        return bytes;
      }
    }
    throw const ApiException('Gemini مرجعش صوت، جربي تاني');
  }

  final message = (body['error'] as Map?)?['message'] as String? ?? '';
  debugPrint('Gemini TTS fail ${res.statusCode}: $message');
  if (res.statusCode == 400 && message.toLowerCase().contains('api key')) {
    throw const ApiException('مفتاح Gemini مش صحيح', missingKey: true);
  }
  if (res.statusCode == 401 || res.statusCode == 403) {
    throw const ApiException(
      'مفتاح Gemini مش مسموح له بصوت TTS، راجعيه في AI Studio',
      missingKey: true,
    );
  }
  if (res.statusCode == 429) {
    throw const ApiException('طلبات الصوت المصري خلصت دلوقتي، استني شوية');
  }
  throw ApiException(
    'مقدرناش نجهّز الصوت المصري (${res.statusCode})${message.isEmpty ? '' : '\n$message'}',
  );
}
