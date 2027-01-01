import 'analyzer.dart';
import 'brain_models.dart';
import 'error_sanitizer.dart';
import 'fallback_merge.dart';
import 'prompts.dart';
import 'provider.dart';
import 'registry.dart';

/// The DarkGPT Brain pipeline (pure Dart, framework-free):
/// understand → select models → ask all in parallel → analyze/compare →
/// rank reliability → synthesize → return ONE final answer.
///
/// Core Rule #1 lives here: modules are only ever asked through this
/// orchestrator, the final text comes from the synthesizer (or the clearly
/// labelled deterministic fallback), and raw answers are returned inside
/// [BrainResult] for the Brain Activity screen — never for chat.
class BrainOrchestrator {
  final ProviderRegistry registry;
  final HeuristicAnalyzer analyzer;
  final SynthesisPromptBuilder prompts;
  final FallbackMerger fallback;

  BrainOrchestrator(
    this.registry, {
    HeuristicAnalyzer? analyzer,
    SynthesisPromptBuilder? prompts,
    FallbackMerger? fallback,
  })  : analyzer = analyzer ?? HeuristicAnalyzer(),
        prompts = prompts ?? SynthesisPromptBuilder(),
        fallback = fallback ?? FallbackMerger();

  void _step(BrainRequest req, List<String> steps, String label) {
    steps.add(label);
    req.onStep?.call(label);
  }

  void _checkCancelled(BrainRequest req) {
    if (req.isCancelled?.call() ?? false) throw const BrainCancelledException();
  }

  /// AUTO complexity: tiny questions need fewer modules, hard ones more.
  static int autoCount(String question, int available) {
    if (available <= 1) return available;
    final words = question.trim().split(RegExp(r'\s+')).length;
    const hardHints = [
      'why', 'how', 'compare', 'analyze', 'analyse', 'explain', 'code',
      'debug', 'design', 'strategy', 'pros and cons', 'calculate', 'prove',
      'step by step', 'trade-off', 'tradeoff',
    ];
    final lower = question.toLowerCase();
    final hard = hardHints.where(lower.contains).length;
    var desired = 2;
    if (words > 14 || hard >= 2) {
      desired = available <= 3 ? available : 4;
    } else if (words > 7 || hard == 1) {
      desired = available <= 3 ? available : 3;
    }
    return desired.clamp(1, available);
  }

  List<AiProvider> selectProviders(BrainRequest req) {
    final eligible = registry.eligible(enabledProviderIds: req.enabledProviderIds);
    if (eligible.isEmpty) return const [];

    if (req.mode == BrainMode.manual) {
      var picked = eligible
          .where((p) => req.selectedProviderIds.contains(p.id))
          .toList();
      if (picked.isEmpty) picked = eligible; // nothing chosen → all enabled
      if (req.maxModules > 0 && picked.length > req.maxModules) {
        picked = picked.take(req.maxModules).toList();
      }
      return picked;
    }

    // AUTO
    final count = autoCount(req.question, eligible.length);
    return eligible.take(count).toList();
  }

  Future<BrainResult> run(BrainRequest req) async {
    final steps = <String>[];
    _step(req, steps, 'Understanding your question');
    _checkCancelled(req);

    final selected = selectProviders(req);
    final synthesizer = req.synthesizerProviderId == null
        ? null
        : registry.byId(req.synthesizerProviderId!);

    if (selected.isEmpty) {
      _step(req, steps, 'No AI module is available');
      throw const BrainException(
        'No AI module is available. Enable a provider in AI Models and add its API key, or turn on Demo Mode.',
      );
    }

    _step(
      req,
      steps,
      'Selected ${selected.length} module(s): ${selected.map((p) => p.displayName).join(', ')}',
    );
    _checkCancelled(req);

    // Ask every selected module in parallel; one dead module must not
    // crash the pipeline (partial-failure tolerance).
    _step(req, steps, 'Asking modules in parallel');
    final moduleInput = prompts.modulePrompt(req);
    final stopwatch = Stopwatch()..start();
    final answers = await Future.wait(selected.map((p) async {
      final sw = Stopwatch()..start();
      try {
        final raw = await p.ask(moduleInput).timeout(req.perProviderTimeout);
        final text = raw.trim();
        if (text.isEmpty) {
          return ModuleAnswer(
            providerId: p.id,
            providerName: p.displayName,
            model: p.model,
            success: false,
            error: 'Empty answer',
            latencyMs: sw.elapsedMilliseconds,
          );
        }
        return ModuleAnswer(
          providerId: p.id,
          providerName: p.displayName,
          model: p.model,
          text: text,
          latencyMs: sw.elapsedMilliseconds,
        );
      } catch (e) {
        return ModuleAnswer(
          providerId: p.id,
          providerName: p.displayName,
          model: p.model,
          success: false,
          error: sanitizeErrorText(e),
          latencyMs: sw.elapsedMilliseconds,
        );
      }
    }));
    stopwatch.stop();
    _checkCancelled(req);

    final successes = answers.where((a) => a.success).toList();
    if (successes.isEmpty) {
      _step(req, steps, 'All modules failed');
      final errs = answers.map((a) => '${a.providerName}: ${a.error}').join('; ');
      throw BrainException('Every AI module failed. $errs');
    }

    _step(req, steps, 'Analyzing and comparing answers');
    final analysis = analyzer.analyze(req.question, answers, req.depth);
    final digest = analyzer.digest(analysis);

    _step(req, steps, 'Ranking reliability');
    _checkCancelled(req);

    // Synthesis: prefer the configured synthesizer module; otherwise the
    // deterministic fallback (always labelled). The final answer is
    // newly written/synthesized — never a copy of one module reply.
    _step(req, steps, 'Synthesizing one final answer');
    String finalAnswer;
    String synthesizedBy;
    var demoFallback = false;

    String? synthesized;
    if (synthesizer != null) {
      try {
        final input = prompts.synthesisPrompt(req, answers, analysis, digest);
        final out = await synthesizer.ask(input).timeout(req.perProviderTimeout);
        if (out.trim().isNotEmpty) synthesized = out.trim();
      } catch (_) {
        synthesized = null; // fall through to deterministic merge
      }
    }
    _checkCancelled(req);

    if (synthesized != null) {
      finalAnswer = synthesized;
      synthesizedBy = '${synthesizer!.displayName} (${synthesizer.model})';
    } else {
      finalAnswer = fallback.merge(req, answers, analysis);
      synthesizedBy = 'DarkGPT Brain deterministic fallback merge';
      demoFallback = true;
    }

    _step(req, steps, 'Done — one final answer ready');

    return BrainResult(
      finalAnswer: finalAnswer,
      synthesizedBy: synthesizedBy,
      answers: answers,
      analysis: analysis,
      demoFallback: demoFallback,
      mode: req.mode,
      steps: steps,
      toolObservations: req.toolObservations,
      completedAt: DateTime.now().toUtc(),
    );
  }
}
