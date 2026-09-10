/// POS-specific config, resolved from the real "Retail Setup"
/// singleton created by the mobile app's Setup Wizard (BACKLOG
/// M-300 series) — NOT hardcoded. `PosConfig.update()` is called
/// exactly once, by the router's redirect logic, right after it
/// fetches `get_setup_status` to decide whether to send the user to
/// the wizard or the Dashboard. By the time any screen that reads
/// these values is reachable, setup is guaranteed complete (the
/// router blocks navigation past `/setup` otherwise), so these are
/// safe to read as non-null there.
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
