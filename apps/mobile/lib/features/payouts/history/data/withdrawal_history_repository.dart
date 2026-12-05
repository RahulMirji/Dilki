import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/payouts/withdraw/data/withdraw_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum WithdrawalStatus {
  pending('PENDING'),
  processing('PROCESSING'),
  completed('COMPLETED'),
  failed('FAILED');

  const WithdrawalStatus(this.wire);

  final String wire;

  static WithdrawalStatus parse(String v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => throw ContractFailure('"status" is unknown: $v'));
}

/// One row of `GET /host/withdrawals`.
class Withdrawal {
  const Withdrawal({
    required this.id,
    required this.reference,
    required this.amountDiamonds,
    required this.createdAt,
    required this.status,
    required this.payout,
    required this.destination,
    this.failureReason,
    this.receiptUrl,
  });

  factory Withdrawal.fromJson(Json j) {
    final status = WithdrawalStatus.parse(j.str('status'));
    final amount = j.integer('amount_diamonds');
    if (amount <= 0) throw const ContractFailure('"amount_diamonds" must be positive');
    final reason = j.strOrNull('failure_reason');
    // A failed row must say why: 35 shows the reason before the refund note.
    if (status == WithdrawalStatus.failed && (reason == null || reason.trim().isEmpty)) {
      throw const ContractFailure('"failure_reason" is required for FAILED');
    }
    final receipt = j.strOrNull('receipt_url');
    if (receipt != null && Uri.tryParse(receipt)?.scheme != 'https') {
      throw ContractFailure('"receipt_url" must be an https link: $receipt');
    }
    final created = j.dateTimeOrNull('created_at');
    if (created == null) throw const ContractFailure('"created_at" is required');
    return Withdrawal(
      id: j.str('id'),
      reference: j.str('reference'),
      amountDiamonds: amount,
      createdAt: created,
      status: status,
      payout: Money.fromJson(j.obj('payout')),
      destination: PayoutDestination.fromJson(j.obj('destination')),
      failureReason: status == WithdrawalStatus.failed ? reason : null,
      receiptUrl: status == WithdrawalStatus.completed ? receipt : null,
    );
  }

  final String id;
  final String reference;
  final int amountDiamonds;
  final DateTime createdAt;
  final WithdrawalStatus status;

  /// The money of the payout: what was received once completed.
  final Money payout;
  final PayoutDestination destination;

  /// Only on a failed withdrawal.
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

class WithdrawalHistoryRemote implements WithdrawalHistoryRepository {
  WithdrawalHistoryRemote(this._dio);

  final Dio _dio;

  @override
  Future<WithdrawalPage> list({String? cursor}) async {
    try {
      final res = await _dio.get<Object?>('/host/withdrawals', queryParameters: {'cursor': ?cursor});
      return WithdrawalPage.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final withdrawalHistoryRepositoryProvider = Provider<WithdrawalHistoryRepository>(
  (ref) => WithdrawalHistoryRemote(ref.watch(dioProvider)),
);
