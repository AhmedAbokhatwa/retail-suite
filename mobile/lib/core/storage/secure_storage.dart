import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thin wrapper around secure storage so the rest of the app never
/// talks to `flutter_secure_storage` directly — swapping the backing
/// store later (e.g. for biometrics-gated storage) touches one file.
class SecureStorage {
  SecureStorage() : _storage = const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _sessionCookieKey = 'session_cookie';
  static const _userKey = 'logged_user';

  Future<void> saveSession({required String cookie, required String user}) async {
    await _storage.write(key: _sessionCookieKey, value: cookie);
    await _storage.write(key: _userKey, value: user);
  }

  Future<String?> get sessionCookie => _storage.read(key: _sessionCookieKey);
  Future<String?> get loggedUser => _storage.read(key: _userKey);

  Future<void> clear() async {
    await _storage.delete(key: _sessionCookieKey);
    await _storage.delete(key: _userKey);
  }
}
