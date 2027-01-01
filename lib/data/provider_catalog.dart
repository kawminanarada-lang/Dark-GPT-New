/// Static catalog of built-in AI providers, in priority order.
/// Free tiers first: Groq, Gemini, OpenRouter, then OpenAI, Mistral, Ollama.

class ProviderDef {
  final String id;
  final String name;
  final String description;
  final String defaultModel;
  final String defaultBaseUrl;
  final bool requiresKey;
  final bool isGemini;
  final List<String> suggestedModels;

  const ProviderDef({
    required this.id,
    required this.name,
    required this.description,
    required this.defaultModel,
    required this.defaultBaseUrl,
    required this.requiresKey,
    this.isGemini = false,
    this.suggestedModels = const [],
  });
}

const List<ProviderDef> kProviderCatalog = [
  ProviderDef(
    id: 'groq',
    name: 'Groq',
    description: 'Very fast cloud models (generous free tier).',
    defaultModel: 'llama-3.3-70b-versatile',
    defaultBaseUrl: 'https://api.groq.com/openai/v1',
    requiresKey: true,
    suggestedModels: [
      'llama-3.3-70b-versatile',
      'llama-3.1-8b-instant',
      'mixtral-8x7b-32768',
      'gemma2-9b-it',
    ],
  ),
  ProviderDef(
    id: 'gemini',
    name: 'Google Gemini',
    description: 'Google AI Studio free tier (generous limits).',
    defaultModel: 'gemini-2.0-flash',
    defaultBaseUrl: 'https://generativelanguage.googleapis.com/v1beta',
    requiresKey: true,
    isGemini: true,
    suggestedModels: [
      'gemini-2.0-flash',
      'gemini-2.0-flash-lite',
      'gemini-1.5-flash',
      'gemini-1.5-pro',
    ],
  ),
  ProviderDef(
    id: 'openrouter',
    name: 'OpenRouter',
    description: 'One key for many models; pick a :free model for free use.',
    defaultModel: 'meta-llama/llama-3.3-70b-instruct:free',
    defaultBaseUrl: 'https://openrouter.ai/api/v1',
    requiresKey: true,
    suggestedModels: [
      'meta-llama/llama-3.3-70b-instruct:free',
      'deepseek/deepseek-chat-v3-0324:free',
      'google/gemini-2.0-flash-exp:free',
      'openrouter/auto',
    ],
  ),
  ProviderDef(
    id: 'openai',
    name: 'OpenAI',
    description: 'OpenAI official API (paid).',
    defaultModel: 'gpt-4o-mini',
    defaultBaseUrl: 'https://api.openai.com/v1',
    requiresKey: true,
    suggestedModels: ['gpt-4o-mini', 'gpt-4o', 'gpt-4.1-mini'],
  ),
  ProviderDef(
    id: 'mistral',
    name: 'Mistral',
    description: 'Mistral AI API.',
    defaultModel: 'mistral-small-latest',
    defaultBaseUrl: 'https://api.mistral.ai/v1',
    requiresKey: true,
    suggestedModels: ['mistral-small-latest', 'mistral-medium-latest', 'open-mistral-nemo'],
  ),
  ProviderDef(
    id: 'ollama',
    name: 'Ollama (Local)',
    description: 'Runs on your own computer/phone LAN. No key needed.',
    defaultModel: 'llama3.1',
    defaultBaseUrl: 'http://localhost:11434/v1',
    requiresKey: false,
    suggestedModels: ['llama3.1', 'mistral', 'qwen2.5', 'phi3'],
  ),
];

ProviderDef providerDefById(String id) =>
    kProviderCatalog.firstWhere((d) => d.id == id, orElse: () => kProviderCatalog.first);

/// Per-provider user configuration (the API key itself lives ONLY in
/// secure storage — see SecureKeyStore; [hasKey] is just a UI hint).
class ProviderConfig {
  String id;
  bool enabled;
  String model;
  String baseUrl; // '' = use catalog default
  bool hasKey;
  bool isSynthesizer;
  String lastError;
  String lastTestMessage;
  List<String> cachedModels;

  ProviderConfig({
    required this.id,
    this.enabled = false,
    required this.model,
    this.baseUrl = '',
    this.hasKey = false,
    this.isSynthesizer = false,
    this.lastError = '',
    this.lastTestMessage = '',
    this.cachedModels = const [],
  });

  ProviderDef get def => providerDefById(id);
  String get effectiveBaseUrl => baseUrl.trim().isNotEmpty ? baseUrl.trim() : def.defaultBaseUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'enabled': enabled,
        'model': model,
        'baseUrl': baseUrl,
        'hasKey': hasKey,
        'isSynthesizer': isSynthesizer,
        'lastError': lastError,
        'lastTestMessage': lastTestMessage,
        'cachedModels': cachedModels,
      };

  factory ProviderConfig.fromJson(Map<String, dynamic> j) => ProviderConfig(
        id: j['id'] as String? ?? '',
        enabled: j['enabled'] as bool? ?? false,
        model: j['model'] as String? ?? '',
        baseUrl: j['baseUrl'] as String? ?? '',
        hasKey: j['hasKey'] as bool? ?? false,
        isSynthesizer: j['isSynthesizer'] as bool? ?? false,
        lastError: j['lastError'] as String? ?? '',
        lastTestMessage: j['lastTestMessage'] as String? ?? '',
        cachedModels:
            ((j['cachedModels'] as List?) ?? []).map((e) => e.toString()).toList(),
      );

  factory ProviderConfig.defaultFor(ProviderDef def) =>
      ProviderConfig(id: def.id, model: def.defaultModel);
}
