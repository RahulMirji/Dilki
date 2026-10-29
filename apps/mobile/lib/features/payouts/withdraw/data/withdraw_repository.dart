import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';

/// `status` of `GET /host/kyc` (the 51 KYC contract). Only [verified] opens 34.
enum KycStatus {
  notStarted('NOT_STARTED'),
  inReview('IN_REVIEW'),
  manualReview('MANUAL_REVIEW'),
  rejected('REJECTED'),
  verified('VERIFIED');

  const KycStatus(this.wire);

  final String wire;

  static KycStatus parse(String v) =>
      values.firstWhere((s) => s.wire == v, orElse: () => throw ContractFailure('KYC "status" is unknown: $v'));
}

enum PayoutMethodType {
  upi('UPI'),
  bank('BANK');

  const PayoutMethodType(this.wire);

  final String wire;

  static PayoutMethodType parse(String v) =>
      values.firstWhere((t) => t.wire == v, orElse: () => throw ContractFailure('"method_type" is unknown: $v'));
}

/// Where the payout goes: the method and the account as the server masks it (`••• 1234`).
class PayoutDestination {
  const PayoutDestination({required this.type, required this.maskedAccount});

  factory PayoutDestination.fromJson(Json j) {
    final masked = j.str('masked_account');
    if (masked.trim().isEmpty) throw const ContractFailure('"masked_account" must not be empty');
    return PayoutDestination(type: PayoutMethodType.parse(j.str('method_type')), maskedAccount: masked);
  }

  final PayoutMethodType type;
  final String maskedAccount;
}

/// `GET /host/withdrawals/options`: what 34 needs before the host types an amount.
class WithdrawOptions {
  const WithdrawOptions({required this.availableDiamonds, required this.minimumDiamonds, required this.destination});

  factory WithdrawOptions.fromJson(Json j) {
    final available = j.integer('available_diamonds');
    final minimum = j.integer('minimum_diamonds');
    if (available < 0) throw const ContractFailure('"available_diamonds" must not be negative');
    if (minimum <= 0) throw const ContractFailure('"minimum_diamonds" must be positive');
    return WithdrawOptions(
      availableDiamonds: available,
      minimumDiamonds: minimum,
      destination: PayoutDestination.fromJson(j.obj('destination')),
    );
  }

  final int availableDiamonds;
  final int minimumDiamonds;
  final PayoutDestination destination;
}

/// `GET /host/withdrawals/quote`: the server's estimate for one amount.
class WithdrawQuote {
  const WithdrawQuote({required this.amountDiamonds, required this.fiatAmount, required this.fee, required this.net});

  factory WithdrawQuote.fromJson(Json j) => WithdrawQuote(
    amountDiamonds: j.integer('amount_diamonds'),
    fiatAmount: Money.fromJson(j.obj('fiat_amount')),
    fee: Money.fromJson(j.obj('fee')),
    net: Money.fromJson(j.obj('net')),
  );

  final int amountDiamonds;
  final Money fiatAmount;
  final Money fee;
  final Money net;
}

/// The answer of `POST /host/withdrawals`: the snapshot the Requested state shows.
class RequestedWithdrawal {
  const RequestedWithdrawal({required this.id, required this.net, required this.destination});

  factory RequestedWithdrawal.fromJson(Json j) => RequestedWithdrawal(
    id: j.str('id'),
    net: Money.fromJson(j.obj('net')),
    destination: PayoutDestination.fromJson(j.obj('destination')),
  );

  final String id;
  final Money net;
  final PayoutDestination destination;
}

abstract interface class WithdrawRepository {
  Future<KycStatus> kycStatus();

  Future<WithdrawOptions> options();

  Future<WithdrawQuote> quote(int amountDiamonds);

  /// Needs the token of a passed step-up (34.1). [idempotencyKey] stays the same for retries of one request.
  Future<RequestedWithdrawal> create(int amountDiamonds, {required String stepUpToken, required String idempotencyKey});
}

class WithdrawRemote implements WithdrawRepository {
  WithdrawRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<KycStatus> kycStatus() => _call(() async {
    final res = await _dio.get<Object?>('/host/kyc');
    return KycStatus.parse(Json.of(res.data).str('status'));
  });

  @override
  Future<WithdrawOptions> options() => _call(() async {
    final res = await _dio.get<Object?>('/host/withdrawals/options');
    return WithdrawOptions.fromJson(Json.of(res.data));
  });

  @override
  Future<WithdrawQuote> quote(int amountDiamonds) => _call(() async {
    final res = await _dio.get<Object?>(
      '/host/withdrawals/quote',
      queryParameters: {'amount_diamonds': '$amountDiamonds'},
    );
    return WithdrawQuote.fromJson(Json.of(res.data).obj('quote'));
  });

  @override
  Future<RequestedWithdrawal> create(
    int amountDiamonds, {
    required String stepUpToken,
    required String idempotencyKey,
  }) => _call(() async {
    final res = await _dio.post<Object?>(
      '/host/withdrawals',
      data: {'amount_diamonds': amountDiamonds},
      options: Options(headers: {'X-Step-Up-Token': stepUpToken, 'Idempotency-Key': idempotencyKey}),
    );
    return RequestedWithdrawal.fromJson(Json.of(res.data).obj('withdrawal'));
  });
}

final withdrawRepositoryProvider = Provider<WithdrawRepository>((ref) => WithdrawRemote(ref.watch(dioProvider)));
