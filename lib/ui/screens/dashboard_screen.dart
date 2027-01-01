import 'package:flutter/material.dart';

import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import 'brain_activity_screen.dart';
import 'chat_screen.dart';
import 'customize_screen.dart';
import 'library_screen.dart';
import 'memory_screen.dart';
import 'models_screen.dart';
import 'plugins_screen.dart';
import 'remote_screen.dart';
import 'rules_screen.dart';
import 'schedules_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;
    final accent = Color(store.settings.accentColor);
    final synthName = store.settings.synthesizerProviderId.isNotEmpty
        ? store.providerConfig(store.settings.synthesizerProviderId).def.name
        : store.providers.where((p) => p.isSynthesizer).isNotEmpty
            ? store.providers.firstWhere((p) => p.isSynthesizer).def.name
            : tr(lang, 'none_fallback');

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                DarkLogo(size: 34, showText: false, accent: accent),
                const SizedBox(width: 10),
                Text('DarkGPT',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, color: accent)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(store.settings.assistantName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 14)),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.language),
                tooltip: tr(lang, 'language'),
                onPressed: () async {
                  store.settings.language =
                      store.settings.language == 'si' ? 'en' : 'si';
                  await store.save();
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Brain status
              Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.psychology_alt_outlined,
                              color: accent, size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(tr(lang, 'brain_status'),
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w800)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: store.settings.demoMode
                                  ? Colors.amber.withOpacity(0.18)
                                  : Colors.green.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              store.settings.demoMode
                                  ? tr(lang, 'demo_badge')
                                  : 'READY',
                              style: TextStyle(
                                color: store.settings.demoMode
                                    ? Colors.amber
                                    : Colors.greenAccent,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _statusRow(tr(lang, 'providers_enabled'),
                          '${store.enabledProviderCount} / ${store.providers.length}'),
                      _statusRow(tr(lang, 'demo_mode'),
                          store.settings.demoMode ? 'ON' : 'OFF'),
                      _statusRow(
                          'Remote Access',
                          services.remote.isRunning
                              ? tr(lang, 'server_on')
                              : tr(lang, 'server_off')),
                      _statusRow(tr(lang, 'synthesizer'), synthName),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.bolt),
                          label: Text(tr(lang, 'ask_brain')),
                          onPressed: () =>
                              _open(context, const ChatScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(tr(lang, 'quick_actions'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _quickTile(
                      context,
                      Icons.add_comment_outlined,
                      tr(lang, 'new_chat'),
                      () {
                        store.createConversation();
                        _open(context, const ChatScreen());
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _quickTile(
                      context,
                      Icons.smart_toy_outlined,
                      tr(lang, 'nav_models'),
                      () => _open(context, const ModelsScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _quickTile(
                      context,
                      Icons.monitor_heart_outlined,
                      tr(lang, 'nav_brain'),
                      () => _open(context, const BrainActivityScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(tr(lang, 'all_modules'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              _moduleTile(context, Icons.chat_bubble_outline,
                  tr(lang, 'nav_chat'), '', () => _open(context, const ChatScreen())),
              _moduleTile(context, Icons.smart_toy_outlined,
                  tr(lang, 'nav_models'), '${store.enabledProviderCount} ${tr(lang, 'providers_enabled')}',
                  () => _open(context, const ModelsScreen())),
              _moduleTile(context, Icons.psychology_outlined,
                  tr(lang, 'nav_brain'), '${store.activity.length}',
                  () => _open(context, const BrainActivityScreen())),
              _moduleTile(context, Icons.rule_outlined, tr(lang, 'nav_rules'),
                  '${store.rules.length}', () => _open(context, const RulesScreen())),
              _moduleTile(context, Icons.memory_outlined, tr(lang, 'nav_memory'),
                  '${store.memories.length}', () => _open(context, const MemoryScreen())),
              _moduleTile(context, Icons.library_books_outlined,
                  tr(lang, 'nav_library'), '${store.library.length}',
                  () => _open(context, const LibraryScreen())),
              _moduleTile(context, Icons.extension_outlined,
                  tr(lang, 'nav_plugins'), '${store.plugins.where((p) => p.enabled).length}/2',
                  () => _open(context, const PluginsScreen())),
              _moduleTile(context, Icons.schedule_outlined,
                  tr(lang, 'nav_schedules'), '${store.schedules.length}',
                  () => _open(context, const SchedulesScreen())),
              _moduleTile(context, Icons.wifi_tethering_outlined,
                  tr(lang, 'nav_remote'),
                  services.remote.isRunning ? 'ON' : 'OFF',
                  () => _open(context, const RemoteScreen())),
              _moduleTile(context, Icons.tune_outlined, tr(lang, 'nav_customize'),
                  '', () => _open(context, const CustomizeScreen())),
              if (store.activity.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(tr(lang, 'recent_activity'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: Icon(Icons.bolt, color: accent),
                    title: Text(store.activity.first.question,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                        '${store.activity.first.result.synthesizedBy} • ${fmtTime(store.activity.first.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        _open(context, const BrainActivityScreen()),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _statusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
              child: Text(label, style: const TextStyle(color: Colors.white54))),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _quickTile(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF14141C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF262633)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 26),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _moduleTile(BuildContext context, IconData icon, String title,
      String badge, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge.isNotEmpty)
              Text(badge, style: const TextStyle(color: Colors.white38)),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
