import '../../../core/network/app_failure.dart';
import '../../../core/network/json.dart';
import '../../../core/storage/token_pair.dart';

export '../../../core/storage/token_pair.dart';

/// `GET /config` (`architecture.md` §7.3, draft contract in `tool/mock_api/README.md`).
class RemoteConfig {
  const RemoteConfig({
    required this.minSupportedVersion,
    required this.maintenance,
    required this.features,
    required this.otpLength,
    this.defaultCountry,
    this.priorityCountries = const [],
    this.links = const {},
    this.raw = const {},
  });

  factory RemoteConfig.fromJson(Object? body) {
    final j = Json.of(body);
    final m = j.obj('maintenance');
    final phone = j.objOrNull('phone');
    final links = j.objOrNull('links');
    return RemoteConfig(
      minSupportedVersion: j.str('min_supported_version'),
      maintenance: Maintenance(active: m.boolean('active'), message: m.strOrNull('message'), eta: m.dateTimeOrNull('eta')),
      features: j.boolMap('features'),
      otpLength: j.obj('otp').integer('length'),
      defaultCountry: phone?.strOrNull('default_country'),
      priorityCountries: phone == null || phone.raw['priority_countries'] == null
          ? const []
          : phone.strings('priority_countries'),
      links: {
        if (links != null)
          for (final MapEntry(:key, :value) in links.raw.entries)
            if (value is String && value.isNotEmpty) key: value,
      },
      raw: j.raw,
    );
  }

  /// External pages by name (`support`, `age_verification`, `store_android`, `store_ios`).
  /// A missing link hides the control that opens it.
  final Map<String, String> links;

  /// The whole config object, for screen-specific fields read by that screen's mapper.
  final Map<String, Object?> raw;

  final String minSupportedVersion;
  final Maintenance maintenance;
  final Map<String, bool> features;
  final int otpLength;

  /// ISO country to preselect when the device reports none.
  final String? defaultCountry;

  /// Countries listed first in the country picker, in this order.
  final List<String> priorityCountries;
}

class Maintenance {
  const Maintenance({required this.active, this.message, this.eta});

  final bool active;
  final String? message;
  final DateTime? eta;
}

enum AccountStatus { active, suspended, banned, deleting, underageBlocked }

enum UserRole { user, host }

enum OnboardingStep { gender, role, profile, livePhoto, permissions, hostVerification, done }

/// The account state `GET /auth/session` and `POST /auth/otp/verify` return.
class SessionInfo {
  const SessionInfo({
    required this.status,
    required this.role,
    required this.onboardingStep,
    required this.legalAcceptanceRequired,
    required this.strikePending,
    this.raw = const {},
  });

  factory SessionInfo.fromJson(Json j) => SessionInfo(
    status: _status(j.str('status')),
    role: _role(j.str('role')),
    onboardingStep: _step(j.str('onboarding_step')),
    legalAcceptanceRequired: j.boolean('legal_acceptance_required'),
    strikePending: j.boolean('strike_pending'),
    raw: j.raw,
  );

  final AccountStatus status;
  final UserRole role;
  final OnboardingStep onboardingStep;
  final bool legalAcceptanceRequired;
  final bool strikePending;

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
    'LIVE_PHOTO' => OnboardingStep.livePhoto,
    'PERMISSIONS' => OnboardingStep.permissions,
    'HOST_VERIFICATION' => OnboardingStep.hostVerification,
    'DONE' => OnboardingStep.done,
    _ => throw ContractFailure('unknown onboarding step "$s"'),
  };
}

/// `POST /auth/otp/send` success.
class OtpSent {
  const OtpSent({required this.resendAfter, required this.expiresIn});

  factory OtpSent.fromJson(Object? body) {
    final j = Json.of(body);
    return OtpSent(
      resendAfter: Duration(seconds: j.integer('resend_after')),
      expiresIn: Duration(seconds: j.integer('expires_in')),
    );
  }

  final Duration resendAfter;
  final Duration expiresIn;
}

/// `POST /auth/otp/verify` success.
class OtpVerified {
  const OtpVerified({required this.tokens, required this.isNewUser, required this.session});

  factory OtpVerified.fromJson(Object? body) {
    final j = Json.of(body);
    return OtpVerified(
      tokens: TokenPair.fromJson(j),
      isNewUser: j.boolean('is_new_user'),
      session: SessionInfo.fromJson(j.obj('session')),
    );
  }

  final TokenPair tokens;
  final bool isNewUser;
  final SessionInfo session;
}
