import 'package:flutter/material.dart';

import '../../data/provider_catalog.dart';
import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

/// AI Models manager. API keys are entered here and stored ONLY in
/// flutter_secure_storage (Android Keystore) — never in app data, logs
/// or this screen's saved state (only a "has key" hint is kept).
class ModelsScreen extends StatefulWidget {
  const ModelsScreen({super.key});

  @override
  State<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends State<ModelsScreen> {
  final Map<String, TextEditingController> _keyCtrls = {};
  final Map<String, TextEditingController> _modelCtrls = {};
  final Map<String, TextEditingController> _urlCtrls = {};
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = context.services.store;
      for (final p in store.providers) {
        _keyCtrls[p.id] = TextEditingController();
        _modelCtrls[p.id] = TextEditingController(text: p.model);
        _urlCtrls[p.id] = TextEditingController(text: p.baseUrl);
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    for (final c in _keyCtrls.values) {
      c.dispose();
    }
    for (final c in _modelCtrls.values) {
      c.dispose();
    }
    for (final c in _urlCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _t(String key) => tr(context.services.store.settings.language, key);

  Future<void> _saveKey(ProviderConfig p) async {
    final services = context.services;
    final value = _keyCtrls[p.id]?.text ?? '';
    await services.keyStore.setKey(p.id, value);
    p.hasKey = value.trim().isNotEmpty;
    if (!p.hasKey && p.enabled && p.def.requiresKey) {
      p.enabled = false;
    }
    await services.store.save();
    _keyCtrls[p.id]?.clear();
    if (mounted) {
      showSnack(context, p.hasKey ? _t('key_saved') : _t('no_key'));
      setState(() {});
    }
  }

  Future<void> _test(ProviderConfig p) async {
    setState(() => _busy.add('test_${p.id}'));
    try {
      final r = await context.services.brain.testProvider(p.id);
      if (mounted) showSnack(context, r.message);
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy.remove('test_${p.id}'));
    }
  }

  Future<void> _getModels(ProviderConfig p) async {
    setState(() => _busy.add('models_${p.id}'));
    try {
      final models = await context.services.brain.providerModels(p.id);
      if (mounted) {
        showSnack(context, '${p.def.name}: ${models.length} models');
        setState(() {});
      }
    } catch (e) {
      p.lastError = e.toString();
      await context.services.store.save();
      if (mounted) {
        showSnack(context, e.toString());
        setState(() {});
      }
    } finally {
      if (mounted) setState(() => _busy.remove('models_${p.id}'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;
    final accent = Theme.of(context).colorScheme.primary;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'ai_models_title'))),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              if (store.settings.demoMode)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.science_outlined, color: Colors.amber),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(tr(lang, 'demo_modules_note'),
                            style: const TextStyle(fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),
              ...store.providers.map((p) => _providerCard(p, accent)),
              const SizedBox(height: 10),
              Text(tr(lang, 'key_hint'),
                  style: const TextStyle(color: Colors.white38, fontSize: 12)),
            ],
          ),
        );
      },
    );
  }

  Widget _providerCard(ProviderConfig p, Color accent) {
    final store = context.services.store;
    final isSynth = store.settings.synthesizerProviderId == p.id || p.isSynthesizer;
    final modelOptions = <String>{
      p.model,
      ...p.def.suggestedModels,
      ...p.cachedModels,
    }.toList();
    final busyTest = _busy.contains('test_${p.id}');
    final busyModels = _busy.contains('models_${p.id}');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: accent.withOpacity(0.15),
                  child: Text(p.def.name[0],
                      style: TextStyle(color: accent, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.def.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      Text(p.def.description,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                Switch(
                  value: p.enabled,
                  onChanged: (v) async {
                    p.enabled = v;
                    await store.save();
                    setState(() {});
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(_t('enable'), style: const TextStyle(color: Colors.white54)),
                const SizedBox(width: 10),
                if (p.hasKey)
                  Chip(
                    label: Text(_t('key_saved'),
                        style: const TextStyle(fontSize: 11)),
                    avatar: const Icon(Icons.lock, size: 14),
                    visualDensity: VisualDensity.compact,
                  )
                else if (p.def.requiresKey)
                  Chip(
                    label: Text(_t('no_key'),
                        style: const TextStyle(fontSize: 11)),
                    visualDensity: VisualDensity.compact,
                  ),
                if (isSynth)
                  const Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Chip(
                      label: Text('Synthesizer',
                          style: TextStyle(fontSize: 11)),
                      avatar: Icon(Icons.psychology_outlined, size: 14),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (p.def.requiresKey) ...[
              TextField(
                controller: _keyCtrls[p.id],
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: _t('api_key'),
                  hintText: p.hasKey ? '••••••••' : 'sk-… / AIza…',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.save_outlined),
                    tooltip: _t('save_key'),
                    onPressed: () => _saveKey(p),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.key_outlined, size: 16),
                  label: Text(_t('save_key')),
                  onPressed: () => _saveKey(p),
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_t('ollama_note'),
                    style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
              ),
            if (p.id == 'ollama') ...[
              TextField(
                controller: _urlCtrls[p.id],
                decoration: InputDecoration(
                  labelText: _t('base_url'),
                  hintText: p.def.defaultBaseUrl,
                ),
                onChanged: (v) => p.baseUrl = v,
                onSubmitted: (_) => store.save(),
              ),
              const SizedBox(height: 10),
            ],
            // Model picker: chips + free-text field.
            Text(_t('model'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: modelOptions.take(10).map((m) {
                final selected = p.model == m;
                return ChoiceChip(
                  label: Text(m, style: const TextStyle(fontSize: 11.5)),
                  selected: selected,
                  onSelected: (_) async {
                    p.model = m;
                    _modelCtrls[p.id]?.text = m;
                    await store.save();
                    setState(() {});
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _modelCtrls[p.id],
              decoration: InputDecoration(
                hintText: _t('pick_model_hint'),
                isDense: true,
              ),
              onChanged: (v) => p.model = v.trim(),
              onSubmitted: (_) => store.save(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: busyTest
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.wifi_find_outlined, size: 17),
                    label: Text(_t('test_connection')),
                    onPressed: busyTest ? null : () => _test(p),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: busyModels
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.list_alt_outlined, size: 17),
                    label: Text(_t('get_models')),
                    onPressed: busyModels ? null : () => _getModels(p),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_t('use_synthesizer')),
              value: isSynth,
              onChanged: (v) async {
                for (final other in store.providers) {
                  other.isSynthesizer = false;
                }
                p.isSynthesizer = v;
                store.settings.synthesizerProviderId = v ? p.id : '';
                await store.save();
                setState(() {});
              },
            ),
            if (p.lastTestMessage.isNotEmpty)
              Text(p.lastTestMessage,
                  style: TextStyle(
                      color: p.lastError.isEmpty
                          ? Colors.greenAccent
                          : Colors.redAccent,
                      fontSize: 12.5)),
            if (p.lastError.isNotEmpty && p.lastTestMessage.isEmpty)
              Text('${_t('last_error')}: ${p.lastError}',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}
