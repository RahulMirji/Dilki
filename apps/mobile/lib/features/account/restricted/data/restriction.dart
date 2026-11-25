import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';

/// Why the account was restricted: the closed list of `restriction.reason` codes.
enum RestrictionReason { inappropriateContent, harassment, fraud, impersonation }

/// The 56 variant: a suspension (user or host wording) or a permanent ban.
enum RestrictionKind { suspended, suspendedHost, banned }

/// The details of a SUSPENDED or BANNED account: the `restriction` object of the session
/// (`GET /auth/session`, draft contract in `tool/mock_api/README.md`; Appendix B item 12 of
/// the UI plan).
class Restriction {
  const Restriction({
    required this.kind,
    required this.reason,
    required this.referenceId,
    required this.restrictedAt,
    this.suspendedUntil,
  });

  /// Reads the restriction of [session]. Throws [ContractFailure] when the account is not
  /// restricted or a required field is missing (`suspended_until` is required for a
  /// suspension and ignored for a ban).
  factory Restriction.fromSession(SessionInfo session) {
    final kind = switch (session.status) {
      AccountStatus.banned => RestrictionKind.banned,
      AccountStatus.suspended =>
        session.role == UserRole.host ? RestrictionKind.suspendedHost : RestrictionKind.suspended,
      _ => throw ContractFailure('status ${session.status.name} has no restriction'),
    };
    final j = Json.of(session.raw['restriction'], '"restriction"');
    final referenceId = j.str('reference_id');
    if (referenceId.isEmpty) throw const ContractFailure('"reference_id" is empty');
    return Restriction(
      kind: kind,
      reason: _reason(j.raw.containsKey('reason_category') ? j.str('reason_category') : j.str('reason')),
      referenceId: referenceId,
      restrictedAt: _date(j, 'restricted_at'),
      suspendedUntil: kind == RestrictionKind.banned
          ? null
          : _date(j, j.raw.containsKey('until') ? 'until' : 'suspended_until'),
    );
  }

  final RestrictionKind kind;
  final RestrictionReason reason;
  final String referenceId;

  /// When the account was restricted (the Date row).
  final DateTime restrictedAt;

  /// When the suspension ends; null for a ban.
  final DateTime? suspendedUntil;

  static DateTime _date(Json j, String key) => j.dateTimeOrNull(key) ?? (throw ContractFailure('"$key" is required'));

  static RestrictionReason _reason(String code) => switch (code) {
    'INAPPROPRIATE_CONTENT' => RestrictionReason.inappropriateContent,
    'HARASSMENT' => RestrictionReason.harassment,
    'FRAUD' => RestrictionReason.fraud,
    'IMPERSONATION' => RestrictionReason.impersonation,
    _ => throw ContractFailure('unknown restriction reason "$code"'),
  };
}
