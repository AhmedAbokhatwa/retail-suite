import 'dart:convert';

import '../../core/api/api_client.dart';
import 'setup_models.dart';

/// Wraps `retail.retail.api.setup` — the first-run Setup Wizard's
/// backend, with a "Retail Setup" singleton doc as the source of
/// truth (not local storage; a reinstall/new device sees the same
/// state). See that Python module's docstring for the idempotency
/// guarantees each create_* call makes.
class SetupService {
  SetupService(this._apiClient);

  final ApiClient _apiClient;
  static const _module = 'retail.retail.api.setup';

  Future<SetupConfig> getStatus() async {
    final response = await _apiClient.dio.get('/api/method/$_module.get_setup_status');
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

  Future<Map<String, dynamic>> createPosProfile({
    required String posName,
    required String company,
    required String warehouse,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/method/$_module.create_pos_profile',
      data: {'pos_name': posName, 'company': company, 'warehouse': warehouse},
    );
    return Map<String, dynamic>.from(response.data['message'] as Map);
  }

  Future<List<String>> configurePaymentMethods({required String posProfile, required List<String> methods}) async {
    final response = await _apiClient.dio.post(
      '/api/method/$_module.configure_payment_methods',
      data: {'pos_profile': posProfile, 'methods': jsonEncode(methods)},
    );
    final result = response.data['message']['payment_methods'] as List;
    return result.map((e) => e.toString()).toList();
  }

  Future<void> completeSetup() async {
    await _apiClient.dio.post('/api/method/$_module.complete_setup');
  }
}
