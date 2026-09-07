/// UI-only for now (per Ahmed's direction 2026-09-05) — no real check
/// against a backend yet. See BACKLOG.md M-200/M-210/M-220 for the
/// still-undecided pieces: how status is determined, and which
/// payment method(s) — external gateway, in-app purchase, or both —
/// actually process the monthly charge.
enum SubscriptionStatus { onTrial, expired, active }

class SubscriptionInfo {
  const SubscriptionInfo({
    required this.status,
    this.trialDaysTotal = 14,
    this.trialDaysUsed = 0,
    this.monthlyPrice = 'EGP 299/month',
    this.trialEndDateLabel = '',
    this.productsUsed = 0,
    this.productsLimit = 500,
    this.invoicesUsed = 0,
    this.invoicesLimit = 1000,
  });

  final SubscriptionStatus status;
  final int trialDaysTotal;
  final int trialDaysUsed;
  final String monthlyPrice;
  final String trialEndDateLabel;
  final int productsUsed;
  final int productsLimit;
  final int invoicesUsed;
  final int invoicesLimit;

  int get trialDaysLeft => (trialDaysTotal - trialDaysUsed).clamp(0, trialDaysTotal);
}

/// Placeholder mock data — swap for a real provider once M-200 (how
/// subscription status is checked) is decided.
const mockTrialSubscription = SubscriptionInfo(
  status: SubscriptionStatus.onTrial,
  trialDaysUsed: 9,
  trialEndDateLabel: 'Ends Oct 5, 2026',
  productsUsed: 245,
  invoicesUsed: 128,
);

const mockExpiredSubscription = SubscriptionInfo(
  status: SubscriptionStatus.expired,
  trialDaysUsed: 14,
);
