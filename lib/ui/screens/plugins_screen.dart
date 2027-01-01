import 'package:flutter/material.dart';

import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

/// Plugins & Tools: local Calculator + Date & Time, each with a permission
/// switch, Run Test and an execution log. Results reach the Brain as tool
/// observations; disabled plugins never run.
class PluginsScreen extends StatelessWidget {
  const PluginsScreen({super.key});

  String _t(BuildContext ctx, String k) =>
      tr(ctx.services.store.settings.language, k);

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;

    const defs = [
      (
        id: 'calculator',
        icon: Icons.calculate_outlined,
        nameKey: 'calculator_name',
        descKey: 'calculator_desc',
      ),
      (
        id: 'datetime',
        icon: Icons.access_time_outlined,
        nameKey: 'datetime_name',
        descKey: 'datetime_desc',
      ),
    ];

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'plugins_title'))),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.shield_outlined,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tr(lang, 'plugin_disabled_note'))),
                  ],
                ),
              ),
              ...defs.map((d) {
                final state = store.pluginState(d.id);
                return SectionCard(
                  title: tr(lang, d.nameKey),
                  icon: d.icon,
                  trailing: Switch(
                    value: state.enabled,
                    onChanged: (v) {
                      state.enabled = v;
                      store.save();
                    },
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(lang, d.descKey),
                          style: const TextStyle(color: Colors.white70, height: 1.4)),
                      const SizedBox(height: 8),
                      Text(tr(lang, 'permission'),
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: Text(tr(lang, 'run_test')),
                        onPressed: () {
                          final result = services.brain.tools.runTest(d.id);
                          showDialog<void>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(tr(lang, d.nameKey)),
                              content: SelectableText(result),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: Text(_t(context, 'close'))),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(tr(lang, 'execution_log'),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      if (state.log.isEmpty)
                        Text(tr(lang, 'no_logs'),
                            style: const TextStyle(color: Colors.white38))
                      else
                        ...state.log.take(15).map((e) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                  '${fmtTime(e.at)} — ${e.summary}',
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 12.5)),
                            )),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
