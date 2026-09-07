import 'package:flutter/material.dart';

import 'payment_method_sheet.dart';
import 'subscription_state.dart';

// Design source: Figma file l2xLt83qATZvLGPblTsvDh, node 1:422
// ("Section - Subtle Compact Trial Indicator Bar"). Standalone
// reusable widget — drop it at the top of the Dashboard once M-020
// builds that screen; not wired in anywhere yet.

/// Small "Free Trial · X days left" bar with an inline Upgrade
/// button. Only meaningful while `SubscriptionStatus.onTrial`.
class TrialIndicatorBar extends StatelessWidget {
  const TrialIndicatorBar({super.key, this.subscription = mockTrialSubscription});

  final SubscriptionInfo subscription;

  @override
  Widget build(BuildContext context) {
    if (subscription.status != SubscriptionStatus.onTrial) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFF1F3FF), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Color(0xFF006948), shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 12, color: Color(0xFF3D4A42)),
                  children: [
                    const TextSpan(text: 'Free Trial · '),
                    TextSpan(
                      text: '${subscription.trialDaysLeft} days left',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF141B2B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showPaymentMethodSheet(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFDCE2F7), borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'Upgrade',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF006948)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
