import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum HelplineKind {
  /// The general emergency number, offered first in the emergency dialog.
  emergency('EMERGENCY'),
  helpline('HELPLINE');

  const HelplineKind(this.wire);

  final String wire;

  static HelplineKind parse(String v) =>
      values.firstWhere((k) => k.wire == v, orElse: () => throw ContractFailure('"kind" is unknown: $v'));
}

/// A phone number of the account country's emergency resources.
class Helpline {
  const Helpline({required this.kind, required this.label, required this.number});

  factory Helpline.fromJson(Json j) {
    final label = j.str('label').trim();
    if (label.isEmpty) throw const ContractFailure('"label" must not be empty');
    final number = j.str('number').trim();
    if (!_dialable.hasMatch(number)) throw ContractFailure('"number" is not a phone number: $number');
    return Helpline(kind: HelplineKind.parse(j.str('kind')), label: label, number: number);
  }

  static final _dialable = RegExp(r'^\+?[0-9][0-9 -]{1,19}$');

  final HelplineKind kind;

  /// Localized by the server (`Accept-Language`).
  final String label;

  /// As shown ("112", "1930"); [telUri] is what the dialer gets.
  final String number;

  String get telUri => 'tel:${number.replaceAll(RegExp('[ -]'), '')}';
}

/// `GET /safety`: the emergency resources of the account country. A helpline row this build
/// cannot read (a new `kind`, a bad number) is left out, so one row never hides 112.
class SafetyResources {
  const SafetyResources({required this.region, required this.helplines, this.note});

  factory SafetyResources.fromJson(Object? body) {
    final j = Json.of(body);
    final region = j.str('region').trim();
    if (region.isEmpty) throw const ContractFailure('"region" must not be empty');
    final raw = j.raw['helplines'];
    if (raw is! List) throw const ContractFailure('"helplines" must be a list');
    final note = j.strOrNull('note')?.trim();
    return SafetyResources(
      region: region,
      helplines: [for (final (i, h) in raw.indexed) ?_helplineOrNull(h, i)],
      note: note == null || note.isEmpty ? null : note,
    );
  }

  /// The country name the section label shows ("India").
  final String region;
  final List<Helpline> helplines;

  /// A disclaimer from Legal shown after the 18+ line; absent shows nothing.
  final String? note;

  static Helpline? _helplineOrNull(Object? h, int i) {
    try {
      return Helpline.fromJson(Json.of(h, '"helplines[$i]"'));
    } on ContractFailure {
      return null;
    }
  }

  Helpline? get emergency {
    for (final h in helplines) {
      if (h.kind == HelplineKind.emergency) return h;
    }
    return null;
  }
}

abstract interface class SafetyRepository {
  Future<SafetyResources> resources();

  /// The last answer of [resources] on this phone, for when 59 is offline or still loading: the
  /// emergency number must not depend on a fresh request. Null when there is none.
  Future<SafetyResources?> saved();
}

/// The body of the last good `GET /safety`, kept for the session (`dilki.safety.last`: the
/// account country's numbers, so it goes with the session like the other per-account copies).
class SafetyCache {
  SafetyCache(this._prefs, {this.scope});

  static const key = 'dilki.safety.last';

  final Future<SharedPreferences> Function() _prefs;
  final String? scope;
  String get _key => scope == null ? key : 'dilki.safety.$scope';

  Future<Object?> read() async {
    final saved = (await _prefs()).getString(_key);
    if (saved == null) return null;
    try {
      return jsonDecode(saved);
    } on FormatException {
      return null;
    }
  }

  Future<void> write(Object? body) async => (await _prefs()).setString(_key, jsonEncode(body));
}

class SafetyRemote implements SafetyRepository {
  SafetyRemote(this._dio, [this._cache]);

  final Dio _dio;
  final SafetyCache? _cache;

  @override
  Future<SafetyResources> resources() async {
    try {
      final res = await _dio.get<Object?>('/safety');
      final resources = SafetyResources.fromJson(res.data);
      try {
        await _cache?.write(res.data);
      } on Object {
        // A copy that cannot be saved only costs the offline view.
      }
      return resources;
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<SafetyResources?> saved() async {
    try {
      final body = await _cache?.read();
      return body == null ? null : SafetyResources.fromJson(body);
    } on Object {
      return null;
    }
  }
}

class _ReviewedSafetyRepository implements SafetyRepository {
  _ReviewedSafetyRepository(this.remote, this.bundled);
  final SafetyRepository remote;
  final SafetyResources? bundled;
  @override
  Future<SafetyResources> resources() => remote.resources();
  @override
  Future<SafetyResources?> saved() async => await remote.saved() ?? bundled;
}

final safetyRepositoryProvider = Provider<SafetyRepository>((ref) {
  final account = ref.watch(chatAccountProvider);
  final locale = ref.watch(localeControllerProvider);
  final l = lookupAppLocalizations(locale);
  // Auth currently admits India (+91) only. Reviewed 8 December 2026 against
  // https://www.mha.gov.in/emergency-response-support-system-erss and the backend catalogue.
  final bundled = account == null
      ? null
      : SafetyResources(
          region: l.safetyIndiaRegion,
          helplines: [Helpline(kind: HelplineKind.emergency, label: l.safetyBundledEmergency, number: '112')],
          note: l.safetyBundledNote,
        );
  return _ReviewedSafetyRepository(
    SafetyRemote(
      ref.watch(dioProvider),
      account == null ? null : SafetyCache(SharedPreferences.getInstance, scope: '$account.${locale.languageCode}'),
    ),
    bundled,
  );
});
