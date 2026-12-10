import 'dart:async';
import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// The fee estimate for the amount in the field.
sealed class QuoteState {
  const QuoteState();
}

/// No valid amount, so nothing to estimate.
class QuoteNone extends QuoteState {
  const QuoteNone();
}

class QuoteLoading extends QuoteState {
  const QuoteLoading();
}

class QuoteFailed extends QuoteState {
  const QuoteFailed([this.failure]);
  final AppFailure? failure;
}

class QuoteLoaded extends QuoteState {
  const QuoteLoaded(this.quote);
  final WithdrawQuote quote;
}

/// Why an amount cannot be withdrawn.
enum AmountProblem { belowMinimum, aboveAvailable, aboveMaximum }

sealed class WithdrawState {
  const WithdrawState();
}

class WithdrawLoading extends WithdrawState {
  const WithdrawLoading();
}

/// KYC is not Verified: 34 never shows the form, whatever route opened it.
class WithdrawBlocked extends WithdrawState {
  const WithdrawBlocked({this.recoveryPending = false});
  final bool recoveryPending;
}

class WithdrawFailed extends WithdrawState {
  const WithdrawFailed([this.failure]);
  final AppFailure? failure;
}

class WithdrawReady extends WithdrawState {
  const WithdrawReady({
    required this.options,
    required this.amount,
    required this.quote,
    this.submitting = false,
    this.submitFailed = false,
    this.confirming = false,
    this.recoveryPending = false,
    this.failure,
    this.payoutMode = PayoutContract.defaultBankMode,
  });
  final WithdrawOptions options;

  /// Null while the field is empty.
  final int? amount;
  final QuoteState quote;
  final bool submitting, submitFailed, confirming, recoveryPending;
  final AppFailure? failure;
  final String payoutMode;
  AmountProblem? get problem {
    final a = amount;
    if (a == null) return null;
    if (a < options.minimumPaise) return AmountProblem.belowMinimum;
    if (a > options.availablePaise) return AmountProblem.aboveAvailable;
    if (a > options.maximumPaise) return AmountProblem.aboveMaximum;
    return null;
  }

  bool get canEdit => !submitting && !confirming && !recoveryPending;
  bool get canConfirm {
    final value = quote;
    final destination = options.destination;
    return !submitting &&
        !confirming &&
        amount != null &&
        problem == null &&
        options.canWithdraw &&
        value is QuoteLoaded &&
        value.quote.amountPaise == amount &&
        value.quote.payoutMethodId == destination?.methodId &&
        value.quote.payoutMethodVersion == destination?.version &&
        value.quote.payoutMode == payoutMode;
  }

  WithdrawReady copyWith({
    int? Function()? amount,
    QuoteState? quote,
    bool? submitting,
    bool? submitFailed,
    bool? confirming,
    bool? recoveryPending,
    AppFailure? Function()? failure,
    String? payoutMode,
  }) => WithdrawReady(
    options: options,
    amount: amount == null ? this.amount : amount(),
    quote: quote ?? this.quote,
    submitting: submitting ?? this.submitting,
    submitFailed: submitFailed ?? this.submitFailed,
    confirming: confirming ?? this.confirming,
    recoveryPending: recoveryPending ?? this.recoveryPending,
    failure: failure == null ? this.failure : failure(),
    payoutMode: payoutMode ?? this.payoutMode,
  );
}

class WithdrawRequested extends WithdrawState {
  const WithdrawRequested(this.withdrawal);
  final RequestedWithdrawal withdrawal;
}

class WithdrawalConfirmation {
  const WithdrawalConfirmation({required this.intentId, required this.quoteId, required this.requestKey});
  final String intentId, quoteId, requestKey;
}

/// Account-scoped encrypted metadata only. Codes, tokens and beneficiary details are never persisted here.
class WithdrawalAttemptPersistence {
  const WithdrawalAttemptPersistence({required this.read, required this.write});
  final Future<String?> Function() read;
  final Future<void> Function(String? value) write;
}

final withdrawalAttemptPersistenceProvider = Provider<WithdrawalAttemptPersistence>((ref) {
  final account = ref.watch(chatAccountProvider);
  final storage = ref.watch(secureStoreProvider);
  void current() {
    if (!ref.mounted || account == null || account.isEmpty || ref.read(chatAccountProvider) != account) {
      throw const CancelledFailure();
    }
  }

  return WithdrawalAttemptPersistence(
    read: () async {
      current();
      final revision = storage.tokenRevision;
      final value = await storage.readFinancialAttempt('payout.$account', expectedRevision: revision);
      current();
      return value;
    },
    write: (value) async {
      current();
      final revision = storage.tokenRevision;
      await storage.writeFinancialAttempt('payout.$account', value, expectedRevision: revision);
      current();
    },
  );
});

class _WithdrawalAttempt {
  const _WithdrawalAttempt({required this.quote, required this.key, this.intentId, this.postStarted = false});
  final WithdrawQuote quote;
  final String key;
  final String? intentId;
  final bool postStarted;
  _WithdrawalAttempt withIntent(String id) =>
      _WithdrawalAttempt(quote: quote, key: key, intentId: id, postStarted: postStarted);
  _WithdrawalAttempt dispatched() => _WithdrawalAttempt(quote: quote, key: key, intentId: intentId, postStarted: true);
  String encode() => jsonEncode({
    'schema': 1,
    'quote': quote.toJson(),
    'request_key': key,
    'intent_id': intentId,
    'post_started': postStarted,
  });
  static _WithdrawalAttempt decode(String value) {
    try {
      final json = Json.of(jsonDecode(value));
      final key = json.str('request_key'), intent = json.strOrNull('intent_id');
      if (json.integer('schema') != 1 || key.isEmpty || (intent != null && intent.isEmpty)) {
        throw const FormatException();
      }
      if (json.raw['post_started'] != null && json.raw['post_started'] is! bool) throw const FormatException();
      return _WithdrawalAttempt(
        quote: WithdrawQuote.fromJson(json.obj('quote')),
        key: key,
        intentId: intent,
        postStarted: json.raw['post_started'] != false,
      );
    } on Object {
      // An unreadable possibly committed attempt cannot be replaced with a new financial request.
      throw const StorageFailure('Unreadable withdrawal attempt');
    }
  }
}

/// 34 Withdrawal Confirm: checks KYC first (`GET /host/kyc`), then loads the limits and the
/// destination, estimates each valid amount, and creates the withdrawal with a step-up token.
/// Existing attempts are recovered before these entry checks; every amount below is INR paise.
class WithdrawController extends Notifier<WithdrawState> {
  WithdrawController({String Function()? idempotencyKey, this.quoteDelay = const Duration(milliseconds: 350)})
    : _newKey = idempotencyKey ?? (() => const Uuid().v4());
  final String Function() _newKey;

  /// Typing pauses this long before the estimate is requested.
  final Duration quoteDelay;
  Timer? _quoteTimer;
  int _quoteGeneration = 0;
  int _epoch = 0, _loadGeneration = 0;
  String? _account;
  _WithdrawalAttempt? _attempt;

  /// One key per amount, so a retried request after a lost answer is not paid twice.
  /// The active implementation strengthens this to one durable key per immutable quote and intent.
  WithdrawRepository get _repo => ref.read(withdrawRepositoryProvider);
  WithdrawalAttemptPersistence get _persistence => ref.read(withdrawalAttemptPersistenceProvider);
  bool _current(int epoch, String? account) =>
      ref.mounted && _epoch == epoch && account != null && ref.read(chatAccountProvider) == account;
  bool _definitiveAbsence(Object error) =>
      error is ApiFailure && error.code == 'WITHDRAWAL_NOT_CREATED' && error.details['definitive_absent'] == true;

  @override
  WithdrawState build() {
    _account = ref.watch(chatAccountProvider);
    ref.watch(withdrawRepositoryProvider);
    ref.watch(withdrawalAttemptPersistenceProvider);
    final epoch = ++_epoch;
    ++_quoteGeneration;
    _quoteTimer?.cancel();
    _attempt = null;
    ref.onDispose(() {
      ++_epoch;
      _quoteTimer?.cancel();
    });
    unawaited(Future.microtask(() => _load(expectedEpoch: epoch)));
    return const WithdrawLoading();
  }

  Future<void> _settle(WithdrawalAttemptPersistence persistence, int epoch, String? account) async {
    if (!_current(epoch, account)) throw const CancelledFailure();
    await persistence.write(null);
    if (!_current(epoch, account)) throw const CancelledFailure();
    _attempt = null;
  }

  Future<void> _resetAfterAbsence(
    WithdrawReady previous,
    WithdrawalAttemptPersistence persistence,
    int epoch,
    String? account,
  ) async {
    try {
      await _settle(persistence, epoch, account);
      await _load();
    } on Object catch (error) {
      if (_current(epoch, account)) {
        state = previous.copyWith(
          submitting: false,
          confirming: false,
          recoveryPending: _attempt != null,
          submitFailed: true,
          failure: () => AppFailure.from(error),
        );
      }
    }
  }

  Future<void> _load({int? expectedEpoch}) async {
    if (expectedEpoch != null && expectedEpoch != _epoch) return;
    final epoch = _epoch, account = _account, load = ++_loadGeneration;
    if (!_current(epoch, account)) return;
    final repository = _repo, persistence = _persistence;
    state = const WithdrawLoading();
    try {
      if (_attempt == null) {
        final value = await persistence.read();
        if (!_current(epoch, account) || load != _loadGeneration) return;
        if (value != null) _attempt = _WithdrawalAttempt.decode(value);
      }
      if (_attempt != null && !_attempt!.postStarted) {
        // The final POST is forbidden until its durable dispatch marker succeeds. An abandoned preparation cannot have paid out.
        await _settle(persistence, epoch, account);
      }
      final attempt = _attempt;
      if (attempt != null) {
        try {
          final existing = await repository.findByRequest(attempt.key);
          if (!_current(epoch, account) || load != _loadGeneration) return;
          if (existing != null) {
            await _settle(persistence, epoch, account);
            if (_current(epoch, account) && load == _loadGeneration) state = WithdrawRequested(existing);
            return;
          }
        } on Object catch (error) {
          if (!_definitiveAbsence(error)) rethrow;
          await _settle(persistence, epoch, account);
        }
      }
      final kyc = await repository.kycStatus();
      if (!_current(epoch, account) || load != _loadGeneration) return;
      if (kyc != KycStatus.verified) {
        state = WithdrawBlocked(recoveryPending: _attempt != null);
        return;
      }
      final options = await repository.options();
      if (!_current(epoch, account) || load != _loadGeneration) return;
      final restored = _attempt;
      state = WithdrawReady(
        options: options,
        amount: restored?.quote.amountPaise,
        quote: restored == null ? const QuoteNone() : QuoteLoaded(restored.quote),
        recoveryPending: restored != null,
        payoutMode: restored?.quote.payoutMode ?? (options.payoutModes.isEmpty ? 'IMPS' : options.payoutModes.first),
      );
    } on Object catch (error) {
      if (_current(epoch, account) && load == _loadGeneration) state = WithdrawFailed(AppFailure.from(error));
    }
  }

  Future<void> retry() async {
    final s = state;
    if (s is WithdrawReady && (s.submitting || s.confirming)) return;
    await _load();
  }

  Future<void> recoverPending() => retry();
  void setPayoutMode(String mode) {
    final s = state;
    if (s is! WithdrawReady || !s.canEdit || !s.options.payoutModes.contains(mode) || mode == s.payoutMode) return;
    _quoteTimer?.cancel();
    ++_quoteGeneration;
    state = s.copyWith(payoutMode: mode, quote: const QuoteNone());
    if (s.amount != null && s.problem == null) unawaited(retryQuote());
  }

  /// The field changed; [amount] is null when it is empty.
  void setAmount(int? amount) {
    final s = state;
    if (s is! WithdrawReady || !s.canEdit || amount == s.amount) return;
    _quoteTimer?.cancel();
    ++_quoteGeneration;
    final next = s.copyWith(amount: () => amount, quote: const QuoteNone(), submitFailed: false, failure: () => null);
    if (next.amount == null || next.problem != null || !next.options.canWithdraw) {
      state = next;
      return;
    }
    state = next.copyWith(quote: const QuoteLoading());
    _quoteTimer = Timer(quoteDelay, () => unawaited(_quote(amount!)));
  }

  /// Fills in everything available.
  void setMax() {
    final s = state;
    if (s is WithdrawReady) setAmount(s.options.maximumAvailablePaise);
  }

  Future<void> retryQuote() async {
    final s = state;
    if (s is! WithdrawReady || !s.canEdit || s.amount == null || s.problem != null || s.quote is QuoteLoading) return;
    state = s.copyWith(quote: const QuoteLoading());
    await _quote(s.amount!);
  }

  Future<void> _quote(int amount) async {
    final generation = ++_quoteGeneration, epoch = _epoch, account = _account;
    final s = state;
    if (s is! WithdrawReady || s.options.destination?.methodId == null || s.options.destination?.version == null) {
      return;
    }
    final destination = s.options.destination!;
    QuoteState next;
    try {
      final quote = await _repo.quote(
        amount,
        payoutMethodId: destination.methodId!,
        payoutMethodVersion: destination.version!,
        payoutMode: s.payoutMode,
      );
      if (quote.amountPaise != amount ||
          quote.payoutMethodId != destination.methodId ||
          quote.payoutMethodVersion != destination.version ||
          quote.payoutMode != s.payoutMode) {
        throw const ContractFailure('Withdrawal quote does not match the selected amount and destination');
      }
      next = QuoteLoaded(quote);
    } on Object catch (error) {
      next = QuoteFailed(AppFailure.from(error));
    }
    if (!_current(epoch, account) || generation != _quoteGeneration) return;
    final current = state;
    if (current is WithdrawReady && current.canEdit && current.amount == amount) state = current.copyWith(quote: next);
  }

  Future<WithdrawalConfirmation?> prepareConfirmation() async {
    final s = state;
    if (s is! WithdrawReady || !s.canConfirm) return null;
    final epoch = _epoch, account = _account;
    final repository = _repo, persistence = _persistence;
    final selected = (s.quote as QuoteLoaded).quote;
    _quoteTimer?.cancel();
    ++_quoteGeneration;
    _attempt ??= _WithdrawalAttempt(quote: selected, key: _newKey());
    final attempt = _attempt!;
    state = s.copyWith(confirming: true, recoveryPending: true, submitFailed: false, failure: () => null);
    try {
      await persistence.write(attempt.encode());
      if (!_current(epoch, account)) return null;
      final existing = await repository.findByRequest(attempt.key);
      if (!_current(epoch, account)) return null;
      if (existing != null) {
        await _settle(persistence, epoch, account);
        if (_current(epoch, account)) state = WithdrawRequested(existing);
        return null;
      }
      final id = await repository.prepareIntent(attempt.quote.id, attempt.key);
      if (!_current(epoch, account)) return null;
      _attempt = attempt.withIntent(id);
      await persistence.write(_attempt!.encode());
      if (!_current(epoch, account)) return null;
      return WithdrawalConfirmation(intentId: id, quoteId: attempt.quote.id, requestKey: attempt.key);
    } on Object catch (error) {
      if (!_current(epoch, account)) return null;
      if (_definitiveAbsence(error)) {
        await _resetAfterAbsence(s, persistence, epoch, account);
      } else {
        state = s.copyWith(
          confirming: false,
          recoveryPending: true,
          submitFailed: true,
          failure: () => AppFailure.from(error),
        );
      }
      return null;
    }
  }

  void cancelConfirmation() {
    final s = state;
    if (s is WithdrawReady && !s.submitting) {
      state = s.copyWith(confirming: false, recoveryPending: _attempt != null);
    }
  }

  /// Creates the withdrawal after a passed step-up. A KYC answer of the server sends the screen
  /// to the blocked state; a changed balance or limit reloads them.
  ///
  /// The `Idempotency-Key` stays the same until the server has answered for it: after a lost
  /// answer (network, 5xx) it is kept, also in [pendingWithdrawKeysProvider] for the app run, so
  /// asking again for the same amount, even after leaving 34, replays the first request instead
  /// of creating a second withdrawal. A 4xx refused the request, so the next one gets a new key.
  /// The legacy description above does not authorize dropping an uncertain attempt on an HTTP status.
  /// Only the server's fenced WITHDRAWAL_NOT_CREATED proof clears the durable quote identity.
  Future<void> submit(String stepUpToken) async {
    final s = state, attempt = _attempt;
    if (s is! WithdrawReady || s.submitting || attempt?.intentId == null || stepUpToken.isEmpty) return;
    final epoch = _epoch, account = _account;
    final repository = _repo, persistence = _persistence;
    state = s.copyWith(
      submitting: true,
      confirming: false,
      recoveryPending: true,
      submitFailed: false,
      failure: () => null,
    );
    try {
      final existing = await repository.findByRequest(attempt!.key);
      if (!_current(epoch, account)) return;
      RequestedWithdrawal result;
      if (existing != null) {
        result = existing;
      } else {
        final dispatched = attempt.dispatched();
        await persistence.write(dispatched.encode());
        if (!_current(epoch, account)) return;
        _attempt = dispatched;
        result = await repository.create(attempt.quote.id, stepUpToken: stepUpToken, idempotencyKey: attempt.key);
      }
      if (!_current(epoch, account)) return;
      await _settle(persistence, epoch, account);
      if (_current(epoch, account)) state = WithdrawRequested(result);
    } on Object catch (error) {
      if (!_current(epoch, account)) return;
      if (_definitiveAbsence(error)) {
        await _resetAfterAbsence(s, persistence, epoch, account);
      } else if (error is ApiFailure && error.code == 'KYC_NOT_VERIFIED') {
        state = WithdrawBlocked(recoveryPending: _attempt != null);
      } else {
        // No answer (or one that could not be read): the withdrawal may exist. Keep the key.
        state = s.copyWith(
          submitting: false,
          confirming: false,
          recoveryPending: true,
          submitFailed: true,
          failure: () => AppFailure.from(error),
        );
      }
    }
  }
}

final withdrawControllerProvider = NotifierProvider.autoDispose<WithdrawController, WithdrawState>(
  WithdrawController.new,
);

/// `Idempotency-Key`s of withdrawals whose answer was lost, by amount, for the app run
/// (`architecture.md` §7.2: the server replays the stored answer for the same key for 24 h).
/// Retained for source compatibility only; financial requests use the encrypted quote/intent attempt above.
class PendingWithdrawKeys {
  final _byAmount = <int, String>{};
  String? keyFor(int amount) => _byAmount[amount];
  void remember(int amount, String key) => _byAmount[amount] = key;

  /// The server answered for the amount's key: the next request is a new one.
  void settle(int amount) => _byAmount.remove(amount);
}

final pendingWithdrawKeysProvider = Provider<PendingWithdrawKeys>((ref) {
  ref.watch(chatAccountProvider);
  return PendingWithdrawKeys();
});
