import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'bench_config_reader_stub.dart'
    if (dart.library.io) 'bench_config_reader_io.dart';

/// Central place for environment/config values.
///
/// Resolution order for the base URL:
/// 1. The bench's own `sites/common_site_config.json` — only findable
///    when this app runs as a Linux/macOS/Windows Desktop process on
///    the SAME machine as the bench (this project lives inside the
///    bench's `apps/` folder, so the relative path is real). Nothing
///    to configure for that case.
/// 2. `.env` (`RETAIL_SUITE_BASE_URL`, see `.env.example`) — required
///    for Android, iOS, and Web, since those run on a different
///    device/sandbox and can never read the bench's files directly.
class AppConfig {
  AppConfig._();

  static String _baseUrl = '';
  static String get baseUrl => _baseUrl;

  static Future<void> load() async {
    final fromBench = await readBenchWebserverUrl();
    if (fromBench != null) {
      _baseUrl = fromBench;
      return;
    }
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // .env missing is expected until the developer copies .env.example.
    }
    _baseUrl = dotenv.env['RETAIL_SUITE_BASE_URL'] ?? '';
  }

  /// Frappe REST conventions used throughout the API layer.
  static const String loginPath = '/api/method/login';
  static const String logoutPath = '/api/method/logout';
  static const String loggedUserPath = '/api/method/frappe.auth.get_logged_user';
}
