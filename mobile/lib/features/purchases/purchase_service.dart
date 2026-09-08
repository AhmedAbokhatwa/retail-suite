import 'dart:convert';

import '../../core/api/api_client.dart';
import '../cart/cart_item.dart';
import 'purchase_models.dart';

/// BACKLOG M-060/M-070. Unlike Cart/Products (which have dedicated
/// `posapp`/`inventory` endpoints), there's no custom Purchases/
/// Supplier API in this codebase — confirmed by listing
/// `retail/retail/api/`. This uses Frappe's standard REST resource
/// endpoints (`/api/resource/<Doctype>`) directly, which is the
/// normal way to work with any doctype that doesn't have a bespoke
/// endpoint.
class PurchaseService {
  PurchaseService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Supplier>> listSuppliers({String query = ''}) async {
    final response = await _apiClient.dio.get(
      '/api/resource/Supplier',
      queryParameters: {
        'fields': jsonEncode(['name', 'supplier_group', 'mobile_no']),
        'limit_page_length': 50,
        if (query.isNotEmpty) 'filters': jsonEncode([['supplier_name', 'like', '%$query%']]),
      },
    );
    final data = response.data['data'];
    if (data is! List) return [];
    return data.whereType<Map>().map(
      (s) => Supplier(
        name: s['name']?.toString() ?? '',
        supplierGroup: s['supplier_group']?.toString(),
        mobileNo: s['mobile_no']?.toString(),
      ),
    ).where((s) => s.name.isNotEmpty).toList();
  }

  Future<bool> createSupplier({required String name, String? mobileNo}) async {
    try {
      await _apiClient.dio.post(
        '/api/resource/Supplier',
        data: {
          'supplier_name': name,
          'supplier_type': 'Company',
          if (mobileNo != null && mobileNo.isNotEmpty) 'mobile_no': mobileNo,
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<PurchaseInvoiceSummary>> listPurchaseInvoices() async {
    final response = await _apiClient.dio.get(
      '/api/resource/Purchase Invoice',
      queryParameters: {
        'fields': jsonEncode(['name', 'supplier', 'grand_total', 'posting_date', 'status']),
        'limit_page_length': 30,
        'order_by': 'posting_date desc',
      },
    );
    final data = response.data['data'];
    if (data is! List) return [];
    return data.whereType<Map>().map(
      (inv) => PurchaseInvoiceSummary(
        name: inv['name']?.toString() ?? '',
        supplier: inv['supplier']?.toString() ?? '',
        grandTotal: double.tryParse(inv['grand_total']?.toString() ?? '') ?? 0,
        postingDate: inv['posting_date']?.toString() ?? '',
        status: inv['status']?.toString() ?? '',
      ),
    ).where((inv) => inv.name.isNotEmpty).toList();
  }

  Future<({bool success, String? error, String? name})> createPurchaseInvoice({
    required String supplier,
    required List<CartItem> items,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '/api/resource/Purchase Invoice',
        data: {
          'supplier': supplier,
          'items': items
              .map((i) => {'item_code': i.itemCode, 'qty': i.qty, 'rate': i.rate})
              .toList(),
        },
      );
      return (success: true, error: null, name: response.data['data']?['name']?.toString());
    } catch (e) {
      return (success: false, error: e.toString(), name: null);
    }
  }
}
