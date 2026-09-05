import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/config/app_config.dart';

void main() {
  if (AppConfig.baseUrl.isEmpty) {
    // Runs in every build mode (not just debug asserts) so a missing
    // --dart-define never silently falls back to a fake/placeholder URL.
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
              'Run with:\n'
              '--dart-define=RETAIL_SUITE_BASE_URL=http://your-bench-site:8000',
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
