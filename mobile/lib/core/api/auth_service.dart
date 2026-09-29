import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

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

      if (kIsWeb) {
        // On Flutter Web, browsers never expose the Set-Cookie header to
        // JS (CORS or not — this is a browser security rule, not a config
        // issue). The browser stores/sends the session cookie itself as
        // long as `withCredentials` is set (see ApiClient) and the server
        // responds with Access-Control-Allow-Credentials: true plus an
        // exact (non-wildcard) Access-Control-Allow-Origin. We just record
        // that we're logged in; we don't hold the cookie value ourselves.
        await _storage.saveSession(cookie: 'web-session', user: usr);
        return AuthResult(success: true);
      }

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

  /// A stored cookie only means we *tried* to log in before — it says
  /// nothing about whether that session is still valid on the server
  /// (expired, revoked, Frappe restarted, etc.). This was the actual
  /// bug Ahmed found: the app treated "cookie exists locally" as
  /// "authenticated", then hit 403s on the very next real API call
  /// once the router used that false "authenticated" status to fetch
  /// setup status. Real check: ask Frappe who it thinks is logged in.
  Future<bool> get isLoggedIn async {
    final cookie = await _storage.sessionCookie;
    if (cookie == null) return false;

    try {
      final response = await _apiClient.dio.get(AppConfig.loggedUserPath);
      final user = response.data['message']?.toString();
      final valid = user != null && user.isNotEmpty && user != 'Guest';
      if (!valid) await _storage.clear();
      return valid;
    } catch (_) {
      // Couldn't confirm (expired session -> 403, network error, etc.)
      // — never treat "couldn't confirm" as "logged in". Clear the
      // stale cookie so the app goes cleanly to Login instead of
      // looping into more 403s on whatever screen loads next.
      await _storage.clear();
      return false;
    }
  }
}
