import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/account/strike/data/strike_models.dart';
import 'package:frndu_mobile/features/auth/data/auth_models.dart';

/// The strike endpoints of `architecture.md` §7.3 (draft contract in
/// `tool/mock_api/modules/strikes.md`). Every method throws an [AppFailure].
class StrikeApi {
  StrikeApi(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  /// `GET /strikes/pending`: the oldest notice the user has not acknowledged, or null.
  Future<PendingStrike?> pending() => _call(() async {
    final res = await _dio.get<Object?>('/strikes/pending');
    final strike = Json.of(res.data).objOrNull('strike');
    return strike == null ? null : PendingStrike.fromJson(strike);
  });

  /// `POST /strikes/{id}/ack`: logs that the user read notice [id]; answers with the next
  /// session.
  Future<SessionInfo> acknowledge(String id) => _call(() async {
    final res = await _dio.post<Object?>('/strikes/${Uri.encodeComponent(id)}/ack');
    return SessionInfo.fromJson(Json.of(res.data).obj('session'));
  });
}

final strikeApiProvider = Provider<StrikeApi>((ref) => StrikeApi(ref.watch(dioProvider)));
