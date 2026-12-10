import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

/// Fixed TEST protocol invariants, independent of presentation language or missing server data.
abstract final class PayoutContract {
  static const realm = 'TEST';
  static const currency = 'INR';
  static const defaultBankMode = 'IMPS';
  static const modes = {'IMPS', 'NEFT', 'RTGS', 'UPI'};
}

/// Where a host's money is sent.
enum PayoutMethodType {
  upi('UPI'),
  bank('BANK'),
  paypal('PAYPAL'),
  localWallet('LOCAL_WALLET');

  const PayoutMethodType(this.wire);

  final String wire;

  static PayoutMethodType parse(String value) => values.firstWhere(
    (t) => t.wire == value,
    orElse: () => throw ContractFailure('unknown payout method type "$value"'),
  );
}

/// The saved payout method, masked by the server: only the last four characters are sent.
class PayoutMethodSummary {
  const PayoutMethodSummary({
    required this.type,
    required this.last4,
    this.id,
    this.version = 0,
    this.state,
    this.verification,
  });

  factory PayoutMethodSummary.fromJson(Json j) {
    final last4 = j.str('last4');
    if (last4.isEmpty || last4.length > 80) throw const ContractFailure('Invalid masked payout destination');
    return PayoutMethodSummary(
      type: PayoutMethodType.parse(j.str('type')),
      last4: last4,
      id: j.strOrNull('id'),
      version: j.raw['version'] is int ? j.integer('version') : 0,
      state: j.strOrNull('state'),
      verification: j.strOrNull('verification'),
    );
  }

  final PayoutMethodType type;
  final String last4;
  final String? id, state, verification;
  final int version;
}

/// The host's KYC as the wallet summarises it.
enum WalletKycStatus {
  verified('VERIFIED'),
  pending('PENDING'),
  actionNeeded('ACTION_NEEDED');

  const WalletKycStatus(this.wire);

  final String wire;

  static WalletKycStatus parse(String value) => switch (value) {
    'NOT_STARTED' || 'DRAFT' || 'REJECTED' => actionNeeded,
    'IN_REVIEW' || 'MANUAL_REVIEW' => pending,
    _ => values.firstWhere((s) => s.wire == value, orElse: () => throw ContractFailure('unknown kyc_status "$value"')),
  };
}
