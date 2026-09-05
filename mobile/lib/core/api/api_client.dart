import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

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
            // Needed on Flutter Web only: tells the browser to send/accept
            // cookies on cross-origin requests. Ignored on Android/iOS,
            // where there's no browser and no CORS concept at all.
            extra: {'withCredentials': true},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Browsers manage cookies themselves and don't allow scripts to
          // set the Cookie header (silently ignored/blocked) — only do
          // this manual attachment on native, where we actually hold the
          // real cookie value.
          if (!kIsWeb) {
            final cookie = await _storage.sessionCookie;
            if (cookie != null) {
              options.headers['Cookie'] = cookie;
            }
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
