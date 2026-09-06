import 'dart:convert';

import '../../core/api/api_client.dart';
import 'cart_state.dart';
import 'pos_config.dart';

class CheckoutResult {
  CheckoutResult({required this.success, this.invoiceName, this.error});
  final bool success;
  final String? invoiceName;
  final String? error;
}

class CartService {
  CartService(this._apiClient);

  final ApiClient _apiClient;

  /// Creates a draft Sales Invoice via `retail.retail.api.invoice.save_invoice`.
  ///
  /// Deliberately targets `save_invoice` (draft) rather than
  /// `submit_invoice` (final submit) for now: `submit_invoice` also
  /// pulls cost_center/warehouse/tax settings from the POS Profile and
  /// enforces partial-payment rules — safer to land a correct draft
  /// first and treat "submit" as a separate, explicit follow-up
  /// (BACKLOG M-016) once there's a real POS Profile/customer picker.
  Future<CheckoutResult> checkout(CartState cart) async {
    if (cart.items.isEmpty) {
      return CheckoutResult(success: false, error: 'Cart is empty.');
    }

    final invoicePayload = {
      'doctype': 'Sales Invoice',
      'customer': defaultCustomerName,
      'pos_profile': defaultPosProfileName,
      'items': cart.items
          .map((item) => {
                'item_code': item.itemCode,
                'qty': item.qty,
                'rate': item.rate,
              })
          .toList(),
      'discount_amount': cart.discountAmount,
      'payments': cart.paymentsPayload,
    };

    try {
      final response = await _apiClient.dio.post(
        '/api/method/retail.retail.api.invoice.save_invoice',
        data: {
          'invoice': jsonEncode(invoicePayload),
          'data': jsonEncode({}),
        },
      );

      final message = response.data['message'];
      final name = message is Map ? message['name']?.toString() : null;
      return CheckoutResult(success: true, invoiceName: name);
    } on Exception catch (e) {
      return CheckoutResult(success: false, error: e.toString());
    }
  }
}
