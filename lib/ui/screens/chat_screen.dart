import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brain_models.dart';
import '../../data/models.dart';
import '../app.dart';
import '../strings.dart';
import '../widgets/common.dart';
import 'brain_activity_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  final List<String> _steps = [];
  String _currentStep = '';
  dynamic _cancelToken; // CancelToken from brain_chat_service (avoid cycle import churn)

  BrainMode _mode = BrainMode.auto;
  AnalysisDepth _depth = AnalysisDepth.standard;
  int _maxModules = 0;
  final Set<String> _manualSelected = {};
  bool _manualInit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = context.services.store;
      setState(() {
        _mode = store.settings.defaultMode == 'manual'
            ? BrainMode.manual
            : BrainMode.auto;
        _manualSelected
          ..clear()
          ..addAll(store.providers.where((p) => p.enabled).map((p) => p.id));
        if (store.settings.demoMode) {
          _manualSelected.addAll(['demo_a', 'demo_b', 'demo_c']);
        }
        _manualInit = true;
      });
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _askBrain(String question, {bool alreadyAdded = false}) async {
    if (_busy || question.trim().isEmpty) return;
    final services = context.services;
    final store = services.store;
    final conv = store.activeConversation;
    if (!alreadyAdded) {
      store.addMessage(conv.id, 'user', question.trim());
    }
    setState(() {
      _busy = true;
      _steps.clear();
      _currentStep = '';
    });
    final token = CancelToken();
    _cancelToken = token;
    _scrollDown();
    try {
      await services.brain.ask(
        conversationId: conv.id,
        question: question.trim(),
        mode: _mode,
        manualSelected: _manualSelected.toList(),
        manualMax: _maxModules,
        depth: _depth,
        cancelToken: token,
        onStep: (step) {
          if (!mounted) return;
          setState(() {
            _currentStep = step;
            if (!_steps.contains(step)) _steps.add(step);
          });
        },
      );
      _scrollDown();
    } on BrainCancelledException {
      if (mounted) showSnack(context, tr(store.settings.language, 'cancelled'));
    } catch (e) {
      if (mounted) {
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(tr(store.settings.language, 'generic_error')),
            content: SelectableText(e.toString()),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(tr(store.settings.language, 'close'))),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _currentStep = '';
        });
      }
    }
  }

  dynamic _makeToken() {
    // Construct via the service's CancelToken class.
    return _tokenFactory();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    _askBrain(text);
  }

  Future<void> _regenerate() async {
    if (_busy) return;
    final sed> _regenerate() async {
    if (_busy) return;
    final services = context.services;
    final store = services.store;
    setState(() {
      _busy = true;
      _steps.clear();
    });
    try {
      await services.brain.regenerate(
        store.activeConversation.id,
        onStep: (step) {
          if (!mounted) return;
          setState(() => _currentStep = step);
        },
      );
      _scrollDown();
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editResend(ChatMessage msg) async {
    final ctrl = TextEditingController(text: msg.content);
    final lang = context.services.store.settings.language;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(lang, 'edit_resend')),
        content: TextField(
            controller: ctrl, maxLines: 5, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr(lang, 'cancel'))),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr(lang, 'send'))),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().isEmpty) return;
    final store = context.services.store;
    store.truncateFrom(store.activeConversation.id, msg.id, ctrl.text.trim());
    await _askBrain(ctrl.text.trim(), alreadyAdded: true);
  }

  void _cancel() => _cancelToken?.cancel();

  String _tr(String key) => tr(context.services.store.settings.language, key);

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final accent = Color(store.settings.accentColor);
    final conv = store.activeConversation;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final messages = store.activeConversation.messages;
        final hasProviders = store.enabledProviderCount > 0 || store.settings.demoMode;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(conv.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  _mode == BrainMode.auto ? _tr('mode_auto_hint') : _tr('mode_manual_hint'),
                  style: const TextStyle(fontSize: 11, color: Colors.white38),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.history),
                tooltip: _tr('conversations'),
                onPressed: _busy ? null : _showConversations,
              ),
              IconButton(
                icon: const Icon(Icons.psychology_outlined),
                tooltip: _tr('nav_brain'),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BrainActivityScreen())),
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'export') {
                    final text = services.brain.exportConversation(conv.id);
                    await Clipboard.setData(ClipboardData(text: text));
                    if (mounted) showSnack(context, _tr('export_copied'));
                  } else if (v == 'regen') {
                    _regenerate();
                  } else if (v == 'new') {
                    store.createConversation();
                    setState(() {});
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(value: 'new', child: Text(_tr('new_chat'))),
                  PopupMenuItem(value: 'regen', child: Text(_tr('regenerate'))),
                  PopupMenuItem(value: 'export', child: Text(_tr('export'))),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              _modeBar(accent),
              if (!hasProviders)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_tr('no_provider_hint'),
                      style: const TextStyle(color: Colors.amber, fontSize: 12.5)),
                ),
              Expanded(
                child: messages.isEmpty
                    ? EmptyState(message: _tr('no_messages'), icon: Icons.chat_bubble_outline)
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.all(12),
                        itemCount: messages.length,
                        itemBuilder: (context, i) =>
                            _bubble(messages[i], i == messages.length - 1),
                      ),
              ),
              if (_busy) _processingBar(accent),
              _inputBar(accent),
            ],
          ),
        );
      },
    );
  }

  Widget _modeBar(Color accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<BrainMode>(
            segments: [
              ButtonSegment(
                  value: BrainMode.auto,
                  label: Text(_tr('mode_auto')),
                  icon: const Icon(Icons.auto_awesome, size: 16)),
              ButtonSegment(
                  value: BrainMode.manual,
                  label: Text(_tr('mode_manual')),
                  icon: const Icon(Icons.tune, size: 16)),
            ],
            selected: {_mode},
            onSelectionChanged: _busy
                ? null
                : (s) => setState(() => _mode = s.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: accent,
              selectedForegroundColor: Colors.white,
            ),
          ),
          if (_mode == BrainMode.manual) _manualPanel(),
        ],
      ),
    );
  }

  Widget _manualPanel() {
    final store = context.services.store;
    final options = <(String, String)>[
      for (final p in store.providers)
        if (p.enabled) (p.id, '${p.def.name} • ${p.model}'),
      if (store.settings.demoMode)
        ('demo_a', 'Demo Module A'),
      if (store.settings.demoMode) ('demo_b', 'Demo Module B'),
      if (store.settings.demoMode) ('demo_c', 'Demo Module C'),
    ];
    if (!_manualInit) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF121218),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF262633)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_tr('select_modules'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          if (options.isEmpty)
            Text(_tr('no_provider_hint'),
                style: const TextStyle(color: Colors.white54, fontSize: 12))
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: options.map((o) {
                final selected = _manualSelected.contains(o.$1);
                return FilterChip(
                  label: Text(o.$2, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  onSelected: _busy
                      ? null
                      : (v) => setState(() {
                            if (v) {
                              _manualSelected.add(o.$1);
                            } else {
                              _manualSelected.remove(o.$1);
                            }
                          }),
                );
              }).toList(),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _maxModules,
                  decoration: InputDecoration(
                      labelText: _tr('max_modules'), isDense: true),
                  items: [
                    DropdownMenuItem(value: 0, child: Text(_tr('unlimited'))),
                    for (var n = 1; n <= 6; n++)
                      DropdownMenuItem(value: n, child: Text('$n')),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _maxModules = v ?? 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<AnalysisDepth>(
                  value: _depth,
                  decoration: InputDecoration(
                      labelText: _tr('depth'), isDense: true),
                  items: [
                    DropdownMenuItem(
                        value: AnalysisDepth.quick, child: Text(_tr('depth_quick'))),
                    DropdownMenuItem(
                        value: AnalysisDepth.standard,
                        child: Text(_tr('depth_standard'))),
                    DropdownMenuItem(
                        value: AnalysisDepth.deep, child: Text(_tr('depth_deep'))),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _depth = v ?? AnalysisDepth.standard),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Rule #1: ${_tr('mode_manual_hint')} — Brain එකෙන්ම.',
              style: const TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _processingBar(Color accent) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF14141C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: accent)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_currentStep.isEmpty ? _tr('processing') : _currentStep,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
              TextButton.icon(
                icon: const Icon(Icons.stop_circle_outlined, size: 18),
                label: Text(_tr('cancel')),
                onPressed: _cancel,
              ),
            ],
          ),
          if (_steps.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _steps
                  .map((s) => Chip(
                        label: Text(s, style: const TextStyle(fontSize: 10.5)),
                        visualDensity: VisualDensity.compact,
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _inputBar(Color accent) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDec     hintText: _tr('type_question'),
                  suffixIcon: _input.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() => _input.clear()),
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            FloatingActionButton(
              mini: false,
              onPressed: _busy ? null : _send,
              backgroundColor: accent,
              child: const Icon(Icons.arrow_upward, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(ChatMessage msg, bool isLast) {
    final isUser = msg.role == 'user';
    final accent = Theme.of(context).colorScheme.primary;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.86),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isUser ? accent.withOpacity(0.88) : const Color(0xFF16161F),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: isUser
              ? null
              : Border.all(color: const Color(0xFF262633)),
        ),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isUser && msg.synthesizedBy.isNotEmpty) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.psychology_outlined, size: 14, color: accent),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      '${_tr('synthesized_by')}: ${msg.synthesizedBy}',
                      style: TextStyle(
                          color: accent, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (msg.demoFallback) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(_tr('demo_badge'),
                          style: const TextStyle(
                              color: Colors.amber,
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
            ],
            SelectableText(
              msg.content,
              style: TextStyle(
                color: isUser ? Colors.white : Colors.white.withOpacity(0.92),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.copy, size: 17),
                  color: Colors.white54,
                  tooltip: _tr('copy'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: msg.content));
                    if (mounted) showSnack(context, _tr('copied'));
                  },
                ),
                if (isUser)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    color: Colors.white54,
                    tooltip: _tr('edit_resend'),
                    onPressed: _busy ? null : () => _editResend(msg),
                  ),
                if (!isUser && isLast)
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 17),
                    color: Colors.white54,
                    tooltip: _tr('regenerate'),
                    onPressed: _busy ? null : _regenerate,
                  ),
                if (!isUser && msg.activityId != null)
                  TextButton.icon(
                    icon: const Icon(Icons.query_stats, size: 16),
                    label: Text(_tr('view_brain'),
                        style: const TextStyle(fontSize: 11)),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => BrainActivityScreen(
                            highlightId: msg.activityId))),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showConversations() {
    final store = context.services.store;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.add_comment_outlined),
                  title: Text(_tr('new_chat')),
                  onTap: () {
                    store.createConversation();
                    Navigator.pop(ctx);
                  },
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: store.conversations.map((c) {
                      final active = c.id == store.activeConversationId;
                      return ListTile(
                        leading: Icon(active ? Icons.chat : Icons.chat_bubble_outline,
                            color: active
                                ? Theme.of(context).colorScheme.primary
                                : null),
                        title: Text(c.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(fmtTime(c.updatedAt),
                            style: const TextStyle(color: Colors.white38)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => store.deleteConversation(c.id),
                        ),
                        onTap: () {
                          store.selectConversation(c.id);
                          Navigator.pop(ctx);
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Factory indirection for CancelToken (kept tiny for analyzer cleanliness).
dynamic _tokenFactory() {
  // ignore: avoid_dynamic_calls
  return _createCancelToken();
}

dynamic _createCancelToken() {
  // Resolved lazily through brain_chat_service import below.
  return _cancelTokenImpl();
}
_cancelTokenImpl();
}
