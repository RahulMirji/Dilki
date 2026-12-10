import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/kyc_repository.dart' show KycStatus;
import 'package:dilki_mobile/features/payouts/data/payout_models.dart' show PayoutMethodType, PayoutContract;
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// One KycStatus (51's `GET /host/kyc`, which 34 reads too) and one PayoutMethodType for every
// payouts screen.
export 'package:dilki_mobile/features/payouts/data/kyc_repository.dart' show KycStatus;
export 'package:dilki_mobile/features/payouts/data/payout_models.dart' show PayoutMethodType, PayoutContract;

void _testInr(Json json) {
  if (json.str('currency') != 'INR' || json.str('realm') != 'TEST') {
    throw const ContractFailure('Unsupported withdrawal currency or realm');
  }
}

DateTime _date(Json json, String key) =>
    json.dateTimeOrNull(key) ?? (throw ContractFailure('Missing withdrawal date "$key"'));

/// Where the payout goes: the method and the account as the server masks it (`••• 1234`).
class PayoutDestination {
  const PayoutDestination({required this.type, required this.maskedAccount, this.methodId, this.version});
  factory PayoutDestination.fromJson(Json json) {
    final masked = json.str('masked_account');
    final method = json.strOrNull('method_id');
    final version = json.raw['version'] == null ? null : json.integer('version');
    if (masked.trim().isEmpty || (method != null && method.isEmpty) || (version != null && version <= 0)) {
      throw const ContractFailure('Invalid payout destination');
    }
    return PayoutDestination(
      type: PayoutMethodType.parse(json.str('method_type')),
      maskedAccount: masked,
      methodId: method,
      version: version,
    );
  }
  final PayoutMethodType type;
  final String maskedAccount;
  final String? methodId;
  final int? version;
}

/// `GET /host/withdrawals/options`: what 34 needs before the host types an amount.
class WithdrawOptions {
  const WithdrawOptions({
    required this.availablePaise,
    required this.minimumPaise,
    required this.destination,
    required this.serverTime,
    this.maximumPaise = 1000000,
    this.nextWithdrawalAt,
    this.withdrawalIntervalSeconds = 86400,
    this.blockedReasons = const [],
    this.realm = PayoutContract.realm,
    this.currency = PayoutContract.currency,
    this.payoutModes = const ['IMPS'],
  });
  factory WithdrawOptions.fromJson(Json json) {
    _testInr(json);
    final available = json.integer('available_paise'),
        minimum = json.integer('minimum_paise'),
        maximum = json.integer('maximum_paise');
    final interval = json.integer('withdrawal_interval_seconds');
    final rawReasons = json.raw['blocked_reasons'];
    final rawDestination = json.objOrNull('destination');
    final destination = rawDestination == null ? null : PayoutDestination.fromJson(rawDestination);
    if (available < 0 ||
        minimum != 10000 ||
        maximum < minimum ||
        interval != 86400 ||
        rawReasons is! List ||
        rawReasons.any((reason) => reason is! String || reason.isEmpty) ||
        !json.raw.containsKey('next_withdrawal_at') ||
        (destination != null && (destination.methodId == null || destination.version == null))) {
      throw const ContractFailure('Invalid withdrawal options');
    }
    final next = json.dateTimeOrNull('next_withdrawal_at');
    if (json.raw['next_withdrawal_at'] != null && next == null) {
      throw const ContractFailure('Invalid next withdrawal time');
    }
    return WithdrawOptions(
      availablePaise: available,
      minimumPaise: minimum,
      maximumPaise: maximum,
      destination: destination,
      serverTime: _date(json, 'server_time'),
      nextWithdrawalAt: next,
      withdrawalIntervalSeconds: interval,
      blockedReasons: rawReasons.cast<String>(),
      payoutModes: switch (json.raw['payout_modes']) {
        final List<Object?> modes
            when modes.every((x) => x is String && const ['IMPS', 'NEFT', 'RTGS', 'UPI'].contains(x)) =>
          modes.cast<String>(),
        _ => throw const ContractFailure('Invalid payout modes'),
      },
    );
  }
  final int availablePaise, minimumPaise;
  final int maximumPaise;
  int get maximumAvailablePaise => availablePaise < maximumPaise ? availablePaise : maximumPaise;
  final PayoutDestination? destination;
  final DateTime serverTime;
  final DateTime? nextWithdrawalAt;
  final int withdrawalIntervalSeconds;
  final List<String> blockedReasons;
  final List<String> payoutModes;
  final String realm, currency;
  bool get canWithdraw =>
      destination != null &&
      blockedReasons.isEmpty &&
      (nextWithdrawalAt == null || !nextWithdrawalAt!.isAfter(serverTime));
}

/// `GET /host/withdrawals/quote`: the server's estimate for one amount.
/// The implemented contract uses POST and integer INR paise with an immutable destination version.
class WithdrawQuote {
  const WithdrawQuote({
    required this.id,
    required this.amountPaise,
    required this.feePaise,
    required this.withholdingPaise,
    required this.netPaise,
    required this.expiresAt,
    required this.payoutMethodId,
    required this.payoutMethodVersion,
    this.realm = PayoutContract.realm,
    this.currency = PayoutContract.currency,
    this.payoutMode = PayoutContract.defaultBankMode,
  });
  factory WithdrawQuote.fromJson(Json json) {
    _testInr(json);
    final amount = json.integer('amount_paise'), fee = json.integer('fee_paise');
    final withholding = json.integer('withholding_paise'), net = json.integer('net_paise');
    final id = json.str('id'), method = json.str('payout_method_id'), version = json.integer('payout_method_version');
    if (id.isEmpty ||
        method.isEmpty ||
        version <= 0 ||
        amount < 10000 ||
        // Nonzero host fees or taxes require a separately approved contract and policy.
        fee != 0 ||
        withholding != 0 ||
        net <= 0 ||
        amount - fee - withholding != net ||
        !PayoutContract.modes.contains(json.str('payout_mode'))) {
      throw const ContractFailure('Invalid withdrawal quote');
    }
    return WithdrawQuote(
      id: id,
      amountPaise: amount,
      feePaise: fee,
      withholdingPaise: withholding,
      netPaise: net,
      expiresAt: _date(json, 'expires_at'),
      payoutMethodId: method,
      payoutMethodVersion: version,
      payoutMode: json.str('payout_mode'),
    );
  }
  final String id;
  final int amountPaise, feePaise, withholdingPaise, netPaise;
  final DateTime expiresAt;
  final String payoutMethodId;
  final int payoutMethodVersion;
  final String realm, currency;
  final String payoutMode;
  Money get fiatAmount => Money(amountMinor: amountPaise, currency: currency);
  Money get fee => Money(amountMinor: feePaise, currency: currency);
  Money get withholding => Money(amountMinor: withholdingPaise, currency: currency);
  Money get net => Money(amountMinor: netPaise, currency: currency);
  Map<String, Object?> toJson() => {
    'id': id,
    'amount_paise': amountPaise,
    'fee_paise': feePaise,
    'withholding_paise': withholdingPaise,
    'net_paise': netPaise,
    'expires_at': expiresAt.toUtc().toIso8601String(),
    'payout_method_id': payoutMethodId,
    'payout_method_version': payoutMethodVersion,
    'payout_mode': payoutMode,
    'realm': realm,
    'currency': currency,
  };
}

/// The answer of `POST /host/withdrawals`: the snapshot the Requested state shows.
class RequestedWithdrawal {
  const RequestedWithdrawal({
    required this.id,
    required this.net,
    required this.destination,
    required this.status,
    this.nextWithdrawalAt,
    this.realm = PayoutContract.realm,
  });
  factory RequestedWithdrawal.fromJson(Json json) {
    if (json.str('realm') != 'TEST') throw const ContractFailure('Unsupported withdrawal realm');
    final rawNet = json.objOrNull('net');
    final net = rawNet == null
        ? Money(amountMinor: json.integer('net_paise'), currency: json.str('currency'))
        : Money.fromJson(rawNet);
    final id = json.str('id'), status = json.str('status');
    if (id.isEmpty || status.isEmpty || net.currency != 'INR' || net.amountMinor <= 0) {
      throw const ContractFailure('Invalid requested withdrawal');
    }
    final next = json.dateTimeOrNull('next_withdrawal_at');
    if (json.raw['next_withdrawal_at'] != null && next == null) {
      throw const ContractFailure('Invalid next withdrawal time');
    }
    return RequestedWithdrawal(
      id: id,
      net: net,
      destination: PayoutDestination.fromJson(json.obj('destination')),
      status: status,
      nextWithdrawalAt: next,
    );
  }
  final String id;
  final Money net;
  final PayoutDestination destination;
  final String status;
  final DateTime? nextWithdrawalAt;
  final String realm;
}

abstract interface class WithdrawRepository {
  Future<KycStatus> kycStatus();
  Future<WithdrawOptions> options();
  Future<WithdrawQuote> quote(
    int amountPaise, {
    required String payoutMethodId,
    required int payoutMethodVersion,
    String? payoutMode,
  });
  Future<String> prepareIntent(String quoteId, String requestKey);
  Future<RequestedWithdrawal?> findByRequest(String requestKey);

  /// Needs the token of a passed step-up (34.1). [idempotencyKey] stays the same for retries of one request.
  Future<RequestedWithdrawal> create(String quoteId, {required String stepUpToken, required String idempotencyKey});
}

class WithdrawRemote implements WithdrawRepository {
  WithdrawRemote(this._dio, {this.accountId});
  final Dio _dio;
  final String? accountId;
  bool _closed = false;
  Options get _options => Options(extra: {'expectedAccountId': accountId});
  void _assertAccount() {
    if (_closed || accountId == null || accountId!.isEmpty) throw const CancelledFailure();
  }

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      _assertAccount();
      final result = await run();
      _assertAccount();
      return result;
    } on Object catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<KycStatus> kycStatus() => _call(() async {
    final response = await _dio.get<Object?>('/host/kyc', options: _options);
    return KycStatus.parse(Json.of(response.data).str('status'));
  });
  @override
  Future<WithdrawOptions> options() => _call(() async {
    final response = await _dio.get<Object?>('/host/withdrawals/options', options: _options);
    return WithdrawOptions.fromJson(Json.of(response.data));
  });
  @override
  Future<WithdrawQuote> quote(
    int amountPaise, {
    required String payoutMethodId,
    required int payoutMethodVersion,
    String? payoutMode,
  }) => _call(() async {
    final response = await _dio.post<Object?>(
      '/host/withdrawals/quote',
      options: _options,
      data: {
        'amount_paise': amountPaise,
        'currency': 'INR',
        'payout_method_id': payoutMethodId,
        'payout_method_version': payoutMethodVersion,
        'payout_mode': ?payoutMode,
      },
    );
    return WithdrawQuote.fromJson(Json.of(response.data).obj('quote'));
  });
  @override
  Future<String> prepareIntent(String quoteId, String requestKey) => _call(() async {
    final response = await _dio.post<Object?>(
      '/host/withdrawals/intents',
      data: {'quote_id': quoteId, 'request_key': requestKey},
      options: _options,
    );
    final id = Json.of(response.data).str('intent_id');
    if (id.isEmpty) throw const ContractFailure('Missing withdrawal intent');
    return id;
  });
  @override
  Future<RequestedWithdrawal?> findByRequest(String requestKey) => _call(() async {
    try {
      final response = await _dio.get<Object?>(
        '/host/withdrawals/by-request/${Uri.encodeComponent(requestKey)}',
        options: _options,
      );
      final value = Json.of(response.data).objOrNull('withdrawal');
      return value == null ? null : RequestedWithdrawal.fromJson(value);
    } on Object catch (error) {
      final failure = AppFailure.from(error);
      if (failure is ApiFailure && failure.status == 404) return null;
      rethrow;
    }
  });
  @override
  Future<RequestedWithdrawal> create(String quoteId, {required String stepUpToken, required String idempotencyKey}) =>
      _call(() async {
        final response = await _dio.post<Object?>(
          '/host/withdrawals',
          data: {'quote_id': quoteId},
          options: Options(
            headers: {'X-Step-Up-Token': stepUpToken, 'Idempotency-Key': idempotencyKey},
            extra: _options.extra,
          ),
        );
        return RequestedWithdrawal.fromJson(Json.of(response.data).obj('withdrawal'));
      });
  void dispose() {
    _closed = true;
  }
}

final withdrawRepositoryProvider = Provider<WithdrawRepository>((ref) {
  final repository = WithdrawRemote(ref.watch(dioProvider), accountId: ref.watch(chatAccountProvider));
  ref.onDispose(repository.dispose);
  return repository;
});
