import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The notification categories 60 knows a label for (`categories[].key` of the API).
enum NotifCategoryKey {
  presence('presence'),
  incomingCalls('incoming_calls'),
  chatMessages('chat_messages'),
  chatRequests('chat_requests'),
  payoutsKyc('payouts_kyc'),
  offers('offers'),
  payments('payments'),
  accountSafety('account_safety');

  const NotifCategoryKey(this.api);

  final String api;

  static NotifCategoryKey? fromApi(String value) {
    for (final k in values) {
      if (k.api == value) return k;
    }
    return null;
  }
}

/// Why a category cannot be turned off.
enum NotifLock {
  /// Incoming calls of a host who is online.
  online('ONLINE'),

  /// Account, safety, payouts and KYC alerts.
  security('SECURITY');

  const NotifLock(this.api);

  final String api;
}

/// The card a category is listed in, in the order the API sends the groups.
enum NotifGroupKind {
  favouriteHosts('FAVOURITE_HOSTS'),
  hostAlerts('HOST_ALERTS'),
  other('OTHER');

  const NotifGroupKind(this.api);

  final String api;
}

/// How often presence alerts may come.
enum PresenceFrequency {
  all('ALL'),
  maxOnePerDay('MAX_ONE_PER_DAY');

  const PresenceFrequency(this.api);

  final String api;
}

class NotifCategory {
  const NotifCategory({required this.key, required this.enabled, required this.lock});

  factory NotifCategory.fromJson(Json j, NotifCategoryKey key) {
    final lockRaw = j.strOrNull('lock');
    NotifLock? lock;
    if (lockRaw != null) {
      lock = NotifLock.values.where((l) => l.api == lockRaw).firstOrNull;
      if (lock == null) throw ContractFailure('"lock" has an unknown value $lockRaw');
    }
    return NotifCategory(key: key, enabled: j.boolean('enabled'), lock: lock);
  }

  final NotifCategoryKey key;
  final bool enabled;

  /// Null when the user may change it.
  final NotifLock? lock;

  NotifCategory withEnabled(bool value) => NotifCategory(key: key, enabled: value, lock: lock);
}

class NotifGroup {
  const NotifGroup({required this.kind, required this.categories});

  final NotifGroupKind kind;
  final List<NotifCategory> categories;
}

/// Quiet hours as 24-hour "HH:MM" local times; [to] may be earlier than [from] (over midnight).
class QuietHours {
  const QuietHours({required this.from, required this.to});

  factory QuietHours.fromJson(Json j) {
    final from = j.str('from');
    final to = j.str('to');
    if (!isValidTime(from) || !isValidTime(to)) {
      throw ContractFailure('"quiet_hours" times must be HH:MM, got $from, $to');
    }
    return QuietHours(from: from, to: to);
  }

  final String from;
  final String to;

  static final _time = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  static bool isValidTime(String value) => _time.hasMatch(value);

  Map<String, Object?> toJson() => {'from': from, 'to': to};

  @override
  bool operator ==(Object other) => other is QuietHours && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// `GET /v1/notification-preferences` (draft contract: `tool/mock_api/modules/notif_help.md`).
class NotificationPrefs {
  const NotificationPrefs({required this.groups, required this.presenceFrequency, required this.quietHours});

  factory NotificationPrefs.fromJson(Json j) {
    final rawGroups = j.raw['groups'];
    if (rawGroups is! List) throw const ContractFailure('"groups" must be a list');
    final groups = <NotifGroup>[];
    for (final (i, g) in rawGroups.indexed) {
      final gj = Json.of(g, '"groups[$i]"');
      final kindRaw = gj.str('kind');
      final rawCategories = gj.raw['categories'];
      if (rawCategories is! List) throw ContractFailure('"groups[$i].categories" must be a list');
      final kind = NotifGroupKind.values.where((k) => k.api == kindRaw).firstOrNull;
      // A group or category this build has no label for is left out; the others still work.
      if (kind == null) continue;
      final categories = <NotifCategory>[];
      for (final (n, c) in rawCategories.indexed) {
        final cj = Json.of(c, '"groups[$i].categories[$n]"');
        final key = NotifCategoryKey.fromApi(cj.str('key'));
        if (key != null) categories.add(NotifCategory.fromJson(cj, key));
      }
      if (categories.isNotEmpty) groups.add(NotifGroup(kind: kind, categories: categories));
    }
    final freqRaw = j.strOrNull('presence_frequency');
    PresenceFrequency? frequency;
    if (freqRaw != null) {
      frequency = PresenceFrequency.values.where((f) => f.api == freqRaw).firstOrNull;
      if (frequency == null) throw ContractFailure('"presence_frequency" has an unknown value $freqRaw');
    }
    final quiet = j.objOrNull('quiet_hours');
    return NotificationPrefs(
      groups: groups,
      presenceFrequency: frequency,
      quietHours: quiet == null ? null : QuietHours.fromJson(quiet),
    );
  }

  final List<NotifGroup> groups;

  /// Null hides the frequency tabs.
  final PresenceFrequency? presenceFrequency;

  /// Null when quiet hours are off.
  final QuietHours? quietHours;

  NotifCategory? category(NotifCategoryKey key) {
    for (final g in groups) {
      for (final c in g.categories) {
        if (c.key == key) return c;
      }
    }
    return null;
  }

  NotificationPrefs withCategory(NotifCategoryKey key, bool enabled) => NotificationPrefs(
    groups: [
      for (final g in groups)
        NotifGroup(kind: g.kind, categories: [for (final c in g.categories) c.key == key ? c.withEnabled(enabled) : c]),
    ],
    presenceFrequency: presenceFrequency,
    quietHours: quietHours,
  );

  NotificationPrefs withFrequency(PresenceFrequency? value) =>
      NotificationPrefs(groups: groups, presenceFrequency: value, quietHours: quietHours);

  NotificationPrefs withQuietHours(QuietHours? value) =>
      NotificationPrefs(groups: groups, presenceFrequency: presenceFrequency, quietHours: value);
}

/// One change sent with `PATCH /v1/notification-preferences` (merged into what is saved: fields
/// not sent, such as categories this build does not know, stay as they are).
sealed class NotifChange {
  const NotifChange();

  Map<String, Object?> toJson();
}

class CategoryChange extends NotifChange {
  const CategoryChange(this.key, this.enabled);

  final NotifCategoryKey key;
  final bool enabled;

  @override
  Map<String, Object?> toJson() => {
    'categories': {key.api: enabled},
  };
}

class FrequencyChange extends NotifChange {
  const FrequencyChange(this.frequency);

  final PresenceFrequency frequency;

  @override
  Map<String, Object?> toJson() => {'presence_frequency': frequency.api};
}

class QuietHoursChange extends NotifChange {
  const QuietHoursChange(this.quietHours);

  /// Null turns quiet hours off.
  final QuietHours? quietHours;

  @override
  Map<String, Object?> toJson() => {'quiet_hours': quietHours?.toJson()};
}

abstract interface class NotificationPrefsRepository {
  Future<NotificationPrefs> load();

  /// Saves one change (`PATCH`) and answers with all preferences as the server now has them.
  Future<NotificationPrefs> save(NotifChange change);
}

class NotificationPrefsRemote implements NotificationPrefsRepository {
  NotificationPrefsRemote(this._dio);

  final Dio _dio;

  @override
  Future<NotificationPrefs> load() async {
    try {
      final res = await _dio.get<Object?>('/notification-preferences');
      return NotificationPrefs.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<NotificationPrefs> save(NotifChange change) async {
    try {
      final res = await _dio.patch<Object?>('/notification-preferences', data: change.toJson());
      return NotificationPrefs.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final notificationPrefsRepositoryProvider = Provider<NotificationPrefsRepository>(
  (ref) => NotificationPrefsRemote(ref.watch(dioProvider)),
);
