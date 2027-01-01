import 'package:flutter/material.dart';

import '../../core/rules.dart';
import '../../data/models.dart';
import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  String _t(BuildContext ctx, String k) =>
      tr(ctx.services.store.settings.language, k);

  Future<void> _edit(BuildContext context, OwnerRule? existing) async {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    final prioCtrl =
        TextEditingController(text: (existing?.priority ?? 10).toString());
    final scopeCtrl = TextEditingController(text: existing?.scopeName ?? '');
    var scope = existing?.scope ?? RuleScope.global;
    var enabled = existing?.enabled ?? true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(existing == null ? _t(context, 'add_rule') : _t(context, 'edit')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: textCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(labelText: _t(context, 'rule_text')),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<RuleScope>(
                  value: scope,
                  decoration: InputDecoration(labelText: _t(context, 'scope')),
                  items: [
                    DropdownMenuItem(
                        value: RuleScope.global,
                        child: Text(_t(context, 'scope_global'))),
                    DropdownMenuItem(
                        value: RuleScope.project,
                        child: Text(_t(context, 'scope_project'))),
                    DropdownMenuItem(
                        value: RuleScope.session,
                        child: Text(_t(context, 'scope_session'))),
                  ],
                  onChanged: (v) => setLocal(() => scope = v ?? RuleScope.global),
                ),
                if (scope != RuleScope.global) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: scopeCtrl,
                    decoration: InputDecoration(
                      labelText: _t(context, 'scope_name'),
                      hintText: scope == RuleScope.project
                          ? store.settings.projectName
                          : store.activeConversationId,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: prioCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: _t(context, 'priority')),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_t(context, 'enable')),
                  value: enabled,
                  onChanged: (v) => setLocal(() => enabled = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(_t(context, 'cancel'))),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(_t(context, 'save'))),
          ],
        ),
      ),
    );
    if (ok != true || textCtrl.text.trim().isEmpty) return;

    String scopeName = scopeCtrl.text.trim();
    if (scope == RuleScope.project && scopeName.isEmpty) {
      scopeName = store.settings.projectName;
    }
    if (scope == RuleScope.session && scopeName.isEmpty) {
      scopeName = store.activeConversationId ?? '';
    }
    if (scope == RuleScope.global) scopeName = '';

    final rule = OwnerRule(
      id: existing?.id ?? newId('rule'),
      text: textCtrl.text.trim(),
      scope: scope,
      scopeName: scopeName,
      priority: int.tryParse(prioCtrl.text) ?? 10,
      enabled: enabled,
    );
    store.upsertRule(rule);
    await services.store.save();
    if (context.mounted) showSnack(context, _t(context, 'rules_title'));
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final sorted = [...store.rules]
          ..sort((a, b) => a.priority.compareTo(b.priority));
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'rules_title'))),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _edit(context, null),
            child: const Icon(Icons.add),
          ),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.shield_outlined,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(tr(lang, 'owner_note'),
                          style: const TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              if (sorted.isEmpty)
                EmptyState(message: tr(lang, 'no_rules'), icon: Icons.rule_outlined),
              ...sorted.map((r) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            Theme.of(context).colorScheme.primary.withOpacity(0.15),
                        child: Text('${r.priority}',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w800)),
                      ),
                      title: Text(r.text,
                          style: TextStyle(
                              decoration: r.enabled
                                  ? null
                                  : TextDecoration.lineThrough)),
                      subtitle: Text(
                          '${_scopeLabel(lang, r)}${r.scopeName.isEmpty ? '' : ' • ${r.scopeName}'}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: r.enabled,
                            onChanged: (v) {
                              r.enabled = v;
                              store.save();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _edit(context, r),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              if (await showConfirmDialog(
                                  context, tr(lang, 'confirm_delete'))) {
                                store.deleteRule(r.id);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }

  String _scopeLabel(String lang, OwnerRule r) {
    switch (r.scope) {
      case RuleScope.project:
        return tr(lang, 'scope_project');
      case RuleScope.session:
        return tr(lang, 'scope_session');
      case RuleScope.global:
        return tr(lang, 'scope_global');
    }
  }
}
