import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../setup/setup_provider.dart';
import '../setup/setup_wizard_controller.dart';

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);
const _kCardBg = Color(0xFFF1F3FF);

/// Shown when the current account has more than one store, and
/// reachable later as "Switch Store" (BACKLOG M-360) — switching
/// stores is explicitly NOT a logout, per Ahmed's direction.
class CompanyPickerScreen extends ConsumerWidget {
  const CompanyPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flowState = ref.watch(companyFlowControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Select your store')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final info in flowState.companies)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: _kCardBg,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    await ref.read(companyFlowControllerProvider.notifier).selectCompany(info.company);
                    if (!context.mounted) return;
                    final status = ref.read(companyFlowControllerProvider).status;
                    context.go(status == CompanyFlowStatus.ready ? '/' : '/setup');
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.storefront, color: _kGreen),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(info.company, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _kHeading)),
                        ),
                        if (!info.setupComplete)
                          const Text('Setup incomplete', style: TextStyle(fontSize: 11, color: _kBody)),
                        const Icon(Icons.chevron_right, color: _kBody),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              ref.read(setupWizardControllerProvider.notifier).start();
              context.push('/setup');
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Store'),
          ),
        ],
      ),
    );
  }
}
