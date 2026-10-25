import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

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
    this.softUpdate,
    this.regionAvailable,
    this.raw = const {},
  });

  factory RemoteConfig.fromJson(Object? body) {
    final j = Json.of(body);
    final m = j.obj('maintenance');
    final phone = j.objOrNull('phone');
    final links = j.objOrNull('links');
    final soft = j.objOrNull('soft_update');
    final retryAfter = m.raw['retry_after'] == null ? null : Duration(seconds: m.integer('retry_after'));
    if (m.boolean('active') && retryAfter == null) {
      // 64 Maintenance has no buttons: without the interval the app could never check again.
      throw const ContractFailure('"maintenance.retry_after" is required while maintenance is active');
    }
    return RemoteConfig(
      minSupportedVersion: j.str('min_supported_version'),
      maintenance: Maintenance(
        active: m.boolean('active'),
        message: m.strOrNull('message'),
        eta: m.dateTimeOrNull('eta'),
        retryAfter: retryAfter,
      ),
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
      softUpdate: soft == null
          ? null
          : SoftUpdatePolicy(
              recommendedVersion: soft.str('recommended_version'),
              remindAfter: Duration(seconds: soft.integer('remind_after')),
            ),
      regionAvailable: j.raw['region_available'] == null ? null : j.boolean('region_available'),
      raw: j.raw,
    );
  }

  /// External pages by name (`support`, `age_verification`, `store_android`, `store_ios`,
  /// `legal_terms`, `legal_privacy`, `legal_community_guidelines`).
  /// A missing link hides the control that opens it.
  final Map<String, String> links;

  /// The optional update (64 Soft-Update-Sheet); null when the server recommends none.
  final SoftUpdatePolicy? softUpdate;

  /// False when the service is not offered where the request comes from (64
  /// Region-Unavailable). Null when the server does not say.
  final bool? regionAvailable;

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
  const Maintenance({required this.active, this.message, this.eta, this.retryAfter});

  final bool active;
  final String? message;
  final DateTime? eta;

  /// How long 64 Maintenance waits before it runs the launch checks again
  /// (`maintenance.retry_after`, seconds; required while [active]).
  final Duration? retryAfter;
}

/// `soft_update` of `GET /config`: below [recommendedVersion] the app offers the update in a
/// dismissible sheet, and offers it again once [remindAfter] has passed.
class SoftUpdatePolicy {
  const SoftUpdatePolicy({required this.recommendedVersion, required this.remindAfter});

  final String recommendedVersion;
  final Duration remindAfter;
}
