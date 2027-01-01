import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';

  String _t(String k) => tr(context.services.store.settings.language, k);

  Future<void> _edit(LibraryDoc? existing) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? _t('add_doc') : _t('edit')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(labelText: _t('doc_title')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textCtrl,
                maxLines: 9,
                decoration: InputDecoration(labelText: _t('doc_text')),
              ),
            ],
          ),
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
    if (ok != true || textCtrl.text.trim().isEmpty) return;
    final store = context.services.store;
    if (existing == null) {
      store.upsertDoc(LibraryDoc(
          title: titleCtrl.text.trim().isEmpty
              ? 'Untitled'
              : titleCtrl.text.trim(),
          text: textCtrl.text.trim()));
    } else {
      existing.title =
          titleCtrl.text.trim().isEmpty ? 'Untitled' : titleCtrl.text.trim();
      existing.text = textCtrl.text.trim();
      existing.updatedAt = DateTime.now();
      store.upsertDoc(existing);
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
        final docs = store.library.where((d) {
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          return d.title.toLowerCase().contains(q) ||
              d.text.toLowerCase().contains(q);
        }).toList();
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'library_title'))),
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
                  color: Colors.orange.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_outlined,
                        color: Colors.orange, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(tr(lang, 'untrusted_note'),
                          style: const TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? EmptyState(
                        message: tr(lang, 'no_docs'),
                        icon: Icons.library_books_outlined)
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final d = docs[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            child: ExpansionTile(
                              leading: const Icon(Icons.description_outlined),
                              title: Text(d.title),
                              subtitle: Text(
                                '${d.text.length} chars • ${fmtTime(d.updatedAt)}',
                                style: const TextStyle(color: Colors.white38),
                              ),
                              childrenPadding:
                                  const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(d.text,
                                      style: const TextStyle(
                                          color: Colors.white70, height: 1.4)),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _edit(d),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () async {
                                        if (await showConfirmDialog(
                                            context, tr(lang, 'confirm_delete'))) {
                                          store.deleteDoc(d.id);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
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
