import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/account/company_picker_screen.dart';
import '../features/account/create_account_screen.dart';
import '../features/account/landing_screen.dart';
import '../features/auth/auth_provider.dart';
import '../features/auth/login_screen.dart';
import '../features/cart/cart_screen.dart';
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
    refreshListenable: _AppListenable(ref),
    redirect: (context, state) async {
      final authStatus = ref.read(authControllerProvider).status;
      final loc = state.matchedLocation;
      final onPreAuthRoute = loc == '/landing' || loc == '/login' || loc == '/create-account';

      if (authStatus == AuthStatus.unknown) return null;
      if (authStatus == AuthStatus.unauthenticated) return onPreAuthRoute ? null : '/landing';

      // Authenticated from here on. One Account can own/access several
      // Companies (Ahmed's direction, 2026-09-06) — CompanyFlowController
      // decides: first store / picker / resume setup / Dashboard. Loaded
      // once and cached in that controller's state, not refetched on
      // every navigation (this redirect fires on every one).
      final flow = ref.read(companyFlowControllerProvider);
      if (flow.status == CompanyFlowStatus.unknown) {
        await ref.read(companyFlowControllerProvider.notifier).load();
      }
      final current = ref.read(companyFlowControllerProvider);

      final onSetupRoute = loc == '/setup';
      final onPickerRoute = loc == '/company-picker';

      switch (current.status) {
        case CompanyFlowStatus.needsFirstCompany:
          return onSetupRoute ? null : '/setup';
        case CompanyFlowStatus.needsPicker:
          return onPickerRoute ? null : '/company-picker';
        case CompanyFlowStatus.needsSetupResume:
          return onSetupRoute ? null : '/setup';
        case CompanyFlowStatus.ready:
          return (onPreAuthRoute || onSetupRoute || onPickerRoute) ? '/' : null;
        case CompanyFlowStatus.unknown:
          return null; // load() above just ran; re-evaluate on the next redirect pass
      }
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
      GoRoute(path: '/landing', builder: (context, state) => const LandingScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/create-account', builder: (context, state) => const CreateAccountScreen()),
      GoRoute(path: '/company-picker', builder: (context, state) => const CompanyPickerScreen()),
      GoRoute(path: '/setup', builder: (context, state) => const SetupWizardScreen()),
      GoRoute(path: '/cart', builder: (context, state) => const CartScreen()),
      GoRoute(path: '/products', builder: (context, state) => const ProductsScreen()),
      GoRoute(path: '/invoices', builder: (context, state) => const InvoicesScreen()),
      GoRoute(path: '/reports', builder: (context, state) => const ReportsScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    ],
  );
});

/// Bridges Riverpod state changes into something GoRouter can listen
/// to — both auth status and the company flow, since either can
/// change where the user should land. Clears the company flow state
/// on logout, so a different account logging in on the same
/// device/session doesn't briefly see the previous account's
/// company/warehouse/POS Profile.
class _AppListenable extends ChangeNotifier {
  _AppListenable(this._ref) {
    _ref.listen(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.unauthenticated) {
        _ref.read(companyFlowControllerProvider.notifier).reset();
      }
      notifyListeners();
    });
    _ref.listen(companyFlowControllerProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}
