import 'package:flutter/material.dart';

import '../app.dart';
import '../strings.dart';
import '../widgets/logo.dart';
import 'dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  Future<void> _finish() async {
    final store = context.services.store;
    store.settings.onboarded = true;
    await store.save();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final store = services.store;
    final lang = store.settings.language;
    final accent = Color(store.settings.accentColor);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(tr(lang, 'skip'),
                    style: const TextStyle(color: Colors.white54)),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _brainPage(lang, accent),
                  _languagePage(lang),
                  _demoPage(lang),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _page == i ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i ? accent : Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_page == 2) {
                      _finish();
                    } else {
                      _pages.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut);
                    }
                  },
                  child: Text(_page == 2
                      ? tr(lang, 'get_started')
                      : tr(lang, 'next')),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _brainPage(String lang, Color accent) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DarkLogo(size: 110, accent: accent),
          const SizedBox(height: 28),
          Text(tr(lang, 'onboard_brain_title'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center),
          const SizedBox(height: 14),
          Text(tr(lang, 'onboard_brain_desc'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.5)),
          const SizedBox(height: 22),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              Chip(label: Text('Groq')),
              Chip(label: Text('Gemini')),
              Chip(label: Text('OpenRouter')),
              Chip(label: Text('OpenAI')),
              Chip(label: Text('Mistral')),
              Chip(label: Text('Ollama')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _languagePage(String lang) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr(lang, 'onboard_lang_title'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(tr(lang, 'onboard_lang_desc'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.5)),
          const SizedBox(height: 26),
          _langTile('si', 'සිංහල', 'Sinhala (default)'),
          const SizedBox(height: 12),
          _langTile('en', 'English', 'English'),
        ],
      ),
    );
    // local helper below uses store
  }

  Widget _langTile(String code, String title, String sub) {
    final store = context.services.store;
    final selected = store.settings.language == code;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        setState(() => store.settings.language = code);
        store.save();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF14141C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : const Color(0xFF262633),
              width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.white38),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  Text(sub, style: const TextStyle(color: Colors.white54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _demoPage(String lang) {
    final store = context.services.store;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.science_outlined,
              size: 64, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 20),
          Text(tr(lang, 'onboard_demo_title'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Text(tr(lang, 'onboard_demo_desc'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, height: 1.5)),
          const SizedBox(height: 22),
          SwitchListTile(
            title: Text(tr(lang, 'demo_mode')),
            value: store.settings.demoMode,
            onChanged: (v) {
              setState(() => store.settings.demoMode = v);
              store.save();
            },
          ),
        ],
      ),
    );
  }
}
