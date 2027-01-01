/// Core data models for the DarkGPT Brain.
///
/// This file is pure Dart on purpose: the whole Brain pipeline must be
/// unit-testable without Flutter (see BrainOrchestrator).

enum BrainMode { auto, manual }

enum AnalysisDepth { quick, standard, deep }

class ChatTurn {
  final String role; // 'user' | 'assistant'
  final String content;
  const ChatTurn({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
  factory ChatTurn.fromJson(Map<String, dynamic> j) =>
      ChatTurn(role: j['role'] as String? ?? 'user', content: j['content'] as String? ?? '');
}

class ToolObservation {
  final String pluginId;
  final String label;
  final String result;
  const ToolObservation({required this.pluginId, required this.label, required this.result});

  Map<String, dynamic> toJson() =>
      {'pluginId': pluginId, 'label': label, 'result': result};
  factory ToolObservation.fromJson(Map<String, dynamic> j) => ToolObservation(
        pluginId: j['pluginId'] as String? ?? '',
        label: j['label'] as String? ?? '',
        result: j['result'] as String? ?? '',
      );
}

/// Everything one question needs, assembled by BrainChatService.
class BrainRequest {
  final String question;
  final BrainMode mode;
  final AnalysisDepth depth;

  /// MANUAL mode: provider ids chosen by the user.
  final List<String> selectedProviderIds;

  /// MANUAL mode: maximum number of modules to ask (0 = no limit).
  final int maxModules;

  /// Provider ids currently enabled in settings. Null = all registered.
  final Set<String>? enabledProviderIds;

  /// Provider id used to write the final synthesis, if any.
  final String? synthesizerProviderId;

  final String language; // 'si' | 'en'
  final String personality; // preset id
  final String customInstructions;
  final String responseStyle; // concise | balanced | detailed
  final String responseLength; // short | medium | long

  /// Pre-formatted context blocks (already priority-ordered by the service).
  final String ownerRulesBlock;
  final String trustedMemoryBlock;
  final String untrustedLibraryBlock;
  final List<ToolObservation> toolObservations;
  final List<ChatTurn> history;

  final Duration perProviderTimeout;

  /// Progress reporting: concise pipeline-step labels only (no chain-of-thought).
  final void Function(String step)? onStep;

  /// Cooperative cancellation checked between pipeline phases.
  final bool Function()? isCancelled;

  const BrainRequest({
    required this.question,
    this.mode = BrainMode.auto,
    this.depth = AnalysisDepth.standard,
    this.selectedProviderIds = const [],
    this.maxModules = 0,
    this.enabledProviderIds,
    this.synthesizerProviderId,
    this.language = 'si',
    this.personality = 'default',
    this.customInstructions = '',
    this.responseStyle = 'balanced',
    this.responseLength = 'medium',
    this.ownerRulesBlock = '',
    this.trustedMemoryBlock = '',
    this.untrustedLibraryBlock = '',
    this.toolObservations = const [],
    this.history = const [],
    this.perProviderTimeout = const Duration(seconds: 60),
    this.onStep,
    this.isCancelled,
  });
}

class ModuleAnswer {
  final String providerId;
  final String providerName;
  final String model;
  final String text;
  final bool success;
  final String error;
  final int latencyMs;

  const ModuleAnswer({
    required this.providerId,
    required this.providerName,
    this.model = '',
    this.text = '',
    this.success = true,
    this.error = '',
    this.latencyMs = 0,
  });

  Map<String, dynamic> toJson() => {
        'providerId': providerId,
        'providerName': providerName,
        'model': model,
        'text': text,
        'success': success,
        'error': error,
        'latencyMs': latencyMs,
      };

  factory ModuleAnswer.fromJson(Map<String, dynamic> j) => ModuleAnswer(
        providerId: j['providerId'] as String? ?? '',
        providerName: j['providerName'] as String? ?? '',
        model: j['model'] as String? ?? '',
        text: j['text'] as String? ?? '',
        success: j['success'] as bool? ?? true,
        error: j['error'] as String? ?? '',
        latencyMs: (j['latencyMs'] as num?)?.toInt() ?? 0,
      );
}

class ReliabilityScore {
  final String providerId;
  final String providerName;
  final double score; // 0..1
  final List<String> reasons;
  const ReliabilityScore({
    required this.providerId,
    required this.providerName,
    required this.score,
    this.reasons = const [],
  });

  Map<String, dynamic> toJson() => {
        'providerId': providerId,
        'providerName': providerName,
        'score': score,
        'reasons': reasons,
      };
  factory ReliabilityScore.fromJson(Map<String, dynamic> j) => ReliabilityScore(
        providerId: j['providerId'] as String? ?? '',
        providerName: j['providerName'] as String? ?? '',
        score: (j['score'] as num?)?.toDouble() ?? 0,
        reasons: ((j['reasons'] as List?) ?? []).map((e) => e.toString()).toList(),
      );
}

class AnalysisReport {
  final List<String> agreements;
  final List<String> contradictions;
  final List<String> uncertainties;
  final List<String> missingInfo;
  final List<String> uniquePoints;
  final List<ReliabilityScore> reliability;

  const AnalysisReport({
    this.agreements = const [],
    this.contradictions = const [],
    this.uncertainties = const [],
    this.missingInfo = const [],
    this.uniquePoints = const [],
    this.reliability = const [],
  });

  Map<String, dynamic> toJson() => {
        'agreements': agreements,
        'contradictions': contradictions,
        'uncertainties': uncertainties,
        'missingInfo': missingInfo,
        'uniquePoints': uniquePoints,
        'reliability': reliability.map((r) => r.toJson()).toList(),
      };

  factory AnalysisReport.fromJson(Map<String, dynamic> j) {
    List<String> strs(Object? v) =>
        ((v as List?) ?? []).map((e) => e.toString()).toList();
    return AnalysisReport(
      agreements: strs(j['agreements']),
      contradictions: strs(j['contradictions']),
      uncertainties: strs(j['uncertainties']),
      missingInfo: strs(j['missingInfo']),
      uniquePoints: strs(j['uniquePoints']),
      reliability: ((j['reliability'] as List?) ?? [])
          .map((e) => ReliabilityScore.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class BrainResult {
  final String finalAnswer;
  final String synthesizedBy;
  final List<ModuleAnswer> answers;
  final AnalysisReport analysis;
  final bool demoFallback;
  final BrainMode mode;
  final List<String> steps;
  final List<ToolObservation> toolObservations;
  final DateTime completedAt;

  const BrainResult({
    required this.finalAnswer,
    required this.synthesizedBy,
    required this.answers,
    required this.analysis,
    this.demoFallback = false,
    this.mode = BrainMode.auto,
    this.steps = const [],
    this.toolObservations = const [],
    required this.completedAt,
  });

  List<String> get providersUsed =>
      answers.where((a) => a.success).map((a) => a.providerName).toList();

  Map<String, dynamic> toJson() => {
        'finalAnswer': finalAnswer,
        'synthesizedBy': synthesizedBy,
        'demoFallback': demoFallback,
        'mode': mode.name,
        'steps': steps,
        'toolObservations': toolObservations.map((t) => t.toJson()).toList(),
        'answers': answers.map((a) => a.toJson()).toList(),
        'analysis': analysis.toJson(),
        'completedAt': completedAt.toIso8601String(),
      };

  factory BrainResult.fromJson(Map<String, dynamic> j) => BrainResult(
        finalAnswer: j['finalAnswer'] as String? ?? '',
        synthesizedBy: j['synthesizedBy'] as String? ?? '',
        answers: ((j['answers'] as List?) ?? [])
            .map((e) => ModuleAnswer.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        analysis: AnalysisReport.fromJson(
            Map<String, dynamic>.from((j['analysis'] as Map?) ?? {})),
        demoFallback: j['demoFallback'] as bool? ?? false,
        mode: BrainMode.values.firstWhere(
          (m) => m.name == j['mode'],
          orElse: () => BrainMode.auto,
        ),
        steps: ((j['steps'] as List?) ?? []).map((e) => e.toString()).toList(),
        toolObservations: ((j['toolObservations'] as List?) ?? [])
            .map((e) => ToolObservation.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        completedAt: DateTime.tryParse(j['completedAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
}

class BrainException implements Exception {
  final String message;
  const BrainException(this.message);
  @override
  String toString() => message;
}

class BrainCancelledException extends BrainException {
  const BrainCancelledException() : super('Cancelled by user');
}
