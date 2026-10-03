import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/account_provider.dart';
import '../account/account_models.dart';
import '../auth/auth_provider.dart';
import '../cart/pos_config.dart';
import 'setup_models.dart';
import 'setup_service.dart';

final setupServiceProvider = Provider((ref) => SetupService(ref.watch(apiClientProvider)));

enum CompanyFlowStatus { unknown, needsFirstCompany, needsPicker, needsSetupResume, ready }

class CompanyFlowState {
  const CompanyFlowState({
    this.status = CompanyFlowStatus.unknown,
    this.companies = const [],
    this.currentCompany,
  });

  final CompanyFlowStatus status;
  final List<CompanyInfo> companies;
  final String? currentCompany;

  CompanyFlowState copyWith({
    CompanyFlowStatus? status,
    List<CompanyInfo>? companies,
    String? currentCompany,
    bool clearCurrentCompany = false,
  }) {
    return CompanyFlowState(
      status: status ?? this.status,
      companies: companies ?? this.companies,
      currentCompany: clearCurrentCompany ? null : (currentCompany ?? this.currentCompany),
    );
  }
}

/// Drives the "which store am I in" side of the app — sits between
/// login and the Dashboard. One Account (Frappe User) can own/access
/// several Companies (Ahmed's direction, 2026-09-06): this decides
/// whether to go straight into "create your first store", show a
/// picker, resume an incomplete store's wizard, or go straight to the
/// Dashboard for an already-set-up store. `PosConfig` (used by Cart/
/// Products/Purchases/Shifts) is populated here, once a Company with
/// complete setup is the active one — not by the wizard directly.
class CompanyFlowController extends StateNotifier<CompanyFlowState> {
  CompanyFlowController(this._ref) : super(const CompanyFlowState());

  final Ref _ref;

  Future<void> load() async {
    final companies = await _ref.read(accountServiceProvider).getMyCompanies();

    if (companies.isEmpty) {
      state = CompanyFlowState(status: CompanyFlowStatus.needsFirstCompany, companies: companies);
      return;
    }

    if (companies.length == 1) {
      await selectCompany(companies.first.company, companies: companies);
      return;
    }

    state = CompanyFlowState(status: CompanyFlowStatus.needsPicker, companies: companies);
  }

  /// Called by the Company Picker when the user taps a store, and
  /// internally when there's only one to begin with.
  Future<void> selectCompany(String company, {List<CompanyInfo>? companies}) async {
    final config = await _ref.read(setupServiceProvider).getStatus(company);

    if (!config.setupComplete) {
      state = CompanyFlowState(
        status: CompanyFlowStatus.needsSetupResume,
        companies: companies ?? state.companies,
        currentCompany: company,
      );
      return;
    }

    _applyToPosConfig(config);
    state = CompanyFlowState(
      status: CompanyFlowStatus.ready,
      companies: companies ?? state.companies,
      currentCompany: company,
    );
  }

  /// Called by the Setup Wizard once `complete_setup` succeeds for
  /// whichever company it was running for — avoids a redundant fetch
  /// right after the wizard already has the final config in hand.
  /// Also adds/updates this company in the stored list, so "Switch
  /// Store" afterwards (e.g. right after "Add Store") shows it
  /// without needing a separate reload.
  void completeSetupFor(String company, SetupConfig config) {
    _applyToPosConfig(config);
    final updatedCompanies = [
      ...state.companies.where((c) => c.company != company),
      CompanyInfo(company: company, setupComplete: true),
    ];
    state = CompanyFlowState(status: CompanyFlowStatus.ready, companies: updatedCompanies, currentCompany: company);
  }

  /// "Switch Store" — back to the picker without logging out. Also
  /// used for "Add Store": the wizard starting fresh with no
  /// `currentCompany` set is exactly the `needsFirstCompany` case,
  /// reused here for "one more company, same account".
  void switchStore() {
    PosConfig.clear();
    state = state.copyWith(status: CompanyFlowStatus.needsPicker, clearCurrentCompany: true);
  }

  void reset() {
    PosConfig.clear();
    state = const CompanyFlowState();
  }

  void _applyToPosConfig(SetupConfig config) {
    PosConfig.update(
      posProfileName: config.posProfile ?? '',
      customerName: config.defaultCustomer ?? '',
      company: config.company ?? '',
      warehouse: config.warehouse ?? '',
    );
  }
}

final companyFlowControllerProvider = StateNotifierProvider<CompanyFlowController, CompanyFlowState>(
  (ref) => CompanyFlowController(ref),
);
