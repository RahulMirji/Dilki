import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/payout_method_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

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
    PayoutField.name =>
      v.length >= 3 &&
          v.length <= 50 &&
          RegExp(r"^[A-Za-z0-9 .’'()/_-]+$").hasMatch(v) &&
          RegExp(r'[A-Za-z0-9.]$').hasMatch(v),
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
    this.confirming = false,
    this.recoveryPending = false,
    this.failure,
    this.serverErrors = const {},
  });

  final PayoutSetupLoad load;
  final PayoutMethodType? selected;

  /// The details form of [selected] is open (else the method list).
  final bool form;
  final bool submitting;
  final bool confirming, recoveryPending;
  final AppFailure? failure;
  bool get canEdit => !submitting && !confirming && !recoveryPending;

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
    bool? confirming,
    bool? recoveryPending,
    AppFailure? Function()? failure,
    Set<PayoutField>? serverErrors,
  }) => PayoutSetupState(
    load: load ?? this.load,
    selected: selected ?? this.selected,
    form: form ?? this.form,
    submitting: submitting ?? this.submitting,
    confirming: confirming ?? this.confirming,
    recoveryPending: recoveryPending ?? this.recoveryPending,
    failure: failure == null ? this.failure : failure(),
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

class PayoutNeedsProof extends PayoutSubmitResult {
  const PayoutNeedsProof(this.intentId);
  final String intentId;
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

/// Only attempt metadata uses Keychain/Keystore; PAN, bank details and proof tokens stay in memory.
class PayoutMethodAttemptPersistence {
  const PayoutMethodAttemptPersistence({required this.read, required this.write});
  final Future<String?> Function() read;
  final Future<void> Function(String? value) write;
}

final payoutMethodAttemptPersistenceProvider = Provider<PayoutMethodAttemptPersistence>((ref) {
  final account = ref.watch(chatAccountProvider);
  final storage = ref.watch(secureStoreProvider);
  void current() {
    if (!ref.mounted || account == null || account.isEmpty || ref.read(chatAccountProvider) != account) {
      throw const CancelledFailure();
    }
  }

  return PayoutMethodAttemptPersistence(
    read: () async {
      current();
      final value = await storage.readFinancialAttempt(
        'payout-method.$account',
        expectedRevision: storage.tokenRevision,
      );
      current();
      return value;
    },
    write: (value) async {
      current();
      await storage.writeFinancialAttempt('payout-method.$account', value, expectedRevision: storage.tokenRevision);
      current();
    },
  );
});

class _PayoutMethodAttempt {
  const _PayoutMethodAttempt({
    required this.account,
    required this.key,
    required this.intentId,
    required this.fingerprint,
    required this.expectedVersion,
    this.postStarted = false,
  });
  final String account, key, intentId, fingerprint;
  final int expectedVersion;
  final bool postStarted;

  _PayoutMethodAttempt dispatched() => _PayoutMethodAttempt(
    account: account,
    key: key,
    intentId: intentId,
    fingerprint: fingerprint,
    expectedVersion: expectedVersion,
    postStarted: true,
  );
  String encode() => jsonEncode({
    'schema': 1,
    'account_id': account,
    'request_key': key,
    'intent_id': intentId,
    'fingerprint': fingerprint,
    'expected_version': expectedVersion,
    'post_started': postStarted,
  });
  static _PayoutMethodAttempt decode(String raw, String account) {
    try {
      final json = Json.of(jsonDecode(raw));
      final key = json.str('request_key'), intent = json.str('intent_id'), fingerprint = json.str('fingerprint');
      final version = json.integer('expected_version');
      if (json.integer('schema') != 1 ||
          json.str('account_id') != account ||
          key.isEmpty ||
          intent.isEmpty ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(fingerprint) ||
          version < 0) {
        throw const FormatException();
      }
      return _PayoutMethodAttempt(
        account: account,
        key: key,
        intentId: intent,
        fingerprint: fingerprint,
        expectedVersion: version,
        postStarted: json.boolean('post_started'),
      );
    } on Object {
      throw const StorageFailure('Unreadable payout-method attempt');
    }
  }
}

class PayoutSetupController extends Notifier<PayoutSetupState> {
  PayoutSetupController({String Function()? idempotencyKey}) : _newKey = idempotencyKey ?? (() => const Uuid().v4());
  final String Function() _newKey;
  Future<void>? _loading;
  int _epoch = 0, _loadGeneration = 0;
  String? _account;
  bool _restored = false;
  _PayoutMethodAttempt? _attempt;

  bool _current(int epoch, String? account) =>
      ref.mounted &&
      _epoch == epoch &&
      account != null &&
      account.isNotEmpty &&
      ref.read(chatAccountProvider) == account;

  @override
  PayoutSetupState build() {
    _account = ref.watch(chatAccountProvider);
    final repository = ref.watch(payoutMethodRepositoryProvider);
    if (repository is PayoutMethodConfirmationRepository) {
      ref.watch(payoutMethodAttemptPersistenceProvider);
    }
    final epoch = ++_epoch;
    ++_loadGeneration;
    _loading = null;
    _attempt = null;
    _restored = false;
    ref.onDispose(() => ++_epoch);
    unawaited(Future.microtask(() => _load(expectedEpoch: epoch)));
    return const PayoutSetupState();
  }

  PayoutMethodRepository get _repo => ref.read(payoutMethodRepositoryProvider);
  PayoutMethodAttemptPersistence get _persistence => ref.read(payoutMethodAttemptPersistenceProvider);
  bool _definitiveAbsence(Object error) =>
      error is ApiFailure &&
      error.status == 409 &&
      error.code == 'PAYOUT_METHOD_NOT_SAVED' &&
      error.details['definitive_absent'] == true;

  Future<void> load() {
    if (state.submitting || state.confirming) return Future.value();
    final loading = _loading;
    if (loading != null) return loading;
    final request = _load();
    _loading = request;
    return request.whenComplete(() {
      if (identical(_loading, request)) _loading = null;
    });
  }

  Future<void> _clear(PayoutMethodAttemptPersistence persistence, int epoch, String? account) async {
    if (!_current(epoch, account)) throw const CancelledFailure();
    await persistence.write(null);
    if (!_current(epoch, account)) throw const CancelledFailure();
    _attempt = null;
  }

  Future<PayoutMethodSummary?> _recover(
    PayoutMethodConfirmationRepository repository,
    PayoutMethodAttemptPersistence persistence,
    int epoch,
    String? account,
  ) async {
    final attempt = _attempt;
    if (attempt == null) return null;
    try {
      final found = await repository.recover(attempt.key);
      if (!_current(epoch, account)) throw const CancelledFailure();
      if (found != null) await _clear(persistence, epoch, account);
      return found;
    } on Object catch (error) {
      if (!_current(epoch, account)) throw const CancelledFailure();
      if (_definitiveAbsence(error)) {
        await _clear(persistence, epoch, account);
        return null;
      }
      rethrow;
    }
  }

  Future<void> _load({int? expectedEpoch}) async {
    if (expectedEpoch != null && expectedEpoch != _epoch) return;
    final epoch = _epoch, account = _account, generation = ++_loadGeneration;
    if (!_current(epoch, account)) return;
    final repository = _repo;
    state = state.copyWith(load: const PayoutSetupLoading());
    try {
      AppFailure? recoveryFailure;
      if (repository is PayoutMethodConfirmationRepository) {
        final persistence = _persistence;
        if (!_restored) {
          final saved = await persistence.read();
          if (!_current(epoch, account) || generation != _loadGeneration) return;
          if (saved != null) _attempt = _PayoutMethodAttempt.decode(saved, account!);
          _restored = true;
        }
        final attempt = _attempt;
        if (attempt != null) {
          if (!attempt.postStarted) {
            // No final POST can precede the durable dispatched marker; a retired OTP flow is safe to cancel.
            await _clear(persistence, epoch, account);
          } else {
            try {
              await _recover(repository, persistence, epoch, account);
            } on Object catch (error) {
              recoveryFailure = AppFailure.from(error);
            }
          }
        }
      }
      if (!_current(epoch, account) || generation != _loadGeneration) return;
      final info = await repository.current();
      if (!_current(epoch, account) || generation != _loadGeneration) return;
      // The saved method starts selected; a choice the host already made stays.
      state = state.copyWith(
        load: PayoutSetupLoaded(info),
        selected: state.selected ?? info.method?.type,
        submitting: false,
        confirming: false,
        recoveryPending: _attempt != null,
        failure: () => recoveryFailure,
      );
    } on Object catch (e) {
      if (_current(epoch, account) && generation == _loadGeneration) {
        state = state.copyWith(load: PayoutSetupFailed(AppFailure.from(e)), recoveryPending: _attempt != null);
      }
    }
  }

  void select(PayoutMethodType type) {
    if (state.form || !state.canEdit) return;
    state = state.copyWith(selected: type);
  }

  /// Opens the form of the selected method; false when it has none (PayPal, local wallet).
  bool openForm() {
    final type = state.selected;
    if (!state.canEdit ||
        type == null ||
        !formMethods.contains(type) ||
        !(state.info?.supportedTypes.contains(type) ?? false)) {
      return false;
    }
    state = state.copyWith(form: true, serverErrors: const {});
    return true;
  }

  /// Back from the form to the list; false when the list is already showing.
  bool closeForm() {
    if (!state.form || !state.canEdit) return false;
    state = state.copyWith(form: false, serverErrors: const {});
    return true;
  }

  /// The host edited [field]: a server error on it no longer applies.
  void edited(PayoutField field) {
    if (!state.canEdit || !state.serverErrors.contains(field)) return;
    state = state.copyWith(serverErrors: {...state.serverErrors}..remove(field));
  }

  Future<void> cancelConfirmation() async {
    final attempt = _attempt;
    if (state.submitting || attempt == null) return;
    if (attempt.postStarted) {
      // Closing a replacement OTP prompt must retain the original dispatched attempt.
      state = state.copyWith(confirming: false, recoveryPending: true);
      return;
    }
    final epoch = _epoch, account = _account, persistence = _persistence;
    state = state.copyWith(submitting: true);
    try {
      await _clear(persistence, epoch, account);
      if (_current(epoch, account)) {
        state = state.copyWith(submitting: false, confirming: false, recoveryPending: false, failure: () => null);
      }
    } on Object catch (error) {
      if (_current(epoch, account)) {
        state = state.copyWith(submitting: false, confirming: true, failure: () => AppFailure.from(error));
      }
    }
  }

  Future<PayoutSubmitResult> recoverPending() async {
    final repository = _repo;
    if (repository is! PayoutMethodConfirmationRepository || state.submitting || state.confirming || _attempt == null) {
      return const PayoutNotSent();
    }
    final epoch = _epoch, account = _account, persistence = _persistence;
    if (!_current(epoch, account)) return const PayoutNotSent();
    ++_loadGeneration;
    _loading = null;
    state = state.copyWith(submitting: true);
    try {
      final found = await _recover(repository, persistence, epoch, account);
      if (!_current(epoch, account)) return const PayoutNotSent();
      state = state.copyWith(
        submitting: false,
        confirming: found == null && _attempt != null,
        recoveryPending: _attempt != null,
        failure: () => null,
      );
      if (found != null) return PayoutSaved(found);
      if (_attempt case final pending?) return PayoutNeedsProof(pending.intentId);
      if (_attempt == null) await load();
      return const PayoutNotSent();
    } on Object catch (error) {
      if (!_current(epoch, account)) return const PayoutNotSent();
      final failure = AppFailure.from(error);
      state = state.copyWith(submitting: false, recoveryPending: true, failure: () => failure);
      return PayoutSaveFailed(failure);
    }
  }

  Future<PayoutSubmitResult> submit(Map<PayoutField, String> values, {String? stepUpToken}) async {
    if (state.submitting || (state.load is! PayoutSetupLoaded)) return const PayoutNotSent();
    if (_attempt?.postStarted == true && (stepUpToken == null || stepUpToken.isEmpty)) return recoverPending();
    final epoch = _epoch, account = _account, repository = _repo;
    if (!_current(epoch, account)) return const PayoutNotSent();
    ++_loadGeneration;
    _loading = null;
    if (repository is PayoutMethodConfirmationRepository && _attempt != null) {
      final attempt = _attempt!, persistence = _persistence;
      if (stepUpToken == null || stepUpToken.isEmpty) return PayoutNeedsProof(attempt.intentId);
      state = state.copyWith(submitting: true, confirming: false, failure: () => null);
      try {
        final dispatched = attempt.dispatched();
        await persistence.write(dispatched.encode());
        if (!_current(epoch, account)) return const PayoutNotSent();
        _attempt = dispatched;
        final method = await repository.confirm(
          intentId: attempt.intentId,
          requestKey: attempt.key,
          stepUpToken: stepUpToken,
        );
        if (!_current(epoch, account)) return const PayoutNotSent();
        await _clear(persistence, epoch, account);
        if (!_current(epoch, account)) return const PayoutNotSent();
        state = state.copyWith(submitting: false, confirming: false, recoveryPending: false);
        return PayoutSaved(method);
      } on Object catch (error) {
        if (!_current(epoch, account)) return const PayoutNotSent();
        final failure = AppFailure.from(error);
        if (_attempt?.postStarted == true) {
          try {
            final found = await _recover(repository, persistence, epoch, account);
            if (!_current(epoch, account)) return const PayoutNotSent();
            if (found != null) {
              state = state.copyWith(submitting: false, confirming: false, recoveryPending: false);
              return PayoutSaved(found);
            }
          } on Object {
            if (!_current(epoch, account)) return const PayoutNotSent();
          }
        }
        state = state.copyWith(
          submitting: false,
          confirming: _attempt != null && !_attempt!.postStarted,
          recoveryPending: _attempt?.postStarted == true,
          failure: () => failure,
        );
        if (_attempt == null) unawaited(load());
        return PayoutSaveFailed(failure);
      }
    }
    final type = state.selected;
    if (!state.canEdit || !state.form || type == null || !(state.info?.supportedTypes.contains(type) ?? false)) {
      return const PayoutNotSent();
    }
    final draft = payoutDraftOf(type, values);
    if (draft == null) return const PayoutNotSent();
    state = state.copyWith(submitting: true, failure: () => null);
    try {
      if (repository is PayoutMethodConfirmationRepository) {
        final key = _newKey(), persistence = _persistence;
        final version = state.info?.method?.version ?? 0;
        final fingerprint = crypto.sha256
            .convert(utf8.encode(jsonEncode({...draft.toJson(), 'expected_version': version, 'request_key': key})))
            .toString();
        final intent = await repository.prepare(draft, requestKey: key, expectedVersion: version);
        if (!_current(epoch, account)) return const PayoutNotSent();
        _attempt = _PayoutMethodAttempt(
          account: account!,
          key: key,
          intentId: intent,
          fingerprint: fingerprint,
          expectedVersion: version,
        );
        await persistence.write(_attempt!.encode());
        if (!_current(epoch, account)) return const PayoutNotSent();
        state = state.copyWith(submitting: false, confirming: true);
        return PayoutNeedsProof(intent);
      }
      final method = await repository.save(draft);
      if (!_current(epoch, account)) return const PayoutNotSent();
      state = state.copyWith(submitting: false);
      return PayoutSaved(method);
    } on Object catch (e) {
      final failure = AppFailure.from(e);
      if (!_current(epoch, account)) return const PayoutNotSent();
      state = state.copyWith(submitting: false, confirming: _attempt != null, failure: () => failure);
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
