import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bottom_nav.dart';
import '../cart/cart_item.dart';
import '../cart/cart_provider.dart';
import '../shifts/shifts_screen.dart';
import '../subscription/trial_indicator_bar.dart';

// Design source: Figma file l2xLt83qATZvLGPblTsvDh, node 1:419
// ("Retail POS - Dashboard with Trial Indicator"). This is the real
// post-login landing screen (BACKLOG M-020), replacing the old
// placeholder HomeScreen. Revenue split, stock alert, and recent
// sales are still mock data — no backend list endpoint wired yet
// (that's M-080/M-110's job); Express Actions and Quick Pick DO wire
// to real things where they exist (Cart, Settings).

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);
const _kAlertBg = Color(0xFFFFEDEA);
const _kAlertText = Color(0xFFBA1A1A);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: _kGreen, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Corner Store Mart', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kHeading)),
                  Text('Reg #1 · Cashier On', style: TextStyle(fontSize: 11, color: _kBody)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.access_time, color: _kHeading),
            tooltip: 'Shifts',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ShiftsScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: _kHeading),
            onPressed: () => context.push('/cart'),
          ),
          const CircleAvatar(radius: 16, backgroundColor: _kGreen, child: Icon(Icons.person, size: 16, color: Colors.white)),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const TrialIndicatorBar(),
          const SizedBox(height: 16),
          const _RevenueCard(),
          const SizedBox(height: 16),
          const _StockAlertBanner(),
          const SizedBox(height: 20),
          const Text('EXPRESS ACTIONS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kBody, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          _ExpressActionsGrid(),
          const SizedBox(height: 20),
          const Text('QUICK PICK · FAST KEYS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kBody, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          const _QuickPickRow(),
          const SizedBox(height: 20),
          const Text('RECENT SALES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kBody, letterSpacing: 0.6)),
          const SizedBox(height: 8),
          const _RecentSalesList(),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("TODAY'S REVENUE", style: TextStyle(fontSize: 12, color: _kBody, letterSpacing: 0.6)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFF85F8C4), borderRadius: BorderRadius.circular(12)),
                child: const Text('+14.2%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF005137))),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('\$1,240.00', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: _kHeading)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(12)),
                  child: const Text('38 orders', style: TextStyle(fontSize: 11, color: _kHeading)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SplitPill(icon: Icons.payments_outlined, label: 'Cash In Drawer', amount: '\$780.00'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SplitPill(icon: Icons.credit_card, label: 'Card / Digital', amount: '\$460.00'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SplitPill extends StatelessWidget {
  const _SplitPill({required this.icon, required this.label, required this.amount});
  final IconData icon;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, size: 13, color: _kBody), const SizedBox(width: 4), Expanded(child: Text(label, style: const TextStyle(fontSize: 11, color: _kBody)))]),
          const SizedBox(height: 4),
          Text(amount, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kHeading)),
        ],
      ),
    );
  }
}

class _StockAlertBanner extends StatelessWidget {
  const _StockAlertBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _kAlertBg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: _kAlertText, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('3 items critically low in stock', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kAlertText)),
          ),
          const Icon(Icons.chevron_right, size: 18, color: _kAlertText),
        ],
      ),
    );
  }
}

class _ExpressActionsGrid extends StatelessWidget {
  const _ExpressActionsGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.6,
      children: [
        _ActionTile(icon: Icons.point_of_sale, label: 'New Sale', filled: true, onTap: () => context.push('/cart')),
        _ActionTile(icon: Icons.qr_code_scanner, label: 'Scan Barcode', filled: false, accent: true, onTap: () => context.push('/cart')),
        _ActionTile(
          icon: Icons.add_box_outlined,
          label: 'Add Product',
          filled: false,
          onTap: () => context.push('/products'),
        ),
        _ActionTile(
          icon: Icons.receipt_long_outlined,
          label: 'Create Invoice',
          filled: false,
          onTap: () => context.push('/invoices'),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.label, required this.filled, this.accent = false, required this.onTap});
  final IconData icon;
  final String label;
  final bool filled;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? _kGreen : (accent ? const Color(0xFF99EFE5) : Colors.white);
    final fg = filled ? Colors.white : _kHeading;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg))),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickPickRow extends ConsumerWidget {
  const _QuickPickRow();

  static const _items = [
    (name: 'Sunsilk Shampoo 400ml', subtitle: 'Personal Care', price: 25.00, code: 'SUNSILK-400'),
    (name: 'Olive Oil 1L', subtitle: 'Grocery', price: 45.00, code: 'OLIVE-1L'),
    (name: 'Tissue Box 150s', subtitle: 'Household', price: 19.50, code: 'TISSUE-150'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final item = _items[i];
          return _QuickPickCard(
            name: item.name,
            subtitle: item.subtitle,
            price: item.price,
            onTap: () {
              ref.read(cartControllerProvider.notifier).addItem(
                    CartItem(itemCode: item.code, itemName: item.name, rate: item.price, qty: 1),
                  );
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Added ${item.name} to cart')));
            },
          );
        },
      ),
    );
  }
}

class _QuickPickCard extends StatelessWidget {
  const _QuickPickCard({required this.name, required this.subtitle, required this.price, required this.onTap});
  final String name;
  final String subtitle;
  final double price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kHeading)),
            Text(subtitle, style: const TextStyle(fontSize: 10, color: _kBody)),
            Text('\$${price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _kGreen)),
          ],
        ),
      ),
    );
  }
}

class _RecentSalesList extends StatelessWidget {
  const _RecentSalesList();

  static const _sales = [
    (name: 'Walk-in Customer', invoice: 'INV-000042', method: 'Cash', time: '2 min ago', amount: 84.50, items: 3),
    (name: 'Sara Ahmed', invoice: 'INV-000041', method: 'Card', time: '18 min ago', amount: 132.00, items: 5),
    (name: 'Walk-in Customer', invoice: 'INV-000040', method: 'Cash', time: '1 hr ago', amount: 27.00, items: 1),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          for (var i = 0; i < _sales.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _RecentSaleTile(sale: _sales[i]),
          ],
        ],
      ),
    );
  }
}

class _RecentSaleTile extends StatelessWidget {
  const _RecentSaleTile({required this.sale});
  final ({String name, String invoice, String method, String time, double amount, int items}) sale;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: _kCardBg,
        child: Icon(sale.method == 'Cash' ? Icons.payments_outlined : Icons.credit_card, size: 18, color: _kHeading),
      ),
      title: Text(sale.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kHeading)),
      subtitle: Text('${sale.invoice} · ${sale.items} items · ${sale.time}', style: const TextStyle(fontSize: 11, color: _kBody)),
      trailing: Text('\$${sale.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _kHeading)),
    );
  }
}
