import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({super.key});

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  final Set<String> _running = {};

  String _t(String k) => tr(context.services.store.settings.language, k);

  Future<void> _edit(ScheduleItem? existing) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final qCtrl = TextEditingController(text: existing?.question ?? '');
    TimeOfDay time = existing != null
        ? TimeOfDay(
            hour: int.tryParse(existing.time.split(':').first) ?? 9,
            minute: int.tryParse(existing.time.split(':').last) ?? 0)
        : const TimeOfDay(hour: 9, minute: 0);
    var enabled = existing?.enabled ?? true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setLocal) {
          String two(int v) => v.toString().padLeft(2, '0');
          return AlertDialog(
            title: Text(existing == null ? _t('add_schedule') : _t('edit')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration:
                        InputDecoration(labelText: _t('schedule_title_field')),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showTimePicker(
                          context: context, initialTime: time);
                      if (picked != null) setLocal(() => time = picked);
                    },
                    child: InputDecorator(
                      decoration:
                          InputDecoration(labelText: _t('time_label')),
                      child: Text('${two(time.hour)}:${two(time.minute)}',
                          style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qCtrl,
                    maxLines: 4,
                    decoration:
                        InputDecoration(labelText: _t('question_label')),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_t('enable')),
                    value: enabled,
                    onChanged: (v) => setLocal(() => enabled = v),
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
          );
        },
      ),
    );
    if (ok != true) return;
    if (titleCtrl.text.trim().isEmpty || qCtrl.text.trim().isEmpty) return;
    String two(int v) => v.toString().padLeft(2, '0');
    final item = ScheduleItem(
      id: existing?.id ?? newId('sched'),
      title: titleCtrl.text.trim(),
      time: '${two(time.hour)}:${two(time.minute)}',
      question: qCtrl.text.trim(),
      enabled: enabled,
      lastRunKey: existing?.lastRunKey ?? '',
    );
    context.services.store.upsertSchedule(item);
    await context.services.store.save();
  }

  Future<void> _runNow(ScheduleItem s) async {
    if (_running.contains(s.id)) return;
    setState(() => _running.add(s.id));
    try {
      await context.services.scheduler.runSchedule(s);
      if (mounted) showSnack(context, '${s.title} ✓');
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _running.remove(s.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.services.store;
    final lang = store.settings.language;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'schedules_title'))),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _edit(null),
            child: const Icon(Icons.add),
          ),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(tr(lang, 'schedule_note'),
                          style: const TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              if (store.schedules.isEmpty)
                EmptyState(
                    message: tr(lang, 'no_schedules'), icon: Icons.schedule_outlined),
              ...store.schedules.map((s) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.15),
                        child: Text(s.time,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800)),
                      ),
                      title: Text(s.title),
                      subtitle: Text(s.question,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_running.contains(s.id))
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            IconButton(
                              icon: const Icon(Icons.play_circle_outline),
                              tooltip: tr(lang, 'run_now'),
                              onPressed: () => _runNow(s),
                            ),
                          Switch(
                            value: s.enabled,
                            onChanged: (v) {
                              s.enabled = v;
                              store.save();
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _edit(s),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              if (await showConfirmDialog(
                                  context, tr(lang, 'confirm_delete'))) {
                                store.deleteSchedule(s.id);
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
}
