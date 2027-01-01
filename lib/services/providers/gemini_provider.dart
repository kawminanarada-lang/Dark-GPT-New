import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/error_sanitizer.dart';
import '../../core/provider.dart';

/// Google Gemini adapter (`generateContent` shape).
/// The API key travels in the `x-goog-api-key` header — never in the URL,
/// so it can never end up in logged URLs.
class GeminiProvider extends AiProvider {
  @override
  final String id = 'gemini';
  @override
  final String displayName = 'Google Gemini';
  @override
  final String model;
  final Future<String?> Function() keyProvider;
  final http.Client? _client;

  GeminiProvider({required this.model, required this.keyProvider, http.Client? client})
      : _client = client;

  static const _base = 'https://generativelanguage.googleapis.com/v1beta';

  Future<Map<String, String>> _headers() async {
    final key = await keyProvider();
    return {
      'Content-Type': 'application/json',
      if (key != null && key.isNotEmpty) 'x-goog-api-key': key,
    };
  }

  Future<http.Response> _withClient(
      Future<http.Response> Function(http.Client) body) async {
    if (_client != null) return body(_client);
    final c = http.Client();
    try {
      return await body(c);
    } finally {
      c.close();
    }
  }

  ProviderException _httpError(http.Response res) {
    String snippet = res.body;
    try {
      snippet = (jsonDecode(res.body) as Map)['error']?.toString() ?? res.body;
    } catch (_) {/* keep raw */}
    return ProviderException(
        'HTTP ${res.statusCode} from $displayName: ${sanitizeErrorText(snippet, maxLen: 180)}');
  }

  @override
  Future<String> ask(AskInput input) async {
    try {
      final contents = <Map<String, dynamic>>[];
      for (final h in input.history) {
        final role = (h['role'] ?? 'user') == 'assistant' ? 'model' : 'user';
        contents.add({
          'role': role,
          'parts': [
            {'text': h['content'] ?? ''}
          ]
        });
      }
      contents.add({
        'role': 'user',
        'parts': [
          {'text': input.userPrompt}
        ]
      });
      final url = Uri.parse('$_base/models/$model:generateContent');
      final body = <String, dynamic>{
        'contents': contents,
        'generationConfig': {'temperature': 0.7},
      };
      if (input.systemPrompt.isNotEmpty) {
        body['systemInstruction'] = {
          'parts': [
            {'text': input.systemPrompt}
          ]
        };
      }
      final headers = await _headers();
      final res = await _withClient((c) => c
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 60)));
      if (res.statusCode < 200 || res.statusCode >= 300) throw _httpError(res);
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        throw ProviderException('Gemini returned no candidates');
      }
      final parts = (candidates.first['content']?['parts'] as List?) ?? [];
      final text = parts
          .whereType<Map>()
          .map((p) => p['text']?.toString() ?? '')
          .join()
          .trim();
      if (text.isEmpty) throw ProviderException('Gemini returned empty text');
      return text;
    } on ProviderException {
      rethrow;
    } catch (e) {
      throw ProviderException(sanitizeErrorText(e));
    }
  }

  @override
  Future<ProviderTestResult> testConnection() async {
    try {
      final models = await listModels();
      return ProviderTestResult(
          ok: true, message: 'Connected to Gemini (${models.length} models visible).');
    } catch (e) {
      return ProviderTestResult(ok: false, message: sanitizeErrorText(e));
    }
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final headers = await _headers();
      final res = await _withClient(
          (c) => c.get(Uri.parse('$_base/models'), headers: headers)
              .timeout(const Duration(seconds: 30)));
      if (res.statusCode < 200 || res.statusCode >= 300) throw _httpError(res);
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final models = decoded['models'] as List? ?? [];
      final names = models
          .map((e) => (e as Map)['name']?.toString() ?? '')
          .map((n) => n.startsWith('models/') ? n.substring(7) : n)
          .where((n) => n.isNotEmpty)
          .toList();
      return names.isEmpty ? [model] : names;
    } on ProviderException {
      rethrow;
    } catch (e) {
      throw ProviderException(sanitizeErrorText(e));
    }
  }
}
