import 'brain_models.dart';
import 'error_sanitizer.dart';

/// Heuristic comparison of module answers: agreements (token-overlap
/// clusters), contradictions (high overlap + negation/antonym clash),
/// hedged uncertainties, unique points, and a reliability ranking.
///
/// Reliability is deliberately NOT majority voting and NOT answer length:
/// a module scores mainly by how much of its content is corroborated,
/// keeps useful unique points, and avoids flat contradictions.
class HeuristicAnalyzer {
  static const _stopwords = {
    'the', 'a', 'an', 'and', 'or', 'of', 'to', 'in', 'is', 'are', 'was',
    'were', 'be', 'been', 'it', 'its', 'this', 'that', 'these', 'those',
    'with', 'for', 'on', 'at', 'by', 'as', 'from', 'you', 'your', 'we',
    'our', 'they', 'their', 'he', 'she', 'his', 'her', 'i', 'me', 'my',
    'can', 'could', 'will', 'would', 'should', 'may', 'might', 'do',
    'does', 'did', 'have', 'has', 'had', 'not', 'no', 'yes',
  };

  static const _negations = {'not', 'no', 'never', 'none', 'cannot', "can't", 'dont', "don't", 'isnt', "isn't", 'without', 'fails', 'fail'};
  static const _hedges = {'maybe', 'might', 'possibly', 'perhaps', 'uncertain', 'unsure', 'probably', 'likely', 'seems', 'appears'};
  static const _antonyms = [
    ['increase', 'decrease'], ['increases', 'decreases'], ['rise', 'fall'],
    ['rises', 'falls'], ['more', 'less'], ['true', 'false'],
    ['yes', 'no'], ['fast', 'slow'], ['cheap', 'expensive'],
    ['hot', 'cold'], ['positive', 'negative'], ['always', 'never'],
    ['before', 'after'], ['early', 'late'], ['buy', 'sell'],
    ['safe', 'dangerous'], ['legal', 'illegal'], ['possible', 'impossible'],
  ];

  List<String> splitSentences(String text) {
    final normalized = text.replaceAll(RegExp(r'([.!?])\s+'), r'$1\n');
    return normalized
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.length >= 12)
        .toList();
  }

  Set<String> tokensOf(String sentence) {
    final words = RegExp(r"[a-z0-9']+")
        .allMatches(sentence.toLowerCase())
        .map((m) => m.group(0)!)
        .where((w) => w.length > 2 && !_stopwords.contains(w))
        .toSet();
    return words;
  }

  double jaccard(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    final inter = a.intersection(b).length;
    final union = a.union(b).length;
    return union == 0 ? 0 : inter / union;
  }

  bool _hasNegation(Set<String> t) =>
      t.any((w) => _negations.contains(w)) || _negations.any(t.contains);

  bool _antonymClash(Set<String> a, Set<String> b) {
    for (final pair in _antonyms) {
      if ((a.contains(pair[0]) && b.contains(pair[1])) ||
          (a.contains(pair[1]) && b.contains(pair[0]))) {
        return true;
      }
    }
    return false;
  }

  AnalysisReport analyze(
    String question,
    List<ModuleAnswer> answers,
    AnalysisDepth depth,
  ) {
    final ok = answers.where((a) => a.success && a.text.trim().isNotEmpty).toList();
    if (ok.isEmpty) {
      return const AnalysisReport(
        missingInfo: ['No module produced a usable answer.'],
      );
    }

    final double agreeThreshold = switch (depth) {
      AnalysisDepth.quick => 0.55,
      AnalysisDepth.standard => 0.42,
      AnalysisDepth.deep => 0.32,
    };

    // sentences per provider
    final sents = <String, List<String>>{};
    final toks = <String, List<Set<String>>>{};
    for (final a in ok) {
      final ss = splitSentences(a.text);
      sents[a.providerId] = ss;
      toks[a.providerId] = ss.map(tokensOf).toList();
    }

    final agreements = <String>[];
    final contradictions = <String>[];
    final uncertainties = <String>[];
    final uniquePoints = <String>[];
    final agreedSentenceIdx = <String, Set<int>>{};
    final contradictedProviders = <String>{};

    // Cross-provider sentence comparison.
    for (var i = 0; i < ok.length; i++) {
      for (var j = i + 1; j < ok.length; j++) {
        final a = ok[i], b = ok[j];
        for (var x = 0; x < (sents[a.providerId] ?? const <String>[]).length; x++) {
          for (var y = 0; y < (sents[b.providerId] ?? const <String>[]).length; y++) {
            final ta = toks[a.providerId]![x];
            final tb = toks[b.providerId]![y];
            final sim = jaccard(ta, tb);
            if (sim >= agreeThreshold) {
              (agreedSentenceIdx[a.providerId] ??= {}).add(x);
              (agreedSentenceIdx[b.providerId] ??= {}).add(y);
            }
            final negationClash = _hasNegation(ta) != _hasNegation(tb);
            final antonymClash = _antonymClash(ta, tb);
            if (sim >= 0.28 && (antonymClash || (negationClash && sim >= 0.4))) {
              contradictedProviders.addAll([a.providerId, b.providerId]);
              contradictions.add(
                '${a.providerName}: "${sents[a.providerId]![x]}" '
                'vs ${b.providerName}: "${sents[b.providerId]![y]}"',
              );
            }
          }
        }
      }
    }

    // Agreement summaries (one entry per corroborated sentence, de-duped).
    final seenAgg = <String>{};
    for (final a in ok) {
      final idxs = agreedSentenceIdx[a.providerId] ?? {};
      for (final idx in idxs) {
        final s = sents[a.providerId]![idx];
        final key = s.toLowerCase().substring(0, s.length < 40 ? s.length : 40);
        if (seenAgg.add(key)) {
          agreements.add('$s  (${a.providerName} + at least one other module)');
        }
      }
    }

    // Unique useful points: no close match in any other answer.
    for (final a in ok) {
      final ss = sents[a.providerId] ?? const <String>[];
      for (var x = 0; x < ss.length; x++) {
        var maxSim = 0.0;
        for (final other in ok) {
          if (other.providerId == a.providerId) continue;
          for (final ot in toks[other.providerId] ?? const <Set<String>>[]) {
            final sim = jaccard(toks[a.providerId]![x], ot);
            if (sim > maxSim) maxSim = sim;
          }
        }
        if (maxSim < 0.18 && toks[a.providerId]![x].length >= 4) {
          uniquePoints.add('${a.providerName}: ${ss[x]}');
        }
      }
    }

    // Uncertainties: hedged claims + unresolved contradictions.
    for (final a in ok) {
      for (var x = 0; x < (sents[a.providerId] ?? const <String>[]).length; x++) {
        final t = toks[a.providerId]![x];
        if (t.any((w) => _hedges.contains(w))) {
          uncertainties.add('${a.providerName} hedges: "${sents[a.providerId]![x]}"');
        }
      }
    }
    for (final c in contradictions) {
      uncertainties.add('Unresolved disagreement — $c');
    }

    // Missing-info hints: question keywords absent from every answer.
    final qTokens = tokensOf(question);
    final covered = <String>{};
    for (final a in ok) {
      for (final t in toks[a.providerId] ?? const <Set<String>>[]) {
        covered.addAll(t);
      }
    }
    final missing = qTokens.difference(covered).take(6).toList();
    final missingInfo =
        missing.isEmpty ? const <String>[] : ['Not addressed by any module: ${missing.join(', ')}'];

    // Reliability ranking — corroboration + useful uniqueness, minus
    // contradiction involvement. Length alone earns nothing.
    final reliability = <ReliabilityScore>[];
    for (final a in ok) {
      final ss = sents[a.providerId] ?? const <String>[];
      final agreed = (agreedSentenceIdx[a.providerId] ?? {}).length;
      final agreedShare = ss.isEmpty ? 0.0 : agreed / ss.length;
      final uniqCount = uniquePoints.where((u) => u.startsWith('${a.providerName}:')).length;
      var score = 0.35 + 0.35 * agreedShare;
      score += (uniqCount * 0.04).clamp(0.0, 0.12);
      if (contradictedProviders.contains(a.providerId)) score -= 0.12;
      score = score.clamp(0.05, 0.95);
      final reasons = <String>[
        '${(agreedShare * 100).round()}% of points corroborated by another module',
        if (uniqCount > 0) '$uniqCount unique useful point(s) preserved',
        if (contradictedProviders.contains(a.providerId))
          'involved in a contradiction — treat its disputed claims cautiously',
      ];
      reliability.add(ReliabilityScore(
        providerId: a.providerId,
        providerName: a.providerName,
        score: double.parse(score.toStringAsFixed(2)),
        reasons: reasons,
      ));
    }
    reliability.sort((x, y) => y.score.compareTo(x.score));

    return AnalysisReport(
      agreements: agreements,
      contradictions: contradictions,
      uncertainties: uncertainties,
      missingInfo: missingInfo,
      uniquePoints: uniquePoints,
      reliability: reliability,
    );
  }

  /// Short human-readable analysis digest for prompts/logs.
  String digest(AnalysisReport r) {
    final b = StringBuffer();
    void section(String title, List<String> items) {
      if (items.isEmpty) return;
      b.writeln('$title:');
      for (final i in items.take(12)) {
        b.writeln('- $i');
      }
    }

    section('Agreements', r.agreements);
    section('Contradictions', r.contradictions);
    section('Uncertainties', r.uncertainties);
    section('Missing information', r.missingInfo);
    section('Unique points worth preserving', r.uniquePoints);
    if (r.reliability.isNotEmpty) {
      b.writeln('Reliability ranking (heuristic, not majority/length based):');
      for (final s in r.reliability) {
        b.writeln('- ${s.providerName}: ${(s.score * 100).round()}% — ${s.reasons.join('; ')}');
      }
    }
    return b.toString().trim();
  }

  String safeMessage(Object e) => sanitizeErrorText(e);
}
