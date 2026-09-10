import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../cart/pos_config.dart';
import 'close_shift_screen.dart';
import 'shift_provider.dart';

// BACKLOG M-130/M-135. No Figma design — built in the established
// visual language. Wired to real `shifts.py` endpoints for
// check/open/stats, and to the real close-shift endpoint found on
// the `pos_closing_shift` doctype controller (see close_shift_screen.dart).

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);

class ShiftsScreen extends ConsumerStatefulWidget {
  const ShiftsScreen({super.key});

  @override
  ConsumerState<ShiftsScreen> createState() => _ShiftsScreenState();
}

class _ShiftsScreenState extends ConsumerState<ShiftsScreen> {
  Map<String, dynamic>? _openShift;
  Map<String, dynamic>? _stats;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await ref.read(secureStorageProvider).loggedUser;
    final service = ref.read(shiftServiceProvider);
    final shift = user != null ? await service.checkOpenShift(user) : null;
    final stats = await service.shiftStatistics();
    if (mounted) setState(() {
      _openShift = shift;
      _stats = stats;
      _loading = false;
    });
  }

  Future<void> _openNewShift() async {
    final opened = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const _OpenShiftScreen()),
    );
    if (opened == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text('Shifts', style: TextStyle(color: _kHeading, fontWeight: FontWeight.bold)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_openShift != null) _CurrentShiftCard(shift: _openShift!, onClosed: _load) else _NoShiftCard(onOpen: _openNewShift),
                  const SizedBox(height: 20),
                  if (_stats != null) _StatsSection(stats: _stats!),
                ],
              ),
            ),
    );
  }
}

class _NoShiftCard extends StatelessWidget {
  const _NoShiftCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          const Icon(Icons.point_of_sale, size: 40, color: _kGreen),
          const SizedBox(height: 12),
          const Text('No open shift', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kHeading)),
          const SizedBox(height: 4),
          const Text('Open a shift to start recording sales for the register.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: _kBody)),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _kGreen),
            onPressed: onOpen,
            child: const Text('Open Shift'),
          ),
        ],
      ),
    );
  }
}

class _CurrentShiftCard extends StatelessWidget {
  const _CurrentShiftCard({required this.shift, required this.onClosed});
  final Map<String, dynamic> shift;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) {
    final opening = shift['pos_opening_shift'] as Map?;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFF85F8C4), borderRadius: BorderRadius.circular(12)),
                child: const Text('OPEN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF005137))),
              ),
              const SizedBox(width: 8),
              Text(opening?['name']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: _kBody)),
            ],
          ),
          const SizedBox(height: 8),
          Text('Started ${opening?['period_start_date'] ?? ''}', style: const TextStyle(fontSize: 13, color: _kHeading)),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: opening == null
                ? null
                : () async {
                    final closed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => CloseShiftScreen(openingShift: Map<String, dynamic>.from(opening))),
                    );
                    if (closed == true) onClosed();
                  },
            child: const Text('Close Shift'),
          ),
        ],
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.stats});
  final Map<String, dynamic> stats;

  @override
  Widget build(BuildContext context) {
    double num(String key) => double.tryParse(stats[key]?.toString() ?? '') ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('OVERVIEW', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kBody, letterSpacing: 0.6)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _StatCard(label: "Today's Sales", value: num('today_sales'), sub: '${stats['today_shifts'] ?? 0} shifts')),
            const SizedBox(width: 8),
            Expanded(child: _StatCard(label: 'This Week', value: num('week_sales'), sub: '${stats['week_shifts'] ?? 0} shifts')),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _StatCard(label: 'This Month', value: num('month_sales'), sub: '${stats['month_shifts'] ?? 0} shifts')),
            const SizedBox(width: 8),
            Expanded(child: _StatCard(label: 'Avg. Sale', value: num('average_sales'), sub: 'per shift')),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.sub});
  final String label;
  final double value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: _kBody)),
          const SizedBox(height: 4),
          Text(value.toStringAsFixed(2), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kHeading)),
          Text(sub, style: const TextStyle(fontSize: 10, color: _kBody)),
        ],
      ),
    );
  }
}

class _OpenShiftScreen extends ConsumerStatefulWidget {
  const _OpenShiftScreen();

  @override
  ConsumerState<_OpenShiftScreen> createState() => _OpenShiftScreenState();
}

class _OpenShiftScreenState extends ConsumerState<_OpenShiftScreen> {
  List<dynamic> _companies = [];
  List<dynamic> _paymentMethods = [];
  String? _selectedCompany;
  final Map<String, TextEditingController> _amountControllers = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await ref.read(shiftServiceProvider).openingDialogData();
    final companies = data['companies'] as List? ?? [];
    final methods = data['payments_method'] as List? ?? [];
    for (final m in methods) {
      final name = m['mode_of_payment']?.toString() ?? '';
      if (name.isNotEmpty) _amountControllers[name] = TextEditingController(text: '0');
    }
    if (mounted) setState(() {
      _companies = companies;
      _paymentMethods = methods;
      _selectedCompany = companies.any((c) => c['name']?.toString() == defaultCompany)
          ? defaultCompany
          : (companies.isNotEmpty ? companies.first['name']?.toString() : null);
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final c in _amountControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _openShift() async {
    if (_selectedCompany == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(shiftServiceProvider).openShift(
            company: _selectedCompany!,
            balanceDetails: _amountControllers.entries
                .map((e) => {
                      'mode_of_payment': e.key,
                      'opening_amount': double.tryParse(e.value.text) ?? 0,
                    })
                .toList(),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to open shift: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open Shift')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedCompany,
                  decoration: const InputDecoration(labelText: 'Company', border: OutlineInputBorder()),
                  items: _companies
                      .map((c) => DropdownMenuItem(value: c['name']?.toString(), child: Text(c['name']?.toString() ?? '')))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedCompany = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _ReadOnlyRow(label: 'POS Profile', value: defaultPosProfileName)),
                    const SizedBox(width: 8),
                    Expanded(child: _ReadOnlyRow(label: 'Warehouse', value: defaultWarehouse)),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Opening balance', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (final entry in _amountControllers.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextFormField(
                      controller: entry.value,
                      decoration: InputDecoration(labelText: entry.key, border: const OutlineInputBorder()),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _kGreen),
                  onPressed: _saving ? null : _openShift,
                  child: _saving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Open Shift'),
                ),
              ],
            ),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: _kCardBg, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: _kBody)),
          Text(value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kHeading)),
        ],
      ),
    );
  }
}
