import '../core/brain_models.dart';
import '../core/rules.dart';
import 'provider_catalog.dart';

String newId(String prefix) =>
    '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${DateTime.now().hashCode.abs() % 100000}';

class AppSettings {
  String assistantName;
  String personality; // preset id
  String customInstructions;
  String responseStyle; // concise|balanced|detailed
  String responseLength; // short|medium|long
  String language; // 'si' | 'en'
  int accentColor; // ARGB
  String defaultMode; // 'auto' | 'manual'
  String synthesizerProviderId; // '' = none/auto
  bool demoMode;
  bool onboarded;
  String projectName;

  AppSettings({
    this.assistantName = 'Dark',
    this.personality = 'default',
    this.customInstructions = '',
    this.responseStyle = 'balanced',
    this.responseLength = 'medium',
    this.language = 'si',
    this.accentColor = 0xFFE8112D,
    this.defaultMode = 'auto',
    this.synthesizerProviderId = '',
    this.demoMode = true,
    this.onboarded = false,
    this.projectName = 'personal',
  });

  Map<String, dynamic> toJson() => {
        'assistantName': assistantName,
        'personality': personality,
        'customInstructions': customInstructions,
        'responseStyle': responseStyle,
        'responseLength': responseLength,
        'language': language,
        'accentColor': accentColor,
        'defaultMode': defaultMode,
        'synthesizerProviderId': synthesizerProviderId,
        'demoMode': demoMode,
        'onboarded': onboarded,
        'projectName': projectName,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        assistantName: j['assistantName'] as String? ?? 'Dark',
        personality: j['personality'] as String? ?? 'default',
        customInstructions: j['customInstructions'] as String? ?? '',
        responseStyle: j['responseStyle'] as String? ?? 'balanced',
        responseLength: j['responseLength'] as String? ?? 'medium',
        language: j['language'] as String? ?? 'si',
        accentColor: (j['accentColor'] as num?)?.toInt() ?? 0xFFE8112D,
        defaultMode: j['defaultMode'] as String? ?? 'auto',
        synthesizerProviderId: j['synthesizerProviderId'] as String? ?? '',
        demoMode: j['demoMode'] as bool? ?? true,
        onboarded: j['onboarded'] as bool? ?? false,
        projectName: j['projectName'] as String? ?? 'personal',
      );
}

class ChatMessage {
  final String id;
  final String role; // 'user' | 'assistant'
  String content;
  final DateTime createdAt;
  String synthesizedBy;
  bool demoFallback;
  final String? activityId;

  ChatMessage({
    String? id,
    required this.role,
    required this.content,
    DateTime? createdAt,
    this.synthesizedBy = '',
    this.demoFallback = false,
    this.activityId,
  })  : id = id ?? newId('msg'),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'synthesizedBy': synthesizedBy,
        'demoFallback': demoFallback,
        'activityId': activityId,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String?,
        role: j['role'] as String? ?? 'user',
        content: j['content'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        synthesizedBy: j['synthesizedBy'] as String? ?? '',
        demoFallback: j['demoFallback'] as bool? ?? false,
        activityId: j['activityId'] as String?,
      );
}

class Conversation {
  final String id;
  String title;
  final DateTime createdAt;
  DateTime updatedAt;
  List<ChatMessage> messages;

  Conversation({
    String? id,
    required this.title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<ChatMessage>? messages,
  })  : id = id ?? newId('conv'),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now(),
        messages = messages ?? [];

  String get lastQuestion {
    for (final m in messages.reversed) {
      if (m.role == 'user') return m.content;
    }
    return '';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as String?,
        title: j['title'] as String? ?? 'New chat',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
        messages: ((j['messages'] as List?) ?? [])
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class MemoryItem {
  final String id;
  String text;
  final DateTime createdAt;
  DateTime updatedAt;
  MemoryItem({String? id, required this.text, DateTime? createdAt, DateTime? updatedAt})
      : id = id ?? newId('mem'),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };
  factory MemoryItem.fromJson(Map<String, dynamic> j) => MemoryItem(
        id: j['id'] as String?,
        text: j['text'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
      );
}

class LibraryDoc {
  final String id;
  String title;
  String text;
  final DateTime createdAt;
  DateTime updatedAt;
  LibraryDoc({String? id, required this.title, required this.text, DateTime? createdAt, DateTime? updatedAt})
      : id = id ?? newId('doc'),
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };
  factory LibraryDoc.fromJson(Map<String, dynamic> j) => LibraryDoc(
        id: j['id'] as String?,
        title: j['title'] as String? ?? '',
        text: j['text'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
      );
}

class PluginLogEntry {
  final DateTime at;
  final String summary;
  PluginLogEntry(this.summary, {DateTime? at}) : at = at ?? DateTime.now();
  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'summary': summary};
  factory PluginLogEntry.fromJson(Map<String, dynamic> j) =>
      PluginLogEntry(j['summary'] as String? ?? '',
          at: DateTime.tryParse(j['at'] as String? ?? ''));
}

class PluginState {
  final String id; // 'calculator' | 'datetime'
  bool enabled;
  List<PluginLogEntry> log;
  PluginState(this.id, {this.enabled = true, List<PluginLogEntry>? log})
      : log = log ?? [];
  Map<String, dynamic> toJson() =>
      {'id': id, 'enabled': enabled, 'log': log.map((e) => e.toJson()).toList()};
  factory PluginState.fromJson(Map<String, dynamic> j) => PluginState(
        j['id'] as String? ?? '',
        enabled: j['enabled'] as bool? ?? true,
        log: ((j['log'] as List?) ?? [])
            .map((e) => PluginLogEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class ScheduleItem {
  final String id;
  String title;
  String time; // HH:mm 24h
  String question;
  bool enabled;
  String lastRunKey; // yyyy-MM-dd of last run
  ScheduleItem({
    String? id,
    required this.title,
    required this.time,
    required this.question,
    this.enabled = true,
    this.lastRunKey = '',
  }) : id = id ?? newId('sched');

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'time': time,
        'question': question,
        'enabled': enabled,
        'lastRunKey': lastRunKey,
      };
  factory ScheduleItem.fromJson(Map<String, dynamic> j) => ScheduleItem(
        id: j['id'] as String?,
        title: j['title'] as String? ?? '',
        time: j['time'] as String? ?? '09:00',
        question: j['question'] as String? ?? '',
        enabled: j['enabled'] as bool? ?? true,
        lastRunKey: j['lastRunKey'] as String? ?? '',
      );
}

class BrainActivityRecord {
  final String id;
  final String question;
  final DateTime createdAt;
  final BrainResult result;
  final String source; // chat | schedule | remote
  BrainActivityRecord({
    String? id,
    required this.question,
    DateTime? createdAt,
    required this.result,
    this.source = 'chat',
  })  : id = id ?? newId('act'),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'question': question,
        'createdAt': createdAt.toIso8601String(),
        'source': source,
        'result': result.toJson(),
      };
  factory BrainActivityRecord.fromJson(Map<String, dynamic> j) =>
      BrainActivityRecord(
        id: j['id'] as String?,
        question: j['question'] as String? ?? '',
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        source: j['source'] as String? ?? 'chat',
        result: BrainResult.fromJson(
            Map<String, dynamic>.from((j['result'] as Map?) ?? {})),
      );
}

/// Re-exported convenience for screens.
typedef RuleList = List<OwnerRule>;
