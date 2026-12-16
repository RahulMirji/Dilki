import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/wallet/paid_pricing.dart';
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

/// Legacy quote fixture shape; the real Quick Match flow does not request `/match/quote`.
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

/// Legacy quote fixture compatibility; the current picker uses account admission and saved languages.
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

/// Account defaults from existing real APIs. No quote or invented prices are required.
class MatchPreferences {
  const MatchPreferences({
    required this.enabled,
    required this.languages,
    this.inCall = false,
    this.voiceRate,
    this.videoRate,
  });
  final bool enabled;
  final List<String> languages;
  final bool inCall;
  final int? voiceRate, videoRate;
}

class QuickMatchResult {
  const QuickMatchResult({required this.call, required this.result});
  final CallSession call;
  final String result;
}

abstract class MatchRepository {
  Future<MatchPreferences> preferences();
  Future<QuickMatchResult> start(MatchMode mode, {required String attemptId, required List<String> languages});
  Future<void> cancel(String attemptId);
}

class MatchRemote implements MatchRepository {
  MatchRemote(this._dio, {this.accountId});
  final String? accountId;
  Options _options({Map<String, dynamic>? headers}) =>
      Options(headers: headers, extra: {if (accountId != null) 'expectedAccountId': accountId});
  final Dio _dio;
  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (error) {
      throw AppFailure.from(error);
    }
  }

  @override
  Future<MatchPreferences> preferences() => _call(() async {
    final responses = await Future.wait([
      _dio.get<Object?>('/calls/active', options: _options()),
      _dio.get<Object?>('/users/me', options: _options()),
    ]);
    final admission = Json.of(responses[0].data);
    final profile = Json.of(responses[1].data);
    final prices = await paidPricing(_dio, accountId: accountId);
    return MatchPreferences(
      enabled: admission.boolean('enabled'),
      languages: profile.strings('languages'),
      inCall: admission.objOrNull('call') != null,
      voiceRate: prices?.integer('voice_rate'),
      videoRate: prices?.integer('video_rate'),
    );
  });
  @override
  Future<QuickMatchResult> start(MatchMode mode, {required String attemptId, required List<String> languages}) => _call(
    () async {
      final prices = await paidPricing(_dio, mode: mode.name, accountId: accountId);
      final response = await _dio.post<Object?>(
        '/calls/quick-match',
        data: {
          'mode': mode.name,
          'languages': languages,
          if (prices != null) 'pricing_version': prices.str('pricing_version'),
        },
        options: _options(headers: {'Idempotency-Key': attemptId}),
      );
      final data = Json.of(response.data);
      final result = data.str('match_result');
      if (!['PREFERRED', 'FALLBACK', 'ANY'].contains(result)) throw const ContractFailure('Unknown Quick Match result');
      final call = CallSession.fromJson(data.obj('call'));
      if (call.kind.wire != mode.name || data.str('attempt_id') != attemptId) {
        throw const ContractFailure('Quick Match response does not match its request');
      }
      return QuickMatchResult(call: call, result: result);
    },
  );
  @override
  Future<void> cancel(String attemptId) => _call(() async {
    final response = await _dio.post<Object?>(
      '/calls/quick-match/${Uri.encodeComponent(attemptId)}/cancel',
      options: _options(),
    );
    if (!Json.of(response.data).boolean('cancelled')) throw const ContractFailure('Cancellation was not confirmed');
  });
}

final matchRepositoryProvider = Provider<MatchRepository>(
  (ref) => MatchRemote(ref.watch(dioProvider), accountId: ref.watch(chatAccountProvider)),
);
