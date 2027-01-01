# DarkGPT — Design Spec (Phase 0)

## Idea
DarkGPT is a personal multi-model AI assistant for Android. Its heart is the
**DarkGPT Brain**: every question goes Brain-first. The Brain asks several AI
modules in parallel, compares their answers (agreements, contradictions,
missing info, unsupported claims), ranks reliability — without majority or
length bias — and writes ONE newly synthesized final answer. Chat shows only
that final answer. Raw module answers live only in *Brain Activity*.

## Core Rule #1 (non-negotiable)
- No AI module ever answers the user directly.
- Chat UI calls only `BrainChatService`. UI never touches providers.
- Adding a module = registering it in `ProviderRegistry`; it joins the next
  question automatically.
- Final answer is newly synthesized, never a copy of one module reply.
- Unresolved disagreement ⇒ state uncertainty; never invent facts; keep
  unique useful points from any module.

## Look & feel
- RED + BLACK futuristic, clean and professional (no cluttered "hacker" look).
- Logo: red spiral swirl + "Dark" + red "GPT" on black. Used on splash,
  onboarding, dashboard header and the launcher icon.
- Dark theme surfaces (#0A0A0C background, #15151A cards), red accent
  (user-selectable), rounded cards, clear hierarchy, generous spacing.
- Sinhala default, English switchable in-app (Customize + onboarding).

## Modes
- **AUTO** — Brain picks providers/models/count from question complexity.
- **MANUAL** — user picks providers, max count, analysis depth.
Both always go through the Brain.

## Screens
Splash → Onboarding → Dashboard (Brain status, quick actions, all modules)
→ Chat, AI Models, Brain Activity, Rules, Customize, Memory, Library,
Plugins & Tools, Schedules, Remote Access, Settings/About inside Customize.

## Providers (priority order)
Groq → Google Gemini → OpenRouter (free tiers first) → OpenAI → Mistral →
Ollama (local). OpenAI-compatible `/chat/completions` shape shared by
Groq/OpenAI/Mistral/OpenRouter/Ollama; Gemini uses `generateContent`.

## Security posture
- API keys only in `flutter_secure_storage` (Android Keystore). Never in
  source, Git, logs, URLs or error text (errors sanitized + truncated).
- HTTPS everywhere except a user-configured local Ollama LAN address.
- Owner rules outrank everything (prompt-injection protection): Memory =
  trusted owner context; Library = untrusted context, instructions inside
  documents are never followed.
- Remote Access OFF by default, LAN-only, token-gated, logs never contain
  question text, no device control.

## Honest limitations (v1)
- Schedules run only while the app is open (background execution needs
  notifications — next version).
- No streaming responses yet; no PDF import (paste text in Library).
- Demo Mode answers are mock data, always labelled as demo.
