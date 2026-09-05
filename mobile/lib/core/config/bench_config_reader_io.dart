import 'dart:convert';
import 'dart:io';

/// Only meaningful when this app runs as a desktop process (Linux/macOS/
/// Windows) on the SAME machine as the bench — e.g. `flutter run -d linux`
/// from inside `apps/retail/mobile/`, which is where this project actually
/// lives. In that case the bench's `sites/common_site_config.json` is a
/// normal file on the same disk, so we search upward from the current
/// working directory for a `sites/` folder and read `webserver_port` from
/// it — no manual config needed for that specific case.
///
/// On Android/iOS this naturally returns null: the app runs in a sandboxed
/// filesystem on a different device, `Directory.current` never finds a
/// `sites/common_site_config.json` there, so it falls through to
/// `--dart-define` instead, which the caller must have already supplied.
/// without needing a separate platform check.
Future<String?> readBenchWebserverUrl() async {
  try {
    var dir = Directory.current;
    for (var i = 0; i < 8; i++) {
      final candidate = File('${dir.path}/sites/common_site_config.json');
      if (await candidate.exists()) {
        final json = jsonDecode(await candidate.readAsString()) as Map<String, dynamic>;
        final port = json['webserver_port'];
        return port == null ? null : 'http://127.0.0.1:$port';
      }
      final parent = dir.parent;
      if (parent.path == dir.path) break; // reached filesystem root
      dir = parent;
    }
  } catch (_) {
    // Any IO/parse error -> fall back to --dart-define, don't crash startup.
  }
  return null;
}
