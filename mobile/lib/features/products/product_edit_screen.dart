import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../auth/auth_provider.dart';
import '../cart/cart_item.dart';
import 'product_edit_service.dart';

const _kGreen = Color(0xFF006948);
const _kCardBg = Color(0xFFF1F3FF);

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

  // Image state: either a freshly picked file (bytes, kept for both
  // native and web) or the existing remote URL, shown read-only
  // (re-uploading isn't required to keep editing other fields).
  XFile? _pickedImage;
  String? _pickedImageExtension;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _nameController.dispose();
    _groupController.dispose();
    _rateController.dispose();
    _uomController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    setState(() {
      _pickedImage = picked;
      _pickedImageExtension = picked.name.contains('.') ? picked.name.split('.').last.toLowerCase() : 'jpg';
    });
  }

  Future<String?> _imageDataUri() async {
    if (_pickedImage == null) return null;
    final bytes = await _pickedImage!.readAsBytes();
    final type = _pickedImageExtension == 'jpg' ? 'jpeg' : (_pickedImageExtension ?? 'jpeg');
    return 'data:image/$type;base64,${base64Encode(bytes)}';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final service = ref.read(productEditServiceProvider);
    final rate = double.tryParse(_rateController.text);
    final imageDataUri = await _imageDataUri();

    final result = _isEdit
        ? await service.updateItem(
            widget.existing!,
            itemName: _nameController.text.trim(),
            itemGroup: _groupController.text.trim(),
            rate: rate,
            uom: _uomController.text.trim(),
            imageDataUri: imageDataUri,
          )
        : await service.addItem(
            itemName: _nameController.text.trim(),
            itemGroup: _groupController.text.trim(),
            rate: rate,
            uom: _uomController.text.trim(),
            imageDataUri: imageDataUri,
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
            Center(
              child: InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(12)),
                  clipBehavior: Clip.antiAlias,
                  child: _pickedImage != null
                      ? (kIsWeb
                          ? Image.network(_pickedImage!.path, fit: BoxFit.cover)
                          : Image.file(File(_pickedImage!.path), fit: BoxFit.cover))
                      : (widget.existing?.imageUrl != null && widget.existing!.imageUrl!.isNotEmpty
                          ? Image.network(
                              widget.existing!.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.add_a_photo_outlined, size: 32),
                            )
                          : const Icon(Icons.add_a_photo_outlined, size: 32)),
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: _pickImage,
                child: Text(_pickedImage == null ? 'Add photo' : 'Change photo'),
              ),
            ),
            const SizedBox(height: 12),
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
