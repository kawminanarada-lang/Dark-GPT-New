import 'package:flutter/material.dart';

import '../app.dart';
import '../strings.dart';
import '../widgets/logo.dart';
import 'dashboard_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _goNext());
  }

  Future<void> _goNext() async {
    await Future<void>.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    final onboarded = context.services.store.settings.onboarded;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => onboarded ? const DashboardScreen() : const OnboardingScreen(),
    ));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final lang = services.store.settings.language;
    final accent = Color(services.store.settings.accentColor);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 0.9,
            colors: [Color(0xFF1A0508), Color(0xFF050507)],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DarkLogo(size: 128, accent: accent),
                  const SizedBox(height: 18),
                  Text(tr(lang, 'tagline'),
                      style: const TextStyle(color: Colors.white54, fontSize: 14)),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: accent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
