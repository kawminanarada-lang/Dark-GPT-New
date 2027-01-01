import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';

/// Remote Access screen (OFF by default, LAN-only, token-gated).
/// Answers come only from the Brain; there is no device control.
class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  String _lanIp = '…';
  bool _showToken = false;
  bool _busy = false;

  String _t(String k) => tr(context.services.store.settings.language, k);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final remote = context.services.remote;
      await remote.ensureToken();
      final ip = await remote.lanAddress();
      if (mounted) {
        setState(() => _lanIp = ip);
      }
    });
  }

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    try {
      if (on) {
        await context.services.remote.start();
      } else {
        await context.services.remote.stop();
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;
    final remote = services.remote;
    final running = remote.isRunning;
    final token = remote.token ?? '';

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: Text(tr(lang, 'remote_title'))),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              SectionCard(
                title: tr(lang, 'remote_title'),
                icon: Icons.wifi_tethering_outlined,
                trailing: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Switch(value: running, onChanged: _toggle),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(running ? tr(lang, 'server_on') : tr(lang, 'server_off'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: running ? Colors.greenAccent : Colors.white54)),
                    const SizedBox(height: 8),
                    Text(tr(lang, 'remote_off_desc'),
                        style: const TextStyle(color: Colors.white70, height: 1.4)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_outlined,
                              color: Colors.redAccent, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(tr(lang, 'warning_trusted'),
                                style: const TextStyle(fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SectionCard(
                title: tr(lang, 'token'),
                icon: Icons.key_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            token.isEmpty
                                ? '—'
                                : (_showToken
                                    ? token
                                    : '${token.substring(0, 6)}••••••••••'),
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                              _showToken ? Icons.visibility_off : Icons.visibility),
                          onPressed: () =>
                              setState(() => _showToken = !_showToken),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: token.isEmpty
                              ? null
                              : () async {
                                  await Clipboard.setData(
                                      ClipboardData(text: token));
                                  if (mounted) {
                                    showSnack(context, _t('copied'));
                                  }
                                },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await remote.rotateToken();
                              setState(() {});
                              showSnack(context, _t('rotate'));
                            },
                            child: Text(_t('rotate')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              if (await showConfirmDialog(
                                  context, _t('revoke'))) {
                                await remote.revoke();
                                setState(() {});
                              }
                            },
                            child: Text(_t('revoke'),
                                style: const TextStyle(color: Colors.redAccent)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SectionCard(
                title: tr(lang, 'lan_url'),
                icon: Icons.lan_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText('http://$_lanIp:${remote.port}',
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 15)),
                    const SizedBox(height: 10),
                    Text(tr(lang, 'endpoint_status'),
                        style: const TextStyle(fontFamily: 'monospace')),
                    Text(tr(lang, 'endpoint_ask'),
                        style: const TextStyle(fontFamily: 'monospace')),
                    const SizedBox(height: 8),
                    SelectableText(
                      'curl -H "X-DarkGPT-Token: $token" http://$_lanIp:${remote.port}/status',
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          color: Colors.white54),
                    ),
                  ],
                ),
              ),
              SectionCard(
                title: tr(lang, 'remote_logs'),
                icon: Icons.list_alt_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (store.remoteLogs.isEmpty)
                      Text(tr(lang, 'no_remote_logs'),
                          style: const TextStyle(color: Colors.white38))
                    else
                      ...store.remoteLogs
                          .take(30)
                          .map((l) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(l,
                                    style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 12.5,
                                        fontFamily: 'monospace')),
                              )),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
