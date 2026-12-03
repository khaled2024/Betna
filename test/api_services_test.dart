import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_helper/core/api/api_keys.dart';
import 'package:home_helper/core/api/groq.dart';
import 'package:home_helper/core/youtube/youtube_search.dart';
import 'package:home_helper/features/meals/logic/meal_ai.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  group('searchYoutube', () {
    test('parses results and sends safe search params', () async {
      late Uri sent;
      final client = MockClient((req) async {
        sent = req.url;
        return _json({
          'nextPageToken': 'NEXT',
          'items': [
            {
              'id': {'videoId': 'abcdefghijk'},
              'snippet': {
                'title': 'Tom &amp; Jerry&#39;s',
                'channelTitle': 'Kids',
                'thumbnails': {
                  'high': {'url': 'https://img/x.jpg'},
                },
              },
            },
            {'id': {'channelId': 'skip-me'}, 'snippet': {}},
          ],
        });
      });

      final page = await searchYoutube(apiKey: 'K', query: 'كرتون', shorts: true, client: client);

      expect(sent.queryParameters['safeSearch'], 'strict');
      expect(sent.queryParameters['videoDuration'], 'short');
      expect(sent.queryParameters['q'], 'كرتون #shorts');
      expect(page.nextPageToken, 'NEXT');
      expect(page.results, hasLength(1));
      expect(page.results.single.title, "Tom & Jerry's");
      expect(page.results.single.thumbnailUrl, 'https://img/x.jpg');
    });

    test('maps quota errors to a friendly message', () async {
      final client = MockClient((_) async => _json({
            'error': {
              'code': 403,
              'errors': [
                {'reason': 'quotaExceeded'},
              ],
            },
          }, 403));

      expect(
        () => searchYoutube(apiKey: 'K', query: 'x', client: client),
        throwsA(isA<ApiException>().having((e) => e.missingKey, 'missingKey', false)),
      );
    });

    test('asks for a key when none is set', () {
      expect(
        () => searchYoutube(apiKey: '', query: 'x'),
        throwsA(isA<ApiException>().having((e) => e.missingKey, 'missingKey', true)),
      );
    });
  });

  group('suggestMeals', () {
    Map<String, dynamic> reply(Object content) => {
          'choices': [
            {
              'message': {'role': 'assistant', 'content': jsonEncode(content)},
            },
          ],
        };

    test('parses JSON and skips meals already saved', () async {
      late Map<String, dynamic> body;
      final client = MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(req.headers['Authorization'], 'Bearer G');
        return _json(reply({
          'meals': [
            {'name': 'محشي', 'emoji': '🫑', 'description': 'd', 'ingredients': ['رز'], 'minutes': 90},
            {
              'name': 'كفتة داوود باشا',
              'emoji': '🧆',
              'description': 'كفتة في صلصة',
              'ingredients': ['لحمة مفرومة', ' ', 'طماطم'],
              'minutes': 45,
            },
          ],
        }));
      });

      final result = await suggestMeals(apiKey: 'G', existing: ['محشي'], hint: 'لحمة', client: client);

      final prompt = body['messages'][1]['content'] as String;
      expect(prompt, contains('محشي'));
      expect(prompt, contains('لحمة'));
      expect(body['model'], groqModels.first);
      expect(body['response_format'], {'type': 'json_object'});
      expect(result, hasLength(1));
      expect(result.single.name, 'كفتة داوود باشا');
      expect(result.single.ingredients, ['لحمة مفرومة', 'طماطم']);
      expect(result.single.minutes, 45);
    });

    test('flags a bad key', () async {
      final client = MockClient((_) async => _json({
            'error': {'message': 'Invalid API Key', 'type': 'invalid_request_error', 'code': 'invalid_api_key'},
          }, 401));

      expect(
        () => suggestMeals(apiKey: 'bad', existing: const [], client: client),
        throwsA(isA<ApiException>().having((e) => e.missingKey, 'missingKey', true)),
      );
    });

    test('shows the real reason for other 400 errors', () async {
      final client = MockClient((_) async => _json({
            'error': {'message': 'context too long', 'type': 'invalid_request_error'},
          }, 400));

      expect(
        () => suggestMeals(apiKey: 'ok', existing: const [], client: client),
        throwsA(isA<ApiException>().having((e) => e.missingKey, 'missingKey', false)),
      );
    });

    test('falls back to the next model on 404', () async {
      final models = <String>[];
      final client = MockClient((req) async {
        models.add((jsonDecode(req.body) as Map)['model'] as String);
        if (models.length == 1) return _json({'error': {'message': 'model not found'}}, 404);
        return _json(reply({
          'meals': [
            {'name': 'كشري', 'emoji': '🍝', 'description': '', 'ingredients': ['عدس'], 'minutes': 30},
          ],
        }));
      });

      final result = await suggestMeals(apiKey: 'ok', existing: const [], client: client);
      expect(result.single.name, 'كشري');
      expect(models, groqModels);
    });
  });
}
