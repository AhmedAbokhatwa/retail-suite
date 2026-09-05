import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';

/// Single Dio instance for the whole app.
///
/// Frappe's default web auth is a session cookie set on login
/// (`sid=...`). We store that cookie securely and attach it to every
/// request. If Ahmed prefers API key/secret auth for mobile instead,
/// swap the interceptor below for an `Authorization: token <key>:<secret>`
/// header — the rest of the app (services, providers) doesn't need to change.
class ApiClient {
  ApiClient(this._storage)
      : dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            headers: {'Content-Type': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final cookie = await _storage.sessionCookie;
          if (cookie != null) {
            options.headers['Cookie'] = cookie;
          }
          handler.next(options);
        },
        onError: (error, handler) {
          // TODO(Ahmed): central place to react to 401s (force re-login)
          // once we decide the UX for session expiry.
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
  final SecureStorage _storage;
}
