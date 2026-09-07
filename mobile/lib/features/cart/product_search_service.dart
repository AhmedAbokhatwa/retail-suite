import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import 'cart_item.dart';
import 'pos_config.dart';

class ProductSearchService {
  ProductSearchService(this._apiClient);

  final ApiClient _apiClient;
  Map<String, dynamic>? _posProfileCache;
  List<String>? _itemGroupsCache;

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
  /// go through this same call. Used by Cart (BACKLOG M-015).
  Future<List<CartItem>> search(String query) async {
    if (query.trim().isEmpty) return [];
    return _getItems(searchValue: query.trim());
  }

  /// Lists products for the Products screen (BACKLOG M-030) — unlike
  /// [search], an empty query is valid here (the backend returns its
  /// default/first-page item set), and an item group filter is
  /// supported for the category chips.
  Future<List<CartItem>> list({String query = '', String itemGroup = ''}) {
    return _getItems(searchValue: query.trim(), itemGroup: itemGroup);
  }

  /// Category chips for the Products screen — standard Frappe REST
  /// resource list, not a `posapp`-specific endpoint.
  Future<List<String>> itemGroups() async {
    if (_itemGroupsCache != null) return _itemGroupsCache!;
    final response = await _apiClient.dio.get(
      '/api/resource/Item Group',
      queryParameters: {'limit_page_length': 0, 'fields': jsonEncode(['name'])},
    );
    final data = response.data['data'];
    if (data is! List) return [];
    _itemGroupsCache = data.whereType<Map>().map((g) => g['name']?.toString() ?? '').where((n) => n.isNotEmpty).toList();
    return _itemGroupsCache!;
  }

  Future<List<CartItem>> _getItems({String searchValue = '', String itemGroup = ''}) async {
    final posProfile = await _posProfile();

    final response = await _apiClient.dio.get(
      '/api/method/retail.retail.api.posapp.get_items',
      queryParameters: {
        // dio encodes query values itself — pass the raw JSON string,
        // don't URI-encode it manually or it gets encoded twice.
        'pos_profile': jsonEncode(posProfile),
        'search_value': searchValue,
        'item_group': itemGroup,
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
            actualQty: double.tryParse(item['actual_qty']?.toString() ?? ''),
            itemGroup: item['item_group']?.toString(),
            imageUrl: item['image']?.toString(),
          ),
        )
        .where((item) => item.itemCode.isNotEmpty)
        .toList();
  }
}
