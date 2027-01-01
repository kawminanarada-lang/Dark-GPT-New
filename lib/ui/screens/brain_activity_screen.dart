import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

/// Brain Activity: pipeline steps, agreements/contradictions/
/// uncertainties, reliability ranking, synthesized-by attribution and the
/// inspectable RAW module answers. This is the ONLY place raw module
/// answers are shown — chat never shows them (Core Rule #1).
class BrainActivityScreen extends StatefulWidget {
  final String? highlightId;
  const BrainActivityScreen({super.key, this.highlightId});

  @override
  State<BrainActivityScreen> createState() => _BrainActivityScreenState();
}

class _BrainActivityScreenState extends State<BrainActivityScreen> {
  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;
    final accent = Theme.of(context).colorScheme.primary;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final records = store.activity;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr(lang, 'brain_activity_title')),
          ),
          body: records.isEmpty
              ? EmptyState(
                  message: tr(lang, 'no_activity'),
                  icon: Icons.psychology_outlined)
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: records.length,
                  itemBuilder: (context, i) =>
                      _recordCard(context, records[i], accent,
                          highlighted: records[i].id == widget.highlightId),
                ),
        );
      },
    );
  }

  Widget _recordCard(BuildContext context, BrainActivityRecord rec, Color accent,
      {bool highlighted = false}) {
    final lang = context.services.store.settings.language;
    final r = rec.result;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: highlighted ? accent : Colors.transparent, width: 1.5),
      ),
      child: ExpansionTile(
        initiallyExpanded: highlighted,
        leading: Icon(Icons.bolt, color: accent),
        title: Text(rec.question,
            maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${r.synthesizedBy} • ${r.mode.name.toUpperCase()} • ${fmtTime(rec.createdAt)}'
          '${r.demoFallback ? ' • ${tr(lang, 'fallback_badge')}' : ''}',
          style: const TextStyle(fontSize: 11.5, color: Colors.white54),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(tr(lang, 'pipeline_steps'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: r.steps
                .map((s) => Chip(
                      label: Text(s, style: const TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                    ))
                .toList(),
          ),
          const SizedBox(height: 14),
          _section(lang, 'agreements', r.analysis.agreements, Icons.handshake_outlined, Colors.green),
          _section(lang, 'contradictions', r.analysis.contradictions, Icons.warning_amber_outlined, Colors.orange),
          _section(lang, 'uncertainties', r.analysis.uncertainties, Icons.help_outline, Colors.amber),
          _section(lang, 'missing_info', r.analysis.missingInfo, Icons.search_off_outlined, Colors.white54),
          _section(lang, 'unique_points', r.analysis.uniquePoints, Icons.star_outline, accent),
          if (r.analysis.reliability.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr(lang, 'reliability'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 8),
            ...r.analysis.reliability.map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Text(s.providerName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600))),
                          Text('${(s.score * 100).round()}%',
                              style: TextStyle(
                                  color: accent, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: s.score,
                        color: accent,
                        backgroundColor: const Color(0xFF262633),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      for (final reason in s.reasons)
                        Text('• $reason',
                            style: const TextStyle(
                                color: Colors.white38, fontSize: 11.5)),
                    ],
                  ),
                )),
            const SizedBox(height: 8),
          ],
          if (r.toolObservations.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Tool observations',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 6),
            ...r.toolObservations.map((t) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.build_outlined, size: 18),
                  title: Text(t.label),
                  subtitle: Text(t.result),
                )),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: Text(tr(lang, 'raw_answers'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 6),
          ...r.answers.map((a) => ExpansionTile(
                leading: Icon(
                  a.success ? Icons.check_circle_outline : Icons.error_outline,
                  color: a.success ? Colors.green : Colors.redAccent,
                  size: 20,
                ),
                title: Text('${a.providerName} (${a.model})',
                    style: const TextStyle(fontSize: 14)),
                subtitle: Text(
                  a.success
                      ? '${a.latencyMs} ms'
                      : '${tr(lang, 'module_failed')}: ${a.error}',
                  style: TextStyle(
                      fontSize: 11.5,
                      color: a.success ? Colors.white38 : Colors.redAccent),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  if (a.success)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(a.text,
                          style: const TextStyle(height: 1.45)),
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(a.error,
                          style: const TextStyle(color: Colors.redAccent)),
                    ),
                ],
              )),
        ],
      ),
    );
  }

  Widget _section(String lang, String key, List<String> items, IconData icon, Color color) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Text(tr(lang, key),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          ...items.take(10).map((i) => Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4),
                child: Text('• $i',
                    style: const TextStyle(color: Colors.white70, height: 1.35)),
              )),
        ],
      ),
    );
  }
}
