/// Web build: dart:io doesn't exist there, and there's no bench
/// filesystem to read anyway (browser sandbox). Always null — `.env`
/// (`RETAIL_SUITE_BASE_URL`) is what Web relies on.
Future<String?> readBenchWebserverUrl() async => null;
