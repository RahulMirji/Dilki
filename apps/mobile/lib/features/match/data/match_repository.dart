import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Call mode of a Quick Match (`VOICE` / `VIDEO` on the wire).
enum MatchMode {
  voice('VOICE'),
  video('VIDEO');

  const MatchMode(this.wire);
  final String wire;

  static MatchMode fromWire(String v) =>
      values.firstWhere((m) => m.wire == v, orElse: () => throw ContractFailure('unknown mode "$v"'));
}

/// One mode of `GET /match/quote`.
class ModeQuote {
  const ModeQuote({required this.fromPrice, required this.coversMinutes, required this.fewOnline});

  factory ModeQuote.fromJson(Json j) => ModeQuote(
    fromPrice: j.integer('from_price'),
    coversMinutes: j.integer('covers_minutes'),
    fewOnline: j.boolean('few_online'),
  );

  /// Lowest diamonds per minute among the hosts online in this mode.
  final int fromPrice;

  /// Whole minutes the balance covers at [fromPrice]; 0 means "too low".
  final int coversMinutes;
  final bool fewOnline;
}

/// `GET /match/quote`: what 13.1 shows.
class MatchQuote {
  const MatchQuote({required this.voice, required this.video, required this.lastMode, required this.matchLanguages});

  factory MatchQuote.fromJson(Json j) {
    final modes = j.obj('modes');
    return MatchQuote(
      voice: ModeQuote.fromJson(modes.obj('voice')),
      video: ModeQuote.fromJson(modes.obj('video')),
      lastMode: MatchMode.fromWire(j.str('last_mode')),
      matchLanguages: j.boolean('match_languages'),
    );
  }

  final ModeQuote voice;
  final ModeQuote video;
  final MatchMode lastMode;
  final bool matchLanguages;

  ModeQuote of(MatchMode m) => m == MatchMode.voice ? voice : video;
}

/// Status of a running match (`GET /match/{id}`).
sealed class MatchStatus {
  const MatchStatus();

  factory MatchStatus.fromJson(Json j) => switch (j.str('status')) {
    'SEARCHING' => const MatchSearching(),
    'MATCHED' => MatchFound(j.str('call_id')),
    'NO_HOSTS' => const MatchNoHosts(),
    'CANCELLED' => const MatchCancelled(),
    final s => throw ContractFailure('unknown match status "$s"'),
  };
}

class MatchSearching extends MatchStatus {
  const MatchSearching();
}

class MatchFound extends MatchStatus {
  const MatchFound(this.callId);
  final String callId;
}

class MatchNoHosts extends MatchStatus {
  const MatchNoHosts();
}

class MatchCancelled extends MatchStatus {
  const MatchCancelled();
}

abstract class MatchRepository {
  Future<MatchQuote> quote();

  /// Starts matching; returns the match ID.
  Future<String> start(MatchMode mode, {required bool matchLanguages});
  Future<MatchStatus> status(String matchId);
  Future<void> cancel(String matchId);
}

/// Over `dioProvider`. Every method throws an [AppFailure].
class MatchRemote implements MatchRepository {
  MatchRemote(this._dio);
  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<MatchQuote> quote() => _call(() async {
    final res = await _dio.get<Object?>('/match/quote');
    return MatchQuote.fromJson(Json.of(res.data));
  });

  @override
  Future<String> start(MatchMode mode, {required bool matchLanguages}) => _call(() async {
    final res = await _dio.post<Object?>('/match', data: {'mode': mode.wire, 'match_languages': matchLanguages});
    return Json.of(res.data).str('match_id');
  });

  @override
  Future<MatchStatus> status(String matchId) => _call(() async {
    final res = await _dio.get<Object?>('/match/$matchId');
    return MatchStatus.fromJson(Json.of(res.data));
  });

  @override
  Future<void> cancel(String matchId) => _call(() async {
    await _dio.delete<Object?>('/match/$matchId');
  });
}

final matchRepositoryProvider = Provider<MatchRepository>((ref) => MatchRemote(ref.watch(dioProvider)));
