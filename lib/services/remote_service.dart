import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'app_store.dart';
import 'brain_chat_service.dart';
import 'secure_key_store.dart';

/// Optional Remote Access: a tiny LAN-only HTTP server on the phone.
///
/// - OFF by default. Owner starts/stops it from the Remote screen.
/// - Every request needs header `X-DarkGPT-Token: <session token>`.
/// - Token can be rotated/revoked instantly; revoking stops the server.
/// - Access logs record attempts WITHOUT question contents.
/// - Answers come only from BrainChatService (Rule #1) — no device
///   control, no monitoring. Trusted Wi-Fi only.
class RemoteAccessService {
  final AppStore store;
  final BrainChatService brain;
  final SecureKeyStore keyStore;

  HttpServer? _server;
  String? _token;
  bool _busy = false;

  RemoteAccessService(this.store, this.brain, this.keyStore);

  bool get isRunning => _server != null;
  int get port => 8765;
  String? get token => _token;

  Future<String> lanAddress() async {
    try {
      final ifs = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (final i in ifs) {
        for (final a in i.addresses) {
          if (!a.isLoopback) return a.address;
        }
      }
    } catch (_) {/* fall through */}
    return '127.0.0.1';
  }

  String _newToken() {
    final rnd = math.Random.secure();
    final bytes = List<int>.generate(18, (_) => rnd.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> ensureToken() async {
    _token = await keyStore.getRemoteToken();
    if (_token == null || _token!.isEmpty) {
      _token = _newToken();
      await keyStore.setRemoteToken(_token!);
    }
  }

  Future<void> start() async {
    if (_server != null) return;
    await ensureToken();
    _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    store.addRemoteLog('${_stamp()} server started on port $port');
    _server!.listen(_handle);
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    store.addRemoteLog('${_stamp()} server stopped');
  }

  Future<void> rotateToken() async {
    _token = _newToken();
    await keyStore.setRemoteToken(_token!);
    store.addRemoteLog('${_stamp()} token rotated');
  }

  Future<void> revoke() async {
    await stop();
    _token = null;
    await keyStore.deleteRemoteToken();
    store.addRemoteLog('${_stamp()} token revoked, access disabled');
  }

  String _stamp() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(n.hour)}:${two(n.minute)}:${two(n.second)}';
  }

  bool _tokenOk(HttpRequest req) {
    final given = req.headers.value('x-darkgpt-token') ?? '';
    final expected = _token ?? '';
    if (expected.isEmpty || given.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < given.length; i++) {
      diff |= given.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<void> _handle(HttpRequest req) async {
    final path = req.uri.path;
    try {
      if (!_tokenOk(req)) {
        store.addRemoteLog('${_stamp()} ${req.method} $path unauthorized');
        return _send(req, 401, {'error': 'Invalid or missing token'});
      }
      if (req.method == 'GET' && path == '/status') {
        store.addRemoteLog('${_stamp()} GET /status 200');
        return _send(req, 200, {
          'status': 'ok',
          'app': 'DarkGPT',
          'version': '1.0.0',
          'providersEnabled': store.enabledProviderCount,
          'demoMode': store.settings.demoMode,
          'time': DateTime.now().toIso8601String(),
        });
      }
      if (req.method == 'POST' && path == '/ask') {
        if (_busy) {
          store.addRemoteLog('${_stamp()} POST /ask 409 busy');
          return _send(req, 409, {'error': 'Brain is busy with another question'});
        }
        final bodyText = await utf8.decoder.bind(req).join();
        if (bodyText.length > 20000) {
          store.addRemoteLog('${_stamp()} POST /ask 413 too large');
          return _send(req, 413, {'error': 'Question too long'});
        }
        String question = '';
        try {
          final decoded = jsonDecode(bodyText);
          question = (decoded['question'] ?? '').toString().trim();
        } catch (_) {
          return _send(req, 400, {'error': 'Invalid JSON body'});
        }
        if (question.isEmpty) {
          return _send(req, 400, {'error': 'Empty question'});
        }
        _busy = true;
        try {
          final result = await brain.askInConversation(
            title: 'Remote Access',
            question: question,
            source: 'remote',
          );
          // Log WITHOUT the question contents (privacy by design).
          store.addRemoteLog(
              '${_stamp()} POST /ask 200 (${result.answers.where((a) => a.success).length} modules)');
          return _send(req, 200, {
            'answer': result.finalAnswer,
            'synthesizedBy': result.synthesizedBy,
            'demoFallback': result.demoFallback,
            'providersUsed': result.providersUsed,
          });
        } catch (e) {
          store.addRemoteLog('${_stamp()} POST /ask failed');
          return _send(req, 502, {'error': 'Brain could not answer right now'});
        } finally {
          _busy = false;
        }
      }
      store.addRemoteLog('${_stamp()} ${req.method} $path 404');
      return _send(req, 404, {'error': 'Not found'});
    } catch (_) {
      try {
        return _send(req, 500, {'error': 'Server error'});
      } catch (_) {
        return;
      }
    }
  }

  Future<void> _send(HttpRequest req, int status, Map<String, dynamic> body) async {
    req.response.statusCode = status;
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(body));
    await req.response.close();
  }
}
