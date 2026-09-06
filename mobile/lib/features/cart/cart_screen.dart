import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'barcode_scan.dart';
import 'cart_item.dart';
import 'cart_provider.dart';
import 'cart_state.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _searchController = TextEditingController();
  bool _searching = false;
  String? _searchError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final results = await ref.read(productSearchServiceProvider).search(query);
      if (results.isEmpty) {
        setState(() => _searchError = 'No product found for "$query"');
      } else {
        ref.read(cartControllerProvider.notifier).addItem(results.first);
        _searchController.clear();
      }
    } catch (e) {
      setState(() => _searchError = 'Search failed: $e');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _scan() async {
    final code = await showBarcodeScanner(context);
    if (code != null && code.isNotEmpty) {
      await _runSearch(code);
    }
  }

  Future<void> _checkout() async {
    final result = await ref.read(cartControllerProvider.notifier).checkout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.success
              ? 'Draft invoice created: ${result.invoiceName}'
              : result.error ?? 'Checkout failed',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('${cart.itemCount} items'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Scan or search product',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : null,
                    ),
                    onSubmitted: _runSearch,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _scan,
                  icon: const Icon(Icons.qr_code_scanner),
                  tooltip: 'Scan barcode',
                ),
              ],
            ),
          ),
          if (_searchError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(_searchError!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: cart.items.isEmpty
                ? const Center(child: Text('Cart is empty — scan or search a product'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) => _CartItemTile(item: cart.items[index]),
                  ),
          ),
          if (cart.items.isNotEmpty) _CartSummary(cart: cart, onCheckout: _checkout),
        ],
      ),
    );
  }
}

class _CartItemTile extends ConsumerWidget {
  const _CartItemTile({required this.item});
  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(cartControllerProvider.notifier);
    return ListTile(
      title: Text(item.itemName),
      subtitle: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: () => controller.updateQty(item.itemCode, item.qty - 1),
          ),
          Text('${item.qty.toStringAsFixed(item.qty.truncateToDouble() == item.qty ? 0 : 1)}'),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => controller.updateQty(item.itemCode, item.qty + 1),
          ),
        ],
      ),
      trailing: Text(item.lineTotal.toStringAsFixed(2)),
    );
  }
}

class _CartSummary extends ConsumerWidget {
  const _CartSummary({required this.cart, required this.onCheckout});
  final CartState cart;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(cartControllerProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _totalsRow('Subtotal', cart.subtotal),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Discount'),
              SizedBox(
                width: 100,
                child: TextField(
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(isDense: true, prefixText: '- '),
                  onChanged: (v) => controller.setDiscount(double.tryParse(v) ?? 0),
                ),
              ),
            ],
          ),
          _totalsRow('Total', cart.total, bold: true),
          const SizedBox(height: 12),
          SegmentedButton<PaymentMethod>(
            segments: const [
              ButtonSegment(value: PaymentMethod.cash, label: Text('Cash')),
              ButtonSegment(value: PaymentMethod.card, label: Text('Card')),
              ButtonSegment(value: PaymentMethod.split, label: Text('Split')),
            ],
            selected: {cart.paymentMethod},
            onSelectionChanged: (s) => controller.setPaymentMethod(s.first),
          ),
          if (cart.paymentMethod == PaymentMethod.split) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(labelText: 'Cash amount', isDense: true),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => controller.setSplitAmounts(cash: double.tryParse(v) ?? 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(labelText: 'Card amount', isDense: true),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => controller.setSplitAmounts(card: double.tryParse(v) ?? 0),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: cart.isSubmitting ? null : onCheckout,
            child: cart.isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text('Checkout · ${cart.total.toStringAsFixed(2)}'),
          ),
        ],
      ),
    );
  }

  Widget _totalsRow(String label, double value, {bool bold = false}) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16) : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value.toStringAsFixed(2), style: style),
        ],
      ),
    );
  }
}
