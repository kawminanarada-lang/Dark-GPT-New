import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// API keys and the remote-access token live ONLY here (Android Keystore
/// via flutter_secure_storage). They are never written to
/// SharedPreferences, source code, logs or URLs.
class SecureKeyStore {
  final FlutterSecureStorage _storage;
  SecureKeyStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static String _keyFor(String providerId) => 'api_key::$providerId';
  static const String remoteTokenKey = 'remote_access_token';

  Future<String?> getKey(String providerId) =>
      _storage.read(key: _keyFor(providerId));

  Future<void> setKey(String providerId, String value) async {
    final v = value.trim();
    if (v.isEmpty) {
      await _storage.delete(key: _keyFor(providerId));
    } else {
      await _storage.write(key: _keyFor(providerId), value: v);
    }
  }

  Future<void> deleteKey(String providerId) =>
      _storage.delete(key: _keyFor(providerId));

  Future<bool> hasKey(String providerId) async =>
      (await getKey(providerId))?.isNotEmpty ?? false;

  Future<String?> getRemoteToken() => _storage.read(key: remoteTokenKey);

  Future<void> setRemoteToken(String token) =>
      _storage.write(key: remoteTokenKey, value: token);

  Future<void> deleteRemoteToken() => _storage.delete(key: remoteTokenKey);

  Future<void> deleteAllKeys(Iterable<String> providerIds) async {
    for (final id in providerIds) {
      await deleteKey(id);
    }
    await deleteRemoteToken();
  }
}
