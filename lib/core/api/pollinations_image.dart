import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_keys.dart';

/// Free backup painter. Its own limit, separate from Cloudflare neurons.
/// Classic route: one image about every 45 seconds, model is Sana, max 768px.
const pollinationsImageModel = 'sana';

Future<Uint8List> generatePollinationsImage({
  required String prompt,
  http.Client? client,
}) async {
  final clipped = prompt.trim();
  final text = clipped.length > 900 ? clipped.substring(0, 900) : clipped;
  final uri =
      Uri.parse(
        'https://image.pollinations.ai/prompt/${Uri.encodeComponent(text)}',
      ).replace(
        queryParameters: {
          'width': '576',
          'height': '768',
          'safe': 'true',
          'nologo': 'true',
        },
      );

  final httpClient = client ?? http.Client();
  try {
    for (var attempt = 0; attempt < 3; attempt++) {
      late http.Response res;
      try {
        res = await httpClient
            .get(uri, headers: const {'Accept': 'image/jpeg'})
            .timeout(const Duration(seconds: 70));
      } on TimeoutException {
        throw const ApiException('رسم الصورة الاحتياطي اتأخر، جربي تاني');
      } catch (e) {
        if (e is ApiException) rethrow;
        debugPrint('Pollinations image network error: $e');
        throw const ApiException('مفيش نت أو النت ضعيف، جربي تاني');
      }

      final type = res.headers['content-type'] ?? '';
      final bytes = res.bodyBytes;
      final looksLikeImage =
          bytes.length > 800 &&
          (type.contains('image') ||
              (bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8));
      if (res.statusCode == 200 && looksLikeImage) {
        debugPrint(
          'Pollinations image ok ($pollinationsImageModel): ${bytes.length} bytes',
        );
        return bytes;
      }

      final retryAfter = int.tryParse(res.headers['retry-after'] ?? '') ?? 46;
      final wait = retryAfter.clamp(8, 50);
      final canRetry =
          attempt < 2 && (res.statusCode == 402 || res.statusCode == 429);
      debugPrint(
        'Pollinations image fail ${res.statusCode}, retry=$canRetry in ${wait}s',
      );
      if (!canRetry) {
        throw const ApiException(
          'حد Cloudflare خلص، والرسم الاحتياطي مش متاح دلوقتي، جربي بعد شوية',
          rateLimited: true,
        );
      }
      await Future<void>.delayed(Duration(seconds: wait));
    }
    throw const ApiException(
      'حد Cloudflare خلص، والرسم الاحتياطي مش متاح دلوقتي، جربي بعد شوية',
      rateLimited: true,
    );
  } finally {
    if (client == null) httpClient.close();
  }
}
