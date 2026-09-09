import 'dart:convert';

import '../../core/api/api_client.dart';
import '../cart/pos_config.dart';

/// BACKLOG M-130. Real dedicated endpoints exist in `shifts.py` for
/// opening/checking/viewing shifts — confirmed by reading the file.
/// No "close shift" endpoint was found there, though (see BACKLOG
/// M-135) — closing a POS shift in ERPNext normally builds a "POS
/// Closing Shift" doc with a payment-reconciliation table computed
/// from the opening shift, which isn't something to guess at without
/// either finding the real endpoint or confirming the payload shape.
class ShiftService {
  ShiftService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>?> checkOpenShift(String user) async {
    final response = await _apiClient.dio.get(
      '/api/method/retail.retail.api.shifts.check_opening_shift',
      queryParameters: {'user': user},
    );
    final message = response.data['message'];
    if (message is! Map || (message['count'] ?? 0) == 0) return null;
    final shifts = message['shifts'];
    if (shifts is! List || shifts.isEmpty) return null;
    return Map<String, dynamic>.from(shifts.first as Map);
  }

  Future<Map<String, dynamic>> openingDialogData() async {
    final response = await _apiClient.dio.get(
      '/api/method/retail.retail.api.shifts.get_opening_dialog_data',
    );
    return Map<String, dynamic>.from(response.data['message'] as Map);
  }

  Future<Map<String, dynamic>> openShift({
    String posProfile = defaultPosProfileName,
    required String company,
    required List<Map<String, dynamic>> balanceDetails,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/method/retail.retail.api.shifts.create_opening_voucher',
      data: {
        'pos_profile': posProfile,
        'company': company,
        'balance_details': jsonEncode(balanceDetails),
      },
    );
    return Map<String, dynamic>.from(response.data['message'] as Map);
  }

  Future<Map<String, dynamic>> shiftStatistics() async {
    final response = await _apiClient.dio.get(
      '/api/method/retail.retail.api.shifts.get_shift_statistics',
    );
    return Map<String, dynamic>.from(response.data['message'] as Map);
  }
}
