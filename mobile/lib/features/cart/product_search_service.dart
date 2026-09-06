import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import 'cart_item.dart';
import 'pos_config.dart';

class ProductSearchService {
  ProductSearchService(this._apiClient);

  final ApiClient _apiClient;
  Map<String, dynamic>? _posProfileCache;

  Future<Map<String, dynamic>> _posProfile() async {
    if (_posProfileCache != null) return _posProfileCache!;
    final response = await _apiClient.dio.get(
      '/api/resource/POS Profile/$defaultPosProfileName',
    );
    _posProfileCache = Map<String, dynamic>.from(response.data['data'] as Map);
    return _posProfileCache!;
  }

  /// Searches by barcode, item code, or item name — the backend
  /// (`posapp.get_items` -> `resolve_pos_search`) auto-detects which
  /// one `query` is, so a scanned barcode and a typed name both just
  /// go through this same call.
  Future<List<CartItem>> search(String query) async {
    if (query.trim().isEmpty) return [];

    final posProfile = await _posProfile();

    final response = await _apiClient.dio.get(
      '/api/method/retail.retail.api.posapp.get_items',
      queryParameters: {
        // dio encodes query values itself — pass the raw JSON string,
        // don't URI-encode it manually or it gets encoded twice.
        'pos_profile': jsonEncode(posProfile),
        'search_value': query.trim(),
      },
    );

    final data = response.data['message'];
    if (data is! Map || data['items'] is! List) return [];

    return (data['items'] as List)
        .whereType<Map>()
        .map(
          (item) => CartItem(
            itemCode: item['item_code']?.toString() ?? '',
            itemName: item['item_name']?.toString() ?? item['item_code']?.toString() ?? '',
            rate: double.tryParse(item['rate']?.toString() ?? '') ?? 0,
            qty: 1,
            uom: item['stock_uom']?.toString(),
          ),
        )
        .where((item) => item.itemCode.isNotEmpty)
        .toList();
  }
}
