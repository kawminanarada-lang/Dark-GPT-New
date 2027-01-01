/// Provider abstraction — the Brain and UI never know provider API shapes.

class AskInput {
  final String systemPrompt;
  final String userPrompt;
  final List<Map<String, String>> history; // {role, content}
  const AskInput({
    this.systemPrompt = '',
    required this.userPrompt,
    this.history = const [],
  });
}

class ProviderTestResult {
  final bool ok;
  final String message;
  const ProviderTestResult({required this.ok, required this.message});
}

class ProviderException implements Exception {
  final String message;
  const ProviderException(this.message);
  @override
  String toString() => message;
}

abstract class AiProvider {
  String get id;
  String get displayName;
  String get model;

  /// Ask this module one question (already formatted by the Brain).
  Future<String> ask(AskInput input);

  Future<ProviderTestResult> testConnection();

  Future<List<String>> listModels();
}
