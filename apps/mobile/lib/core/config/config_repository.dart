import 'package:dio/dio.dart';
import 'package:frndu_mobile/core/config/remote_config.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';

/// `GET /config`: the configuration every launch starts with (`architecture.md` §7.3).
abstract interface class ConfigRepository {
  /// Throws only [AppFailure]s.
  Future<RemoteConfig> getConfig();
}

/// [ConfigRepository] over the API client.
class ConfigRemote implements ConfigRepository {
  ConfigRemote(this._dio);

  final Dio _dio;

  @override
  Future<RemoteConfig> getConfig() async {
    try {
      final res = await _dio.get<Object?>('/config', options: Options(extra: {'auth': false}));
      return RemoteConfig.fromJson(res.data);
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}
