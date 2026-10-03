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
    this.posProfile,
    this.selectedPaymentMethods = const {'Cash'},
  });

  final SetupStep step;
  final bool loading;
  final String? error;
  final String? company;
  final String? warehouse;
  final String? posProfile;
  final Set<String> selectedPaymentMethods;

  SetupWizardState copyWith({
    SetupStep? step,
    bool? loading,
    String? error,
    bool clearError = false,
    String? company,
    String? warehouse,
    String? posProfile,
    Set<String>? selectedPaymentMethods,
  }) {
    return SetupWizardState(
      step: step ?? this.step,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      company: company ?? this.company,
      warehouse: warehouse ?? this.warehouse,
      posProfile: posProfile ?? this.posProfile,
      selectedPaymentMethods: selectedPaymentMethods ?? this.selectedPaymentMethods,
    );
  }
}

/// Drives the Setup Wizard, one Company at a time (BACKLOG M-300
/// series). Two entry points:
/// - [start] — brand new store, no Company yet (the
///   `CompanyFlowStatus.needsFirstCompany` / "Add Store" case).
/// - [resumeFor] — a Company already exists but didn't finish setup
///   (`CompanyFlowStatus.needsSetupResume`) — jumps to whichever step
///   comes after whatever's already saved, instead of starting over.
///
/// Each step's backend call is idempotent (see setup.py), so retrying
/// a failed step never creates a duplicate Warehouse/POS Profile.
class SetupWizardController extends StateNotifier<SetupWizardState> {
  SetupWizardController(this._ref) : super(const SetupWizardState());

  final Ref _ref;

  void start() => state = const SetupWizardState(step: SetupStep.company);

  /// Loads whatever this Company already has saved and resumes right
  /// after it, rather than re-asking for things already answered.
  Future<void> resumeFor(String company) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final status = await _ref.read(setupServiceProvider).getStatus(company);
      final nextStep = status.posProfileOrNull != null
          ? SetupStep.paymentMethods
          : status.warehouseOrNull != null
              ? SetupStep.posProfile
              : SetupStep.warehouse;
      state = SetupWizardState(
        step: nextStep,
        company: status.company,
        warehouse: status.warehouse,
        posProfile: status.posProfile,
      );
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

  Future<void> submitPosProfile({required String posName}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final result = await _ref.read(setupServiceProvider).createPosProfile(
            posName: posName,
            company: state.company!,
            warehouse: state.warehouse!,
          );
      state = state.copyWith(
        loading: false,
        posProfile: result['pos_profile']?.toString(),
        step: SetupStep.paymentMethods,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: _friendly(e));
    }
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

  Future<void> submitPaymentMethods() async {
    if (state.selectedPaymentMethods.isEmpty) {
      state = state.copyWith(error: 'Pick at least one payment method');
      return;
    }
    state = state.copyWith(loading: true, clearError: true);
    try {
      await _ref.read(setupServiceProvider).configurePaymentMethods(
            posProfile: state.posProfile!,
            methods: state.selectedPaymentMethods.toList(),
            company: state.company!,
          );
      await _ref.read(setupServiceProvider).completeSetup(state.company!);
      final freshStatus = await _ref.read(setupServiceProvider).getStatus(state.company!);
      _ref.read(companyFlowControllerProvider.notifier).completeSetupFor(state.company!, freshStatus);
      state = state.copyWith(loading: false, step: SetupStep.complete);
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
