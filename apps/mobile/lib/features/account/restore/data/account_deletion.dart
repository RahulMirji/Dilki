import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

/// `GET /account/deletion`: the account's deletion grace period, as 03A shows it (draft
/// contract in `tool/mock_api/modules/account.md`).
class AccountDeletion {
  const AccountDeletion({
    required this.deleteAt,
    required this.daysLeft,
    required this.diamondBalance,
    required this.approvedHost,
    required this.pendingWithdrawals,
    required this.canRestore,
    this.unpaidHostEarnings,
    this.deletionScheduled = true,
    this.erasurePending = false,
    this.financialReference,
  });

  factory AccountDeletion.fromJson(Object? body) {
    final j = Json.of(body);
    final deleteAt = j.dateTimeOrNull('delete_at');
    if (deleteAt == null) throw const ContractFailure('"delete_at" is required');
    final daysLeft = j.integer('days_left');
    if (daysLeft < 1) throw ContractFailure('"days_left" must be 1 or more, got $daysLeft');
    // The key is required; null means there is nothing pending.
    if (!j.raw.containsKey('pending_withdrawals')) throw const ContractFailure('"pending_withdrawals" is required');
    return AccountDeletion(
      deleteAt: deleteAt,
      daysLeft: daysLeft,
      diamondBalance: j.integer('diamond_balance'),
      approvedHost: j.boolean('approved_host'),
      pendingWithdrawals: j.objOrNull('pending_withdrawals')?.str('display'),
      unpaidHostEarnings: j.objOrNull('unpaid_host_earnings')?.str('display'),
      canRestore: j.boolean('can_restore'),
      deletionScheduled: j.raw['deletion_scheduled'] == null ? true : j.boolean('deletion_scheduled'),
      erasurePending: j.raw['erasure_pending'] == null ? false : j.boolean('erasure_pending'),
      financialReference: j.strOrNull('financial_reference'),
    );
  }

  /// Scheduled deadline, or a compatibility estimate when [deletionScheduled] is false.
  final DateTime deleteAt;
  final bool deletionScheduled;
  final bool erasurePending;
  final String? financialReference;

  /// Days left including today; 1 on the last day.
  final int daysLeft;
  final int diamondBalance;
  final bool approvedHost;

  /// The pending amount as the server formats it (`display`, with its currency), or null
  /// when nothing is pending.
  final String? pendingWithdrawals;
  final String? unpaidHostEarnings;

  /// False once the account has used up its restores (3 in 12 months, PRD §8).
  final bool canRestore;
}
