import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'setup_provider.dart';
import 'setup_wizard_controller.dart';

// BACKLOG M-300 series. No Figma design — built in the app's
// established visual language. Every step's backend call is
// idempotent, so closing the app mid-wizard and reopening it is safe
// (see SetupWizardController / setup.py).

const _kGreen = Color(0xFF006948);
const _kHeading = Color(0xFF141B2B);
const _kBody = Color(0xFF3D4A42);

class SetupWizardScreen extends ConsumerStatefulWidget {
  const SetupWizardScreen({super.key});

  @override
  ConsumerState<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends ConsumerState<SetupWizardScreen> {
  @override
  void initState() {
    super.initState();
    // Resume rather than re-asking already-answered questions, when
    // this Company's setup was started but not finished (BACKLOG
    // M-300). Scheduled for after the first frame since it reads
    // providers and may trigger a rebuild.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final flowState = ref.read(companyFlowControllerProvider);
      if (flowState.status == CompanyFlowStatus.needsSetupResume && flowState.currentCompany != null) {
        ref.read(setupWizardControllerProvider.notifier).resumeFor(flowState.currentCompany!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(setupWizardControllerProvider.select((s) => s.step));

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      body: SafeArea(
        child: switch (step) {
          SetupStep.welcome => const _WelcomeStep(),
          SetupStep.company => const _CompanyStep(),
          SetupStep.warehouse => const _WarehouseStep(),
          SetupStep.posProfile => const _PosProfileStep(),
          SetupStep.paymentMethods => const _PaymentMethodsStep(),
          SetupStep.complete => const _CompleteStep(),
        },
      ),
    );
  }
}

class _StepScaffold extends StatelessWidget {
  const _StepScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    required this.onContinue,
    required this.continueLabel,
    this.loading = false,
    this.error,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final VoidCallback onContinue;
  final String continueLabel;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _kHeading)),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(fontSize: 13, color: _kBody)),
          const SizedBox(height: 24),
          Expanded(child: ListView(children: children)),
          if (error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: const Color(0xFFFFEDEA), borderRadius: BorderRadius.circular(8)),
              child: Text(error!, style: const TextStyle(color: Color(0xFFBA1A1A), fontSize: 12)),
            ),
          ],
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _kGreen, minimumSize: const Size.fromHeight(52)),
            onPressed: loading ? null : onContinue,
            child: loading
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(continueLabel),
          ),
        ],
      ),
    );
  }
}

class _WelcomeStep extends ConsumerWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.storefront, size: 72, color: _kGreen),
          const SizedBox(height: 24),
          const Text('Let\'s set up your store', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _kHeading), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          const Text(
            'A few quick questions and you\'ll be ready to start selling.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: _kBody),
          ),
          const SizedBox(height: 32),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _kGreen, minimumSize: const Size.fromHeight(52)),
            onPressed: () => ref.read(setupWizardControllerProvider.notifier).start(),
            child: const Text('Get Started'),
          ),
        ],
      ),
    );
  }
}

class _CompanyStep extends ConsumerStatefulWidget {
  const _CompanyStep();

  @override
  ConsumerState<_CompanyStep> createState() => _CompanyStepState();
}

class _CompanyStepState extends ConsumerState<_CompanyStep> {
  final _storeNameController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _countryController = TextEditingController(text: 'Egypt');
  final _currencyController = TextEditingController(text: 'EGP');

  @override
  void dispose() {
    _storeNameController.dispose();
    _companyNameController.dispose();
    _countryController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wizardState = ref.watch(setupWizardControllerProvider);
    return _StepScaffold(
      title: 'Set up your store',
      subtitle: 'This is used to set up your accounting and legal records.',
      loading: wizardState.loading,
      error: wizardState.error,
      continueLabel: 'Continue',
      onContinue: () {
        if (_storeNameController.text.trim().isEmpty || _companyNameController.text.trim().isEmpty) {
          return;
        }
        ref.read(setupWizardControllerProvider.notifier).submitCompany(
              storeName: _storeNameController.text.trim(),
              companyName: _companyNameController.text.trim(),
              country: _countryController.text.trim(),
              currency: _currencyController.text.trim(),
            );
      },
      children: [
        TextField(controller: _storeNameController, decoration: const InputDecoration(labelText: 'Store name', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: _companyNameController, decoration: const InputDecoration(labelText: 'Company name', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: _countryController, decoration: const InputDecoration(labelText: 'Country', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: _currencyController, decoration: const InputDecoration(labelText: 'Currency', border: OutlineInputBorder())),
      ],
    );
  }
}

class _WarehouseStep extends ConsumerStatefulWidget {
  const _WarehouseStep();

  @override
  ConsumerState<_WarehouseStep> createState() => _WarehouseStepState();
}

class _WarehouseStepState extends ConsumerState<_WarehouseStep> {
  final _warehouseNameController = TextEditingController(text: 'Main Warehouse');

  @override
  void dispose() {
    _warehouseNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wizardState = ref.watch(setupWizardControllerProvider);
    return _StepScaffold(
      title: 'Set up your warehouse',
      subtitle: 'Where your stock is tracked from. You can add more later.',
      loading: wizardState.loading,
      error: wizardState.error,
      continueLabel: 'Continue',
      onContinue: () {
        if (_warehouseNameController.text.trim().isEmpty) return;
        ref.read(setupWizardControllerProvider.notifier).submitWarehouse(
              warehouseName: _warehouseNameController.text.trim(),
            );
      },
      children: [
        TextField(controller: _warehouseNameController, decoration: const InputDecoration(labelText: 'Warehouse name', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        _ReadOnlyField(label: 'Company', value: wizardState.company ?? ''),
      ],
    );
  }
}

class _PosProfileStep extends ConsumerStatefulWidget {
  const _PosProfileStep();

  @override
  ConsumerState<_PosProfileStep> createState() => _PosProfileStepState();
}

class _PosProfileStepState extends ConsumerState<_PosProfileStep> {
  final _posNameController = TextEditingController(text: 'Main POS');

  @override
  void dispose() {
    _posNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wizardState = ref.watch(setupWizardControllerProvider);
    return _StepScaffold(
      title: 'Set up your POS',
      subtitle: 'This is the register your sales will go through.',
      loading: wizardState.loading,
      error: wizardState.error,
      continueLabel: 'Continue',
      onContinue: () {
        if (_posNameController.text.trim().isEmpty) return;
        ref.read(setupWizardControllerProvider.notifier).setPendingPosName(_posNameController.text.trim());
      },
      children: [
        TextField(controller: _posNameController, decoration: const InputDecoration(labelText: 'POS name', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        _ReadOnlyField(label: 'Company', value: wizardState.company ?? ''),
        const SizedBox(height: 12),
        _ReadOnlyField(label: 'Warehouse', value: wizardState.warehouse ?? ''),
      ],
    );
  }
}

class _PaymentMethodsStep extends ConsumerWidget {
  const _PaymentMethodsStep();

  // Retail-friendly names only — no "Mode of Payment" anywhere in the
  // UI. The backend (setup.py's create_pos_profile) translates these
  // into whatever ERPNext records are needed.
  static const _available = ['Cash', 'Card', 'Bank Transfer'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizardState = ref.watch(setupWizardControllerProvider);
    final controller = ref.read(setupWizardControllerProvider.notifier);

    return _StepScaffold(
      title: 'How do your customers pay?',
      subtitle: 'Pick as many as you take — you can change this later in Settings.',
      loading: wizardState.loading,
      error: wizardState.error,
      continueLabel: 'Finish Setup',
      onContinue: controller.submitPaymentMethods,
      children: [
        for (final method in _available)
          CheckboxListTile(
            title: Text(method),
            value: wizardState.selectedPaymentMethods.contains(method),
            onChanged: (_) => controller.togglePaymentMethod(method),
            activeColor: _kGreen,
          ),
      ],
    );
  }
}

class _CompleteStep extends ConsumerWidget {
  const _CompleteStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizardState = ref.watch(setupWizardControllerProvider);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: Text('🎉', style: TextStyle(fontSize: 56))),
          const SizedBox(height: 16),
          const Text("You're ready to sell", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _kHeading), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          const Text('Your store is configured successfully.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: _kBody)),
          const SizedBox(height: 24),
          _ReadOnlyField(label: 'Company', value: wizardState.company ?? ''),
          const SizedBox(height: 8),
          _ReadOnlyField(label: 'Warehouse', value: wizardState.warehouse ?? ''),
          const SizedBox(height: 8),
          _ReadOnlyField(label: 'POS', value: wizardState.posProfile ?? ''),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _kGreen, minimumSize: const Size.fromHeight(52)),
            onPressed: () => context.go('/'),
            child: const Text('Go to Dashboard'),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFF1F3FF), borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: _kBody)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kHeading)),
        ],
      ),
    );
  }
}
