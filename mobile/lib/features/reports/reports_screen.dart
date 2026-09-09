import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/bottom_nav.dart';
import 'reports_provider.dart';
import 'reports_service.dart';

// BACKLOG M-110. No Figma design, no backend report endpoint — see
// reports_service.dart for why this aggregates client-side.

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);

enum _Period { today, week, month, all }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  _Period _period = _Period.month;
  ReportsSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  (DateTime, DateTime) _range() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case _Period.today:
        return (today, today);
      case _Period.week:
        return (today.subtract(Duration(days: today.weekday - 1)), today);
      case _Period.month:
        return (DateTime(today.year, today.month, 1), today);
      case _Period.all:
        return (DateTime(2000, 1, 1), today);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final (from, to) = _range();
    final summary = await ref.read(reportsServiceProvider).summary(from: from, to: to);
    if (mounted) setState(() {
      _summary = summary;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        title: const Text('Reports', style: TextStyle(color: _kHeading, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<_Period>(
              segments: const [
                ButtonSegment(value: _Period.today, label: Text('Today')),
                ButtonSegment(value: _Period.week, label: Text('Week')),
                ButtonSegment(value: _Period.month, label: Text('Month')),
                ButtonSegment(value: _Period.all, label: Text('All Time')),
              ],
              selected: {_period},
              onSelectionChanged: (s) {
                setState(() => _period = s.first);
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading || _summary == null
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Row(
                          children: [
                            Expanded(child: _SummaryCard(label: 'Total Sales', value: _summary!.totalSales, sub: '${_summary!.salesInvoiceCount} invoices')),
                            const SizedBox(width: 8),
                            Expanded(child: _SummaryCard(label: 'Total Purchases', value: _summary!.totalPurchases, sub: '${_summary!.purchaseInvoiceCount} invoices')),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: _SummaryCard(label: 'Net Profit', value: _summary!.netProfit, sub: 'Sales − Purchases', highlight: true)),
                            const SizedBox(width: 8),
                            Expanded(child: _SummaryCard(label: 'Profit Margin', value: _summary!.profitMargin, sub: '', isPercent: true)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Text('SALES TREND', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kBody, letterSpacing: 0.6)),
                        const SizedBox(height: 8),
                        _SalesTrendChart(dailySales: _summary!.dailySales),
                      ],
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.sub, this.highlight = false, this.isPercent = false});
  final String label;
  final double value;
  final String sub;
  final bool highlight;
  final bool isPercent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: _kBody)),
          const SizedBox(height: 4),
          Text(
            isPercent ? '${value.toStringAsFixed(1)}%' : value.toStringAsFixed(2),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: highlight ? _kGreen : _kHeading),
          ),
          if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 10, color: _kBody)),
        ],
      ),
    );
  }
}

class _SalesTrendChart extends StatelessWidget {
  const _SalesTrendChart({required this.dailySales});
  final List<({String date, double total})> dailySales;

  @override
  Widget build(BuildContext context) {
    if (dailySales.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
        child: const Center(child: Text('No sales in this period', style: TextStyle(color: _kBody))),
      );
    }

    // Keep the chart readable — show at most the last 14 days of data.
    final points = dailySales.length > 14 ? dailySales.sublist(dailySales.length - 14) : dailySales;
    final maxValue = points.map((p) => p.total).fold<double>(0, (a, b) => a > b ? a : b);

    return Container(
      height: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final point in points)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Tooltip(
                  message: '${point.date}: ${point.total.toStringAsFixed(2)}',
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: maxValue == 0 ? 4 : (point.total / maxValue) * 110,
                        decoration: BoxDecoration(
                          color: _kGreen,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        point.date.length >= 10 ? point.date.substring(8, 10) : point.date,
                        style: const TextStyle(fontSize: 9, color: _kBody),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
