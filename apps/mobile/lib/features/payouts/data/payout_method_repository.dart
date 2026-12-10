import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Payout details changed in the last 7 days: withdrawals open again at [withdrawAfter].
class PayoutCooldown {
  const PayoutCooldown({required this.changedAt, required this.withdrawAfter});

  factory PayoutCooldown.fromJson(Json j) {
    DateTime required(String key) => j.dateTimeOrNull(key) ?? (throw ContractFailure('"$key" is missing'));
    return PayoutCooldown(changedAt: required('changed_at'), withdrawAfter: required('withdraw_after'));
  }

  final DateTime changedAt;
  final DateTime withdrawAfter;
}

/// `GET /v1/host/payout-method`: the saved method (masked by the server) and the cooldown.
class PayoutMethodInfo {
  const PayoutMethodInfo({
    required this.method,
    required this.cooldown,
    this.supportedTypes = const {PayoutMethodType.bank, PayoutMethodType.upi},
  });

  factory PayoutMethodInfo.fromJson(Json j) {
    // Both keys are part of the contract; null means "none".
    for (final key in const ['method', 'cooldown']) {
      if (!j.raw.containsKey(key)) throw ContractFailure('"$key" is missing');
    }
    final method = j.objOrNull('method');
    final cooldown = j.objOrNull('cooldown');
    final supported = j.strings('supported_types').map(PayoutMethodType.parse).toSet();
    if (supported.any((type) => type != PayoutMethodType.bank && type != PayoutMethodType.upi)) {
      throw const ContractFailure('Unsupported payout form type');
    }
    return PayoutMethodInfo(
      method: method == null ? null : PayoutMethodSummary.fromJson(method),
      cooldown: cooldown == null ? null : PayoutCooldown.fromJson(cooldown),
      supportedTypes: Set.unmodifiable(supported),
    );
  }

  final PayoutMethodSummary? method;
  final PayoutCooldown? cooldown;
  final Set<PayoutMethodType> supportedTypes;
}

/// The fields of the 33 forms, in the order the API checks them.
enum PayoutField { name, upi, account, ifsc, pan }

/// What `POST /v1/host/payout-method` takes: UPI or a bank account, both with the holder's name
/// and PAN.
sealed class PayoutMethodDraft {
  const PayoutMethodDraft({required this.holderName, required this.pan});

  final String holderName;
  final String pan;

  Map<String, Object?> toJson();
}

class UpiDraft extends PayoutMethodDraft {
  const UpiDraft({required super.holderName, required super.pan, required this.upiId});

  final String upiId;

  @override
  Map<String, Object?> toJson() => {
    'type': PayoutMethodType.upi.wire,
    'holder_name': holderName,
    'pan': pan,
    'upi_id': upiId,
  };
}

class BankDraft extends PayoutMethodDraft {
  const BankDraft({required super.holderName, required super.pan, required this.accountNumber, required this.ifsc});

  final String accountNumber;
  final String ifsc;

  @override
  Map<String, Object?> toJson() => {
    'type': PayoutMethodType.bank.wire,
    'holder_name': holderName,
    'pan': pan,
    'account_number': accountNumber,
    'ifsc': ifsc,
  };
}

/// The field a `422` code of `POST /v1/host/payout-method` belongs to; null for other codes.
PayoutField? payoutFieldOfCode(String code) => switch (code) {
  'PAYOUT_NAME_INVALID' => PayoutField.name,
  'PAYOUT_PAN_INVALID' => PayoutField.pan,
  'PAYOUT_UPI_INVALID' => PayoutField.upi,
  'PAYOUT_ACCOUNT_INVALID' => PayoutField.account,
  'PAYOUT_IFSC_INVALID' => PayoutField.ifsc,
  _ => null,
};

/// `409`: the details were changed recently and cannot change again yet.
const payoutEditCooldownCode = 'PAYOUT_EDIT_COOLDOWN';

abstract interface class PayoutMethodRepository {
  Future<PayoutMethodInfo> current();

  /// Saves [draft]; returns the new method as the server masks it.
  Future<PayoutMethodSummary> save(PayoutMethodDraft draft);
}

/// A server-held immutable draft is confirmed by an intent-bound OTP; no details accompany the final POST.
abstract interface class PayoutMethodConfirmationRepository implements PayoutMethodRepository {
  Future<String> prepare(PayoutMethodDraft draft, {required String requestKey, required int expectedVersion});
  Future<PayoutMethodSummary> confirm({
    required String intentId,
    required String requestKey,
    required String stepUpToken,
  });
  Future<PayoutMethodSummary?> recover(String requestKey);
}

class PayoutMethodRemote implements PayoutMethodRepository, PayoutMethodConfirmationRepository {
  PayoutMethodRemote(this._dio, {this.accountId, this.isCurrentAccount});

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
    } on Object catch (error) {
      _assertAccount();
      throw AppFailure.from(error);
    }
  }

  @override
  Future<PayoutMethodInfo> current() => _call(() async {
    final res = await _dio.get<Object?>('/host/payout-method', options: _options);
    return PayoutMethodInfo.fromJson(Json.of(res.data));
  });

  @override
  Future<PayoutMethodSummary> save(PayoutMethodDraft draft) => _call(() async {
    throw const ApiFailure(status: 401, code: 'STEP_UP_REQUIRED');
  });

  @override
  Future<String> prepare(PayoutMethodDraft draft, {required String requestKey, required int expectedVersion}) => _call(
    () async {
      if (expectedVersion < 0 || requestKey.isEmpty) throw const ContractFailure('Invalid payout-method draft version');
      final res = await _dio.post<Object?>(
        '/host/payout-method/intents',
        data: {...draft.toJson(), 'expected_version': expectedVersion, 'request_key': requestKey},
        options: _options,
      );
      final id = Json.of(res.data).str('intent_id');
      if (id.isEmpty) throw const ContractFailure('Missing payout-method intent');
      return id;
    },
  );

  @override
  Future<PayoutMethodSummary> confirm({
    required String intentId,
    required String requestKey,
    required String stepUpToken,
  }) => _call(() async {
    if (intentId.isEmpty || requestKey.isEmpty || stepUpToken.isEmpty) {
      throw const ContractFailure('Incomplete payout-method confirmation');
    }
    final res = await _dio.post<Object?>(
      '/host/payout-method',
      data: {'intent_id': intentId},
      options: Options(headers: {'X-Step-Up-Token': stepUpToken, 'Idempotency-Key': requestKey}, extra: _options.extra),
    );
    return PayoutMethodSummary.fromJson(Json.of(res.data).obj('method'));
  });

  @override
  Future<PayoutMethodSummary?> recover(String requestKey) => _call(() async {
    final res = await _dio.get<Object?>(
      '/host/payout-method/by-request/${Uri.encodeComponent(requestKey)}',
      options: _options,
    );
    final method = Json.of(res.data).objOrNull('method');
    return method == null ? null : PayoutMethodSummary.fromJson(method);
  });

  void dispose() => _closed = true;
}

final payoutMethodRepositoryProvider = Provider<PayoutMethodRepository>((ref) {
  final account = ref.watch(chatAccountProvider);
  final repository = PayoutMethodRemote(
    ref.watch(dioProvider),
    accountId: account,
    isCurrentAccount: () => ref.mounted && ref.read(chatAccountProvider) == account,
  );
  ref.onDispose(repository.dispose);
  return repository;
});
