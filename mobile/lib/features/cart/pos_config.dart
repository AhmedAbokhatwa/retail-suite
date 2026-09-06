/// POS-specific config the app needs but has no UI to choose yet.
///
/// `retail.retail.api.posapp.get_items` needs the *full* POS Profile
/// document (not just its name) — server-side it reads settings like
/// `posa_display_items_in_stock`, `warehouse`, `selling_price_list`
/// straight off it. We fetch the full doc via Frappe's standard REST
/// resource endpoint (`GET /api/resource/POS Profile/<name>`) using
/// the name below.
///
/// TODO(Ahmed): there's no POS Profile picker in the app yet — this
/// assumes a single profile named exactly as below exists and this
/// mobile user has read access to it. Replace with a real profile
/// picker (BACKLOG M-016) once there's more than one profile/warehouse
/// in play, or once you tell me the profile name(s) you actually use.
const String defaultPosProfileName = 'Default';

/// Same gap: checkout needs a customer. No customer picker yet either.
const String defaultCustomerName = 'Walk-in Customer';
