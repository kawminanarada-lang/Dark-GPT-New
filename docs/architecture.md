# DarkGPT — Architecture

Layered, dependency-inward. The Brain core is pure Dart (no Flutter imports)
so it is unit-testable with `flutter test` and even plain `dart`.

```
UI (lib/ui) ──► AppStore / screens (ChangeNotifier state)
   │
BrainChatService (lib/services) ── single chat entry point (Rule #1)
   │
BrainOrchestrator (lib/core) ── pipeline: select → parallel ask →
   │                              analyze → rank → synthesize → one answer
   ├── ProviderRegistry ── AiProvider adapters (lib/services/providers)
   ├── Analyzer (heuristic, pure Dart)
   ├── SynthesisPromptBuilder (hard rules always present)
   └── FallbackMerger (deterministic, labelled demo)
Plugins (Calculator, DateTime) run locally ──► tool observations into Brain
RemoteService (dart:io HttpServer) ──► BrainChatService only
SchedulerService ──► BrainChatService only
Storage: SharedPreferences (JSON) for app data; flutter_secure_storage
(Android Keystore) for API keys + remote token.
```

## Key abstractions
- `AiProvider` interface: `ask`, `testConnection`, `listModels`.
  Providers never leak their API shape upward.
- `ProviderRegistry`: the only place modules are added. Brain reads the
  enabled subset at question time, so a newly registered module joins the
  next question automatically (Rule #1, tested).
- `BrainOrchestrator`: parallel asks with per-provider timeout (~60 s),
  partial-failure tolerance, heuristic analysis (token-overlap agreement
  clustering, negation/antonym contradiction flags, unique-point capture,
  reliability ranking that is neither majority- nor length-based),
  synthesis prompt building, deterministic fallback merge when no
  synthesizer is available (flagged `demoFallback = true`).
- `BrainChatService`: builds the `BrainRequest` from settings (personality,
  owner rules by priority/scope, trusted memory, untrusted library snippets,
  enabled plugin observations), runs the orchestrator, persists chat +
  Brain Activity record. UI and Remote/Schedules call only this.

## Persistence choice
SharedPreferences with a single versioned JSON document (`darkgpt_store_v1`)
for settings/conversations/rules/memory/library/schedules/plugins/activity.
Justification: single-user local app, modest data sizes, zero native DB
setup risk, easy export/clear. Secrets are the exception and live only in
Keystore-backed secure storage.

## Security notes
- Keys fetched per request via `SecureKeyStore`; adapters receive a
  `Future<String?>` key provider, never persist keys themselves.
- All provider errors pass `sanitizeError()` (key-shaped tokens stripped,
  URLs stripped, truncated to 240 chars) before UI/log exposure.
- Manifest: INTERNET permission, label "DarkGPT", `usesCleartextTraffic`
  enabled only because user-configured Ollama may be plain HTTP on LAN.
