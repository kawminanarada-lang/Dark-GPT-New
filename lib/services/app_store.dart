import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/rules.dart';
import '../data/models.dart';
import '../data/provider_catalog.dart';

/// Single app-state holder. UI reads through this store; BrainChatService
/// is the only path from store data to AI providers.
///
/// Persistence: one versioned JSON document in SharedPreferences
/// (single-user local app; see docs/architecture.md for justification).
/// Secrets never enter this store — they live in SecureKeyStore.
class AppStore extends ChangeNotifier {
  static const _prefsKey = 'darkgpt_store_v1';

  AppSettings settings = AppSettings();
  List<ProviderConfig> providers = [];
  List<Conversation> conversations = [];
  List<OwnerRule> rules = [];
  List<MemoryItem> memories = [];
  List<LibraryDoc> library = [];
  List<PluginState> plugins = [];
  List<ScheduleItem> schedules = [];
  List<BrainActivityRecord> activity = [];
  List<String> remoteLogs = [];
  bool loaded = false;
  String? activeConversationId;

  AppStore() {
    providers = kProviderCatalog.map(ProviderConfig.defaultFor).toList();
    plugins = [PluginState('calculator'), PluginState('datetime')];
  }

  // ---------- persistence ----------
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        settings = AppSettings.fromJson(
            Map<String, dynamic>.from((j['settings'] as Map?) ?? {}));
        final provList = ((j['providers'] as List?) ?? []).map((e) =>
            ProviderConfig.fromJson(Map<String, dynamic>.from(e as Map)));
        for (final p in provList) {
          final idx = providers.indexWhere((x) => x.id == p.id);
          if (idx >= 0) providers[idx] = p;
        }
        conversations = ((j['conversations'] as List?) ?? [])
            .map((e) => Conversation.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        rules = ((j['rules'] as List?) ?? [])
            .map((e) => OwnerRule.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        memories = ((j['memories'] as List?) ?? [])
            .map((e) => MemoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        library = ((j['library'] as List?) ?? [])
            .map((e) => LibraryDoc.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        final plugList = ((j['plugins'] as List?) ?? [])
            .map((e) => PluginState.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        for (final p in plugList) {
          final idx = plugins.indexWhere((x) => x.id == p.id);
          if (idx >= 0) plugins[idx] = p;
        }
        schedules = ((j['schedules'] as List?) ?? [])
            .map((e) => ScheduleItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        activity = ((j['activity'] as List?) ?? [])
            .map((e) => BrainActivityRecord.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList();
        remoteLogs = ((j['remoteLogs'] as List?) ?? [])
            .map((e) => e.toString())
            .toList();
        activeConversationId = j['activeConversationId'] as String?;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('store load failed: $e');
    }
    if (conversations.isEmpty) {
      final c = Conversation(title: 'New chat');
      conversations.add(c);
      activeConversationId = c.id;
    }
    loaded = true;
    notifyListeners();
    await persist();
  }

  Future<void> persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'version': 1,
        'settings': settings.toJson(),
        'providers': providers.map((p) => p.toJson()).toList(),
        'conversations': conversations.map((c) => c.toJson()).toList(),
        'rules': rules.map((r) => r.toJson()).toList(),
        'memories': memories.map((m) => m.toJson()).toList(),
        'library': library.map((d) => d.toJson()).toList(),
        'plugins': plugins.map((p) => p.toJson()).toList(),
        'schedules': schedules.map((s) => s.toJson()).toList(),
        'activity': activity.map((a) => a.toJson()).toList(),
        'remoteLogs': remoteLogs.take(100).toList(),
        'activeConversationId': activeConversationId,
      };
      await prefs.setString(_prefsKey, jsonEncode(data));
    } catch (e) {
      if (kDebugMode) debugPrint('store persist failed: $e');
    }
  }

  /// Public repaint trigger for callers outside the store.
  void touch() => notifyListeners();

  Future<void> save() async {
    notifyListeners();
    await persist();
  }

  // ---------- helpers ----------
  ProviderConfig providerConfig(String id) =>
      providers.firstWhere((p) => p.id == id);

  PluginState pluginState(String id) =>
      plugins.firstWhere((p) => p.id == id, orElse: () => PluginState(id));

  Conversation? conversationById(String id) {
    for (final c in conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  Conversation get activeConversation =>
      conversationById(activeConversationId ?? '') ??
      conversations.first;

  BrainActivityRecord? activityById(String id) {
    for (final a in activity) {
      if (a.id == id) return a;
    }
    return null;
  }

  int get enabledProviderCount => providers.where((p) => p.enabled).length;

  // ---------- conversations ----------
  Conversation createConversation([String? title]) {
    final c = Conversation(title: title ?? 'New chat');
    conversations.insert(0, c);
    activeConversationId = c.id;
    notifyListeners();
    persist();
    return c;
  }

  void selectConversation(String id) {
    activeConversationId = id;
    notifyListeners();
    persist();
  }

  void deleteConversation(String id) {
    conversations.removeWhere((c) => c.id == id);
    if (conversations.isEmpty) {
      final c = Conversation(title: 'New chat');
      conversations.add(c);
    }
    if (activeConversationId == id) {
      activeConversationId = conversations.first.id;
    }
    notifyListeners();
    persist();
  }

  ChatMessage addMessage(String conversationId, String role, String content) {
    final conv = conversationById(conversationId);
    final msg = ChatMessage(role: role, content: content);
    if (conv != null) {
      conv.messages.add(msg);
      conv.updatedAt = DateTime.now();
      if (role == 'user' &&
          (conv.title == 'New chat' || conv.title.isEmpty)) {
        conv.title = content.length > 36
            ? '${content.substring(0, 36)}…'
            : content;
      }
    }
    notifyListeners();
    persist();
    return msg;
  }

  /// Edit & resend: truncate everything from [messageId] onward, replace
  /// the user text, drop the old answer (a fresh Brain run follows).
  void truncateFrom(String conversationId, String messageId, String newText) {
    final conv = conversationById(conversationId);
    if (conv == null) return;
    final idx = conv.messages.indexWhere((m) => m.id == messageId);
    if (idx < 0) return;
    conv.messages = conv.messages.sublist(0, idx);
    conv.messages.add(ChatMessage(role: 'user', content: newText));
    conv.updatedAt = DateTime.now();
    notifyListeners();
    persist();
  }

  void addActivity(BrainActivityRecord rec) {
    activity.insert(0, rec);
    if (activity.length > 100) activity = activity.take(100).toList();
    notifyListeners();
    persist();
  }

  void addRemoteLog(String line) {
    remoteLogs.insert(0, line);
    if (remoteLogs.length > 100) remoteLogs = remoteLogs.take(100).toList();
    notifyListeners();
    persist();
  }

  // ---------- rule / memory / library / schedule CRUD ----------
  void upsertRule(OwnerRule rule) {
    final i = rules.indexWhere((r) => r.id == rule.id);
    if (i >= 0) {
      rules[i] = rule;
    } else {
      rules.add(rule);
    }
    notifyListeners();
    persist();
  }

  void deleteRule(String id) {
    rules.removeWhere((r) => r.id == id);
    notifyListeners();
    persist();
  }

  void upsertMemory(MemoryItem m) {
    final i = memories.indexWhere((x) => x.id == m.id);
    if (i >= 0) {
      memories[i].text = m.text;
      memories[i].updatedAt = DateTime.now();
    } else {
      memories.insert(0, m);
    }
    notifyListeners();
    persist();
  }

  void deleteMemory(String id) {
    memories.removeWhere((m) => m.id == id);
    notifyListeners();
    persist();
  }

  void upsertDoc(LibraryDoc d) {
    final i = library.indexWhere((x) => x.id == d.id);
    if (i >= 0) {
      library[i].title = d.title;
      library[i].text = d.text;
      library[i].updatedAt = DateTime.now();
    } else {
      library.insert(0, d);
    }
    notifyListeners();
    persist();
  }

  void deleteDoc(String id) {
    library.removeWhere((d) => d.id == id);
    notifyListeners();
    persist();
  }

  void upsertSchedule(ScheduleItem s) {
    final i = schedules.indexWhere((x) => x.id == s.id);
    if (i >= 0) {
      schedules[i] = s;
    } else {
      schedules.add(s);
    }
    notifyListeners();
    persist();
  }

  void deleteSchedule(String id) {
    schedules.removeWhere((s) => s.id == id);
    notifyListeners();
    persist();
  }

  void logPlugin(String pluginId, String summary) {
    final p = pluginState(pluginId);
    p.log.insert(0, PluginLogEntry(summary));
    if (p.log.length > 50) p.log = p.log.take(50).toList();
    notifyListeners();
    persist();
  }

  Future<void> clearChats() async {
    conversations = [Conversation(title: 'New chat')];
    activity = [];
    activeConversationId = conversations.first.id;
    notifyListeners();
    await persist();
  }

  Future<void> clearAllData(SecureKeyStoreCleaner cleaner) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    await cleaner();
    settings = AppSettings();
    providers = kProviderCatalog.map(ProviderConfig.defaultFor).toList();
    conversations = [Conversation(title: 'New chat')];
    activeConversationId = conversations.first.id;
    rules = [];
    memories = [];
    library = [];
    plugins = [PluginState('calculator'), PluginState('datetime')];
    schedules = [];
    activity = [];
    remoteLogs = [];
    notifyListeners();
    await persist();
  }
}

typedef SecureKeyStoreCleaner = Future<void> Function();
