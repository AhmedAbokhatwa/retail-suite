import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';
import 'api_client.dart';

class AuthResult {
  AuthResult({required this.success, this.message});
  final bool success;
  final String? message;
}

/// Talks to Frappe's built-in login endpoint. Kept separate from
/// [ApiClient] since login happens *before* we have a session cookie.
class AuthService {
  AuthService(this._apiClient, this._storage);

  final ApiClient _apiClient;
  final SecureStorage _storage;

  Future<AuthResult> login({required String usr, required String pwd}) async {
    try {
      final response = await _apiClient.dio.post(
        AppConfig.loginPath,
        data: {'usr': usr, 'pwd': pwd},
      );

      final setCookie = response.headers['set-cookie'];
      if (setCookie == null || setCookie.isEmpty) {
        return AuthResult(success: false, message: 'No session returned by server.');
      }

      // Frappe returns several cookies (sid, user_id, ...) — keep them all.
      final cookieHeader = setCookie.map((c) => c.split(';').first).join('; ');
      await _storage.saveSession(cookie: cookieHeader, user: usr);

      return AuthResult(success: true);
    } on DioException catch (e) {
      final message = e.response?.data is Map
          ? (e.response?.data['message']?.toString() ?? 'Login failed.')
          : 'Login failed. Check the server URL and your connection.';
      return AuthResult(success: false, message: message);
    }
  }

  Future<void> logout() async {
    try {
      await _apiClient.dio.post(AppConfig.logoutPath);
    } catch (_) {
      // Best-effort: clear local session regardless of server response.
    }
    await _storage.clear();
  }

  Future<bool> get isLoggedIn async => (await _storage.sessionCookie) != null;
}
