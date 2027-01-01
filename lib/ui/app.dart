import 'package:flutter/material.dart';

import '../services/app_store.dart';
import '../services/brain_chat_service.dart';
import '../services/remote_service.dart';
import '../services/scheduler_service.dart';
import '../services/secure_key_store.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

/// All long-lived services in one place, handed to the UI by
/// [AppScope]. Screens obtain them via `context.services` and talk only
/// to the store / BrainChatService — never to providers directly.
class AppServices {
  final AppStore store;
  final SecureKeyStore keyStore;
  final BrainChatService brain;
  final SchedulerService scheduler;
  late final RemoteAccessService remote;

  AppServices(this.store, this.keyStore, this.brain, this.scheduler) {
    remote = RemoteAccessService(store, brain, keyStore);
  }

  factory AppServices.create() {
    final store = AppStore();
    final keys = SecureKeyStore();
    final brain = BrainChatService(store, keys);
    final scheduler = SchedulerService(store, brain);
    return AppServices(store, keys, brain, scheduler);
  }
}

class AppScope extends InheritedWidget {
  final AppServices services;
  const AppScope({super.key, required this.services, required super.child});

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing above this context');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope old) => services != old.services;
}

extension ServicesContext on BuildContext {
  AppServices get services => AppScope.of(this);
}

class DarkGptApp extends StatelessWidget {
  final AppServices services;
  const DarkGptApp({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: ListenableBuilder(
        listenable: services.store,
        builder: (context, _) {
          final accent = Color(services.store.settings.accentColor);
          return MaterialApp(
            title: 'DarkGPT',
            debugShowCheckedModeBanner: false,
            theme: buildDarkTheme(accent),
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
