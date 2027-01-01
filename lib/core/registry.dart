import 'provider.dart';

/// The single place AI modules are added (Core Rule #1).
///
/// Registering a provider here is the ONLY step needed for a new module to
/// join the Brain: the orchestrator reads the registry on every question,
/// so a newly registered module is automatically included from the next
/// question onward.
class ProviderRegistry {
  final List<AiProvider> _providers = [];

  void register(AiProvider provider) {
    _providers.removeWhere((p) => p.id == provider.id);
    _providers.add(provider);
  }

  void unregister(String id) => _providers.removeWhere((p) => p.id == id);

  void clear() => _providers.clear();

  bool contains(String id) => _providers.any((p) => p.id == id);

  AiProvider? byId(String id) {
    for (final p in _providers) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Registration order == priority order (Groq, Gemini, OpenRouter, ...).
  List<AiProvider> get all => List.unmodifiable(_providers);

  List<String> get ids => _providers.map((p) => p.id).toList();

  /// Providers the Brain may ask right now: registered AND (if an enabled
  /// set is known) currently enabled in settings. Disabled modules are
  /// never asked (Rule #1 gateway test).
  List<AiProvider> eligible({Set<String>? enabledProviderIds}) {
    if (enabledProviderIds == null) return all;
    return _providers.where((p) => enabledProviderIds.contains(p.id)).toList();
  }
}
