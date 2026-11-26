import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';

import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A document as parsed, and its response body as received (for the offline copy).
typedef LegalFetch = ({LegalDocument document, Object? body});

/// The legal endpoints of `architecture.md` §7.3. Every method throws an [AppFailure].
class LegalApi {
  LegalApi(Dio dio) : _client = DilkiAuthClient(dio);

  final DilkiAuthClient _client;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  /// `GET /legal/{type}?lang=`: the document in [language] (the language tab of 68, which can
  /// differ from the app language the client sends as `Accept-Language`). Public, no token.
  Future<LegalFetch> document(String type, String language) => _call(() async {
    final body = await _client.legalGetDocument(
      type,
      query: {'lang': language},
      headers: {'Cache-Control': 'no-cache'},
    );
    return (document: LegalDocument.fromJson(body), body: body);
  });

  /// `POST /legal/accept`: records that the signed-in user accepted [version] of [type] and
  /// returns the next session.
  Future<SessionInfo> accept(String type, String version) => _call(() async {
    final body = await _client.legalAcceptDocuments({'type': type, 'version': version});
    return SessionInfo.fromJson(Json.of(body).obj('session'));
  });
}

final legalApiProvider = Provider<LegalApi>((ref) => LegalApi(ref.watch(dioProvider)));
