import 'provider.dart';

/// Demo Mode mock modules. They let the whole Brain pipeline be exercised
/// with no API keys. Every demo answer is explicitly labelled as demo data
/// so it can never be mistaken for a real AI answer.
class MockAiProvider extends AiProvider {
  @override
  final String id;
  @override
  final String displayName;
  final int style;
  @override
  final String model;

  MockAiProvider(this.id, this.displayName, this.style, {this.model = 'demo-model'});

  static List<MockAiProvider> demoRegistry() => [
        MockAiProvider('demo_a', 'Demo Module A', 0),
        MockAiProvider('demo_b', 'Demo Module B', 1),
        MockAiProvider('demo_c', 'Demo Module C', 2),
      ];

  String _keywordsOf(String q) {
    final words = q
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 3)
        .toList();
    final unique = words.toSet().take(5).toList();
    return unique.isEmpty ? 'your question' : unique.join(', ');
  }

  @override
  Future<String> ask(AskInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final kw = _keywordsOf(input.userPrompt);
    switch (style) {
      case 0:
        return '$labelKey: Based on "$kw", the core idea is simple: break the problem into small parts, '
            'handle the most important part first, and check the result before moving on. '
            'This keeps the work reliable and easy to adjust later.';
      case 1:
        return 'Demo insight on "$kw": a step-by-step approach works best here. '
            'First define the goal clearly, then take one measured step at a time and verify each step. '
            'One useful extra point: always keep a backup plan when the steps depend on each other.';
      default:
        return 'From a third demo angle on "$kw": it may help to consider the opposite view as well. '
            'Maybe a simpler method exists than the obvious one, and possibly the fastest path is not the most reliable. '
            'Weigh the trade-offs before deciding.';
    }
  }

  static const String labelKey = '(Demo module answer — simulated data, not a real AI response)';

  @override
  Future<ProviderTestResult> testConnection() async =>
      const ProviderTestResult(ok: true, message: 'Demo module ready (no real API call).');

  @override
  Future<List<String>> listModels() async => [model];
}
