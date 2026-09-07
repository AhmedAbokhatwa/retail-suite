import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../cart/cart_item.dart';
import 'product_edit_service.dart';

const _kGreen = Color(0xFF006948);

final productEditServiceProvider = Provider(
  (ref) => ProductEditService(ref.watch(apiClientProvider)),
);

/// Add mode when [existing] is null, edit mode otherwise. BACKLOG M-040.
class ProductEditScreen extends ConsumerStatefulWidget {
  const ProductEditScreen({super.key, this.existing});
  final CartItem? existing;

  @override
  ConsumerState<ProductEditScreen> createState() => _ProductEditScreenState();
}

class _ProductEditScreenState extends ConsumerState<ProductEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.existing?.itemName ?? '');
  late final _groupController = TextEditingController(text: widget.existing?.itemGroup ?? '');
  late final _rateController = TextEditingController(
    text: widget.existing != null ? widget.existing!.rate.toStringAsFixed(2) : '',
  );
  late final _uomController = TextEditingController(text: widget.existing?.uom ?? '');
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _nameController.dispose();
    _groupController.dispose();
    _rateController.dispose();
    _uomController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final service = ref.read(productEditServiceProvider);
    final rate = double.tryParse(_rateController.text);

    final result = _isEdit
        ? await service.updateItem(
            widget.existing!,
            itemName: _nameController.text.trim(),
            itemGroup: _groupController.text.trim(),
            rate: rate,
            uom: _uomController.text.trim(),
          )
        : await service.addItem(
            itemName: _nameController.text.trim(),
            itemGroup: _groupController.text.trim(),
            rate: rate,
            uom: _uomController.text.trim(),
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (result.success) {
      Navigator.of(context).pop(true); // true = "saved, refresh the list"
    } else {
      setState(() => _error = result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Product' : 'Add Product')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Product name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _groupController,
              decoration: const InputDecoration(
                labelText: 'Category (item group)',
                helperText: 'Must match an existing category exactly, e.g. "Groceries"',
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _rateController,
              decoration: const InputDecoration(labelText: 'Price'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _uomController,
              decoration: const InputDecoration(labelText: 'Unit (UOM)', hintText: 'e.g. Nos, Kg, Box'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kGreen),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_isEdit ? 'Save Changes' : 'Add Product'),
            ),
          ],
        ),
      ),
    );
  }
}
