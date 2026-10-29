import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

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

/// `GET /safety`: the emergency resources of the account country.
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
      helplines: [for (final (i, h) in raw.indexed) Helpline.fromJson(Json.of(h, '"helplines[$i]"'))],
      note: note == null || note.isEmpty ? null : note,
    );
  }

  /// The country name the section label shows ("India").
  final String region;
  final List<Helpline> helplines;

  /// A disclaimer from Legal shown after the 18+ line; absent shows nothing.
  final String? note;

  Helpline? get emergency {
    for (final h in helplines) {
      if (h.kind == HelplineKind.emergency) return h;
    }
    return null;
  }
}

abstract interface class SafetyRepository {
  Future<SafetyResources> resources();
}

class SafetyRemote implements SafetyRepository {
  SafetyRemote(this._dio);

  final Dio _dio;

  @override
  Future<SafetyResources> resources() async {
    try {
      final res = await _dio.get<Object?>('/safety');
      return SafetyResources.fromJson(res.data);
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final safetyRepositoryProvider = Provider<SafetyRepository>((ref) => SafetyRemote(ref.watch(dioProvider)));
