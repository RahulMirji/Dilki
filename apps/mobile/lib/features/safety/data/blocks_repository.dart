import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Bumped after a block, a report (which blocks) or an unblock went through on the server, so
/// lists that the server filters by blocks (the home feed) load again.
class BlocksRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final blocksRevisionProvider = NotifierProvider<BlocksRevision, int>(BlocksRevision.new);

/// A page of `GET /blocks`; [nextCursor] is null on the last page.
class BlockedPage {
  const BlockedPage({required this.items, required this.nextCursor});

  final List<BlockedUser> items;
  final String? nextCursor;
}

abstract interface class BlocksRepository {
  /// The people the user blocked, newest first (the server's order), a cursor page at a time
  /// (`architecture.md` §7.1).
  Future<BlockedPage> list({String? cursor});

  /// `POST /blocks`: blocks [userId] without a report. Blocking someone already blocked succeeds.
  Future<void> block(String userId);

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
  Future<BlockedPage> list({String? cursor}) => _call(() async {
    final res = await _dio.get<Object?>('/blocks', queryParameters: {'cursor': ?cursor});
    final j = Json.of(res.data);
    final raw = j.raw['items'];
    if (raw is! List) throw const ContractFailure('"items" must be a list');
    final next = j.strOrNull('next_cursor');
    return BlockedPage(
      items: [for (final (i, b) in raw.indexed) BlockedUser.fromJson(Json.of(b, '"items[$i]"'))],
      nextCursor: next == null || next.isEmpty ? null : next,
    );
  });

  @override
  Future<void> block(String userId) => _call(() => _dio.post<Object?>('/blocks', data: {'user_id': userId}));

  @override
  Future<void> unblock(String userId) => _call(() => _dio.delete<Object?>('/blocks/${Uri.encodeComponent(userId)}'));
}

final blocksRepositoryProvider = Provider<BlocksRepository>((ref) => BlocksRemote(ref.watch(dioProvider)));
