import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../cart/pos_config.dart';
import 'setup_models.dart';
import 'setup_service.dart';

final setupServiceProvider = Provider((ref) => SetupService(ref.watch(apiClientProvider)));

/// Cache for the router's redirect logic — `redirect` fires on every
/// navigation, so we fetch `get_setup_status` once and stash it here
/// rather than hitting the API on every route change. Also the single
/// place `PosConfig` (see pos_config.dart) gets populated from, once
/// setup is known complete.
final setupStatusCacheProvider = StateProvider<SetupConfig?>((ref) => null);

/// Router calls this; safe to call repeatedly (returns the cached
/// value after the first successful fetch). Updates `PosConfig` as a
/// side effect whenever the fetched config is complete, so every
/// other service (Cart, Products, Shifts...) picks up the real
/// company/warehouse/pos_profile without each needing its own fetch.
Future<SetupConfig> ensureSetupStatusLoaded(Ref ref) async {
  final cached = ref.read(setupStatusCacheProvider);
  if (cached != null) return cached;

  final config = await ref.read(setupServiceProvider).getStatus();
  ref.read(setupStatusCacheProvider.notifier).state = config;
  _applyToPosConfig(config);
  return config;
}

/// Called by the Setup Wizard itself after `complete_setup` succeeds,
/// so navigating to the Dashboard immediately afterwards doesn't get
/// redirected back to `/setup` by a stale cached "incomplete" status.
void updateSetupStatusCache(Ref ref, SetupConfig config) {
  ref.read(setupStatusCacheProvider.notifier).state = config;
  _applyToPosConfig(config);
}

void _applyToPosConfig(SetupConfig config) {
  if (!config.setupComplete) return;
  PosConfig.update(
    posProfileName: config.posProfile ?? '',
    customerName: config.defaultCustomer ?? '',
    company: config.company ?? '',
    warehouse: config.warehouse ?? '',
  );
}
