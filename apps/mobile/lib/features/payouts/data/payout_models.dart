import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

/// A fiat amount in minor units (cents for USD, paise for INR).
class FiatAmount {
  const FiatAmount({required this.amountMinor, required this.currency});

  factory FiatAmount.fromJson(Json j) {
    final amount = j.integer('amount_minor');
    if (amount < 0) throw const ContractFailure('"amount_minor" must not be negative');
    final currency = j.str('currency');
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      throw ContractFailure('"currency" must be an ISO 4217 code, got $currency');
    }
    return FiatAmount(amountMinor: amount, currency: currency);
  }

  final int amountMinor;
  final String currency;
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
  const PayoutMethodSummary({required this.type, required this.last4});

  factory PayoutMethodSummary.fromJson(Json j) {
    final last4 = j.str('last4');
    if (last4.isEmpty || last4.length > 4) throw ContractFailure('"last4" must be 1 to 4 characters, got "$last4"');
    return PayoutMethodSummary(type: PayoutMethodType.parse(j.str('type')), last4: last4);
  }

  final PayoutMethodType type;
  final String last4;
}

/// The host's KYC as the wallet summarises it.
enum WalletKycStatus {
  verified('VERIFIED'),
  pending('PENDING'),
  actionNeeded('ACTION_NEEDED');

  const WalletKycStatus(this.wire);

  final String wire;

  static WalletKycStatus parse(String value) =>
      values.firstWhere((s) => s.wire == value, orElse: () => throw ContractFailure('unknown kyc_status "$value"'));
}
