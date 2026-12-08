import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum TxKind {
  recharge('RECHARGE'),
  call('CALL'),
  chat('CHAT');

  const TxKind(this.wire);

  final String wire;

  static TxKind parse(String v) =>
      values.firstWhere((k) => k.wire == v, orElse: () => throw ContractFailure('"kind" is unknown: $v'));
}

enum TxStatus {
  succeeded('SUCCEEDED'),
  pending('PENDING'),
  failed('FAILED');

  const TxStatus(this.wire);

  final String wire;

  static TxStatus parse(String v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => throw ContractFailure('"status" is unknown: $v'));
}

/// One row of 31. Recharges carry [status] and [receiptId]; calls and chats carry the
/// counterpart and their size (call length or message count).
class Transaction {
  const Transaction({
    required this.id,
    required this.kind,
    required this.createdAt,
    required this.diamonds,
    this.status,
    this.receiptId,
    this.counterpartName,
    this.videoCall,
    this.durationSeconds,
    this.messageCount,
    this.subunitsPerDiamond = 1,
  });

  factory Transaction.fromJson(Json j) {
    final kind = TxKind.parse(j.str('kind'));
    final created = j.dateTimeOrNull('created_at');
    if (created == null) throw const ContractFailure('"created_at" is required');
    return Transaction(
      id: j.str('id'),
      kind: kind,
      createdAt: created,
      diamonds: j.integer('diamonds'),
      status: kind == TxKind.recharge ? TxStatus.parse(j.str('status')) : null,
      receiptId: kind == TxKind.recharge ? j.strOrNull('receipt_id') : null,
      subunitsPerDiamond: j.raw['subunits_per_diamond'] is int ? j.integer('subunits_per_diamond') : 1,
      counterpartName: kind == TxKind.recharge ? null : j.str('counterpart_name'),
      videoCall: kind == TxKind.call
          ? switch (j.str('call_mode')) {
              'VIDEO' => true,
              'VOICE' => false,
              final m => throw ContractFailure('"call_mode" is unknown: $m'),
            }
          : null,
      durationSeconds: kind == TxKind.call ? j.integer('duration_seconds') : null,
      messageCount: kind == TxKind.chat ? j.integer('message_count') : null,
    );
  }

  final String id;
  final TxKind kind;
  final DateTime createdAt;

  /// Signed: credits are positive, debits negative.
  final int diamonds;
  final int subunitsPerDiamond;
  final TxStatus? status;
  final String? receiptId;
  final String? counterpartName;
  final bool? videoCall;
  final int? durationSeconds;
  final int? messageCount;
}

/// `GET /v1/wallet/transactions/:id`: the row plus what its sheet shows.
class TransactionDetail {
  const TransactionDetail({
    required this.transaction,
    this.bundleDiamonds,
    this.bonusDiamonds,
    this.amountPaid,
    this.paymentMethod,
    this.orderId,
    this.invoiceId,
    this.ratePerMinute,
  });

  factory TransactionDetail.fromJson(Json j) {
    final tx = Transaction.fromJson(j);
    final recharge = tx.kind == TxKind.recharge;
    final bonus = recharge && j.raw['bonus_diamonds'] != null ? j.integer('bonus_diamonds') : null;
    return TransactionDetail(
      transaction: tx,
      bundleDiamonds: recharge ? j.integer('bundle_diamonds') : null,
      bonusDiamonds: bonus == 0 ? null : bonus,
      amountPaid: recharge ? Money.fromJson(j.obj('amount_paid')) : null,
      paymentMethod: recharge ? j.str('payment_method') : null,
      orderId: recharge ? j.str('order_id') : null,
      invoiceId: recharge ? j.strOrNull('invoice_id') : null,
      ratePerMinute: tx.kind == TxKind.call ? j.integer('rate_per_minute') : null,
    );
  }

  final Transaction transaction;
  final int? bundleDiamonds;
  final int? bonusDiamonds;
  final Money? amountPaid;
  final String? paymentMethod;
  final String? orderId;

  /// Absent until the invoice is issued (pending purchases).
  final String? invoiceId;
  final int? ratePerMinute;
}

enum TxTab { all, purchases }

/// The chip filter: a type on the All tab, a status on Purchases. Null: everything.
class TxQuery {
  const TxQuery({this.tab = TxTab.all, this.type, this.status});

  final TxTab tab;
  final TxKind? type;
  final TxStatus? status;

  Map<String, String> toQuery([String? cursor]) => {
    'tab': tab == TxTab.all ? 'all' : 'purchases',
    if (tab == TxTab.all && type != null) 'type': type!.wire.toLowerCase(),
    if (tab == TxTab.purchases && status != null) 'status': status!.wire,
    'cursor': ?cursor,
  };
}

class TxPage {
  const TxPage({required this.items, required this.nextCursor});

  final List<Transaction> items;
  final String? nextCursor;
}

abstract interface class TransactionsRepository {
  Future<TxPage> list(TxQuery query, {String? cursor});

  Future<TransactionDetail> detail(String id);

  /// Emails every receipt to the account address (`202`).
  Future<void> exportReceipts();
}

class TransactionsRemote implements TransactionsRepository {
  TransactionsRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<TxPage> list(TxQuery query, {String? cursor}) => _call(() async {
    final res = await _dio.get<Object?>('/wallet/transactions', queryParameters: query.toQuery(cursor));
    final j = Json.of(res.data);
    final raw = j.raw['items'];
    if (raw is! List) throw const ContractFailure('"items" must be a list');
    return TxPage(
      items: [for (final (i, t) in raw.indexed) Transaction.fromJson(Json.of(t, '"items[$i]"'))],
      nextCursor: j.strOrNull('next_cursor'),
    );
  });

  @override
  Future<TransactionDetail> detail(String id) => _call(() async {
    final res = await _dio.get<Object?>('/wallet/transactions/${Uri.encodeComponent(id)}');
    return TransactionDetail.fromJson(Json.of(res.data).obj('transaction'));
  });

  @override
  Future<void> exportReceipts() => Future.error(const ApiFailure(status: 422, code: 'RECEIPT_EMAIL_GRANT_REQUIRED'));
}

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRemote(ref.watch(dioProvider)),
);
