import 'dart:async';

import '../data/models.dart';
import 'app_store.dart';
import 'brain_chat_service.dart';

/// Foreground scheduler: while the app is open, checks every 20 seconds
/// whether an enabled schedule's HH:mm time has arrived, then runs its
/// question through the Brain. Honest limitation (shown in UI/README):
/// true background execution needs notifications — planned next version.
class SchedulerService {
  final AppStore store;
  final BrainChatService brain;
  Timer? _timer;
  bool running = false;

  SchedulerService(this.store, this.brain);

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 20), (_) => tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  static String dayKey(DateTime n) =>
      '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';

  static String hhmm(DateTime n) =>
      '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';

  Future<void> tick() async {
    if (running) return;
    final now = DateTime.now();
    for (final s in store.schedules) {
      if (!s.enabled) continue;
      if (s.time != hhmm(now)) continue;
      if (s.lastRunKey == dayKey(now)) continue;
      s.lastRunKey = dayKey(now);
      await store.save();
      await runSchedule(s);
    }
  }

  Future<void> runSchedule(ScheduleItem s) async {
    if (running) return;
    running = true;
    try {
      s.lastRunKey = dayKey(DateTime.now());
      await brain.askInConversation(
        title: '⏰ ${s.title}',
        question: s.question,
        source: 'schedule',
      );
      await store.save();
    } catch (_) {
      // Errors stay visible in the Schedules screen log area via store;
      // never crash the scheduler loop.
    } finally {
      running = false;
    }
  }
}
