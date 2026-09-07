import 'package:flutter/material.dart';

/// UI-only chooser between the two payment paths Ahmed wants to
/// support (BACKLOG M-210/M-220). Neither actually charges anything
/// yet — selecting either just closes the sheet with the choice, for
/// wiring up once the backend/payment decision is made.
Future<String?> showPaymentMethodSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Choose payment method', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.credit_card),
            title: const Text('Card / online payment'),
            subtitle: const Text('Visa, Mastercard, wallets'),
            onTap: () => Navigator.of(context).pop('gateway'),
          ),
          ListTile(
            leading: const Icon(Icons.storefront),
            title: const Text('App Store / Google Play'),
            subtitle: const Text('Subscribe via your phone\'s store'),
            onTap: () => Navigator.of(context).pop('in_app_purchase'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
