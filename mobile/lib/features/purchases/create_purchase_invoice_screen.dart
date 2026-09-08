import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cart/cart_item.dart';
import '../cart/cart_provider.dart';
import 'purchase_models.dart';
import 'purchase_provider.dart';

const _kGreen = Color(0xFF006948);
const _kBody = Color(0xFF3D4A42);

class CreatePurchaseInvoiceScreen extends ConsumerStatefulWidget {
  const CreatePurchaseInvoiceScreen({super.key});

  @override
  ConsumerState<CreatePurchaseInvoiceScreen> createState() => _CreatePurchaseInvoiceScreenState();
}

class _CreatePurchaseInvoiceScreenState extends ConsumerState<CreatePurchaseInvoiceScreen> {
  final _itemSearchController = TextEditingController();
  List<Supplier> _suppliers = [];
  String? _selectedSupplier;
  final List<CartItem> _items = [];
  bool _saving = false;
  bool _loadingSuppliers = true;

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  @override
  void dispose() {
    _itemSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadSuppliers() async {
    final suppliers = await ref.read(purchaseServiceProvider).listSuppliers();
    if (mounted) setState(() {
      _suppliers = suppliers;
      _loadingSuppliers = false;
    });
  }

  Future<void> _addItem(String query) async {
    if (query.trim().isEmpty) return;
    final results = await ref.read(productSearchServiceProvider).search(query);
    if (results.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No product found for "$query"')));
      return;
    }
    setState(() {
      _items.add(results.first);
      _itemSearchController.clear();
    });
  }

  double get _total => _items.fold(0, (sum, i) => sum + i.lineTotal);

  Future<void> _submit() async {
    if (_selectedSupplier == null || _items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a supplier and add at least one item')),
      );
      return;
    }
    setState(() => _saving = true);
    final result = await ref.read(purchaseServiceProvider).createPurchaseInvoice(
          supplier: _selectedSupplier!,
          items: _items,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error ?? 'Failed to create invoice')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Purchase Invoice')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _loadingSuppliers
                ? const LinearProgressIndicator()
                : DropdownButtonFormField<String>(
                    value: _selectedSupplier,
                    decoration: const InputDecoration(labelText: 'Supplier', border: OutlineInputBorder()),
                    items: _suppliers
                        .map((s) => DropdownMenuItem(value: s.name, child: Text(s.name)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedSupplier = v),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _itemSearchController,
              decoration: const InputDecoration(
                hintText: 'Search product to add',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: _addItem,
            ),
          ),
          Expanded(
            child: _items.isEmpty
                ? const Center(child: Text('No items added yet', style: TextStyle(color: _kBody)))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final item = _items[i];
                      return ListTile(
                        title: Text(item.itemName),
                        subtitle: Text('Qty ${item.qty} × ${item.rate.toStringAsFixed(2)}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => setState(() => _items.removeAt(i)),
                        ),
                      );
                    },
                  ),
          ),
          if (_items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(_total.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: _kGreen),
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Create Purchase Invoice'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
