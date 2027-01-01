/// Personality presets + response style fragments used in Brain prompts.

const Map<String, String> kPersonalityLabels = {
  'default': 'Default',
  'friendly': 'Friendly',
  'expert': 'Expert',
  'creative': 'Creative',
  'teacher': 'Teacher',
};

String personalityFragment(String id) {
  switch (id) {
    case 'friendly':
      return 'Be warm, friendly and conversational, like a helpful friend. Keep the tone relaxed.';
    case 'expert':
      return 'Be precise and expert-level: accurate terminology, no filler, prioritize correctness and depth.';
    case 'creative':
      return 'Be imaginative and expressive while staying accurate. Offer vivid examples and fresh angles.';
    case 'teacher':
      return 'Teach step by step: explain the reasoning simply, give a small example, and check understanding gently.';
    default:
      return 'Be clear, helpful and balanced.';
  }
}

String styleFragment(String style, String length) {
  final s = switch (style) {
    'concise' => 'Keep the answer concise and to the point.',
    'detailed' => 'Give a thorough, detailed answer with context.',
    _ => 'Give a balanced answer: enough detail, no padding.',
  };
  final l = switch (length) {
    'short' => 'Prefer a short response.',
    'long' => 'A longer, in-depth response is welcome.',
    _ => 'Prefer a medium-length response.',
  };
  return '$s $l';
}

String languageInstruction(String language) {
  return language == 'en'
      ? 'Answer the user in English.'
      : 'Answer the user in Sinhala (respond in the Sinhala language).';
}
