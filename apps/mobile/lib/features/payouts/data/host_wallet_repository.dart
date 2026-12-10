import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `GET /v1/host/wallet`: what 32 Host Earnings Wallet shows. Amounts are diamonds.
class HostWallet {
  const HostWallet({
    required this.available,
    required this.lifetimeEarned,
    required this.pending,
    required this.commissionPercent,
    required this.minWithdrawal,
    required this.fiatEstimate,
    required this.kycStatus,
    required this.payoutMethod,
    this.earningsCurrency,
    this.withdrawalsEnabled = false,
    this.nextWithdrawalAt,
    this.blockedReasons = const [],
  });

  factory HostWallet.fromJson(Json j) {
    if (j.strOrNull('earnings_currency') == 'INR') {
      final available = j.integer('available_paise'), lifetime = j.integer('lifetime_earned_paise');
      final pending = j.raw['pending_paise'] is int ? j.integer('pending_paise') : 0;
      if (available < 0 || lifetime < 0 || pending < 0 || j.raw['withdrawals_enabled'] is! bool) {
        throw const ContractFailure('invalid earnings wallet');
      }
      final method = j.objOrNull('payout_method');
      return HostWallet(
        available: available,
        lifetimeEarned: lifetime,
        pending: pending,
        commissionPercent: 0,
        minWithdrawal: j.raw['minimum_paise'] is int ? j.integer('minimum_paise') : 10000,
        fiatEstimate: Money(amountMinor: available, currency: 'INR'),
        // The earlier read-only INR contract had no KYC projection. Missing status requires action and never implies review or approval.
        kycStatus: j.raw.containsKey('kyc_status')
            ? WalletKycStatus.parse(j.str('kyc_status'))
            : WalletKycStatus.actionNeeded,
        payoutMethod: method == null ? null : PayoutMethodSummary.fromJson(method),
        earningsCurrency: 'INR',
        withdrawalsEnabled: j.raw['withdrawals_enabled'] == true,
        nextWithdrawalAt: j.dateTimeOrNull('next_withdrawal_at'),
        blockedReasons: switch (j.raw['blocked_reasons']) {
          final List<Object?> reasons => reasons.cast<String>(),
          _ => const [],
        },
      );
    }
    int nonNegative(String key) {
      final v = j.integer(key);
      if (v < 0) throw ContractFailure('"$key" must not be negative');
      return v;
    }

    final commission = j.integer('commission_percent');
    if (commission < 0 || commission > 100) throw const ContractFailure('"commission_percent" must be 0 to 100');
    final minimum = j.integer('min_withdrawal');
    if (minimum <= 0) throw const ContractFailure('"min_withdrawal" must be positive');
    final fiat = j.objOrNull('fiat_estimate');
    // Present but null means "not set up yet"; an absent key breaks the contract.
    if (!j.raw.containsKey('payout_method')) throw const ContractFailure('"payout_method" is missing');
    final method = j.objOrNull('payout_method');
    return HostWallet(
      available: nonNegative('available'),
      lifetimeEarned: nonNegative('lifetime_earned'),
      pending: nonNegative('pending'),
      commissionPercent: commission,
      minWithdrawal: minimum,
      fiatEstimate: fiat == null ? null : Money.fromJson(fiat),
      kycStatus: WalletKycStatus.parse(j.str('kyc_status')),
      payoutMethod: method == null ? null : PayoutMethodSummary.fromJson(method),
      earningsCurrency: j.strOrNull('earnings_currency'),
    );
  }

  /// Diamonds the host can cash out now.
  final int available;
  final String? earningsCurrency;
  final bool withdrawalsEnabled;
  final DateTime? nextWithdrawalAt;
  final List<String> blockedReasons;
  final int lifetimeEarned;

  /// Diamonds in withdrawals that have not been paid yet.
  final int pending;

  /// Dilki's share of what callers spend, 0 to 100.
  final int commissionPercent;

  /// The smallest withdrawal, in diamonds (server config).
  final int minWithdrawal;

  /// What [available] is worth in money; null while the server has no rate.
  final Money? fiatEstimate;
  final WalletKycStatus kycStatus;

  /// Null until the host sets one up (33).
  final PayoutMethodSummary? payoutMethod;
}

abstract interface class HostWalletRepository {
  Future<HostWallet> wallet();
}

class HostWalletRemote implements HostWalletRepository {
  HostWalletRemote(this._dio, {this.accountId});

  final Dio _dio;
  final String? accountId;

  @override
  Future<HostWallet> wallet() async {
    try {
      if (accountId == null) throw const CancelledFailure();
      final res = await _dio.get<Object?>('/host/wallet', options: Options(extra: {'expectedAccountId': accountId}));
      return HostWallet.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final hostWalletRepositoryProvider = Provider<HostWalletRepository>(
  (ref) => HostWalletRemote(ref.watch(dioProvider), accountId: ref.watch(chatAccountProvider)),
);
