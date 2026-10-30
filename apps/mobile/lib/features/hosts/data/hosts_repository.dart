import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/features/hosts/data/hosts_models.dart';

/// Host discovery and the public host profile (draft contract in
/// `tool/mock_api/modules/hosts.md`). Every method throws an [AppFailure]. Paths are relative
/// to the API base URL, which already ends in `/v1`.
abstract class HostsRepository {
  Future<HostFilters> filters();
  Future<void> clearRecentSearches();
  Future<List<HostSummary>> search(String query, CallModeFilter mode);
  Future<HostProfile> profile(String id);
  Future<void> setFavorite(String id, {required bool favorite});
}

class HostsRemote implements HostsRepository {
  HostsRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<HostFilters> filters() => _call(() async {
    final res = await _dio.get<Object?>('/hosts/filters');
    return HostFilters.fromJson(Json.of(res.data));
  });

  @override
  Future<void> clearRecentSearches() => _call(() => _dio.delete<Object?>('/hosts/recent-searches'));

  @override
  Future<List<HostSummary>> search(String query, CallModeFilter mode) => _call(() async {
    final res = await _dio.get<Object?>('/hosts/search', queryParameters: {'q': query, 'mode': mode.wire});
    final hosts = Json.of(res.data).raw['hosts'];
    if (hosts is! List) throw const ContractFailure('"hosts" must be a list');
    return [for (final h in hosts) HostSummary.fromJson(Json.of(h, '"hosts"'))];
  });

  @override
  Future<HostProfile> profile(String id) => _call(() async {
    final res = await _dio.get<Object?>('/hosts/${Uri.encodeComponent(id)}');
    return HostProfile.fromJson(Json.of(res.data));
  });

  @override
  Future<void> setFavorite(String id, {required bool favorite}) => _call(() async {
    final path = '/hosts/${Uri.encodeComponent(id)}/favorite';
    await (favorite ? _dio.put<Object?>(path) : _dio.delete<Object?>(path));
  });
}

final hostsRepositoryProvider = Provider<HostsRepository>((ref) => HostsRemote(ref.watch(dioProvider)));
