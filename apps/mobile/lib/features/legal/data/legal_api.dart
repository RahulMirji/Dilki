import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';
import 'package:frndu_mobile/features/legal/data/legal_models.dart';

/// A document as parsed, and its response body as received (for the offline copy).
typedef LegalFetch = ({LegalDocument document, Object? body});

/// The legal endpoints of `architecture.md` §7.3. Every method throws an [AppFailure].
class LegalApi {
  LegalApi(this._dio);

  final Dio _dio;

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
    final res = await _dio.get<Object?>(
      '/legal/${Uri.encodeComponent(type)}',
      queryParameters: {'lang': language},
      options: Options(extra: {'auth': false}),
    );
    return (document: LegalDocument.fromJson(res.data), body: res.data);
  });

  /// `POST /legal/accept`: records that the signed-in user accepted [version] of [type] and
  /// returns the next session.
  Future<SessionInfo> accept(String type, String version) => _call(() async {
    final res = await _dio.post<Object?>('/legal/accept', data: {'type': type, 'version': version});
    return SessionInfo.fromJson(Json.of(res.data).obj('session'));
  });
}

final legalApiProvider = Provider<LegalApi>((ref) => LegalApi(ref.watch(dioProvider)));
