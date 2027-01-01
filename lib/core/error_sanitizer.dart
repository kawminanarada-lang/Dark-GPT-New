/// Strips anything secret-shaped from provider errors before the text can
/// reach logs, UI or chat, then truncates. API keys must never appear in
/// error messages, URLs that get logged, or thrown strings.

final RegExp _keyLike = RegExp(
  r'(sk-[A-Za-z0-9_\-]{8,}|AIza[A-Za-z0-9_\-]{10,}|gsk_[A-Za-z0-9_\-]{8,}|xox[bpas]-[A-Za-z0-9\-]{8,}|[A-Za-z0-9_\-]{40,})',
);
final RegExp _urlQuery = RegExp(r'(\S+)\?\S*');
final RegExp _authHeader = RegExp(r'authorization\s*:\s*\S+(\s+\S+)?', caseSensitive: false);
final RegExp _bearer = RegExp(r'bearer\s+\S+', caseSensitive: false);

String sanitizeErrorText(Object error, {int maxLen = 240}) {
  var s = error.toString();
  s = s.replaceAll(_authHeader, 'Authorization: [removed]');
  s = s.replaceAll(_bearer, 'Bearer [removed]');
  s = s.replaceAllMapped(_urlQuery, (m) => '${m[1]}?[removed]');
  s = s.replaceAll(_keyLike, '[removed]');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.length > maxLen) {
    s = '${s.substring(0, maxLen - 1)}…';
  }
  return s.isEmpty ? 'Unknown provider error' : s;
}
