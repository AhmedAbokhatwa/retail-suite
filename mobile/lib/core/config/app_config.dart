import 'bench_config_reader_stub.dart'
    if (dart.library.io) 'bench_config_reader_io.dart';

/// Central place for environment/config values.
///
/// Resolution order for the base URL:
/// 1. `--dart-define=RETAIL_SUITE_BASE_URL=...` — an explicit override,
///    baked in at build/run time. This is the ONLY option on Web and
///    the standard option on Android/iOS (no on-device access to any
///    bench file, so this has to be supplied at build time).
/// 2. The bench's own `sites/common_site_config.json` — only findable
///    when this app runs as a Linux/macOS/Windows Desktop process on
///    the SAME machine as the bench (this project lives inside the
///    bench's `apps/` folder, so the relative path is real). Nothing
///    to configure for that case if `--dart-define` wasn't passed.
class AppConfig {
  AppConfig._();

  static String _baseUrl = const String.fromEnvironment('RETAIL_SUITE_BASE_URL');
  static String get baseUrl => _baseUrl;

  static Future<void> load() async {
    if (_baseUrl.isNotEmpty) return; // --dart-define already supplied it

    final fromBench = await readBenchWebserverUrl();
    if (fromBench != null) {
      _baseUrl = fromBench;
    }
  }

  /// Frappe REST conventions used throughout the API layer.
  static const String loginPath = '/api/method/login';
  static const String logoutPath = '/api/method/logout';
  static const String loggedUserPath = '/api/method/frappe.auth.get_logged_user';
}
