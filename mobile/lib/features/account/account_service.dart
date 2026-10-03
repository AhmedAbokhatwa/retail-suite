import '../../core/api/api_client.dart';
import 'account_models.dart';

/// Wraps `retail.retail.api.account` — account creation and the
/// multi-company access list. See that Python module's docstring for
/// why "which companies can I see" is Frappe's own User Permission
/// mechanism, not a custom table.
class AccountService {
  AccountService(this._apiClient);

  final ApiClient _apiClient;
  static const _module = 'retail.retail.api.account';

  /// Creates the Frappe User only — does not log in. The caller
  /// (CreateAccountScreen) logs in immediately after with the same
  /// credentials via the existing AuthService.login(), reusing that
  /// proven flow rather than juggling session establishment two ways.
  Future<void> createAccount({
    required String email,
    required String password,
    required String fullName,
  }) async {
    await _apiClient.dio.post(
      '/api/method/$_module.create_account',
      data: {'email': email, 'password': password, 'full_name': fullName},
    );
  }

  Future<List<CompanyInfo>> getMyCompanies() async {
    final response = await _apiClient.dio.get('/api/method/$_module.get_my_companies');
    final companies = response.data['message']['companies'] as List? ?? [];
    return companies.map((c) => CompanyInfo.fromJson(Map<String, dynamic>.from(c as Map))).toList();
  }
}
