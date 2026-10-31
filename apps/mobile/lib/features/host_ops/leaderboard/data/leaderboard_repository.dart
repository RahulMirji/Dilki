import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

// 69 Host Leaderboard: `GET /host/leaderboard`, today's top earners. Contract details are
// drafted in tool/mock_api/modules/leaderboard.md.

/// One host on the board.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.hostId,
    required this.name,
    required this.photoUrl,
    required this.diamonds,
  });

  factory LeaderboardEntry.fromJson(Json j) {
    final entry = LeaderboardEntry(
      rank: j.integer('rank'),
      hostId: j.str('host_id'),
      name: j.str('name'),
      photoUrl: j.strOrNull('photo_url'),
      diamonds: j.integer('diamonds'),
    );
    if (entry.rank < 1) throw const ContractFailure('"rank" must be positive');
    if (entry.diamonds < 0) throw const ContractFailure('"diamonds" must not be negative');
    return entry;
  }

  final int rank;
  final String hostId;
  final String name;
  final String? photoUrl;
  final int diamonds;
}

/// Where the signed-in host stands today.
class LeaderboardMe {
  const LeaderboardMe({required this.rank, required this.diamonds, required this.toNext});

  factory LeaderboardMe.fromJson(Json j) {
    final rank = j.raw['rank'] == null ? null : j.integer('rank');
    final toNext = j.raw['to_next'] == null ? null : j.integer('to_next');
    final me = LeaderboardMe(rank: rank, diamonds: j.integer('diamonds'), toNext: toNext);
    if (rank != null && rank < 1) throw const ContractFailure('"me.rank" must be positive');
    if (me.diamonds < 0 || (toNext != null && toNext < 0)) {
      throw const ContractFailure('"me" diamonds must not be negative');
    }
    return me;
  }

  /// Null until the host earns something today.
  final int? rank;
  final int diamonds;

  /// Diamonds still needed to reach #10 from outside the top 10, or to pass the host one place
  /// up. Null at #1 or without a rank.
  final int? toNext;
}

/// `GET /host/leaderboard`.
class Leaderboard {
  const Leaderboard({required this.entries, required this.me});

  factory Leaderboard.fromJson(Json j) {
    final raw = j.raw['entries'];
    if (raw is! List) throw const ContractFailure('"entries" must be a list');
    final entries = [for (final e in raw) LeaderboardEntry.fromJson(Json.of(e, '"entries" item'))];
    for (final (i, e) in entries.indexed) {
      if (e.rank != i + 1) throw const ContractFailure('"entries" must be ranked 1, 2, 3 … in order');
    }
    return Leaderboard(entries: entries, me: LeaderboardMe.fromJson(j.obj('me')));
  }

  /// Ranked 1, 2, 3 … in order, at most 10. Empty: nobody has earned today.
  final List<LeaderboardEntry> entries;
  final LeaderboardMe me;

  /// The top 3, drawn on the podium.
  List<LeaderboardEntry> get podium => entries.take(3).toList();

  /// Ranks 4 to 10, the list under the podium.
  List<LeaderboardEntry> get rest => entries.skip(3).take(7).toList();

  /// The lowest rank of the board (the nudge's target outside it).
  static const size = 10;
}

abstract interface class LeaderboardRepository {
  Future<Leaderboard> today();
}

class LeaderboardRemote implements LeaderboardRepository {
  LeaderboardRemote(this._dio);

  final Dio _dio;

  @override
  Future<Leaderboard> today() async {
    try {
      final res = await _dio.get<Object?>('/host/leaderboard');
      return Leaderboard.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => LeaderboardRemote(ref.watch(dioProvider)),
);
