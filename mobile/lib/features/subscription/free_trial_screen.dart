import 'package:flutter/material.dart';

import 'payment_method_sheet.dart';
import 'subscription_state.dart';

// Design source: Figma file l2xLt83qATZvLGPblTsvDh, node 1:234
// ("Retail POS - First Launch Trial Dialog"). Colors/text pulled
// directly from that node; icons swapped for Material icons since
// the rest of this app (cart_screen.dart, login_screen.dart) already
// uses Icons.* rather than a custom SVG asset pipeline.

const _kGreen = Color(0xFF006948);
const _kBadgeBg = Color(0xFF85F8C4);
const _kBadgeText = Color(0xFF005137);
const _kIconCircleBg = Color(0xFF99EFE5);
const _kInfoCardBg = Color(0xFFF1F3FF);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);

/// UI-only per Ahmed's direction 2026-09-05 (BACKLOG M-180). Shown as
/// a modal over the Dashboard on first launch while
/// `SubscriptionStatus.onTrial`. Call [showFreeTrialDialog] rather
/// than pushing this as a route.
Future<void> showFreeTrialDialog(
  BuildContext context, {
  SubscriptionInfo subscription = mockTrialSubscription,
}) {
  return showDialog(
    context: context,
    barrierColor: const Color(0x80293040),
    builder: (context) => Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      insetPadding: const EdgeInsets.all(16),
      child: _FreeTrialDialogContent(subscription: subscription),
    ),
  );
}

class _FreeTrialDialogContent extends StatefulWidget {
  const _FreeTrialDialogContent({required this.subscription});
  final SubscriptionInfo subscription;

  @override
  State<_FreeTrialDialogContent> createState() => _FreeTrialDialogContentState();
}

class _FreeTrialDialogContentState extends State<_FreeTrialDialogContent> {
  bool _dontShowAgain = false;

  @override
  Widget build(BuildContext context) {
    final subscription = widget.subscription;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top action bar: icon badge + close button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(color: _kIconCircleBg, shape: BoxShape.circle),
                  child: const Icon(Icons.verified, size: 18, color: _kGreen),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 18),
                  color: _kBody,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ),
          ),
          // Header content
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '30 Days Free Trial',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _kHeading),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your free trial is active. Start selling and explore the system for ${subscription.trialDaysTotal} days.',
                  style: const TextStyle(fontSize: 14, color: _kBody, height: 1.5),
                ),
              ],
            ),
          ),
          // Info card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: _kInfoCardBg, borderRadius: BorderRadius.circular(4)),
              child: Column(
                children: [
                  _infoRow(
                    'Trial status',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: _kBadgeBg, borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(color: _kGreen, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'ACTIVE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _kBadgeText,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _infoRow(
                    'Days remaining',
                    trailing: Text(
                      '${subscription.trialDaysLeft} days',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kHeading),
                    ),
                  ),
                  _infoRow(
                    'Trial end date',
                    trailing: const Text(
                      'October 24, 2026', // TODO(M-220): real date once status check is wired
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kHeading),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Checkbox row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _dontShowAgain,
                    onChanged: (v) => setState(() => _dontShowAgain = v ?? false),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 8),
                const Text("Don't show again on startup", style: TextStyle(fontSize: 14, color: _kBody)),
              ],
            ),
          ),
          // Action footer
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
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
                      // TODO(M-230): route to actual POS / New Sale flow.
                    },
                    icon: const Icon(Icons.point_of_sale, size: 18),
                    label: const Text(
                      'Start Selling',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Dismiss', style: TextStyle(fontSize: 12, color: _kBody)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, {required Widget trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: _kBody)),
          trailing,
        ],
      ),
    );
  }
}
