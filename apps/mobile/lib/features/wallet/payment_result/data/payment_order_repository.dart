import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PaymentOrderStatus {
  succeeded('SUCCEEDED'),
  pending('PENDING'),
  failed('FAILED');

  const PaymentOrderStatus(this.wire);
  final String wire;

  static PaymentOrderStatus fromWire(String v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => throw ContractFailure('unknown order status "$v"'));
}

enum PaymentFailureReason {
  declined('DECLINED'),
  insufficientFunds('INSUFFICIENT_FUNDS'),
  storeError('STORE_ERROR'),
  timeout('TIMEOUT');

  const PaymentFailureReason(this.wire);
  final String wire;

  static PaymentFailureReason fromWire(String v) =>
      values.firstWhere((r) => r.wire == v, orElse: () => throw ContractFailure('unknown failure reason "$v"'));
}

class PaymentOrder {
  const PaymentOrder({
    required this.id,
    required this.status,
    required this.diamonds,
    this.bonusDiamonds,
    this.newBalance,
    this.failureReason,
    this.subunitsPerDiamond = 1,
    this.checkoutIncomplete = false,
  });

  factory PaymentOrder.fromJson(Json j) {
    final status = PaymentOrderStatus.fromWire(j.str('status'));
    final diamonds = j.integer('diamonds');
    final rawBonus = j.raw['bonus_diamonds'];
    int? bonus;
    if (rawBonus != null) {
      if (rawBonus is int) {
        bonus = rawBonus;
      } else if (rawBonus is num && rawBonus == rawBonus.roundToDouble()) {
        bonus = rawBonus.toInt();
      } else {
        throw const ContractFailure('"bonus_diamonds" must be an integer or null');
      }
    }

    final newBalance = status == PaymentOrderStatus.succeeded ? j.integer('new_balance') : null;
    final failureReason = status == PaymentOrderStatus.failed
        ? PaymentFailureReason.fromWire(j.str('failure_reason'))
        : null;

    return PaymentOrder(
      id: j.str('id'),
      checkoutIncomplete: j.raw.containsKey('checkout_incomplete') ? j.boolean('checkout_incomplete') : false,
      status: status,
      diamonds: diamonds,
      bonusDiamonds: bonus != null && bonus > 0 ? bonus : null,
      newBalance: newBalance,
      failureReason: failureReason,
      subunitsPerDiamond: j.raw['subunits_per_diamond'] is int ? j.integer('subunits_per_diamond') : 1,
    );
  }

  final String id;
  final bool checkoutIncomplete;
  final int subunitsPerDiamond;
  final PaymentOrderStatus status;
  final int diamonds;
  final int? bonusDiamonds;
  final int? newBalance;
  final PaymentFailureReason? failureReason;
}

abstract interface class PaymentOrderRepository {
  Future<PaymentOrder> getOrder(String id);
}

class PaymentOrderRemote implements PaymentOrderRepository {
  PaymentOrderRemote(this._dio, {this.expectedAccountId});
  final String? expectedAccountId;

  final Dio _dio;

  @override
  Future<PaymentOrder> getOrder(String id) async {
    try {
      final res = await _dio.get<Object?>(
        '/wallet/orders/$id',
        options: Options(extra: {if (expectedAccountId != null) 'expectedAccountId': expectedAccountId}),
      );
      final root = Json.of(res.data);
      return PaymentOrder.fromJson(root.obj('order'));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final paymentOrderRepositoryProvider = Provider<PaymentOrderRepository>(
  (ref) => PaymentOrderRemote(ref.watch(dioProvider), expectedAccountId: ref.watch(chatAccountProvider)),
);
