import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_provider.dart';
import '../features/auth/login_screen.dart';
import '../features/cart/cart_screen.dart';
import '../features/cart/pos_config.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/invoices/invoices_screen.dart';
import '../features/products/products_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/setup/setup_provider.dart';
import '../features/setup/setup_wizard_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _AuthListenable(ref),
    redirect: (context, state) async {
      final status = ref.read(authControllerProvider).status;
      final loggingIn = state.matchedLocation == '/login';
      final onSetupRoute = state.matchedLocation == '/setup';

      if (status == AuthStatus.unknown) return null;
      if (status == AuthStatus.unauthenticated) return loggingIn ? null : '/login';

      // Authenticated from here on. Setup status is the backend's
      // "Retail Setup" singleton (BACKLOG M-300 series) — cached after
      // the first fetch so this redirect (which fires on every
      // navigation) doesn't hit the API every time.
      final setup = await ensureSetupStatusLoaded(ref);
      if (!setup.setupComplete) return onSetupRoute ? null : '/setup';
      if (setup.setupComplete && (loggingIn || onSetupRoute)) return '/';

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/setup', builder: (context, state) => const SetupWizardScreen()),
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(path: '/products', builder: (context, state) => const ProductsScreen()),
      GoRoute(path: '/invoices', builder: (context, state) => const InvoicesScreen()),
      GoRoute(path: '/reports', builder: (context, state) => const ReportsScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    ],
  );
});

/// Bridges Riverpod state changes into something GoRouter can listen to.
/// Also clears the cached setup status + `PosConfig` on logout, so a
/// different account logging in on the same device/session doesn't
/// briefly see the previous account's company/warehouse/POS Profile.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(this._ref) {
    _ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated) {
        _ref.read(setupStatusCacheProvider.notifier).state = null;
        PosConfig.clear();
      }
      notifyListeners();
    });
  }
  final Ref _ref;
}
