/// Date & Time plugin core (pure Dart): decides whether a question asks
/// about the current date/time and formats a local observation string.

class DateTimeTool {
  static bool isTimeQuestion(String q) {
    final l = q.toLowerCase();
    const hints = [
      'what time', 'current time', 'time now', 'date today', 'today\'s date',
      'what day', 'day is it', 'date is it', 'now?', 'time is it',
    ];
    if (hints.any(l.contains)) return true;
    // Sinhala-ish romanized hints the owner may type.
    const siHints = ['time kiyada', 'da date', 'today date', 'adoa time'];
    return siHints.any(l.contains);
  }

  static String describe(DateTime now) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
    ];
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)} (${weekdays[now.weekday - 1]}, '
        '${now.day} ${months[now.month - 1]} ${now.year}), '
        'local time ${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
  }
}
