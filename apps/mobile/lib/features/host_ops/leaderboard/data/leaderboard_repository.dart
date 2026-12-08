import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LeaderboardPeriod {
  daily('DAILY'),
  weekly('WEEKLY'),
  monthly('MONTHLY');

  const LeaderboardPeriod(this.value);
  final String value;
}

/// One visible host, scored from settled INR ledger entries.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.hostId,
    required this.name,
    required this.photoUrl,
    required this.earningsPaise,
  });
  factory LeaderboardEntry.fromJson(Json j) {
    final result = LeaderboardEntry(
      rank: j.integer('rank'),
      hostId: j.str('host_id'),
      name: j.str('name'),
      photoUrl: j.strOrNull('photo_url'),
      earningsPaise: j.integer('earnings_paise'),
    );
    if (result.rank < 1 || result.earningsPaise <= 0) throw const ContractFailure('invalid leaderboard entry');
    return result;
  }
  final int rank, earningsPaise;
  final String hostId, name;
  final String? photoUrl;
}

/// Private standings remain available when a host hides their public listing.
class LeaderboardMe {
  const LeaderboardMe({
    required this.hostId,
    required this.rank,
    required this.earningsPaise,
    required this.toNext,
    required this.visible,
  });
  factory LeaderboardMe.fromJson(Json j) {
    final rank = j.raw['rank'] == null ? null : j.integer('rank');
    final next = j.raw['to_next_paise'] == null ? null : j.integer('to_next_paise');
    final result = LeaderboardMe(
      hostId: j.str('host_id'),
      rank: rank,
      earningsPaise: j.integer('earnings_paise'),
      toNext: next,
      visible: j.boolean('visible'),
    );
    if ((rank != null && rank < 1) ||
        result.earningsPaise < 0 ||
        (next != null && next <= 0) ||
        (!result.visible && (rank != null || next != null))) {
      throw const ContractFailure('invalid personal leaderboard position');
    }
    return result;
  }
  final String hostId;
  final int? rank, toNext;
  final int earningsPaise;
  final bool visible;
}

class Leaderboard {
  const Leaderboard({
    required this.entries,
    required this.me,
    required this.period,
    required this.asOf,
    required this.from,
    required this.to,
    this.available = true,
  });
  factory Leaderboard.fromJson(Json j) {
    if (j.str('currency') != 'INR' || j.str('reporting_timezone') != 'Asia/Kolkata') {
      throw const ContractFailure('invalid leaderboard units');
    }
    final period = LeaderboardPeriod.values.where((p) => p.value == j.str('period')).firstOrNull;
    final from = j.dateTimeOrNull('from'), to = j.dateTimeOrNull('to'), asOf = j.dateTimeOrNull('as_of');
    final raw = j.raw['entries'];
    if (period == null ||
        from == null ||
        to == null ||
        asOf == null ||
        !to.isAfter(from) ||
        asOf.isBefore(from) ||
        !asOf.isBefore(to) ||
        raw is! List ||
        raw.length > 100) {
      throw const ContractFailure('invalid leaderboard snapshot');
    }
    final entries = [for (final value in raw) LeaderboardEntry.fromJson(Json.of(value))];
    final ids = <String>{};
    for (final (i, entry) in entries.indexed) {
      final previous = i == 0 ? null : entries[i - 1];
      final expected = previous?.earningsPaise == entry.earningsPaise ? previous!.rank : i + 1;
      if (!ids.add(entry.hostId) ||
          entry.rank != expected ||
          (previous != null && entry.earningsPaise > previous.earningsPaise)) {
        throw const ContractFailure('invalid leaderboard ordering');
      }
    }
    return Leaderboard(
      available: j.raw['available'] == null ? true : j.boolean('available'),
      entries: entries,
      me: LeaderboardMe.fromJson(j.obj('me')),
      period: period,
      asOf: asOf,
      from: from,
      to: to,
    );
  }
  final List<LeaderboardEntry> entries;
  final bool available;
  final LeaderboardMe me;
  final LeaderboardPeriod period;
  final DateTime asOf, from, to;
  List<LeaderboardEntry> get podium => entries.take(3).toList();
  List<LeaderboardEntry> get rest => entries.skip(3).toList();
  static const size = 100;
  Leaderboard withVisibility(bool visible) => Leaderboard(
    available: available,
    entries: visible ? entries : entries.where((e) => e.hostId != me.hostId).toList(),
    me: LeaderboardMe(hostId: me.hostId, rank: null, earningsPaise: me.earningsPaise, toNext: null, visible: visible),
    period: period,
    asOf: asOf,
    from: from,
    to: to,
  );
}

abstract interface class LeaderboardRepository {
  Future<Leaderboard> load(LeaderboardPeriod period);
  Future<void> setVisibility(bool visible);
}

class LeaderboardRemote implements LeaderboardRepository {
  LeaderboardRemote(this._dio, {this.accountId});
  final Dio _dio;
  final String? accountId;
  Options get _options => Options(extra: {if (accountId != null) 'expectedAccountId': accountId});
  @override
  Future<Leaderboard> load(LeaderboardPeriod period) async {
    try {
      final response = await _dio.get<Object?>(
        '/host/leaderboard',
        queryParameters: {'period': period.value},
        options: _options,
      );
      final board = Leaderboard.fromJson(Json.of(response.data));
      if (board.period != period) throw const ContractFailure('leaderboard period mismatch');
      return board;
    } on Object catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<void> setVisibility(bool visible) async {
    try {
      final response = await _dio.put<Object?>(
        '/host/leaderboard/visibility',
        data: {'visible': visible},
        options: _options,
      );
      if (Json.of(response.data).boolean('visible') != visible) throw const ContractFailure('visibility mismatch');
    } on Object catch (error) {
      throw AppFailure.from(error);
    }
  }
}

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => LeaderboardRemote(ref.watch(dioProvider), accountId: ref.watch(chatAccountProvider)),
);
