import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'setup_models.dart';
import 'setup_provider.dart';

enum SetupStep { welcome, company, warehouse, posProfile, paymentMethods, complete }

class SetupWizardState {
  const SetupWizardState({
    this.step = SetupStep.welcome,
    this.loading = false,
    this.error,
    this.company,
    this.warehouse,
    this.pendingPosName,
    this.posProfile,
    // Cash and Card on by default, Bank Transfer off — per Ahmed's
    // spec (2026-09-06): "How do your customers pay?" should feel
    // like a retail choice, not an empty form to fill in.
    this.selectedPaymentMethods = const {'Cash', 'Card'},
  });

  final SetupStep step;
  final bool loading;
  final String? error;
  final String? company;
  final String? warehouse;
  // Held here between the POS step (collects the name) and the
  // Payment Methods step (actually submits both together) — POS
  // Profile's own backend validation rejects being created with an
  // empty payments table, so there's no "create POS, add payments
  // after" step boundary anymore.
  final String? pendingPosName;
  final String? posProfile;
  final Set<String> selectedPaymentMethods;

  SetupWizardState copyWith({
    SetupStep? step,
    bool? loading,
    String? error,
    bool clearError = false,
    String? company,
    String? warehouse,
    String? pendingPosName,
    String? posProfile,
    Set<String>? selectedPaymentMethods,
  }) {
    return SetupWizardState(
      step: step ?? this.step,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      company: company ?? this.company,
      warehouse: warehouse ?? this.warehouse,
      pendingPosName: pendingPosName ?? this.pendingPosName,
      posProfile: posProfile ?? this.posProfile,
      selectedPaymentMethods: selectedPaymentMethods ?? this.selectedPaymentMethods,
    );
  }
}

/// Drives the Setup Wizard, one Company at a time (BACKLOG M-300/
/// M-370 series). Two entry points:
/// - [start] — brand new store, no Company yet.
/// - [resumeFor] — a Company already exists but didn't finish setup —
///   jumps to whichever step comes after whatever's already saved.
///
/// Each step's backend call is idempotent (see setup.py), so retrying
/// a failed step never creates a duplicate Warehouse/POS Profile.
class SetupWizardController extends StateNotifier<SetupWizardState> {
  SetupWizardController(this._ref) : super(const SetupWizardState());

  final Ref _ref;

  void start() => state = const SetupWizardState(step: SetupStep.company);

  /// Loads whatever this Company already has saved and resumes right
  /// after it. If a POS Profile already exists, payment methods were
  /// necessarily already attached when it was created (the backend
  /// call that creates one always includes them now) — so there's
  /// nothing left to ask, just finalize.
  Future<void> resumeFor(String company) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final status = await _ref.read(setupServiceProvider).getStatus(company);

      if (status.posProfileOrNull != null) {
        await _ref.read(setupServiceProvider).completeSetup(company);
        final fresh = await _ref.read(setupServiceProvider).getStatus(company);
        _ref.read(companyFlowControllerProvider.notifier).completeSetupFor(company, fresh);
        state = SetupWizardState(
          step: SetupStep.complete,
          company: company,
          warehouse: status.warehouse,
          posProfile: status.posProfile,
        );
        return;
      }

      final nextStep = status.warehouseOrNull != null ? SetupStep.posProfile : SetupStep.warehouse;
      state = SetupWizardState(step: nextStep, company: status.company, warehouse: status.warehouse);
    } catch (e) {
      state = state.copyWith(loading: false, error: _friendly(e));
    }
  }

  Future<void> submitCompany({
    required String storeName,
    required String companyName,
    required String country,
    required String currency,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final company = await _ref.read(setupServiceProvider).createCompany(
            storeName: storeName,
            companyName: companyName,
            country: country,
            currency: currency,
          );
      state = state.copyWith(loading: false, company: company, step: SetupStep.warehouse);
    } catch (e) {
      state = state.copyWith(loading: false, error: _friendly(e));
    }
  }

  Future<void> submitWarehouse({required String warehouseName}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final warehouse = await _ref.read(setupServiceProvider).createWarehouse(
            warehouseName: warehouseName,
            company: state.company!,
          );
      state = state.copyWith(loading: false, warehouse: warehouse, step: SetupStep.posProfile);
    } catch (e) {
      state = state.copyWith(loading: false, error: _friendly(e));
    }
  }

  /// No backend call here anymore — just holds the name until Payment
  /// Methods is answered too, then both are sent together.
  void setPendingPosName(String posName) {
    state = state.copyWith(pendingPosName: posName, step: SetupStep.paymentMethods, clearError: true);
  }

  void togglePaymentMethod(String method) {
    final updated = Set<String>.from(state.selectedPaymentMethods);
    if (updated.contains(method)) {
      updated.remove(method);
    } else {
      updated.add(method);
    }
    state = state.copyWith(selectedPaymentMethods: updated);
  }

  /// Creates the POS Profile AND attaches the chosen payment methods
  /// in one backend call (`create_pos_profile`), then finalizes setup.
  Future<void> submitPaymentMethods() async {
    if (state.selectedPaymentMethods.isEmpty) {
      state = state.copyWith(error: 'Pick at least one payment method');
      return;
    }
    state = state.copyWith(loading: true, clearError: true);
    try {
      final result = await _ref.read(setupServiceProvider).createPosProfile(
            posName: state.pendingPosName!,
            company: state.company!,
            warehouse: state.warehouse!,
            paymentMethods: state.selectedPaymentMethods.toList(),
          );
      final posProfile = result['pos_profile']?.toString();

      await _ref.read(setupServiceProvider).completeSetup(state.company!);
      final freshStatus = await _ref.read(setupServiceProvider).getStatus(state.company!);
      _ref.read(companyFlowControllerProvider.notifier).completeSetupFor(state.company!, freshStatus);

      state = state.copyWith(loading: false, posProfile: posProfile, step: SetupStep.complete);
    } catch (e) {
      state = state.copyWith(loading: false, error: _friendly(e));
    }
  }

  String _friendly(Object e) => e.toString().replaceFirst('Exception: ', '');
}

final setupWizardControllerProvider =
    StateNotifierProvider<SetupWizardController, SetupWizardState>((ref) => SetupWizardController(ref));

extension on SetupConfig {
  String? get warehouseOrNull => warehouse?.isNotEmpty == true ? warehouse : null;
  String? get posProfileOrNull => posProfile?.isNotEmpty == true ? posProfile : null;
}
