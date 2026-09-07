import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_provider.dart';
import '../features/auth/login_screen.dart';
import '../features/cart/cart_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/subscription/free_trial_screen.dart';
import '../features/subscription/trial_expired_screen.dart';

/// Placeholder home screen — next real screens (Dashboard, Products,
/// Purchases, Invoices, Reports — see BACKLOG.md) replace this one by
/// one.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Retail Suite'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => GoRouter.of(context).push('/settings'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              onPressed: () => GoRouter.of(context).push('/cart'),
              icon: const Icon(Icons.shopping_cart),
              label: const Text('Open Cart'),
            ),
            const SizedBox(height: 24),
            const Text(
              'Preview (not real triggers yet — see BACKLOG M-220)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => showFreeTrialDialog(context),
              child: const Text('Preview: Free Trial Dialog'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => showTrialExpiredSheet(context),
              child: const Text('Preview: Trial Expired Sheet'),
            ),
          ],
        ),
      ),
    );
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) {
      final status = ref.read(authControllerProvider).status;
      final loggingIn = state.matchedLocation == '/login';

      if (status == AuthStatus.unknown) return null;
      if (status == AuthStatus.unauthenticated) return loggingIn ? null : '/login';
      if (status == AuthStatus.authenticated && loggingIn) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    ],
  );
});

/// Bridges Riverpod state changes into something GoRouter can listen to.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(this._ref) {
    _ref.listen(authControllerProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}
