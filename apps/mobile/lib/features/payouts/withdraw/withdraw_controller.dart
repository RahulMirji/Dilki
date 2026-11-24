import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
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
  const QuoteFailed();
}

class QuoteLoaded extends QuoteState {
  const QuoteLoaded(this.quote);

  final WithdrawQuote quote;
}

/// Why an amount cannot be withdrawn.
enum AmountProblem { belowMinimum, aboveAvailable }

sealed class WithdrawState {
  const WithdrawState();
}

class WithdrawLoading extends WithdrawState {
  const WithdrawLoading();
}

/// KYC is not Verified: 34 never shows the form, whatever route opened it.
class WithdrawBlocked extends WithdrawState {
  const WithdrawBlocked();
}

class WithdrawFailed extends WithdrawState {
  const WithdrawFailed();
}

class WithdrawReady extends WithdrawState {
  const WithdrawReady({
    required this.options,
    required this.amount,
    required this.quote,
    this.submitting = false,
    this.submitFailed = false,
  });

  final WithdrawOptions options;

  /// Null while the field is empty.
  final int? amount;
  final QuoteState quote;
  final bool submitting;
  final bool submitFailed;

  AmountProblem? get problem {
    final a = amount;
    if (a == null) return null;
    if (a < options.minimumDiamonds) return AmountProblem.belowMinimum;
    if (a > options.availableDiamonds) return AmountProblem.aboveAvailable;
    return null;
  }

  bool get canConfirm => amount != null && problem == null && quote is QuoteLoaded && !submitting;

  WithdrawReady copyWith({int? Function()? amount, QuoteState? quote, bool? submitting, bool? submitFailed}) =>
      WithdrawReady(
        options: options,
        amount: amount == null ? this.amount : amount(),
        quote: quote ?? this.quote,
        submitting: submitting ?? this.submitting,
        submitFailed: submitFailed ?? this.submitFailed,
      );
}

class WithdrawRequested extends WithdrawState {
  const WithdrawRequested(this.withdrawal);

  final RequestedWithdrawal withdrawal;
}

/// 34 Withdrawal Confirm: checks KYC first (`GET /host/kyc`), then loads the limits and the
/// destination, estimates each valid amount, and creates the withdrawal with a step-up token.
class WithdrawController extends Notifier<WithdrawState> {
  WithdrawController({String Function()? idempotencyKey, this.quoteDelay = const Duration(milliseconds: 350)})
    : _newKey = idempotencyKey ?? (() => const Uuid().v4());

  final String Function() _newKey;

  /// Typing pauses this long before the estimate is requested.
  final Duration quoteDelay;

  Timer? _quoteTimer;
  int _quoteGeneration = 0;

  /// One key per amount, so a retried request after a lost answer is not paid twice.
  String? _key;
  int? _keyAmount;

  WithdrawRepository get _repo => ref.read(withdrawRepositoryProvider);

  @override
  WithdrawState build() {
    ref.onDispose(() => _quoteTimer?.cancel());
    unawaited(Future.microtask(_load));
    return const WithdrawLoading();
  }

  Future<void> _load() async {
    state = const WithdrawLoading();
    WithdrawState next;
    try {
      final kyc = await _repo.kycStatus();
      if (kyc != KycStatus.verified) {
        next = const WithdrawBlocked();
      } else {
        next = WithdrawReady(options: await _repo.options(), amount: null, quote: const QuoteNone());
      }
    } on AppFailure {
      next = const WithdrawFailed();
    }
    if (!ref.mounted) return;
    state = next;
  }

  Future<void> retry() => _load();

  /// The field changed; [amount] is null when it is empty.
  void setAmount(int? amount) {
    final s = state;
    if (s is! WithdrawReady || s.submitting || amount == s.amount) return;
    _quoteTimer?.cancel();
    _quoteGeneration++;
    final next = s.copyWith(amount: () => amount, quote: const QuoteNone(), submitFailed: false);
    if (next.amount == null || next.problem != null) {
      state = next;
      return;
    }
    state = next.copyWith(quote: const QuoteLoading());
    _quoteTimer = Timer(quoteDelay, () => unawaited(_quote(amount!)));
  }

  /// Fills in everything available.
  void setMax() {
    final s = state;
    if (s is WithdrawReady) setAmount(s.options.availableDiamonds);
  }

  Future<void> retryQuote() async {
    final s = state;
    if (s is! WithdrawReady || s.amount == null || s.problem != null || s.quote is QuoteLoading) return;
    _quoteGeneration++;
    state = s.copyWith(quote: const QuoteLoading());
    await _quote(s.amount!);
  }

  Future<void> _quote(int amount) async {
    final generation = ++_quoteGeneration;
    QuoteState next;
    try {
      next = QuoteLoaded(await _repo.quote(amount));
    } on AppFailure {
      next = const QuoteFailed();
    }
    if (!ref.mounted || generation != _quoteGeneration) return;
    final s = state;
    if (s is WithdrawReady && s.amount == amount) state = s.copyWith(quote: next);
  }

  /// Creates the withdrawal after a passed step-up. A KYC answer of the server sends the screen
  /// to the blocked state; a changed balance or limit reloads them.
  ///
  /// The `Idempotency-Key` stays the same until the server has answered for it: after a lost
  /// answer (network, 5xx) it is kept, also in [pendingWithdrawKeysProvider] for the app run, so
  /// asking again for the same amount, even after leaving 34, replays the first request instead
  /// of creating a second withdrawal. A 4xx refused the request, so the next one gets a new key.
  Future<void> submit(String stepUpToken) async {
    final s = state;
    if (s is! WithdrawReady || !s.canConfirm) return;
    final amount = s.amount!;
    final pending = ref.read(pendingWithdrawKeysProvider);
    if (_keyAmount != amount) {
      _key = pending.keyFor(amount) ?? _newKey();
      _keyAmount = amount;
    }
    final key = _key!;
    state = s.copyWith(submitting: true, submitFailed: false);
    WithdrawState next;
    try {
      final created = await _repo.create(amount, stepUpToken: stepUpToken, idempotencyKey: key);
      pending.settle(amount);
      _key = null;
      _keyAmount = null;
      next = WithdrawRequested(created);
    } on ApiFailure catch (f) {
      if ((f.status ?? 500) >= 500) {
        pending.remember(amount, key);
      } else {
        pending.settle(amount);
        _key = null;
        _keyAmount = null;
      }
      if (!ref.mounted) return;
      switch (f.code) {
        case 'KYC_NOT_VERIFIED':
          next = const WithdrawBlocked();
        case 'WITHDRAWAL_BELOW_MINIMUM' || 'INSUFFICIENT_BALANCE':
          await _reloadOptions(s);
          return;
        default:
          next = s.copyWith(submitting: false, submitFailed: true);
      }
    } on AppFailure {
      // No answer (or one that could not be read): the withdrawal may exist. Keep the key.
      pending.remember(amount, key);
      next = s.copyWith(submitting: false, submitFailed: true);
    }
    if (!ref.mounted) return;
    state = next;
  }

  Future<void> _reloadOptions(WithdrawReady s) async {
    WithdrawState next;
    try {
      final options = await _repo.options();
      next = WithdrawReady(options: options, amount: s.amount, quote: s.quote);
    } on AppFailure {
      next = s.copyWith(submitting: false, submitFailed: true);
    }
    if (!ref.mounted) return;
    state = next;
  }
}

final withdrawControllerProvider = NotifierProvider.autoDispose<WithdrawController, WithdrawState>(
  WithdrawController.new,
);

/// `Idempotency-Key`s of withdrawals whose answer was lost, by amount, for the app run
/// (`architecture.md` §7.2: the server replays the stored answer for the same key for 24 h).
class PendingWithdrawKeys {
  final _byAmount = <int, String>{};

  String? keyFor(int amount) => _byAmount[amount];

  void remember(int amount, String key) => _byAmount[amount] = key;

  /// The server answered for the amount's key: the next request is a new one.
  void settle(int amount) => _byAmount.remove(amount);
}

final pendingWithdrawKeysProvider = Provider<PendingWithdrawKeys>((ref) => PendingWithdrawKeys());
