import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shift_provider.dart';

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);

/// BACKLOG M-135. Real endpoint found on the `pos_closing_shift`
/// doctype controller (`get_shift_summary` / `make_closing_shift_from_opening`)
/// — see shift_service.dart's doc comment for how that was confirmed.
///
/// The server computes an *expected* amount per payment method from
/// every sale/payment on the shift and requires the counted
/// (`closingBalance`) amount to match it exactly — any difference is
/// rejected outright (`can_close` check server-side), not recorded as
/// a variance. So this screen shows the expected total per method,
/// pre-fills the input with it, and surfaces the server's error
/// verbatim if the cashier's count doesn't match.
class CloseShiftScreen extends ConsumerStatefulWidget {
  const CloseShiftScreen({super.key, required this.openingShift});
  final Map<String, dynamic> openingShift;

  @override
  ConsumerState<CloseShiftScreen> createState() => _CloseShiftScreenState();
}

class _CloseShiftScreenState extends ConsumerState<CloseShiftScreen> {
  List<dynamic> _payments = [];
  final Map<String, TextEditingController> _countedControllers = {};
  bool _loading = true;
  bool _closing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final summary = await ref.read(shiftServiceProvider).shiftSummary(widget.openingShift['name'].toString());
    final payments = summary['payments'] as List? ?? [];
    for (final p in payments) {
      final mop = p['mode_of_payment']?.toString() ?? '';
      final expected = _expectedTotal(p);
      if (mop.isNotEmpty) {
        _countedControllers[mop] = TextEditingController(text: expected.toStringAsFixed(2));
      }
    }
    if (mounted) setState(() {
      _payments = payments;
      _loading = false;
    });
  }

  double _expectedTotal(dynamic payment) {
    final opening = double.tryParse(payment['opening_amount']?.toString() ?? '') ?? 0;
    final expected = double.tryParse(payment['expected_amount']?.toString() ?? '') ?? 0;
    return opening + expected;
  }

  @override
  void dispose() {
    for (final c in _countedControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmClose() async {
    setState(() {
      _closing = true;
      _error = null;
    });

    final closingDetails = _countedControllers.entries
        .map((e) => {
              'modeOfPayment': e.key,
              'closingBalance': double.tryParse(e.value.text) ?? 0,
            })
        .toList();

    final result = await ref.read(shiftServiceProvider).closeShift(
          openingShift: widget.openingShift,
          closingDetails: closingDetails,
        );

    if (!mounted) return;
    setState(() => _closing = false);

    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Close Shift')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Count the cash/card totals for this shift. The counted '
                  'amount for each payment method must match the expected '
                  'amount exactly to close.',
                  style: TextStyle(fontSize: 12, color: _kBody),
                ),
                const SizedBox(height: 16),
                for (final payment in _payments) _PaymentReconciliationRow(
                  modeOfPayment: payment['mode_of_payment']?.toString() ?? '',
                  expected: _expectedTotal(payment),
                  controller: _countedControllers[payment['mode_of_payment']?.toString() ?? '']!,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFFFEDEA), borderRadius: BorderRadius.circular(8)),
                    child: Text(_error!, style: const TextStyle(color: Color(0xFFBA1A1A), fontSize: 12)),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _kGreen),
                  onPressed: _closing ? null : _confirmClose,
                  child: _closing
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Confirm & Close Shift'),
                ),
              ],
            ),
    );
  }
}

class _PaymentReconciliationRow extends StatelessWidget {
  const _PaymentReconciliationRow({required this.modeOfPayment, required this.expected, required this.controller});
  final String modeOfPayment;
  final double expected;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(modeOfPayment, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kHeading)),
          Text('Expected: ${expected.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: _kBody)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Counted amount', filled: true, fillColor: Colors.white, isDense: true),
          ),
        ],
      ),
    );
  }
}
