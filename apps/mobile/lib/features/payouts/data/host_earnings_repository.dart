import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum EarningsPeriod {
  today('today'),
  yesterday('yesterday'),
  week('7d'),
  month('30d'),
  quarter('90d'),
  year('year');

  const EarningsPeriod(this.value);
  final String value;
}

enum EarningKind { voice, video, mixed, message, adjustment }

class HostEarning {
  const HostEarning({
    required this.id,
    required this.kind,
    required this.name,
    required this.amountPaise,
    required this.creditedAt,
    required this.voiceSeconds,
    required this.videoSeconds,
    this.photoUrl,
  });
  factory HostEarning.fromJson(Json j) {
    final kind = switch (j.str('kind')) {
      'VOICE' => EarningKind.voice,
      'VIDEO' => EarningKind.video,
      'MIXED' => EarningKind.mixed,
      'MESSAGE' => EarningKind.message,
      'ADJUSTMENT' => EarningKind.adjustment,
      _ => throw const ContractFailure('unknown earning type'),
    };
    final voice = j.integer('voice_seconds'), video = j.integer('video_seconds');
    final at = j.dateTimeOrNull('credited_at');
    if (voice < 0 || video < 0 || j.integer('duration_seconds') != voice + video || at == null) {
      throw const ContractFailure('invalid earning duration or date');
    }
    return HostEarning(
      id: j.str('id'),
      kind: kind,
      name: j.strOrNull('counterpart_name'),
      photoUrl: j.strOrNull('counterpart_photo_url'),
      amountPaise: j.integer('amount_paise'),
      creditedAt: at,
      voiceSeconds: voice,
      videoSeconds: video,
    );
  }
  final String id;
  final EarningKind kind;
  final String? name;
  final String? photoUrl;
  final int amountPaise;
  final DateTime creditedAt;
  final int voiceSeconds, videoSeconds;
  int get durationSeconds => voiceSeconds + videoSeconds;
  bool get isCall => [EarningKind.voice, EarningKind.video, EarningKind.mixed].contains(kind);
}

class EarningsTotals {
  const EarningsTotals({
    required this.total,
    required this.voice,
    required this.video,
    required this.messages,
    required this.adjustments,
    required this.calls,
    required this.messageCount,
    required this.voiceSeconds,
    required this.videoSeconds,
  });
  factory EarningsTotals.fromJson(Json j) => EarningsTotals(
    total: j.integer('total_paise'),
    voice: j.integer('voice_paise'),
    video: j.integer('video_paise'),
    messages: j.integer('message_paise'),
    adjustments: j.integer('adjustment_paise'),
    calls: j.integer('call_count'),
    messageCount: j.integer('message_count'),
    voiceSeconds: j.integer('voice_seconds'),
    videoSeconds: j.integer('video_seconds'),
  );
  final int total, voice, video, messages, adjustments, calls, messageCount, voiceSeconds, videoSeconds;
}

class HostEarningsReport {
  const HostEarningsReport({
    required this.period,
    required this.from,
    required this.to,
    required this.asOf,
    required this.totals,
    required this.items,
    required this.nextCursor,
  });
  factory HostEarningsReport.fromJson(Json j) {
    if (j.str('currency') != 'INR' || j.str('reporting_timezone') != 'Asia/Kolkata') {
      throw const ContractFailure('unsupported earnings currency or timezone');
    }
    final period = EarningsPeriod.values.where((p) => p.value == j.str('range')).firstOrNull;
    final items = j.raw['items'];
    final from = j.dateTimeOrNull('from'), to = j.dateTimeOrNull('to'), asOf = j.dateTimeOrNull('as_of');
    if (period == null || items is! List || from == null || to == null || asOf == null || !from.isBefore(to)) {
      throw const ContractFailure('invalid earnings report');
    }
    final totals = EarningsTotals.fromJson(j.obj('summary'));
    if (totals.total != totals.voice + totals.video + totals.messages + totals.adjustments ||
        totals.calls < 0 ||
        totals.messageCount < 0 ||
        totals.voiceSeconds < 0 ||
        totals.videoSeconds < 0) {
      throw const ContractFailure('earnings totals do not reconcile');
    }
    return HostEarningsReport(
      period: period,
      from: from,
      to: to,
      asOf: asOf,
      totals: totals,
      items: [for (final item in items) HostEarning.fromJson(Json.of(item))],
      nextCursor: j.strOrNull('next_cursor'),
    );
  }
  final EarningsPeriod period;
  final DateTime from, to, asOf;
  final EarningsTotals totals;
  final List<HostEarning> items;
  final String? nextCursor;
  HostEarningsReport withPage(List<HostEarning> entries, String? cursor) => HostEarningsReport(
    period: period,
    from: from,
    to: to,
    asOf: asOf,
    totals: totals,
    items: entries,
    nextCursor: cursor,
  );
}

abstract interface class HostEarningsRepository {
  Future<HostEarningsReport> list(EarningsPeriod period, {String? cursor});
}

class HostEarningsRemote implements HostEarningsRepository {
  HostEarningsRemote(this._dio);
  final Dio _dio;
  @override
  Future<HostEarningsReport> list(EarningsPeriod period, {String? cursor}) async {
    try {
      final response = await _dio.get<Object?>(
        '/host/earnings',
        queryParameters: {'range': period.value, 'cursor': ?cursor},
      );
      final report = HostEarningsReport.fromJson(Json.of(response.data));
      if (report.period != period) throw const ContractFailure('earnings period mismatch');
      return report;
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final hostEarningsRepositoryProvider = Provider<HostEarningsRepository>(
  (ref) => HostEarningsRemote(ref.watch(dioProvider)),
);
