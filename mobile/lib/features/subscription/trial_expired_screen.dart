import 'package:flutter/material.dart';

import 'payment_method_sheet.dart';
import 'subscription_state.dart';

// Design source: Figma file l2xLt83qATZvLGPblTsvDh, node 1:2
// ("Retail POS - Trial Expired & Restricted Sale"). The design shows
// this as a bottom sheet over a read-only Sales Invoices list —
// that background list is M-080's job (not built yet), so this file
// focuses on the sheet itself, which is the reusable part: any
// restricted screen can call [showTrialExpiredSheet].

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kInfoCardBg = Color(0xFFF1F3FF);
const _kIconCircleBg = Color(0xFF99EFE5);
const _kExpiredBadgeBg = Color(0xFFFFDAD6);
const _kExpiredBadgeText = Color(0xFFBA1A1A);

/// UI-only per Ahmed's direction 2026-09-05 (BACKLOG M-190). Meant to
/// block further selling once `SubscriptionStatus.expired` — call
/// this instead of pushing a route, once M-220 wires in a real check.
Future<void> showTrialExpiredSheet(
  BuildContext context, {
  SubscriptionInfo subscription = mockExpiredSubscription,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => _TrialExpiredSheetContent(subscription: subscription),
  );
}

class _TrialExpiredSheetContent extends StatelessWidget {
  const _TrialExpiredSheetContent({required this.subscription});
  final SubscriptionInfo subscription;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 48,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: const Color(0xFFDCE2F7), borderRadius: BorderRadius.circular(12)),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: _kIconCircleBg, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.storefront, color: _kGreen, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _kExpiredBadgeBg, borderRadius: BorderRadius.circular(12)),
                        child: const Text(
                          'EXPIRED',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _kExpiredBadgeText,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Your free trial has ended',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _kHeading, height: 1.25),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Upgrade your plan to continue selling and creating new invoices. '
              'All your existing sales, products, and reports remain safely accessible.',
              style: TextStyle(fontSize: 14, color: _kBody, height: 1.6),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: _kInfoCardBg, borderRadius: BorderRadius.circular(8)),
              child: const Column(
                children: [
                  _ChecklistRow('Zero disruption to existing customer receipts'),
                  SizedBox(height: 8),
                  _ChecklistRow('All past orders safely backed up in the cloud'),
                  SizedBox(height: 8),
                  _ChecklistRow('Instant unlock upon activating shop membership'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _kGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  showPaymentMethodSheet(context);
                },
                icon: const Icon(Icons.bolt, size: 18),
                label: const Text('Upgrade Plan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'View Existing Records',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: _kBody),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, size: 15, color: _kGreen),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: _kHeading))),
      ],
    );
  }
}
