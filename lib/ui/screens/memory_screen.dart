import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  String _query = '';

  String _t(String k) => tr(context.services.store.settings.language, k);

  Future<void> _edit(MemoryItem? existing) async {
    final ctrl = TextEditingController(text: existing?.text ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? _t('add_memory') : _t('edit')),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          autofocus: true,
          decoration: InputDecoration(hintText: _t('memory_hint')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(_t('cancel'))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(_t('save'))),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().isEmpty) return;
    final store = context.services.store;
    if (existing == null) {
      store.upsertMemory(MemoryItem(text: ctrl.text.trim()));
    } else {
      existing.text = ctrl.text.trim();
      existing.updatedAt = DateTime.now();
      store.upsertMemory(existing);
    }
    await store.save();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.services.store;
    final lang = store.settings.language;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final items = store.memories
            .where((m) =>
                _query.isEmpty ||
                m.text.toLowerCase().contains(_query.toLowerCase()))
            .toList();
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'memory_title'))),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _edit(null),
            child: const Icon(Icons.add),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: tr(lang, 'search'),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(tr(lang, 'trusted_note'),
                    style: const TextStyle(fontSize: 12.5)),
              ),
              Expanded(
                child: items.isEmpty
                    ? EmptyState(
                        message: tr(lang, 'no_memories'),
                        icon: Icons.memory_outlined)
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final m = items[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            child: ListTile(
                              leading: const Icon(Icons.bookmark_outline),
                              title: Text(m.text),
                              subtitle: Text(fmtTime(m.updatedAt),
                                  style: const TextStyle(color: Colors.white38)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _edit(m),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () async {
                                      if (await showConfirmDialog(
                                          context, tr(lang, 'confirm_delete'))) {
                                        store.deleteMemory(m.id);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
