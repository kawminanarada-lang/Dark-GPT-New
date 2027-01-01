import 'dart:convert';

import 'package:darkgpt/core/error_sanitizer.dart';
import 'package:darkgpt/core/provider.dart';
import 'package:darkgpt/services/providers/gemini_provider.dart';
import 'package:darkgpt/services/providers/openai_compatible_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('OpenAI-compatible adapter', () {
    test('parses chat/completions reply', () async {
      final client = MockClient((req) async {
        expect(req.url.toString(), contains('/chat/completions'));
        expect(req.headers['Authorization'], 'Bearer test-secret-key-123');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Hello from Groq'}
              }
            ]
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final p = OpenAiCompatibleProvider(
        id: 'groq',
        displayName: 'Groq',
        model: 'llama-3.3-70b-versatile',
        baseUrl: 'https://api.groq.com/openai/v1',
        keyProvider: () async => 'test-secret-key-123',
        client: client,
      );
      final out = await p.ask(const AskInput(userPrompt: 'hi'));
      expect(out, 'Hello from Groq');
    });

    test('listModels parses data[].id', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode({
              'data': [
                {'id': 'model-a'},
                {'id': 'model-b'}
              ]
            }),
            200,
            headers: {'content-type': 'application/json'},
          ));
      final p = OpenAiCompatibleProvider(
        id: 'openai',
        displayName: 'OpenAI',
        model: 'gpt-4o-mini',
        baseUrl: 'https://api.openai.com/v1',
        keyProvider: () async => 'k',
        client: client,
      );
      expect(await p.listModels(), ['model-a', 'model-b']);
    });

    test('HTTP errors are sanitized (no key/token leakage)', () async {
      final client = MockClient((req) async => http.Response(
            'unauthorized: Bearer super-secret-token-abcdef',
            401,
          ));
      final p = OpenAiCompatibleProvider(
        id: 'groq',
        displayName: 'Groq',
        model: 'm',
        baseUrl: 'https://api.groq.com/openai/v1',
        keyProvider: () async => 'super-secret-token-abcdef',
        client: client,
      );
      try {
        await p.ask(const AskInput(userPrompt: 'hi'));
        fail('should throw');
      } on ProviderException catch (e) {
        expect(e.toString(), isNot(contains('super-secret')));
        expect(e.toString(), contains('401'));
      }
    });
  });

  group('Gemini adapter', () {
    test('parses generateContent reply and uses header key (no key in URL)', () async {
      late Uri seenUrl;
      late Map<String, String> seenHeaders;
      final client = MockClient((req) async {
        seenUrl = req.url;
        seenHeaders = req.headers;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Gemini says hello'}
                  ]
                }
              }
            ]
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final p = GeminiProvider(
        model: 'gemini-2.0-flash',
        keyProvider: () async => 'gemini-secret-key',
        client: client,
      );
      final out = await p.ask(const AskInput(systemPrompt: 'sys', userPrompt: 'hi'));
      expect(out, 'Gemini says hello');
      expect(seenUrl.toString(), contains(':generateContent'));
      expect(seenUrl.toString(), isNot(contains('gemini-secret-key')));
      expect(seenHeaders['x-goog-api-key'], 'gemini-secret-key');
    });
  });

  group('error sanitizer', () {
    test('strips key-shaped tokens, auth headers, URL queries; truncates', () {
      final out = sanitizeErrorText(
          'failed Authorization: Bearer abcdefghijklmnop url=https://x.ai/v1?key=AIzaSy1234567890token and sk-1234567890abcdefgh ${'x' * 400}');
      expect(out, isNot(contains('AIza')));
      expect(out, isNot(contains('sk-1234')));
      expect(out, isNot(contains('abcdefghijklmnop')));
      expect(out.length, lessThanOrEqualTo(240));
    });
  });
}
