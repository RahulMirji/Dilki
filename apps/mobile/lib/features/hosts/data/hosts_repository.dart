import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Filter options and public host profiles from the backend. Every method throws an
/// [AppFailure]. Paths are relative
/// to the API base URL, which already ends in `/v1`.
abstract class HostsRepository {
  Future<HostFilters> filters();
  Future<HostProfile> profile(String id);
  Future<void> setFavorite(String id, {required bool favorite});
}

class HostsRemote implements HostsRepository {
  HostsRemote(this._dio, {this.expectedAccountId});

  final Dio _dio;
  final String? expectedAccountId;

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
  Future<HostProfile> profile(String id) => _call(() async {
    final res = await _dio.get<Object?>('/hosts/${Uri.encodeComponent(id)}');
    return HostProfile.fromJson(Json.of(res.data));
  });

  @override
  Future<void> setFavorite(String id, {required bool favorite}) => _call(() async {
    final path = '/hosts/${Uri.encodeComponent(id)}/favorite';
    final options = Options(extra: {if (expectedAccountId != null) 'expectedAccountId': expectedAccountId});
    await (favorite ? _dio.put<Object?>(path, options: options) : _dio.delete<Object?>(path, options: options));
  });
}

final hostsRepositoryProvider = Provider<HostsRepository>(
  (ref) => HostsRemote(ref.watch(dioProvider), expectedAccountId: ref.watch(chatAccountProvider)),
);
