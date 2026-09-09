import 'dart:convert';

import '../../core/api/api_client.dart';

class ReportsSummary {
  const ReportsSummary({
    required this.totalSales,
    required this.totalPurchases,
    required this.salesInvoiceCount,
    required this.purchaseInvoiceCount,
    required this.dailySales,
  });

  final double totalSales;
  final double totalPurchases;
  final int salesInvoiceCount;
  final int purchaseInvoiceCount;
  final List<({String date, double total})> dailySales;

  double get netProfit => totalSales - totalPurchases;
  double get profitMargin => totalSales == 0 ? 0 : (netProfit / totalSales) * 100;
}

/// BACKLOG M-110. No dedicated reports/analytics endpoint exists
/// anywhere in `retail/retail/api/` (checked all files) — this
/// aggregates client-side from the same standard `Sales Invoice` /
/// `Purchase Invoice` REST resources the Invoices/Purchases screens
/// already use, filtered by date and summed here instead of on the
/// server. Fine for the data volumes a single shop's mobile app deals
/// with; would need a real server-side report if usage grows.
class ReportsService {
  ReportsService(this._apiClient);

  final ApiClient _apiClient;

  Future<ReportsSummary> summary({required DateTime from, required DateTime to}) async {
    final fromStr = _fmt(from);
    final toStr = _fmt(to);

    final salesResponse = await _apiClient.dio.get(
      '/api/resource/Sales Invoice',
      queryParameters: {
        'fields': jsonEncode(['grand_total', 'posting_date']),
        'filters': jsonEncode([
          ['posting_date', 'between', [fromStr, toStr]],
          ['docstatus', '=', 1],
        ]),
        'limit_page_length': 0,
      },
    );
    final purchaseResponse = await _apiClient.dio.get(
      '/api/resource/Purchase Invoice',
      queryParameters: {
        'fields': jsonEncode(['grand_total']),
        'filters': jsonEncode([
          ['posting_date', 'between', [fromStr, toStr]],
          ['docstatus', '=', 1],
        ]),
        'limit_page_length': 0,
      },
    );

    final salesRows = (salesResponse.data['data'] as List?)?.whereType<Map>().toList() ?? [];
    final purchaseRows = (purchaseResponse.data['data'] as List?)?.whereType<Map>().toList() ?? [];

    final byDay = <String, double>{};
    var totalSales = 0.0;
    for (final row in salesRows) {
      final total = double.tryParse(row['grand_total']?.toString() ?? '') ?? 0;
      totalSales += total;
      final date = row['posting_date']?.toString() ?? '';
      byDay[date] = (byDay[date] ?? 0) + total;
    }

    final totalPurchases = purchaseRows.fold<double>(
      0,
      (sum, row) => sum + (double.tryParse(row['grand_total']?.toString() ?? '') ?? 0),
    );

    final dailySales = byDay.entries.map((e) => (date: e.key, total: e.value)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return ReportsSummary(
      totalSales: totalSales,
      totalPurchases: totalPurchases,
      salesInvoiceCount: salesRows.length,
      purchaseInvoiceCount: purchaseRows.length,
      dailySales: dailySales,
    );
  }

  String _fmt(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
