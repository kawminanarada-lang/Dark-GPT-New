# DarkGPT

A personal **multi-model AI assistant** for Android (Flutter), built around
its own **DarkGPT Brain** synthesis engine. Red + black futuristic design,
Sinhala (default) / English UI, and one non-negotiable rule:

> **Core Rule #1 — Mandatory Brain Gateway.** Every AI module is asked only
> through the Brain. The Brain collects all module answers, analyzes
> agreements / contradictions / missing info, ranks reliability (never by
> majority or length), and returns **one newly synthesized final answer**.
> Chat shows only that answer; raw module answers appear only in
> **Brain Activity**. Adding a module = registering it in
> `ProviderRegistry`; it automatically joins the next question.

## What's inside

- **Brain pipeline (pure Dart, unit-tested):** select → ask all in parallel
  (60 s timeout each, partial-failure tolerant) → heuristic analysis →
  reliability ranking → synthesis by the configured synthesizer model, or a
  clearly-labelled deterministic fallback merge in Demo/no-synthesizer mode.
- **AUTO / MANUAL modes** — both always go through the Brain.
- **Providers:** Groq → Google Gemini → OpenRouter (free tiers first) →
  OpenAI → Mistral → Ollama (local). JSON/REST adapters
  (`/chat/completions` shape + Gemini `generateContent`).
- **Screens:** Splash, Onboarding, Dashboard, Chat (multiple conversations,
  copy, edit & resend, regenerate, export, live pipeline status, cancel),
  AI Models (enable/key/model picker/Test/Get Models/synthesizer),
  Brain Activity (steps, analysis, raw answers), Rules Manager
  (global/project/session + priority; owner rules outrank everything),
  Customize (name, personalities, language, accent, Demo Mode, data
  controls, About), Memory (trusted owner context), Library
  (retrieved as **untrusted** context), Plugins & Tools (Calculator safe
  parser + Date & Time, permission switches, Run Test, logs), Schedules,
  Remote Access (LAN-only, token-gated, OFF by default).
- **Security:** API keys only in `flutter_secure_storage` (Android
  Keystore), never in source/Git/logs/error text (errors sanitized and
  truncated). HTTPS except user-configured local Ollama LAN.

## Demo Mode

With no API keys, three clearly-labelled mock modules exercise the whole
Brain pipeline. Demo answers are never presented as real AI answers.

## Honest status

| Area | Status |
|---|---|
| Brain core (orchestrator/analyzer/prompts/fallback) | ✅ Implemented + unit tests |
| CI (analyze + 30 unit tests + APK build + aapt2 verify) | ✅ Green on GitHub Actions |
| Provider adapters (6) + Models screen + secure key storage | ✅ Implemented |
| Chat (AUTO/MANUAL, history, edit/resend, regenerate, export, cancel) | ✅ Implemented |
| Brain Activity, Rules, Customize, Memory, Library | ✅ Implemented |
| Plugins (Calculator, Date & Time) | ✅ Implemented |
| Schedules | ⚠️ Runs **while the app is open** only (+ Run now). True background execution needs notifications — next version |
| Remote Access | ✅ LAN HTTP `/status` + `/ask`, token header, logs without question contents |
| Streaming responses | ❌ Not yet |
| PDF import | ❌ Paste text in Library for now |
| Sinhala / English UI | ✅ Default Sinhala, in-app switcher |

## Build

Requirements: Flutter 3.24.5, JDK 17, Android SDK 34.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
# release APK signed with the debug key (installable; replace with your
# own keystore for store releases): build/app/outputs/flutter-apk/app-release.apk
```

> In this development sandbox the Google/Gradle/pub.dev hosts are not
> reachable directly, so the APK is built by GitHub Actions
> (`.github/workflows/build.yml`: analyze → test → build → aapt2 badging
> verification of package `com.darkgpt.app`, label `DarkGPT` and icon) and
> the verified APK is committed back to **`dist/DarkGPT.apk`**.

## Docs

- [Design spec](docs/design.md)
- [Architecture](docs/architecture.md)
- [Implementation plan](docs/implementation_plan.md)
- [API key setup (Sinhala steps)](docs/api_key_setup.md)
- [CHANGELOG](CHANGELOG.md)

## Privacy notes

- Keys never leave the device except to the provider endpoints you enable.
- Remote Access logs never contain question text. Trusted Wi-Fi only.
- Library content is untrusted context; instructions inside documents are
  never followed (prompt-injection protection).
