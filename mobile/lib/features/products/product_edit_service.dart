import 'dart:convert';

import '../../core/api/api_client.dart';
import '../cart/cart_item.dart';

class ProductSaveResult {
  ProductSaveResult({required this.success, this.itemCode, this.error});
  final bool success;
  final String? itemCode;
  final String? error;
}

/// Wraps `retail.retail.api.inventory.add_item` / `update_item` —
/// real endpoints built for exactly this (confirmed by reading
/// `inventory.py`), not guessed. Both take a JSON `item_data` blob of
/// standard `Item` doctype fields, plus an optional `image` field:
/// a `data:image/<type>;base64,<...>` string, handled server-side by
/// `handle_item_image` (also confirmed by reading the file).
class ProductEditService {
  ProductEditService(this._apiClient);

  final ApiClient _apiClient;

  Future<ProductSaveResult> addItem({
    required String itemName,
    required String itemGroup,
    double? rate,
    String? uom,
    String? description,
    String? imageDataUri,
  }) async {
    final itemData = {
      'item_name': itemName,
      'item_group': itemGroup,
      if (rate != null) 'standard_rate': rate,
      if (uom != null && uom.isNotEmpty) 'stock_uom': uom,
      if (description != null && description.isNotEmpty) 'description': description,
      if (imageDataUri != null) 'image': imageDataUri,
    };

    try {
      final response = await _apiClient.dio.post(
        '/api/method/retail.retail.api.inventory.add_item',
        data: {'item_data': jsonEncode(itemData)},
      );
      return _parseResult(response.data['message']);
    } catch (e) {
      return ProductSaveResult(success: false, error: e.toString());
    }
  }

  Future<ProductSaveResult> updateItem(CartItem existing, {
    required String itemName,
    required String itemGroup,
    double? rate,
    String? uom,
    String? description,
    String? imageDataUri,
  }) async {
    final itemData = {
      'item_name': itemName,
      'item_group': itemGroup,
      if (rate != null) 'standard_rate': rate,
      if (uom != null && uom.isNotEmpty) 'stock_uom': uom,
      if (description != null && description.isNotEmpty) 'description': description,
      if (imageDataUri != null) 'image': imageDataUri,
    };

    try {
      final response = await _apiClient.dio.post(
        '/api/method/retail.retail.api.inventory.update_item',
        data: {'item_code': existing.itemCode, 'item_data': jsonEncode(itemData)},
      );
      return _parseResult(response.data['message'], fallbackCode: existing.itemCode);
    } catch (e) {
      return ProductSaveResult(success: false, error: e.toString());
    }
  }

  ProductSaveResult _parseResult(dynamic message, {String? fallbackCode}) {
    if (message is! Map) return ProductSaveResult(success: false, error: 'Unexpected response');
    final status = message['status']?.toString();
    if (status == 'success') {
      return ProductSaveResult(success: true, itemCode: message['item_code']?.toString() ?? fallbackCode);
    }
    return ProductSaveResult(success: false, error: message['message']?.toString() ?? 'Save failed');
  }
}
