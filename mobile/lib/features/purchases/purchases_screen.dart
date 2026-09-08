import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_supplier_screen.dart';
import 'create_purchase_invoice_screen.dart';
import 'purchase_models.dart';
import 'purchase_provider.dart';

// BACKLOG M-060 (Purchase Invoices) + M-070 (Suppliers). No Figma
// design for this screen — built in the established visual language.
// No dedicated backend endpoint either (unlike Cart/Products) — uses
// Frappe's standard `/api/resource/<Doctype>` REST directly.

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);

class PurchasesScreen extends ConsumerStatefulWidget {
  const PurchasesScreen({super.key});

  @override
  ConsumerState<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends ConsumerState<PurchasesScreen> {
  int _tab = 0; // 0 = Invoices, 1 = Suppliers
  List<PurchaseInvoiceSummary> _invoices = [];
  List<Supplier> _suppliers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final service = ref.read(purchaseServiceProvider);
    final invoices = await service.listPurchaseInvoices();
    final suppliers = await service.listSuppliers();
    if (mounted) setState(() {
      _invoices = invoices;
      _suppliers = suppliers;
      _loading = false;
    });
  }

  Future<void> _createInvoice() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreatePurchaseInvoiceScreen()),
    );
    if (created == true) _load();
  }

  Future<void> _addSupplier() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddSupplierScreen()),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text('Purchases', style: TextStyle(color: _kHeading, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 0, label: Text('Invoices (${_invoices.length})')),
                ButtonSegment(value: 1, label: Text('Suppliers (${_suppliers.length})')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: _tab == 0 ? _buildInvoicesList() : _buildSuppliersList(),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kGreen,
        onPressed: _tab == 0 ? _createInvoice : _addSupplier,
        icon: const Icon(Icons.add),
        label: Text(_tab == 0 ? 'Create Invoice' : 'Add Supplier'),
      ),
    );
  }

  Widget _buildInvoicesList() {
    if (_invoices.isEmpty) {
      return const Center(child: Text('No purchase invoices yet', style: TextStyle(color: _kBody)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _invoices.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final inv = _invoices[i];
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
                    Text(inv.supplier, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kHeading)),
                    Text('${inv.name} · ${inv.postingDate} · ${inv.status}', style: const TextStyle(fontSize: 11, color: _kBody)),
                  ],
                ),
              ),
              Text(inv.grandTotal.toStringAsFixed(2), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _kHeading)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSuppliersList() {
    if (_suppliers.isEmpty) {
      return const Center(child: Text('No suppliers yet', style: TextStyle(color: _kBody)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _suppliers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final supplier = _suppliers[i];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
          child: Row(
            children: [
              const CircleAvatar(backgroundColor: _kCardBg, child: Icon(Icons.local_shipping_outlined, color: _kHeading, size: 18)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(supplier.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kHeading)),
                    if (supplier.mobileNo != null && supplier.mobileNo!.isNotEmpty)
                      Text(supplier.mobileNo!, style: const TextStyle(fontSize: 11, color: _kBody)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
