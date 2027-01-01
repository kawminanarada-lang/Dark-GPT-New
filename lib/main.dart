import 'package:flutter/material.dart';

import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = AppServices.create();
  await services.store.load();
  // Foreground scheduler: runs due schedules while the app is open.
  services.scheduler.start();
  runApp(DarkGptApp(services: services));
}
