import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import 'cart_item.dart';
import 'cart_service.dart';
import 'cart_state.dart';
import 'product_search_service.dart';

final productSearchServiceProvider = Provider(
  (ref) => ProductSearchService(ref.watch(apiClientProvider)),
);

final cartServiceProvider = Provider(
  (ref) => CartService(ref.watch(apiClientProvider)),
);

class CartController extends StateNotifier<CartState> {
  CartController(this._cartService) : super(const CartState());

  final CartService _cartService;

  void addItem(CartItem item) {
    final existingIndex = state.items.indexWhere((i) => i.itemCode == item.itemCode);
    if (existingIndex != -1) {
      final updated = [...state.items];
      updated[existingIndex] = updated[existingIndex].copyWith(
        qty: updated[existingIndex].qty + item.qty,
      );
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(items: [...state.items, item]);
    }
  }

  void updateQty(String itemCode, double qty) {
    if (qty <= 0) {
      removeItem(itemCode);
      return;
    }
    state = state.copyWith(
      items: state.items
          .map((i) => i.itemCode == itemCode ? i.copyWith(qty: qty) : i)
          .toList(),
    );
  }

  void removeItem(String itemCode) {
    state = state.copyWith(
      items: state.items.where((i) => i.itemCode != itemCode).toList(),
    );
  }

  void setDiscount(double amount) {
    state = state.copyWith(discountAmount: amount < 0 ? 0 : amount);
  }

  void setPaymentMethod(PaymentMethod method) {
    state = state.copyWith(paymentMethod: method);
  }

  void setSplitAmounts({double? cash, double? card}) {
    state = state.copyWith(
      splitCashAmount: cash ?? state.splitCashAmount,
      splitCardAmount: card ?? state.splitCardAmount,
    );
  }

  /// Clears the cart. Used after a successful checkout, or manually.
  void clear() => state = const CartState();

  Future<CheckoutResult> checkout() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final result = await _cartService.checkout(state);
    if (result.success) {
      state = const CartState();
    } else {
      state = state.copyWith(isSubmitting: false, error: result.error);
    }
    return result;
  }
}

final cartControllerProvider = StateNotifierProvider<CartController, CartState>(
  (ref) => CartController(ref.watch(cartServiceProvider)),
);
