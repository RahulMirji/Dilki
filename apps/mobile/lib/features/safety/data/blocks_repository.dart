import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

/// One person the user blocked (`GET /blocks` item).
class BlockedUser {
  const BlockedUser({required this.userId, required this.displayName, required this.blockedAt, this.avatarUrl});

  factory BlockedUser.fromJson(Json j) {
    final name = j.str('display_name').trim();
    if (name.isEmpty) throw const ContractFailure('"display_name" must not be empty');
    final id = j.str('user_id');
    if (id.isEmpty) throw const ContractFailure('"user_id" must not be empty');
    final blockedAt = j.dateTimeOrNull('blocked_at');
    if (blockedAt == null) throw const ContractFailure('"blocked_at" is required');
    final avatar = j.strOrNull('avatar_url');
    return BlockedUser(
      userId: id,
      displayName: name,
      blockedAt: blockedAt,
      avatarUrl: avatar == null || avatar.isEmpty ? null : avatar,
    );
  }

  /// The id `DELETE /blocks/{id}` takes.
  final String userId;
  final String displayName;
  final DateTime blockedAt;

  /// Absent: the avatar shows the first letter of [displayName].
  final String? avatarUrl;
}

abstract interface class BlocksRepository {
  /// Everyone the user blocked, newest first (the server's order).
  Future<List<BlockedUser>> list();

  /// Lifts the block on [userId].
  Future<void> unblock(String userId);
}

class BlocksRemote implements BlocksRepository {
  BlocksRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<List<BlockedUser>> list() => _call(() async {
    final res = await _dio.get<Object?>('/blocks');
    final raw = Json.of(res.data).raw['items'];
    if (raw is! List) throw const ContractFailure('"items" must be a list');
    return [for (final (i, b) in raw.indexed) BlockedUser.fromJson(Json.of(b, '"items[$i]"'))];
  });

  @override
  Future<void> unblock(String userId) => _call(() => _dio.delete<Object?>('/blocks/${Uri.encodeComponent(userId)}'));
}

final blocksRepositoryProvider = Provider<BlocksRepository>((ref) => BlocksRemote(ref.watch(dioProvider)));
