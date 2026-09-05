import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await AppConfig.load();
  } catch (_) {
    // Most likely: `.env` doesn't exist yet (git-ignored on purpose).
  }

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
              'mobile/.env is missing or RETAIL_SUITE_BASE_URL is not set.\n\n'
              'Copy mobile/.env.example to mobile/.env and set the URL '
              'that matches how you\'re running the app '
              '(Android emulator, physical device, etc).',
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
