import 'dart:convert';

import '../../core/api/api_client.dart';
import '../cart/pos_config.dart';

/// BACKLOG M-130/M-135. Real dedicated endpoints exist in `shifts.py`
/// for opening/checking/viewing shifts, confirmed by reading the
/// file. Closing a shift isn't in `shifts.py` — it's a whitelisted
/// method on the doctype controller itself:
/// `retail.retail.doctype.pos_closing_shift.pos_closing_shift`, which
/// has `get_shift_summary` (expected amounts per payment method) and
/// `make_closing_shift_from_opening` (does the actual close) — found
/// by reading that controller, not guessed.
class ShiftService {
  ShiftService(this._apiClient);

  final ApiClient _apiClient;

  static const _closingModule = 'retail.retail.doctype.pos_closing_shift.pos_closing_shift';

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
    String? posProfile,
    required String company,
    required List<Map<String, dynamic>> balanceDetails,
  }) async {
    final response = await _apiClient.dio.post(
      '/api/method/retail.retail.api.shifts.create_opening_voucher',
      data: {
        'pos_profile': posProfile ?? defaultPosProfileName,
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

  /// Expected amount per payment method, computed server-side from
  /// every invoice/payment on this shift — what the cashier's actual
  /// cash count should be compared against before closing.
  Future<Map<String, dynamic>> shiftSummary(String posOpeningShiftName) async {
    final response = await _apiClient.dio.get(
      '/api/method/$_closingModule.get_shift_summary',
      queryParameters: {'pos_opening_shift_name': posOpeningShiftName},
    );
    return Map<String, dynamic>.from(response.data['message'] as Map);
  }

  /// Closes the shift. `closingDetails` must be
  /// `[{"modeOfPayment": ..., "closingBalance": ...}, ...]` (exact
  /// casing the controller expects) — one entry per payment method
  /// that appeared in [shiftSummary]. The server throws if any
  /// method's counted amount doesn't match the expected amount
  /// exactly (`can_close` check in `make_closing_shift_from_opening`),
  /// so a mismatch surfaces as an error, not a silent partial close.
  Future<({bool success, String? error})> closeShift({
    required Map<String, dynamic> openingShift,
    required List<Map<String, dynamic>> closingDetails,
  }) async {
    try {
      await _apiClient.dio.post(
        '/api/method/$_closingModule.make_closing_shift_from_opening',
        data: {
          'opening_shift': jsonEncode(openingShift),
          'closing_details': jsonEncode(closingDetails),
        },
      );
      return (success: true, error: null);
    } catch (e) {
      return (success: false, error: e.toString());
    }
  }
}
