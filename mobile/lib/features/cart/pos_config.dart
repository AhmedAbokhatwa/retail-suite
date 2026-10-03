/// POS-specific config for whichever Company is currently selected,
/// resolved from that Company's "Retail Setup" row (BACKLOG M-300
/// series) — NOT hardcoded. One Account can own/access several
/// Companies (Ahmed's direction, 2026-09-06), so this holds the
/// CURRENT one, not a single site-wide value. `PosConfig.update()` is
/// called by `CompanyFlowController` (`features/setup/setup_provider.dart`)
/// whenever a Company with complete setup becomes the active one —
/// on login, on picking a store, on finishing the wizard, or on
/// switching stores. By the time any screen that reads these values
/// is reachable, the router guarantees a complete, selected Company,
/// so these are safe to read as non-null there. `PosConfig.clear()`
/// is called on logout and on "Switch Store" (before the new
/// selection resolves), so a stale value is never read in between.
///
/// `retail.retail.api.posapp.get_items` needs the *full* POS Profile
/// document (not just its name) — server-side it reads settings like
/// `posa_display_items_in_stock`, `warehouse`, `selling_price_list`
/// straight off it. Callers fetch the full doc via Frappe's standard
/// REST resource endpoint (`GET /api/resource/POS Profile/<name>`)
/// using `defaultPosProfileName` below.
class PosConfig {
  PosConfig._();

  static String _posProfileName = '';
  static String _customerName = '';
  static String _company = '';
  static String _warehouse = '';

  static void update({
    required String posProfileName,
    required String customerName,
    required String company,
    required String warehouse,
  }) {
    _posProfileName = posProfileName;
    _customerName = customerName;
    _company = company;
    _warehouse = warehouse;
  }

  static void clear() {
    _posProfileName = '';
    _customerName = '';
    _company = '';
    _warehouse = '';
  }
}

String get defaultPosProfileName => PosConfig._posProfileName;
String get defaultCustomerName => PosConfig._customerName;
String get defaultCompany => PosConfig._company;
String get defaultWarehouse => PosConfig._warehouse;
