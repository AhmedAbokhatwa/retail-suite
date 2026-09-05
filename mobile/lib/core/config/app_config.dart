/// Central place for environment/config values.
///
/// TODO(Ahmed): replace with real base URL(s) — consider flavors
/// (dev/staging/prod) via --dart-define instead of hardcoding.
class AppConfig {
  AppConfig._();

  static const String baseUrl = String.fromEnvironment(
    'RETAIL_SUITE_BASE_URL',
    defaultValue: 'https://your-site.example.com',
  );

  /// Frappe REST conventions used throughout the API layer.
  static const String loginPath = '/api/method/login';
  static const String logoutPath = '/api/method/logout';
  static const String loggedUserPath = '/api/method/frappe.auth.get_logged_user';
}
