# DarkGPT — Implementation Plan (Phases 0–6)

Build environment note: this sandbox cannot reach Google/Gradle/pub.dev
hosts directly, so the APK is built by GitHub Actions (`.github/workflows/build.yml`,
Flutter 3.24.5 + JDK 17) and the verified APK is committed back to `dist/DarkGPT.apk`.

- **Phase 0** — workspace inspection, design/architecture notes, scaffold.
  ✔ done in this commit set.
- **Phase 1** — provider adapters (Groq/Gemini/OpenRouter/OpenAI/Mistral/Ollama),
  secure key storage, Models screen, Chat with AUTO/MANUAL, Demo Mode mocks.
- **Phase 2** — Brain Activity UI, Rules Manager (scope/priority), Customize
  (name, personality presets, language, accent, synthesizer, data controls).
- **Phase 3** — Memory (trusted) + Library (untrusted retrieval) contexts.
- **Phase 4** — Plugins (Calculator safe parser, Date & Time) with run-log,
  Schedules (runs while app open + Run now), Remote Access (LAN, token).
- **Phase 5** — Sinhala/English completeness, empty/error/offline states.
- **Phase 6** — `flutter analyze` clean, `flutter test` green, APK build in
  CI, aapt2 badging verification (package/label/icon), APK copied to `dist/`.

## Test-first areas (TDD)
Core Brain logic written against tests first:
parallel ask, failure tolerance, synthesis prompt hard rules, Rule #1
gateway (new module auto-joins, disabled skipped, MANUAL subset via Brain,
synthesis ≠ copy), calculator parser safety/precedence.
