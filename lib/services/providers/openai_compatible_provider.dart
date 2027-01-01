import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/error_sanitizer.dart';
import '../../core/provider.dart';

/// Shared adapter for every OpenAI-compatible `/chat/completions` API:
/// Groq, OpenAI, Mistral, OpenRouter and local Ollama.
class OpenAiCompatibleProvider extends AiProvider {
  @override
  final String id;
  @override
  final String displayName;
  @override
  final String model;
  final String baseUrl;
  final Future<String?> Function() keyProvider;
  final http.Client? _client;

  OpenAiCompatibleProvider({
    required this.id,
    required this.displayName,
    required this.model,
    required this.baseUrl,
    required this.keyProvider,
    http.Client? client,
  }) : _client = client;

  String get _root {
    var b = baseUrl.trim();
    while (b.endsWith('/')) {
      b = b.substring(0, b.length - 1);
    }
    if (b.endsWith('/chat/completions')) {
      b = b.substring(0, b.length - '/chat/completions'.length);
    }
    return b;
  }

  String get _chatUrl => '$_root/chat/completions';
  String get _modelsUrl => '$_root/models';

  Future<Map<String, String>> _headers() async {
    final h = {'Content-Type': 'application/json'};
    final key = await keyProvider();
    if (key != null && key.isNotEmpty) h['Authorization'] = 'Bearer $key';
    return h;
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
    String snippet = '';
    try {
      final decoded = jsonDecode(res.body);
      snippet = decoded.toString();
    } catch (_) {
      snippet = res.body;
    }
    return ProviderException(
        'HTTP ${res.statusCode} from $displayName: ${sanitizeErrorText(snippet, maxLen: 180)}');
  }

  @override
  Future<String> ask(AskInput input) async {
    try {
      final messages = <Map<String, dynamic>>[];
      if (input.systemPrompt.isNotEmpty) {
        messages.add({'role': 'system', 'content': input.systemPrompt});
      }
      for (final h in input.history) {
        messages.add({'role': h['role'] ?? 'user', 'content': h['content'] ?? ''});
      }
      messages.add({'role': 'user', 'content': input.userPrompt});
      final headers = await _headers();
      final res = await _withClient((c) => c
          .post(Uri.parse(_chatUrl),
              headers: headers,
              body: jsonEncode({
                'model': model,
                'messages': messages,
                'temperature': 0.7,
              }))
          .timeout(const Duration(seconds: 60)));
      if (res.statusCode < 200 || res.statusCode >= 300) throw _httpError(res);
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final choices = decoded['choices'] as List?;
      if (choices == null || choices.isEmpty) {
        throw ProviderException('$displayName returned no choices');
      }
      final message = choices.first['message'] as Map<String, dynamic>?;
      final content = message?['content'];
      if (content is String) return content;
      if (content is List) {
        return content
            .whereType<Map>()
            .map((p) => p['text']?.toString() ?? '')
            .join()
            .trim();
      }
      // Some providers (Ollama variants) put text at top level.
      final fallback = decoded['message']?['content'] ?? decoded['response'];
      if (fallback is String) return fallback;
      throw ProviderException('$displayName returned an unreadable answer');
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
          ok: true,
          message: 'Connected to $displayName (${models.length} models visible).');
    } catch (e) {
      return ProviderTestResult(ok: false, message: sanitizeErrorText(e));
    }
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final headers = await _headers();
      final res = await _withClient(
          (c) => c.get(Uri.parse(_modelsUrl), headers: headers)
              .timeout(const Duration(seconds: 30)));
      if (res.statusCode < 200 || res.statusCode >= 300) throw _httpError(res);
      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final data = decoded['data'] as List? ?? decoded['models'] as List?;
      if (data == null) return [model];
      final ids = data
          .map((e) => e is Map ? (e['id'] ?? e['name'])?.toString() : e.toString())
          .whereType<String>()
          .toList();
      return ids.isEmpty ? [model] : ids;
    } on ProviderException {
      rethrow;
    } catch (e) {
      throw ProviderException(sanitizeErrorText(e));
    }
  }
}
