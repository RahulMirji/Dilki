import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';

enum AccountStatus { active, suspended, banned, deleting, underageBlocked }

enum UserRole { user, host }

enum OnboardingStep { gender, role, profile, permissions, hostVerification, done }

enum HostOnboardingStage { method, languages, pending, approved, rejected, terms, active }

/// The account state `GET /auth/session` and `POST /auth/otp/verify` return.
class SessionInfo {
  const SessionInfo({
    required this.status,
    required this.role,
    required this.onboardingStep,
    required this.legalAcceptanceRequired,
    required this.strikePending,
    this.raw = const {},
    this.hostStage,
  });

  factory SessionInfo.fromJson(Json j) => SessionInfo(
    status: _status(j.str('status')),
    role: _role(j.str('role')),
    onboardingStep: _step(j.str('onboarding_step')),
    legalAcceptanceRequired: j.boolean('legal_acceptance_required'),
    strikePending: j.boolean('strike_pending'),
    raw: j.raw,
    hostStage: _hostStage(j.objOrNull('host_onboarding')?.str('stage')),
  );

  final AccountStatus status;
  final UserRole role;
  final OnboardingStep onboardingStep;
  final bool legalAcceptanceRequired;
  final bool strikePending;
  final HostOnboardingStage? hostStage;

  static HostOnboardingStage? _hostStage(String? value) => switch (value) {
    null => null,
    'METHOD' => HostOnboardingStage.method,
    'LANGUAGES' => HostOnboardingStage.languages,
    'PENDING' => HostOnboardingStage.pending,
    'APPROVED' => HostOnboardingStage.approved,
    'REJECTED' => HostOnboardingStage.rejected,
    'TERMS' => HostOnboardingStage.terms,
    'ACTIVE' => HostOnboardingStage.active,
    _ => throw ContractFailure('unknown host onboarding stage "$value"'),
  };

  /// The whole session object as received. A screen that needs more of it (56 the
  /// restriction details, 03A the deletion date) reads it with its own mapper, so missing
  /// fields stay that screen's contract error.
  final Map<String, Object?> raw;

  static AccountStatus _status(String s) => switch (s) {
    'ACTIVE' => AccountStatus.active,
    'SUSPENDED' => AccountStatus.suspended,
    'BANNED' => AccountStatus.banned,
    'DELETING' => AccountStatus.deleting,
    'UNDERAGE_BLOCKED' => AccountStatus.underageBlocked,
    _ => throw ContractFailure('unknown account status "$s"'),
  };

  static UserRole _role(String s) => switch (s) {
    'USER' => UserRole.user,
    'HOST' => UserRole.host,
    _ => throw ContractFailure('unknown role "$s"'),
  };

  static OnboardingStep _step(String s) => switch (s) {
    'GENDER' => OnboardingStep.gender,
    'ROLE' => OnboardingStep.role,
    'PROFILE' => OnboardingStep.profile,
    'LIVE_PHOTO' || 'PERMISSIONS' => OnboardingStep.permissions,
    'HOST_VERIFICATION' => OnboardingStep.hostVerification,
    'DONE' => OnboardingStep.done,
    _ => throw ContractFailure('unknown onboarding step "$s"'),
  };
}
