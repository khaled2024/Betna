import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_keys.dart';

/// Tried in order; the next one is used when a model is missing, rate limited or overloaded.
/// Each Groq model has its own free quota. The Llama models were shut down for free accounts in August 2026.
const groqModels = ['openai/gpt-oss-120b', 'qwen/qwen3.8-27b'];

/// The only Groq model that reads pictures.
const groqVisionModels = ['qwen/qwen3.8-27b'];

const missingGroqKey = ApiException(
  'محتاجة تحطي مفتاح Groq في الإعدادات الأول',
  missingKey: true,
);

/// A user message made of text and pictures, for [groqJson].
List<Map<String, Object>> groqImageContent(
  String text,
  List<String> jpegBase64,
) => [
  {'type': 'text', 'text': text},
  for (final image in jpegBase64)
    {
      'type': 'image_url',
      'image_url': {'url': 'data:image/jpeg;base64,$image'},
    },
];

/// Sends one chat request and returns the decoded JSON reply, trying [models] in order.
/// [user] is plain text or the content list from [groqImageContent]; [history]
/// holds earlier turns as `{'role', 'content'}` maps.
Future<Object?> groqJson({
  required String apiKey,
  required String system,
  required Object user,
  List<Map<String, Object>> history = const [],
  List<String> models = groqModels,
  double temperature = 1,
  int? maxTokens,
  Duration timeout = const Duration(seconds: 60),
  http.Client? client,
}) async {
  if (apiKey.trim().isEmpty) throw missingGroqKey;
  final wait = _cooldownUntil?.difference(DateTime.now());
  if (wait != null && !wait.isNegative && client == null)
    throw _rateLimited(wait);

  final httpClient = client ?? http.Client();
  late http.Response res;
  late Map<String, dynamic> body;
  (int, Map<String, dynamic>, http.Response)? firstRealError;
  try {
    for (final model in models) {
      try {
        res = await httpClient
            .post(
              Uri.https('api.groq.com', '/openai/v1/chat/completions'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer ${apiKey.trim()}',
              },
              body: jsonEncode({
                'model': model,
                'temperature': temperature,
                if (maxTokens != null) 'max_tokens': maxTokens,
                'response_format': {'type': 'json_object'},
                'messages': [
                  {'role': 'system', 'content': system},
                  ...history,
                  {'role': 'user', 'content': user},
                ],
              }),
            )
            .timeout(timeout);
      } on TimeoutException {
        throw const ApiException('الرد اتأخر، جربي تاني كمان شوية');
      } catch (_) {
        throw const ApiException('مفيش نت أو النت ضعيف، جربي تاني');
      }
      try {
        body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {
        body = const {};
      }
      if (res.statusCode == 200) break;
      if (res.statusCode != 404) firstRealError ??= (res.statusCode, body, res);
      final retryable =
          res.statusCode == 404 ||
          res.statusCode == 429 ||
          res.statusCode >= 500 ||
          _isBadJson(body);
      if (!retryable) break;
      if (res.statusCode >= 500)
        await Future<void>.delayed(const Duration(milliseconds: 600));
    }
  } finally {
    if (client == null) httpClient.close();
  }

  if (res.statusCode != 200) {
    final (code, details, response) =
        firstRealError ?? (res.statusCode, body, res);
    if (code == 429) _cooldownUntil = DateTime.now().add(_retryDelay(response));
    throw _errorFor(code, details, response);
  }

  final text =
      (body['choices'] as List?)?.firstOrNull?['message']?['content']
          as String? ??
      '';
  try {
    return jsonDecode(text);
  } catch (_) {
    throw const ApiException('الرد مكانش مفهوم، جربي تاني');
  }
}

bool _isBadJson(Map<String, dynamic> body) =>
    (body['error'] as Map?)?['code'] == 'json_validate_failed';

ApiException _errorFor(int code, Map<String, dynamic> body, http.Response res) {
  final error = body['error'] as Map? ?? const {};
  final message = error['message'] as String? ?? '';
  if (code == 401 || error['code'] == 'invalid_api_key') {
    return const ApiException(
      'مفتاح Groq مش صحيح، راجعيه في الإعدادات',
      missingKey: true,
    );
  }
  if (code == 403) {
    return const ApiException(
      'Groq رافض الطلب، ممكن تحتاجي VPN أو مفتاح جديد',
      missingKey: true,
    );
  }
  if (code == 413)
    return const ApiException('الصورة كبيرة قوي، جربي صورة أصغر');
  if (code == 429) return _rateLimited(_retryDelay(res));
  if (code >= 500)
    return ApiException('سيرفر Groq مشغول دلوقتي ($code)، جربي تاني بعد شوية');
  return ApiException(
    'حصلت مشكلة ($code)${message.isEmpty ? '' : '\n$message'}',
  );
}

/// After a 429 we stop calling Groq until the wait it asked for has passed.
DateTime? _cooldownUntil;

ApiException _rateLimited(Duration wait) {
  final seconds = wait.inSeconds.clamp(1, 3600);
  return ApiException(
    'الطلبات المجانية خلصت دلوقتي، جربي تاني بعد $seconds ثانية',
  );
}

Duration _retryDelay(http.Response res) {
  final seconds = double.tryParse(res.headers['retry-after'] ?? '');
  return seconds == null
      ? const Duration(seconds: 60)
      : Duration(seconds: seconds.ceil() + 1);
}
