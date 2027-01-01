import 'brain_models.dart';

/// Deterministic fallback merge used when no synthesizer model is
/// available (Demo Mode or no synthesizer configured).
///
/// The output is *constructed* from the agreed/unique/disputed points —
/// it is never a copy of any single module answer — and it is always
/// clearly labelled so it can never be mistaken for a real AI synthesis.
class FallbackMerger {
  String merge(BrainRequest req, List<ModuleAnswer> answers, AnalysisReport analysis) {
    final ok = answers.where((a) => a.success && a.text.trim().isNotEmpty).toList();
    final b = StringBuffer();
    b.writeln('[DarkGPT Brain — deterministic fallback merge. No synthesizer model was used, '
        'so this merged draft is clearly labelled and is NOT a copy of any single module answer.]\n');

    // Tool observations first: they are local ground truth.
    if (req.toolObservations.isNotEmpty) {
      b.writeln('Tool results (computed locally):');
      for (final t in req.toolObservations) {
        b.writeln('- ${t.label}: ${t.result}');
      }
      b.writeln();
    }

    b.writeln('Points modules agree on:');
    if (analysis.agreements.isEmpty) {
      b.writeln('- (No strong agreement detected between modules.)');
    } else {
      for (final a in analysis.agreements.take(8)) {
        b.writeln('- ${_stripAttribution(a)}');
      }
    }

    if (analysis.uniquePoints.isNotEmpty) {
      b.writeln('\nUnique useful points worth keeping:');
      for (final u in analysis.uniquePoints.take(8)) {
        b.writeln('- $u');
      }
    }

    if (analysis.contradictions.isNotEmpty || analysis.uncertainties.isNotEmpty) {
      b.writeln('\nDisagreements / uncertainty:');
      for (final c in analysis.contradictions.take(6)) {
        b.writeln('- $c');
      }
      final extra = analysis.uncertainties
          .where((u) => !analysis.contradictions.any((c) => u.contains(c)))
          .take(4);
      for (final u in extra) {
        b.writeln('- $u');
      }
      b.writeln('The modules disagree above and the available evidence cannot fully '
          'resolve it — please treat those points as uncertain.');
    }

    if (analysis.missingInfo.isNotEmpty) {
      b.writeln('\nNot covered by the modules:');
      for (final m in analysis.missingInfo) {
        b.writeln('- $m');
      }
    }

    b.writeln('\nModules consulted: ${ok.map((a) => '${a.providerName} (${a.model})').join(', ')}');
    return b.toString().trim();
  }

  String _stripAttribution(String s) {
    final idx = s.lastIndexOf('  (');
    return idx > 0 ? s.substring(0, idx) : s;
  }
}
