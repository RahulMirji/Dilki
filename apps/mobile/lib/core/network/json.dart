import 'package:dilki_mobile/core/network/app_failure.dart';

/// Typed reads from a JSON object. Required reads throw [ContractFailure] when the field is
/// missing or has the wrong type; optional reads return null. There are no default values.
extension type Json(Map<String, Object?> raw) {
  static Json of(Object? value, [String where = 'response']) {
    if (value is Map<String, Object?>) return Json(value);
    if (value is Map) return Json(value.map((k, v) => MapEntry(k.toString(), v)));
    throw ContractFailure('$where is not an object');
  }

  String str(String key) {
    final v = raw[key];
    if (v is String) return v;
    throw ContractFailure('"$key" must be a string');
  }

  String? strOrNull(String key) {
    final v = raw[key];
    if (v == null) return null;
    if (v is String) return v;
    throw ContractFailure('"$key" must be a string or null');
  }

  int integer(String key) {
    final v = raw[key];
    if (v is int) return v;
    if (v is num && v == v.roundToDouble()) return v.toInt();
    throw ContractFailure('"$key" must be an integer');
  }

  bool boolean(String key) {
    final v = raw[key];
    if (v is bool) return v;
    throw ContractFailure('"$key" must be a boolean');
  }

  Json obj(String key) => Json.of(raw[key], '"$key"');

  Json? objOrNull(String key) => raw[key] == null ? null : Json.of(raw[key], '"$key"');

  List<String> strings(String key) {
    final v = raw[key];
    if (v is List && v.every((e) => e is String)) return v.cast<String>();
    throw ContractFailure('"$key" must be a list of strings');
  }

  Map<String, bool> boolMap(String key) {
    final m = obj(key).raw;
    return {
      for (final e in m.entries)
        e.key: e.value is bool ? e.value as bool : throw ContractFailure('"$key.${e.key}" must be a boolean'),
    };
  }

  DateTime? dateTimeOrNull(String key) {
    final s = strOrNull(key);
    if (s == null) return null;
    return DateTime.tryParse(s) ?? (throw ContractFailure('"$key" must be an ISO 8601 date-time'));
  }
}
