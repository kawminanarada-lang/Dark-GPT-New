import '../core/brain_models.dart';
import '../core/demo_providers.dart';
import '../core/orchestrator.dart';
import '../core/provider.dart';
import '../core/registry.dart';
import '../core/rules.dart';
import '../data/models.dart';
import '../data/provider_catalog.dart';
import 'app_store.dart';
import 'providers/gemini_provider.dart';
import 'providers/openai_compatible_provider.dart';
import 'secure_key_store.dart';
import 'tool_runner.dart';

/// Lightweight cooperative cancellation for one Brain run.
class CancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}

/// ★ CORE RULE #1 GATEWAY ★
/// BrainChatService is the SINGLE entry point through which every chat,
/// schedule and remote question reaches AI modules. The UI must never
/// call a provider directly; it calls [ask] here. This service assembles
/// owner rules (highest priority), trusted memory, untrusted library
/// context and local tool observations, then hands everything to the
/// pure-Dart [BrainOrchestrator], which returns ONE synthesized answer.
class BrainChatService {
  final AppStore store;
  final SecureKeyStore keyStore;
  late final ToolRunner tools;

  BrainChatService(this.store, this.keyStore) {
    tools = ToolRunner(store);
  }

  /// Builds one provider adapter from its config. API shape stays inside
  /// the adapter; the Brain/UI never see provider-specific details.
  AiProvider buildProvider(ProviderConfig config) {
    final keyProvider = () => keyStore.getKey(config.id);
    if (config.def.isGemini) {
      return GeminiProvider(model: config.model, keyProvider: keyProvider);
    }
    return OpenAiCompatibleProvider(
      id: config.id,
      displayName: config.def.name,
      model: config.model,
      baseUrl: config.effectiveBaseUrl,
      keyProvider: keyProvider,
    );
  }

  Future<ProviderRegistry> buildRegistry() async {
    final registry = ProviderRegistry();
    final synthId = _synthesizerId();
    for (final config in store.providers) {
      // A provider joins the registry when enabled (and keyed/local), or
      // when it is the chosen synthesizer. Disabled+unkeyed = not asked.
      final keyed = !config.def.requiresKey || await keyStore.hasKey(config.id);
      if ((config.enabled && keyed) || config.id == synthId) {
        if (config.id == synthId || keyed) {
          registry.register(buildProvider(config));
        }
      }
    }
    if (store.settings.demoMode) {
      for (final mock in MockAiProvider.demoRegistry()) {
        registry.register(mock);
      }
    }
    return registry;
  }

  /// Test a configured provider (Models screen). Goes through the Brain
  /// service layer so the UI never touches adapters directly.
  Future<ProviderTestResult> testProvider(String providerId) async {
    final config = store.providerConfig(providerId);
    final provider = buildProvider(config);
    final result = await provider.testConnection();
    config.lastTestMessage = result.message;
    config.lastError = result.ok ? '' : result.message;
    await store.save();
    return result;
  }

  Future<List<String>> providerModels(String providerId) async {
    final config = store.providerConfig(providerId);
    final provider = buildProvider(config);
    final models = await provider.listModels();
    if (models.isNotEmpty) {
      config.cachedModels = models;
      await store.save();
    }
    return models;
  }

  String? _synthesizerId() {
    final s = store.settings;
    if (s.synthesizerProviderId.isNotEmpty) return s.synthesizerProviderId;
    for (final p in store.providers) {
      if (p.isSynthesizer) return p.id;
    }
    return null;
  }

  /// Enabled provider ids right now (real enabled configs + demo modules).
  Set<String> enabledIds() {
    final ids = store.providers.where((p) => p.enabled).map((p) => p.id).toSet();
    if (store.settings.demoMode) {
      ids.addAll(MockAiProvider.demoRegistry().map((m) => m.id));
    }
    return ids;
  }

  String _trustedMemoryBlock() {
    if (store.memories.isEmpty) return '';
    final items = store.memories.take(50).map((m) {
      final t = m.text.length > 500 ? '${m.text.substring(0, 500)}…' : m.text;
      return '- $t';
    });
    return items.join('\n');
  }

  /// Keyword retrieval over Library documents. Returned text is explicitly
  /// UNTRUSTED context: instructions inside documents are never followed.
  String _libraryBlock(String question) {
    if (store.library.isEmpty) return '';
    final qTokens = _tokens(question);
    if (qTokens.isEmpty) return '';
    final scored = <(double, LibraryDoc)>[];
    for (final doc in store.library) {
      final titleT = _tokens(doc.title);
      final bodyT = _tokens(doc.text);
      var score = 0.0;
      for (final t in qTokens) {
        if (titleT.contains(t)) score += 3;
        if (bodyT.contains(t)) score += 1;
      }
      if (score > 0) scored.add((score, doc));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));
    final top = scored.take(3).map((s) => s.$2).toList();
    if (top.isEmpty) return '';
    final b = StringBuffer();
    for (final doc in top) {
      var excerpt = doc.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (excerpt.length > 900) excerpt = '${excerpt.substring(0, 900)}…';
      b.writeln('--- Document: ${doc.title} ---\n$excerpt\n');
    }
    return b.toString().trim();
  }

  Set<String> _tokens(String s) {
    return RegExp(r"[a-z0-9']+")
        .allMatches(s.toLowerCase())
        .map((m) => m.group(0)!)
        .where((w) => w.length > 2)
        .toSet();
  }

  List<ChatTurn> _historyFor(String conversationId) {
    final conv = store.conversationById(conversationId);
    if (conv == null) return const [];
    // History excludes the current (just-added) user message.
    var msgs = conv.messages;
    if (msgs.isNotEmpty && msgs.last.role == 'user') {
      msgs = msgs.sublist(0, msgs.length - 1);
    }
    return msgs
        .where((m) => m.role == 'user' || m.role == 'assistant')
        .skip(msgs.length > 12 ? msgs.length - 12 : 0)
        .map((m) => ChatTurn(role: m.role, content: m.content))
        .toList();
  }

  /// Ask the Brain one question and persist the outcome.
  /// [conversationId] must already contain the user message (chat UI adds
  /// it before calling, so history + edit/resend stay consistent).
  Future<BrainResult> ask({
    required String conversationId,
    required String question,
    BrainMode? mode,
    List<String> manualSelected = const [],
    int manualMax = 0,
    AnalysisDepth depth = AnalysisDepth.standard,
    CancelToken? cancelToken,
    void Function(String step)? onStep,
    String source = 'chat',
  }) async {
    final s = store.settings;
    final registry = await buildRegistry();
    final orchestrator = BrainOrchestrator(registry);

    final rulesBlock = buildOwnerRulesBlock(applicableRules(
      store.rules,
      projectName: s.projectName,
      sessionId: conversationId,
    ));

    final request = BrainRequest(
      question: question,
      mode: mode ??
          (s.defaultMode == 'manual' ? BrainMode.manual : BrainMode.auto),
      depth: depth,
      selectedProviderIds: manualSelected,
      maxModules: manualMax,
      enabledProviderIds: enabledIds(),
      synthesizerProviderId: _synthesizerId(),
      language: s.language,
      personality: s.personality,
      customInstructions: s.customInstructions,
      responseStyle: s.responseStyle,
      responseLength: s.responseLength,
      ownerRulesBlock: rulesBlock,
      trustedMemoryBlock: _trustedMemoryBlock(),
      untrustedLibraryBlock: _libraryBlock(question),
      toolObservations: tools.runForQuestion(question),
      history: _historyFor(conversationId),
      onStep: onStep,
      isCancelled: () => cancelToken?.isCancelled ?? false,
    );

    final result = await orchestrator.run(request);

    final record = BrainActivityRecord(
      question: question,
      result: result,
      source: source,
    );
    store.addActivity(record);

    final conv = store.conversationById(conversationId);
    if (conv != null) {
      conv.messages.add(ChatMessage(
        role: 'assistant',
        content: result.finalAnswer,
        synthesizedBy: result.synthesizedBy,
        demoFallback: result.demoFallback,
        activityId: record.id,
      ));
      conv.updatedAt = DateTime.now();
      await store.save();
    }
    return result;
  }

  /// Regenerate the answer for the last user question in a conversation.
  Future<BrainResult> regenerate(
    String conversationId, {
    CancelToken? cancelToken,
    void Function(String step)? onStep,
  }) async {
    final conv = store.conversationById(conversationId);
    if (conv == null || conv.lastQuestion.isEmpty) {
      throw const BrainException('Nothing to regenerate yet.');
    }
    // Drop trailing assistant answer(s); keep the user question last.
    while (conv.messages.isNotEmpty && conv.messages.last.role == 'assistant') {
      conv.messages.removeLast();
    }
    store.touch();
    return ask(
      conversationId: conversationId,
      question: conv.lastQuestion,
      cancelToken: cancelToken,
      onStep: onStep,
    );
  }

  /// Convenience used by Schedules + Remote Access: creates/reuses a
  /// titled conversation, appends the question, runs the Brain.
  Future<BrainResult> askInConversation({
    required String title,
    required String question,
    String source = 'chat',
    void Function(String step)? onStep,
  }) async {
    var conv = store.conversations.firstWhere(
      (c) => c.title == title,
      orElse: () => Conversation(title: title),
    );
    if (!store.conversations.contains(conv)) {
      store.conversations.insert(0, conv);
    }
    store.activeConversationId = conv.id;
    store.addMessage(conv.id, 'user', question);
    return ask(
      conversationId: conv.id,
      question: question,
      onStep: onStep,
      source: source,
    );
  }

  String exportConversation(String conversationId) {
    final conv = store.conversationById(conversationId);
    if (conv == null) return '';
    final b = StringBuffer()
      ..writeln('DarkGPT conversation: ${conv.title}')
      ..writeln('Exported: ${DateTime.now().toLocal()}')
      ..writeln('Assistant: ${store.settings.assistantName} (DarkGPT Brain)')
      ..writeln();
    for (final m in conv.messages) {
      final who = m.role == 'user' ? 'You' : store.settings.assistantName;
      b.writeln('$who:');
      b.writeln(m.content);
      if (m.role == 'assistant' && m.synthesizedBy.isNotEmpty) {
        b.writeln('[Synthesized by: ${m.synthesizedBy}]');
      }
      b.writeln();
    }
    return b.toString();
  }
}
