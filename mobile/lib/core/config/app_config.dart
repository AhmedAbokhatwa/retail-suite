import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central place for environment/config values.
///
/// The base URL comes from `.env` (see `.env.example`) instead of a
/// hardcoded constant. Important: this app runs on a phone, emulator,
/// or browser — a different machine (or at least a different network
/// namespace) from wherever `bench` is running — so it can NEVER
/// literally read your bench's `sites/common_site_config.json` off
/// disk. `.env` is the client-side equivalent: one file, edited once
/// per developer machine, git-ignored because the reachable URL
/// differs per device/emulator (see `.env.example` for the options —
/// 10.0.2.2 for the Android emulator, your LAN IP for a physical
/// device, etc.). Keep the port in sync with `webserver_port` in
/// `common_site_config.json`.
class AppConfig {
  AppConfig._();

  static String get baseUrl => dotenv.env['RETAIL_SUITE_BASE_URL'] ?? '';

  static Future<void> load() => dotenv.load(fileName: '.env');

  /// Frappe REST conventions used throughout the API layer.
  static const String loginPath = '/api/method/login';
  static const String logoutPath = '/api/method/logout';
  static const String loggedUserPath = '/api/method/frappe.auth.get_logged_user';
}
