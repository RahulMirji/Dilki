import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/features/legal/data/legal_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The last copy of each document the API returned, per type and language, for 68
/// Offline-Cached. Only real responses are saved (`LegalController` writes the body of a
/// successful `GET /legal/{type}`); nothing is ever invented here.
class LegalCache {
  LegalCache(this._prefs);

  final Future<SharedPreferences> Function() _prefs;

  static String _key(String type, String language) => 'frndu.legal.$type.$language';

  Future<LegalDocument?> read(String type, String language) async {
    final saved = (await _prefs()).getString(_key(type, language));
    if (saved == null) return null;
    try {
      return LegalDocument.fromJson(jsonDecode(saved));
    } on Object {
      return null; // A copy this build cannot read counts as no copy.
    }
  }

  Future<void> write(String type, String language, Object? body) async {
    await (await _prefs()).setString(_key(type, language), jsonEncode(body));
  }
}

final legalCacheProvider = Provider<LegalCache>((ref) => LegalCache(SharedPreferences.getInstance));
