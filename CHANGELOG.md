# Changelog

## 1.0.0 — first working build

### Added
- DarkGPT Brain gateway (Core Rule #1): `ProviderRegistry`,
  `BrainOrchestrator` (pure Dart), heuristic analyzer, synthesis prompt
  hard rules, deterministic labelled fallback merge, Demo Mode mock modules.
- Providers: Groq, Google Gemini, OpenRouter, OpenAI, Mistral, Ollama
  (JSON/REST adapters; OpenAI-compatible + Gemini shapes).
- Screens: Splash, Onboarding, Dashboard, Chat (AUTO/MANUAL, multiple
  conversations, copy, edit & resend, regenerate, export, cancel, live
  pipeline steps), AI Models manager, Brain Activity, Rules Manager,
  Customize, Memory, Library, Plugins & Tools, Schedules, Remote Access.
- Security: `flutter_secure_storage` for API keys + remote token,
  sanitized provider errors, owner-rules priority with prompt-injection
  protection, untrusted library context, LAN-only token-gated remote server.
- Local plugins: Calculator (safe recursive-descent parser) and Date & Time,
  with permission switches, Run Test and execution logs.
- Unit tests first for: parallel ask, failure/timeout tolerance, synthesis
  prompt hard rules, Rule #1 gateway (auto-join, disabled skipped, MANUAL
  subset via Brain, synthesis ≠ copy), calculator safety, adapter parsing
  and error sanitization.
- CI: GitHub Actions builds and verifies the release APK (aapt2 badging:
  package/label/icon) and publishes it to `dist/DarkGPT.apk`
  (release build signed with the debug key so it installs anywhere;
  attach your own keystore for store releases).

### Known limitations
- Schedules run only while the app is open (background notifications next version).
- No streaming; no PDF import (paste text in Library instead).
