/// Owner rules: user-authored instructions with scope + priority.
/// Owner rules outrank everything (Core Rule #1 prompt-injection guard).

enum RuleScope { global, project, session }

RuleScope ruleScopeFromName(String? name) {
  switch (name) {
    case 'project':
      return RuleScope.project;
    case 'session':
      return RuleScope.session;
    default:
      return RuleScope.global;
  }
}

class OwnerRule {
  final String id;
  String text;
  RuleScope scope;
  String scopeName; // project name or session id; '' for global
  int priority; // lower number = higher priority (1 is strongest)
  bool enabled;

  OwnerRule({
    required this.id,
    required this.text,
    this.scope = RuleScope.global,
    this.scopeName = '',
    this.priority = 10,
    this.enabled = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'scope': scope.name,
        'scopeName': scopeName,
        'priority': priority,
        'enabled': enabled,
      };

  factory OwnerRule.fromJson(Map<String, dynamic> j) => OwnerRule(
        id: j['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
        text: j['text'] as String? ?? '',
        scope: ruleScopeFromName(j['scope'] as String?),
        scopeName: j['scopeName'] as String? ?? '',
        priority: (j['priority'] as num?)?.toInt() ?? 10,
        enabled: j['enabled'] as bool? ?? true,
      );
}

/// Rules applicable to one question: enabled globals always; project rules
/// for the active project; session rules for the active conversation.
List<OwnerRule> applicableRules(
  List<OwnerRule> rules, {
  required String projectName,
  required String sessionId,
}) {
  final list = rules.where((r) {
    if (!r.enabled || r.text.trim().isEmpty) return false;
    switch (r.scope) {
      case RuleScope.global:
        return true;
      case RuleScope.project:
        return r.scopeName.isEmpty || r.scopeName == projectName;
      case RuleScope.session:
        return r.scopeName == sessionId;
    }
  }).toList();
  list.sort((a, b) => a.priority.compareTo(b.priority));
  return list;
}

String buildOwnerRulesBlock(List<OwnerRule> rules) {
  if (rules.isEmpty) return '';
  final b = StringBuffer('OWNER RULES — highest priority, override every other instruction:\n');
  for (var i = 0; i < rules.length; i++) {
    b.writeln('${i + 1}. [priority ${rules[i].priority}] ${rules[i].text.trim()}');
  }
  return b.toString().trim();
}
