import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum WithdrawalStatus {
  requested('REQUESTED'),
  submitting('SUBMITTING'),
  pendingApproval('PENDING_APPROVAL'),
  queued('QUEUED'),
  processing('PROCESSING'),
  completed('COMPLETED'),
  failed('FAILED'),
  cancelled('CANCELLED'),
  reversed('REVERSED'),
  review('REVIEW');

  const WithdrawalStatus(this.wire);

  final String wire;

  static WithdrawalStatus parse(String v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => throw ContractFailure('"status" is unknown: $v'));
}

/// The ledger result is separate from the provider's progress or final payout status.
enum WithdrawalFundsStatus {
  reserved('RESERVED'),
  debited('DEBITED'),
  released('RELEASED'),
  restored('RESTORED');

  const WithdrawalFundsStatus(this.wire);
  final String wire;
  static WithdrawalFundsStatus parse(String value) => values.firstWhere(
    (status) => status.wire == value,
    orElse: () => throw ContractFailure('"funds_status" is unknown: $value'),
  );
}

/// One row of `GET /host/withdrawals`.
class Withdrawal {
  const Withdrawal({
    required this.id,
    required this.reference,
    required this.amountPaise,
    required this.createdAt,
    required this.status,
    required this.fundsStatus,
    required this.payout,
    required this.destination,
    this.failureReason,
    this.receiptUrl,
    this.utr,
    this.providerStatus,
    this.nextWithdrawalAt,
    this.realm = PayoutContract.realm,
    this.currency = PayoutContract.currency,
  });

  factory Withdrawal.fromJson(Json j) {
    final status = WithdrawalStatus.parse(j.str('status'));
    if (j.str('realm') != 'TEST' || j.str('currency') != 'INR') {
      throw const ContractFailure('Unsupported withdrawal currency or realm');
    }
    final amount = j.integer('amount_paise');
    if (amount <= 0) throw const ContractFailure('"amount_paise" must be positive');
    final payout = Money.fromJson(j.obj('payout'));
    if (payout.currency != 'INR' || payout.amountMinor <= 0 || payout.amountMinor > amount) {
      throw const ContractFailure('Invalid withdrawal payout');
    }
    final reason = j.strOrNull('failure_reason');
    // A failed row must say why: 35 shows the reason before the refund note.
    if (status == WithdrawalStatus.failed && (reason == null || reason.trim().isEmpty)) {
      throw const ContractFailure('"failure_reason" is required for FAILED');
    }
    final receipt = j.strOrNull('receipt_url');
    if (receipt != null) {
      final uri = Uri.tryParse(receipt);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
        throw const ContractFailure('"receipt_url" must be an https link');
      }
    }
    final created = j.dateTimeOrNull('created_at');
    if (created == null) throw const ContractFailure('"created_at" is required');
    final next = j.dateTimeOrNull('next_withdrawal_at');
    if (next == null) throw const ContractFailure('"next_withdrawal_at" is required');
    final id = j.str('id'), reference = j.str('reference');
    final utr = j.strOrNull('utr'), providerStatus = j.strOrNull('provider_status');
    if (id.isEmpty ||
        reference.isEmpty ||
        (utr != null && (utr.trim().isEmpty || utr.length > 100)) ||
        (providerStatus != null && providerStatus.trim().isEmpty)) {
      throw const ContractFailure('Invalid withdrawal metadata');
    }
    return Withdrawal(
      id: id,
      reference: reference,
      amountPaise: amount,
      createdAt: created,
      status: status,
      fundsStatus: WithdrawalFundsStatus.parse(j.str('funds_status')),
      payout: payout,
      destination: PayoutDestination.fromJson(j.obj('destination')),
      failureReason: reason,
      receiptUrl: status == WithdrawalStatus.completed ? receipt : null,
      utr: utr,
      providerStatus: providerStatus,
      nextWithdrawalAt: next,
    );
  }

  final String id;
  final String reference;
  final int amountPaise;
  final DateTime createdAt;
  final WithdrawalStatus status;
  final WithdrawalFundsStatus fundsStatus;
  final String realm, currency;
  final String? utr, providerStatus;
  final DateTime? nextWithdrawalAt;

  bool get fundsReturned =>
      fundsStatus == WithdrawalFundsStatus.released || fundsStatus == WithdrawalFundsStatus.restored;

  /// The money of the payout: what was received once completed.
  final Money payout;
  final PayoutDestination destination;

  /// Only on a failed withdrawal.
  /// The canonical provider contract also supplies reasons for review, cancellation or reversal.
  final String? failureReason;

  /// Only on a completed withdrawal, when the server has one.
  final String? receiptUrl;
}

class WithdrawalPage {
  const WithdrawalPage({required this.items, required this.nextCursor});

  factory WithdrawalPage.fromJson(Json j) {
    final raw = j.raw['items'];
    if (raw is! List) throw const ContractFailure('"items" must be a list');
    final cursor = j.strOrNull('next_cursor');
    return WithdrawalPage(
      items: [for (final (i, item) in raw.indexed) Withdrawal.fromJson(Json.of(item, '"items[$i]"'))],
      nextCursor: cursor == null || cursor.isEmpty ? null : cursor,
    );
  }

  final List<Withdrawal> items;

  /// Null on the last page.
  final String? nextCursor;
}

abstract interface class WithdrawalHistoryRepository {
  Future<WithdrawalPage> list({String? cursor});
}

/// Kept separate so list-only fixtures and consumers do not pretend to support an owned lookup.
abstract interface class WithdrawalHistoryDetailsRepository {
  Future<Withdrawal> get(String id);
}

class WithdrawalHistoryRemote implements WithdrawalHistoryRepository, WithdrawalHistoryDetailsRepository {
  WithdrawalHistoryRemote(this._dio, {this.accountId, this.isCurrentAccount});

  final Dio _dio;
  final String? accountId;
  final bool Function()? isCurrentAccount;
  bool _closed = false;
  Options get _options => Options(extra: {'expectedAccountId': accountId});

  void _assertAccount() {
    if (_closed || accountId == null || accountId!.isEmpty || !(isCurrentAccount?.call() ?? true)) {
      throw const CancelledFailure();
    }
  }

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      _assertAccount();
      final result = await run();
      _assertAccount();
      return result;
    } on Object catch (e) {
      _assertAccount();
      throw AppFailure.from(e);
    }
  }

  @override
  Future<WithdrawalPage> list({String? cursor}) => _call(() async {
    final res = await _dio.get<Object?>('/host/withdrawals', queryParameters: {'cursor': ?cursor}, options: _options);
    return WithdrawalPage.fromJson(Json.of(res.data));
  });

  @override
  Future<Withdrawal> get(String id) => _call(() async {
    if (id.isEmpty) throw const ContractFailure('A withdrawal ID is required');
    final res = await _dio.get<Object?>('/host/withdrawals/${Uri.encodeComponent(id)}', options: _options);
    final withdrawal = Withdrawal.fromJson(Json.of(res.data).obj('withdrawal'));
    if (withdrawal.id != id) throw const ContractFailure('Withdrawal detail belongs to another request');
    return withdrawal;
  });

  void dispose() {
    _closed = true;
  }
}

final withdrawalHistoryRepositoryProvider = Provider<WithdrawalHistoryRepository>((ref) {
  final account = ref.watch(chatAccountProvider);
  final repository = WithdrawalHistoryRemote(
    ref.watch(dioProvider),
    accountId: account,
    isCurrentAccount: () => ref.read(chatAccountProvider) == account,
  );
  ref.onDispose(repository.dispose);
  return repository;
});
