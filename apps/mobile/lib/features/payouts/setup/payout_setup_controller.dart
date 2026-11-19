import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:frndu_mobile/features/payouts/data/payout_models.dart';

/// The methods `POST /v1/host/payout-method` accepts; the others are listed but have no form yet.
const formMethods = {PayoutMethodType.upi, PayoutMethodType.bank};

final _pan = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
final _ifsc = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
final _upi = RegExp(r'^[A-Za-z0-9._-]{2,256}@[A-Za-z]{2,64}$');
final _account = RegExp(r'^[0-9]{9,18}$');

/// Whether [value] passes the contract's rule for [field] (`payouts.md`).
bool payoutFieldValid(PayoutField field, String value) {
  final v = value.trim();
  return switch (field) {
    PayoutField.name => v.length >= 2,
    PayoutField.upi => _upi.hasMatch(v),
    PayoutField.account => _account.hasMatch(v),
    PayoutField.ifsc => _ifsc.hasMatch(v),
    PayoutField.pan => _pan.hasMatch(v),
  };
}

/// The fields of the form for [type], top to bottom.
List<PayoutField> payoutFieldsOf(PayoutMethodType type) => type == PayoutMethodType.bank
    ? const [PayoutField.name, PayoutField.account, PayoutField.ifsc, PayoutField.pan]
    : const [PayoutField.name, PayoutField.upi, PayoutField.pan];

/// The draft for [type] from the field values, trimmed; null while any field is invalid.
PayoutMethodDraft? payoutDraftOf(PayoutMethodType type, Map<PayoutField, String> values) {
  // Only read after the containsKey check below.
  String v(PayoutField f) => values[f]?.trim() ?? (throw StateError('no value'));
  if (!formMethods.contains(type)) return null;
  if (!payoutFieldsOf(type).every(values.containsKey)) return null;
  if (!payoutFieldsOf(type).every((f) => payoutFieldValid(f, v(f)))) return null;
  return type == PayoutMethodType.bank
      ? BankDraft(
          holderName: v(PayoutField.name),
          pan: v(PayoutField.pan),
          accountNumber: v(PayoutField.account),
          ifsc: v(PayoutField.ifsc),
        )
      : UpiDraft(holderName: v(PayoutField.name), pan: v(PayoutField.pan), upiId: v(PayoutField.upi));
}

sealed class PayoutSetupLoad {
  const PayoutSetupLoad();
}

class PayoutSetupLoading extends PayoutSetupLoad {
  const PayoutSetupLoading();
}

class PayoutSetupFailed extends PayoutSetupLoad {
  const PayoutSetupFailed(this.failure);

  final AppFailure failure;
}

class PayoutSetupLoaded extends PayoutSetupLoad {
  const PayoutSetupLoaded(this.info);

  final PayoutMethodInfo info;
}

class PayoutSetupState {
  const PayoutSetupState({
    this.load = const PayoutSetupLoading(),
    this.selected,
    this.form = false,
    this.submitting = false,
    this.serverErrors = const {},
  });

  final PayoutSetupLoad load;
  final PayoutMethodType? selected;

  /// The details form of [selected] is open (else the method list).
  final bool form;
  final bool submitting;

  /// Fields the server refused, until the host edits them.
  final Set<PayoutField> serverErrors;

  PayoutMethodInfo? get info => switch (load) {
    PayoutSetupLoaded(:final info) => info,
    _ => null,
  };

  PayoutSetupState copyWith({
    PayoutSetupLoad? load,
    PayoutMethodType? selected,
    bool? form,
    bool? submitting,
    Set<PayoutField>? serverErrors,
  }) => PayoutSetupState(
    load: load ?? this.load,
    selected: selected ?? this.selected,
    form: form ?? this.form,
    submitting: submitting ?? this.submitting,
    serverErrors: serverErrors ?? this.serverErrors,
  );
}

/// How a submit ended, for the screen to react (go to 51, toast).
sealed class PayoutSubmitResult {
  const PayoutSubmitResult();
}

class PayoutSaved extends PayoutSubmitResult {
  const PayoutSaved(this.method);

  final PayoutMethodSummary method;
}

/// The server refused one or more fields; they are marked in [PayoutSetupState.serverErrors].
class PayoutFieldRejected extends PayoutSubmitResult {
  const PayoutFieldRejected(this.field);

  final PayoutField field;
}

/// `409 PAYOUT_EDIT_COOLDOWN`: the list is shown again with the cooldown banner.
class PayoutCooldownActive extends PayoutSubmitResult {
  const PayoutCooldownActive();
}

class PayoutSaveFailed extends PayoutSubmitResult {
  const PayoutSaveFailed(this.failure);

  final AppFailure failure;
}

/// Nothing was sent (already sending, or the form is not valid).
class PayoutNotSent extends PayoutSubmitResult {
  const PayoutNotSent();
}

class PayoutSetupController extends Notifier<PayoutSetupState> {
  Future<void>? _loading;

  @override
  PayoutSetupState build() {
    unawaited(Future.microtask(load));
    return const PayoutSetupState();
  }

  PayoutMethodRepository get _repo => ref.read(payoutMethodRepositoryProvider);

  Future<void> load() => _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    state = state.copyWith(load: const PayoutSetupLoading());
    try {
      final info = await _repo.current();
      if (!ref.mounted) return;
      // The saved method starts selected; a choice the host already made stays.
      state = state.copyWith(load: PayoutSetupLoaded(info), selected: state.selected ?? info.method?.type);
    } on Object catch (e) {
      if (ref.mounted) state = state.copyWith(load: PayoutSetupFailed(AppFailure.from(e)));
    }
  }

  void select(PayoutMethodType type) {
    if (state.form || state.submitting) return;
    state = state.copyWith(selected: type);
  }

  /// Opens the form of the selected method; false when it has none (PayPal, local wallet).
  bool openForm() {
    final type = state.selected;
    if (type == null || !formMethods.contains(type)) return false;
    state = state.copyWith(form: true, serverErrors: const {});
    return true;
  }

  /// Back from the form to the list; false when the list is already showing.
  bool closeForm() {
    if (!state.form || state.submitting) return false;
    state = state.copyWith(form: false, serverErrors: const {});
    return true;
  }

  /// The host edited [field]: a server error on it no longer applies.
  void edited(PayoutField field) {
    if (!state.serverErrors.contains(field)) return;
    state = state.copyWith(serverErrors: {...state.serverErrors}..remove(field));
  }

  Future<PayoutSubmitResult> submit(Map<PayoutField, String> values) async {
    final type = state.selected;
    if (state.submitting || !state.form || type == null) return const PayoutNotSent();
    final draft = payoutDraftOf(type, values);
    if (draft == null) return const PayoutNotSent();
    state = state.copyWith(submitting: true);
    try {
      final method = await _repo.save(draft);
      if (ref.mounted) state = state.copyWith(submitting: false);
      return PayoutSaved(method);
    } on Object catch (e) {
      final failure = AppFailure.from(e);
      if (!ref.mounted) return PayoutSaveFailed(failure);
      state = state.copyWith(submitting: false);
      if (failure is ApiFailure) {
        final field = payoutFieldOfCode(failure.code);
        if (field != null && failure.status == 422) {
          state = state.copyWith(serverErrors: {...state.serverErrors, field});
          return PayoutFieldRejected(field);
        }
        if (failure.code == payoutEditCooldownCode) {
          state = state.copyWith(form: false, serverErrors: const {});
          // The error carries no dates the app reads; the GET has them.
          unawaited(load());
          return const PayoutCooldownActive();
        }
      }
      return PayoutSaveFailed(failure);
    }
  }
}

final payoutSetupControllerProvider = NotifierProvider.autoDispose<PayoutSetupController, PayoutSetupState>(
  PayoutSetupController.new,
);
