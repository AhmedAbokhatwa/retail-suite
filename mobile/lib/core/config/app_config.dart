/// Central place for environment/config values.
///
/// The base URL is NOT hardcoded and has no fake default on purpose —
/// pointing at a placeholder domain silently (as the previous version
/// did) is exactly what produced the CORS error, since the app was
/// really trying to call `your-site.example.com`, not your bench site.
///
/// Always pass the real site URL at run/build time:
///   flutter run --dart-define=RETAIL_SUITE_BASE_URL=http://127.0.0.1:8000
///   (or your bench site's URL, e.g. http://retail-suite.local:8000)
class AppConfig {
  AppConfig._();

  static const String baseUrl = String.fromEnvironment('RETAIL_SUITE_BASE_URL');

  static void assertConfigured() {
    assert(
      baseUrl.isNotEmpty,
      'RETAIL_SUITE_BASE_URL is not set. Run with '
      '--dart-define=RETAIL_SUITE_BASE_URL=http://your-bench-site:8000',
    );
  }

  /// Frappe REST conventions used throughout the API layer.
  static const String loginPath = '/api/method/login';
  static const String logoutPath = '/api/method/logout';
  static const String loggedUserPath = '/api/method/frappe.auth.get_logged_user';
}
