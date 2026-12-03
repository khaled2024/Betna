import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_keys.dart';
import 'pollinations_image.dart';

const cloudflareFluxModel = '@cf/black-forest-labs/flux-1-schnell';

final _arabic = RegExp(r'[\u0600-\u06FF]');

/// Draws one magazine page. Cloudflare Flux first.
/// When that daily neuron cap is gone, Pollinations draws the rest.
/// [scene] must be English-only so the models do not paint broken Arabic letters.
/// Gemini stays on Egyptian voice only.
Future<Uint8List> generateCartoonImage({
  required String scene,
  required String cloudflareAccountId,
  required String cloudflareToken,
  String? titleHint,
  http.Client? client,
}) async {
  if (cloudflareAccountId.trim().isEmpty || cloudflareToken.trim().isEmpty) {
    throw const ApiException(
      'محتاجة Cloudflare Account ID و API Token عشان صور المجلة',
      missingKey: true,
    );
  }

  var cleanScene = scene
      .replaceAll(_arabic, ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (cleanScene.isEmpty) {
    throw const ApiException('وصف المشهد فاضي، جربي تاني');
  }

  final prompt = StringBuffer()
    ..writeln(cleanScene)
    ..writeln(
      'Style: soft pastel children\'s cartoon magazine illustration, cozy bedtime picture book, '
      'rounded friendly characters, warm lighting, expressive storytelling pose, full-bleed art.',
    )
    ..writeln(
      'Hard rules: absolutely no text, no letters, no Arabic, no English words, no signs, '
      'no captions, no watermark, no logo, no UI, no book pages with writing. '
      'Show only the characters and action of this story moment.',
    );
  if (titleHint != null && titleHint.trim().isNotEmpty) {
    final cleanTitle = titleHint
        .replaceAll(_arabic, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleanTitle.isNotEmpty) {
      prompt.writeln('Story theme keywords: $cleanTitle.');
    }
  }

  final text = prompt.toString();
  try {
    return await generateCloudflareImage(
      accountId: cloudflareAccountId,
      apiToken: cloudflareToken,
      prompt: text,
      steps: 4,
      client: client,
    );
  } on ApiException catch (e) {
    if (!e.rateLimited) rethrow;
    debugPrint('Cloudflare image quota hit, falling back to Pollinations');
    return generatePollinationsImage(prompt: text, client: client);
  }
}

/// Free daily quota is 10,000 neurons. At 4 steps that is about 57 Flux images.
Future<Uint8List> generateCloudflareImage({
  required String accountId,
  required String apiToken,
  required String prompt,
  int steps = 4,
  http.Client? client,
}) async {
  final account = accountId.trim();
  final token = apiToken.trim();
  if (account.isEmpty || token.isEmpty) {
    throw const ApiException(
      'محتاجة Cloudflare Account ID و API Token',
      missingKey: true,
    );
  }

  final uri = Uri.parse(
    'https://api.cloudflare.com/client/v4/accounts/$account/ai/run/$cloudflareFluxModel',
  );

  final httpClient = client ?? http.Client();
  try {
    late http.Response res;
    try {
      res = await httpClient
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'prompt': prompt.trim(),
              'steps': steps.clamp(1, 8),
            }),
          )
          .timeout(const Duration(seconds: 90));
    } on TimeoutException {
      throw const ApiException('رسم الصورة من Cloudflare اتأخر، جربي تاني');
    } catch (e) {
      debugPrint('Cloudflare image network error: $e');
      throw const ApiException('مفيش نت أو النت ضعيف، جربي تاني');
    }

    final type = res.headers['content-type'] ?? '';
    if (res.statusCode == 200) {
      if (type.contains('image') && res.bodyBytes.length > 800) {
        debugPrint('Cloudflare image binary ok: ${res.bodyBytes.length} bytes');
        return res.bodyBytes;
      }
      try {
        final body =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final image = body['result'] is Map
            ? (body['result'] as Map)['image'] as String?
            : null;
        if (image != null && image.isNotEmpty) {
          final bytes = base64Decode(image);
          if (bytes.length < 800) throw const ApiException('الصورة رجعت فاضية');
          debugPrint('Cloudflare image ok: ${bytes.length} bytes');
          return bytes;
        }
      } catch (e) {
        if (e is ApiException) rethrow;
      }
      throw const ApiException('Cloudflare مرجعش صورة، جربي تاني');
    }

    Map<String, dynamic> body = const {};
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {}
    final errors = body['errors'] as List? ?? const [];
    final message = errors.isNotEmpty ? '${errors.first}' : '';
    debugPrint('Cloudflare image fail ${res.statusCode}: $message');

    if (res.statusCode == 401 || res.statusCode == 403) {
      throw const ApiException(
        'مفتاح Cloudflare مش صحيح أو من غير صلاحية Workers AI',
        missingKey: true,
      );
    }
    if (res.statusCode == 429) {
      throw const ApiException(
        'حد Cloudflare اليومي خلص، استني لحد بكرة',
        rateLimited: true,
      );
    }
    throw ApiException('مقدرناش نرسم من Cloudflare (${res.statusCode})');
  } finally {
    if (client == null) httpClient.close();
  }
}
