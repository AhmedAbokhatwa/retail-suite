import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/bottom_nav.dart';
import '../auth/auth_provider.dart';
import '../setup/setup_provider.dart';
import '../subscription/payment_method_sheet.dart';
import '../subscription/subscription_state.dart';

// Design source: Figma file l2xLt83qATZvLGPblTsvDh, node 1:689
// ("Retail POS - Settings & Subscription"). Colors/text pulled
// directly from that node; icons swapped for Material icons per the
// rest of this app's convention (no custom SVG asset pipeline).
//
// Device/cashier tool tiles (Printer, Scanner, Tax Rates, Backup) are
// UI-only placeholders — none of those have a backend/feature behind
// them yet, only "Log Out Cashier Session" is wired to something real
// (the existing AuthController).

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);
const _kMeterTrack = Color(0xFFE1E8FD);
const _kActiveBadgeBg = Color(0xFF85F8C4);
const _kActiveBadgeText = Color(0xFF005137);
const _kOnlineBadgeBg = Color(0xFF99EFE5);
const _kTileIconBg = Color(0xFFE1E8FD);

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.subscription = mockTrialSubscription});

  final SubscriptionInfo subscription;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: const BackButton(color: _kHeading),
        title: const Text('Shop Settings', style: TextStyle(color: _kHeading, fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: _kOnlineBadgeBg, borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 6, color: Color(0xFF006A63)),
                    SizedBox(width: 4),
                    Text('Online', style: TextStyle(fontSize: 12, color: Color(0xFF006F67))),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ShopProfileCard(),
          const SizedBox(height: 16),
          _SubscriptionCard(subscription: subscription),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'DEVICE & CASHIER TOOLS',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kBody, letterSpacing: 0.6),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
            child: Column(
              children: const [
                _ToolTile(
                  icon: Icons.print,
                  title: 'Receipt & Printer Setup',
                  subtitle: 'Bluetooth Thermal Printer Connected',
                  subtitleColor: _kGreen,
                ),
                Divider(height: 1),
                _ToolTile(
                  icon: Icons.qr_code_scanner,
                  title: 'Barcode Scanner Settings',
                  subtitle: 'Camera & USB HID Mode',
                ),
                Divider(height: 1),
                _ToolTile(
                  icon: Icons.percent,
                  title: 'Tax Rates & Discounts',
                  subtitle: 'Standard 5% (inclusive applied)',
                ),
                Divider(height: 1),
                _ToolTile(
                  icon: Icons.sync,
                  title: 'Backup & Data Export',
                  subtitle: 'Daily cloud sync • CSV invoices',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                TextButton(
                  onPressed: () {
                    ref.read(companyFlowControllerProvider.notifier).switchStore();
                    context.go('/company-picker');
                  },
                  child: const Text(
                    'Switch Store',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kGreen),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                  child: const Text(
                    'Log Out',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFBA1A1A)),
                  ),
                ),
                const Text(
                  'Terminal Build v0.1.0 • Retail Suite Mobile',
                  style: TextStyle(fontSize: 11, color: Color(0xFF6D7A72)),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 4),
    );
  }
}

class _ShopProfileCard extends StatelessWidget {
  const _ShopProfileCard();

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _kGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.storefront, color: _kGreen, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Text(
                          'Corner Store Mart', // TODO: pull from real shop profile once available
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kHeading),
                        ),
                        SizedBox(width: 6),
                        Icon(Icons.verified, size: 14, color: _kGreen),
                      ],
                    ),
                    const Text('Branch #01 • Retail Counter', style: TextStyle(fontSize: 12, color: _kBody)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(4)),
                child: const Text('Edit', style: TextStyle(fontSize: 13, color: _kHeading)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _ProfileRow(icon: Icons.phone, text: '+1 (555) 349-8201'),
          const SizedBox(height: 8),
          const _ProfileRow(icon: Icons.location_on_outlined, text: '742 Evergreen Terrace, Springfield'),
          const SizedBox(height: 8),
          const _ProfileRow(icon: Icons.badge_outlined, text: 'GSTIN / Tax ID: 27AABCU9603R1ZM'),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: _kBody),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: _kBody))),
      ],
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({required this.subscription});
  final SubscriptionInfo subscription;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CURRENT PLAN', style: TextStyle(fontSize: 12, color: _kBody, letterSpacing: 0.6)),
                  Text('Free Trial', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _kHeading)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(color: _kActiveBadgeBg, borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 6, color: _kGreen),
                    SizedBox(width: 4),
                    Text('Active', style: TextStyle(fontSize: 12, color: _kActiveBadgeText)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(4)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.hourglass_bottom, size: 14, color: _kGreen),
                    const SizedBox(width: 8),
                    RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 12, color: _kHeading),
                        children: [
                          TextSpan(
                            text: '${subscription.trialDaysLeft} days',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: _kGreen),
                          ),
                          const TextSpan(text: ' remaining'),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  subscription.trialEndDateLabel,
                  style: const TextStyle(fontSize: 11, color: _kBody),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _UsageMeter(
            icon: Icons.inventory_2_outlined,
            label: 'Products Catalog',
            used: subscription.productsUsed,
            limit: subscription.productsLimit,
          ),
          const SizedBox(height: 12),
          _UsageMeter(
            icon: Icons.receipt_long_outlined,
            label: 'Monthly Invoices',
            used: subscription.invoicesUsed,
            limit: subscription.invoicesLimit,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _kGreen,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => showPaymentMethodSheet(context),
              icon: const Icon(Icons.bolt, size: 18),
              label: const Text('Upgrade Plan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _UsageMeter extends StatelessWidget {
  const _UsageMeter({required this.icon, required this.label, required this.used, required this.limit});
  final IconData icon;
  final String label;
  final int used;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final ratio = limit == 0 ? 0.0 : (used / limit).clamp(0, 1).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: _kHeading),
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(fontSize: 12, color: _kHeading)),
              ],
            ),
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kHeading),
                children: [
                  TextSpan(text: '$used '),
                  TextSpan(text: '/ $limit', style: const TextStyle(fontWeight: FontWeight.normal, color: _kBody)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: _kMeterTrack,
            valueColor: const AlwaysStoppedAnimation(_kGreen),
          ),
        ),
      ],
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.subtitleColor = _kBody,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: _kTileIconBg, borderRadius: BorderRadius.circular(4)),
        child: Icon(icon, size: 18, color: _kHeading),
      ),
      title: Text(title, style: const TextStyle(fontSize: 15, color: _kHeading)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)),
      trailing: const Icon(Icons.chevron_right, size: 18, color: _kBody),
      onTap: () {}, // TODO: none of these tool screens exist yet
    );
  }
}
