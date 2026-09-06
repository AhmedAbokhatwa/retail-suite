import 'cart_item.dart';

enum PaymentMethod { cash, card, split }

class CartState {
  const CartState({
    this.items = const [],
    this.discountAmount = 0,
    this.paymentMethod = PaymentMethod.cash,
    this.splitCashAmount = 0,
    this.splitCardAmount = 0,
    this.isSubmitting = false,
    this.error,
  });

  final List<CartItem> items;
  final double discountAmount;
  final PaymentMethod paymentMethod;
  // Only used when paymentMethod == PaymentMethod.split.
  final double splitCashAmount;
  final double splitCardAmount;
  final bool isSubmitting;
  final String? error;

  double get subtotal => items.fold(0, (sum, i) => sum + i.lineTotal);
  double get total => (subtotal - discountAmount).clamp(0, double.infinity);
  int get itemCount => items.length;

  /// The payments array to send to the backend on checkout
  /// (`retail.retail.api.invoice.save_invoice` expects exactly this shape:
  /// `[{"mode_of_payment": ..., "amount": ...}, ...]`).
  List<Map<String, dynamic>> get paymentsPayload {
    switch (paymentMethod) {
      case PaymentMethod.cash:
        return [
          {'mode_of_payment': 'Cash', 'amount': total},
        ];
      case PaymentMethod.card:
        return [
          {'mode_of_payment': 'Card', 'amount': total},
        ];
      case PaymentMethod.split:
        return [
          if (splitCashAmount > 0) {'mode_of_payment': 'Cash', 'amount': splitCashAmount},
          if (splitCardAmount > 0) {'mode_of_payment': 'Card', 'amount': splitCardAmount},
        ];
    }
  }

  CartState copyWith({
    List<CartItem>? items,
    double? discountAmount,
    PaymentMethod? paymentMethod,
    double? splitCashAmount,
    double? splitCardAmount,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
  }) {
    return CartState(
      items: items ?? this.items,
      discountAmount: discountAmount ?? this.discountAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      splitCashAmount: splitCashAmount ?? this.splitCashAmount,
      splitCardAmount: splitCardAmount ?? this.splitCardAmount,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
