import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import 'invoice_models.dart';

/// BACKLOG M-080/M-090/M-100. No custom "list sales invoices" endpoint
/// exists in `invoice.py` (it has `get_draft_invoices` requiring a POS
/// Opening Shift, and `get_outstanding_invoices` requiring
/// company/currency — neither is a plain list) — confirmed by reading
/// the file. Uses the standard `/api/resource/Sales Invoice` REST list
/// instead, same approach as Purchases/Suppliers.
class InvoiceListService {
  InvoiceListService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<SalesInvoiceSummary>> listInvoices({String query = ''}) async {
    final response = await _apiClient.dio.get(
      '/api/resource/Sales Invoice',
      queryParameters: {
        'fields': jsonEncode(['name', 'customer', 'grand_total', 'outstanding_amount', 'posting_date', 'status']),
        'limit_page_length': 50,
        'order_by': 'posting_date desc',
        if (query.isNotEmpty) 'filters': jsonEncode([['customer', 'like', '%$query%']]),
      },
    );
    final data = response.data['data'];
    if (data is! List) return [];
    return data.whereType<Map>().map(
      (inv) => SalesInvoiceSummary(
        name: inv['name']?.toString() ?? '',
        customer: inv['customer']?.toString() ?? '',
        grandTotal: double.tryParse(inv['grand_total']?.toString() ?? '') ?? 0,
        outstandingAmount: double.tryParse(inv['outstanding_amount']?.toString() ?? '') ?? 0,
        postingDate: inv['posting_date']?.toString() ?? '',
        status: inv['status']?.toString() ?? '',
      ),
    ).where((inv) => inv.name.isNotEmpty).toList();
  }

  /// Standard Frappe print-format PDF download — no custom endpoint
  /// needed for this, Frappe already exposes it for every doctype.
  Future<Uint8List> downloadPdfBytes(String invoiceName) async {
    final response = await _apiClient.dio.get(
      '/api/method/frappe.utils.print_format.download_pdf',
      queryParameters: {
        'doctype': 'Sales Invoice',
        'name': invoiceName,
        'no_letterhead': 0,
      },
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data as List<int>);
  }
}
