import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();

  if (AppConfig.baseUrl.isEmpty) {
    runApp(const _MissingConfigApp());
    return;
  }
  runApp(const ProviderScope(child: RetailSuiteApp()));
}

class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'RETAIL_SUITE_BASE_URL is not set.\n\n'
              'Pass it at run time, e.g.:\n'
              'flutter run --dart-define=RETAIL_SUITE_BASE_URL=http://10.0.2.2:8001\n\n'
              '(On Linux/macOS/Windows Desktop this is only needed if you '
              'are NOT running from inside the bench\'s apps/ folder, '
              'since that case is auto-detected.)',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class RetailSuiteApp extends ConsumerWidget {
  const RetailSuiteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Retail Suite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: router,
    );
  }
}
