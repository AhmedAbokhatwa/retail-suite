import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/bottom_nav.dart';
import 'invoice_models.dart';
import 'invoice_provider.dart';

// BACKLOG M-080 (list + quick create) + M-090 (payment status) +
// M-100 (PDF sharing). No Figma design — built in the established
// visual language. "Quick create" (M-080) is already covered by
// Cart's checkout (BACKLOG M-015), which is what actually creates a
// Sales Invoice — this screen is the list + PDF share on top of that.

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);

(Color bg, Color text) _statusColors(String status) {
  switch (status) {
    case 'Paid':
      return (const Color(0xFF85F8C4), const Color(0xFF005137));
    case 'Overdue':
      return (const Color(0xFFFFDAD6), const Color(0xFFBA1A1A));
    case 'Partly Paid':
      return (const Color(0xFFFFF1C2), const Color(0xFF7A5B00));
    case 'Draft':
      return (const Color(0xFFE1E8FD), _kHeading);
    default: // Unpaid, Cancelled, etc.
      return (const Color(0xFFF1F3FF), _kBody);
  }
}

class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  final _searchController = TextEditingController();
  List<SalesInvoiceSummary> _invoices = [];
  bool _loading = true;
  final Set<String> _sharing = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final invoices = await ref.read(invoiceListServiceProvider).listInvoices(query: _searchController.text);
    if (mounted) setState(() {
      _invoices = invoices;
      _loading = false;
    });
  }

  Future<void> _sharePdf(SalesInvoiceSummary invoice) async {
    setState(() => _sharing.add(invoice.name));
    try {
      final bytes = await ref.read(invoiceListServiceProvider).downloadPdfBytes(invoice.name);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, name: '${invoice.name}.pdf', mimeType: 'application/pdf')],
          subject: invoice.name,
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to share PDF: $e')));
    } finally {
      if (mounted) setState(() => _sharing.remove(invoice.name));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        title: const Text('Invoices', style: TextStyle(color: _kHeading, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by customer',
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _invoices.isEmpty
                    ? const Center(child: Text('No invoices yet — a checkout in Cart creates one', style: TextStyle(color: _kBody)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: _invoices.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => _InvoiceTile(
                            invoice: _invoices[i],
                            sharing: _sharing.contains(_invoices[i].name),
                            onShare: () => _sharePdf(_invoices[i]),
                          ),
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({required this.invoice, required this.sharing, required this.onShare});
  final SalesInvoiceSummary invoice;
  final bool sharing;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeText) = _statusColors(invoice.status);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.receipt_long_outlined, color: _kHeading, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(invoice.customer, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kHeading)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(12)),
                      child: Text(invoice.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: badgeText)),
                    ),
                  ],
                ),
                Text('${invoice.name} · ${invoice.postingDate}', style: const TextStyle(fontSize: 11, color: _kBody)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(invoice.grandTotal.toStringAsFixed(2), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _kHeading)),
              if (invoice.outstandingAmount > 0)
                Text('${invoice.outstandingAmount.toStringAsFixed(2)} due', style: const TextStyle(fontSize: 10, color: Color(0xFFBA1A1A))),
            ],
          ),
          IconButton(
            icon: sharing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.ios_share, size: 18, color: _kGreen),
            onPressed: sharing ? null : onShare,
          ),
        ],
      ),
    );
  }
}
