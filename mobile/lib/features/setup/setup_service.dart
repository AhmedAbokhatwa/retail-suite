import 'dart:convert';

import '../../core/api/api_client.dart';
import 'setup_models.dart';

/// Wraps `retail.retail.api.setup` — the Setup Wizard's backend, one
/// Company at a time. "Retail Setup" is a row per Company now (used
/// to be a site-wide singleton, before the shared-site multi-company
/// model — see HANDOFF.md), so every call here takes a `company`.
/// See that Python module's docstring for the idempotency guarantees
/// each create_* call makes.
class SetupService {
  SetupService(this._apiClient);

  final ApiClient _apiClient;
  static const _module = 'retail.retail.api.setup';

  Future<SetupConfig> getStatus(String company) async {
    final response = await _apiClient.dio.get(
      '/api/method/$_module.get_setup_status',
      queryParameters: {'company': company},
    );
    return SetupConfig.fromJson(Map<String, dynamic>.from(response.data['message'] as Map));
  }

  Future<String> createCompany({
    required String storeName,
    required String companyName,
    required String country,
    required String currency,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/method/$_module.create_company',
      data: {
        'store_name': storeName,
        'company_name': companyName,
        'country': country,
        'currency': currency,
      },
    );
    return response.data['message']['company'].toString();
  }

  Future<String> createWarehouse({required String warehouseName, required String company}) async {
    final response = await _apiClient.dio.post(
      '/api/method/$_module.create_warehouse',
      data: {'warehouse_name': warehouseName, 'company': company},
    );
    return response.data['message']['warehouse'].toString();
  }

  /// `paymentMethods` must be included in this SAME call — POS
  /// Profile's own backend validation rejects creating one with an
  /// empty payments table, so there's no "create first, add payment
  /// methods after" option.
  Future<Map<String, dynamic>> createPosProfile({
    required String posName,
    required String company,
    required String warehouse,
    required List<String> paymentMethods,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/method/$_module.create_pos_profile',
      data: {
        'pos_name': posName,
        'company': company,
        'warehouse': warehouse,
        'payment_methods': jsonEncode(paymentMethods),
      },
    );
    return Map<String, dynamic>.from(response.data['message'] as Map);
  }

  Future<List<String>> configurePaymentMethods({
    required String posProfile,
    required List<String> methods,
    required String company,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/method/$_module.configure_payment_methods',
      data: {'pos_profile': posProfile, 'methods': jsonEncode(methods), 'company': company},
    );
    final result = response.data['message']['payment_methods'] as List;
    return result.map((e) => e.toString()).toList();
  }

  Future<void> completeSetup(String company) async {
    await _apiClient.dio.post(
      '/api/method/$_module.complete_setup',
      data: {'company': company},
    );
  }
}
