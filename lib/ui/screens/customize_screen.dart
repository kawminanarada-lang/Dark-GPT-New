import 'package:flutter/material.dart';

import '../app.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';

/// Customize + Settings/About: assistant name, personality, instructions,
/// style/length, language, accent, default mode, synthesizer, Demo Mode,
/// data controls and About.
class CustomizeScreen extends StatefulWidget {
  const CustomizeScreen({super.key});

  @override
  State<CustomizeScreen> createState() => _CustomizeScreenState();
}

class _CustomizeScreenState extends State<CustomizeScreen> {
  bool _synced = false;

  String _t(String k) => tr(context.services.store.settings.language, k);

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;
    final s = store.settings;
    if (!_synced) {
      _synced = true;
    }

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'customize_title'))),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Center(child: DarkLogo(size: 72, accent: Color(s.accentColor))),
              const SizedBox(height: 18),

              SectionCard(
                title: _t('assistant_name'),
                icon: Icons.person_outline,
                child: TextFormField(
                  initialValue: s.assistantName,
                  decoration: InputDecoration(labelText: _t('assistant_name')),
                  onChanged: (v) => s.assistantName = v,
                  onFieldSubmitted: (_) => store.save(),
                  onEditingComplete: () => store.save(),
                ),
              ),

              SectionCard(
                title: _t('personality'),
                icon: Icons.mood_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      value: s.personality,
                      decoration: InputDecoration(labelText: _t('personality')),
                      items: const [
                        DropdownMenuItem(value: 'default', child: Text('Default')),
                        DropdownMenuItem(value: 'friendly', child: Text('Friendly')),
                        DropdownMenuItem(value: 'expert', child: Text('Expert')),
                        DropdownMenuItem(value: 'creative', child: Text('Creative')),
                        DropdownMenuItem(value: 'teacher', child: Text('Teacher')),
                      ],
                      onChanged: (v) {
                        s.personality = v ?? 'default';
                        store.save();
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: s.customInstructions,
                      maxLines: 3,
                      decoration: InputDecoration(
                          labelText: _t('custom_instructions')),
                      onChanged: (v) => s.customInstructions = v,
                      onEditingComplete: () => store.save(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: s.responseStyle,
                            decoration: InputDecoration(
                                labelText: _t('response_style')),
                            items: [
                              DropdownMenuItem(
                                  value: 'concise', child: Text(_t('style_concise'))),
                              DropdownMenuItem(
                                  value: 'balanced', child: Text(_t('style_balanced'))),
                              DropdownMenuItem(
                                  value: 'detailed', child: Text(_t('style_detailed'))),
                            ],
                            onChanged: (v) {
                              s.responseStyle = v ?? 'balanced';
                              store.save();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: s.responseLength,
                            decoration:
                                InputDecoration(labelText: _t('response_length')),
                            items: [
                              DropdownMenuItem(
                                  value: 'short', child: Text(_t('len_short'))),
                              DropdownMenuItem(
                                  value: 'medium', child: Text(_t('len_medium'))),
                              DropdownMenuItem(
                                  value: 'long', child: Text(_t('len_long'))),
                            ],
                            onChanged: (v) {
                              s.responseLength = v ?? 'medium';
                              store.save();
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SectionCard(
                title: _t('language'),
                icon: Icons.language_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      value: s.language,
                      decoration: InputDecoration(labelText: _t('language')),
                      items: [
                        DropdownMenuItem(
                            value: 'si', child: Text(_t('sinhala'))),
                        DropdownMenuItem(
                            value: 'en', child: Text(_t('english'))),
                      ],
                      onChanged: (v) {
                        s.language = v ?? 'si';
                        store.save();
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(_t('accent'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: kAccentChoices.map((c) {
                        final selected = s.accentColor == c.value;
                        return GestureDetector(
                          onTap: () {
                            s.accentColor = c.value;
                            store.save();
                          },
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: selected ? Colors.white : Colors.transparent,
                                  width: 2.5),
                            ),
                            child: selected
                                ? const Icon(Icons.check, color: Colors.white, size: 18)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: s.projectName,
                      decoration: InputDecoration(labelText: _t('project_name')),
                      onChanged: (v) => s.projectName = v,
                      onEditingComplete: () => store.save(),
                    ),
                  ],
                ),
              ),

              SectionCard(
                title: 'DarkGPT Brain',
                icon: Icons.psychology_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      value: s.defaultMode,
                      decoration: InputDecoration(labelText: _t('default_mode')),
                      items: [
                        DropdownMenuItem(
                            value: 'auto', child: Text(_t('mode_auto'))),
                        DropdownMenuItem(
                            value: 'manual', child: Text(_t('mode_manual'))),
                      ],
                      onChanged: (v) {
                        s.defaultMode = v ?? 'auto';
                        store.save();
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: s.synthesizerProviderId.isEmpty
                          ? ''
                          : s.synthesizerProviderId,
                      decoration:
                          InputDecoration(labelText: _t('synthesizer_choice')),
                      items: [
                        DropdownMenuItem(
                            value: '', child: Text(_t('none_fallback'))),
                        for (final p in store.providers)
                          DropdownMenuItem(
                              value: p.id,
                              child: Text('${p.def.name} • ${p.model}')),
                      ],
                      onChanged: (v) {
                        s.synthesizerProviderId = v ?? '';
                        for (final p in store.providers) {
                          p.isSynthesizer = p.id == s.synthesizerProviderId;
                        }
                        store.save();
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_t('demo_mode')),
                      subtitle: Text(_t('demo_mode_desc')),
                      value: s.demoMode,
                      onChanged: (v) {
                        s.demoMode = v;
                        store.save();
                      },
                    ),
                  ],
                ),
              ),

              SectionCard(
                title: _t('data_controls'),
                icon: Icons.storage_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.delete_outline),
                      label: Text(_t('clear_chat')),
                      onPressed: () async {
                        if (await showConfirmDialog(
                            context, _t('clear_chat_confirm'))) {
                          await store.clearChats();
                          if (context.mounted) {
                            showSnack(context, _t('clear_chat'));
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.warning_amber_outlined,
                          color: Colors.redAccent),
                      label: Text(_t('clear_data'),
                          style: const TextStyle(color: Colors.redAccent)),
                      onPressed: () async {
                        if (await showConfirmDialog(
                            context, _t('clear_data_confirm'))) {
                          await store.clearAllData(() => services.keyStore
                              .deleteAllKeys(
                                  store.providers.map((p) => p.id)));
                          if (context.mounted) {
                            showSnack(context, _t('clear_data'));
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),

              SectionCard(
                title: _t('about'),
                icon: Icons.info_outline,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_t('version'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(_t('about_desc'),
                        style: const TextStyle(color: Colors.white70, height: 1.45)),
                    const SizedBox(height: 10),
                    const Text('com.darkgpt.app • Flutter • Android',
                        style: TextStyle(color: Colors.white38, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}
