import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// The prize wheel of the Explore "Spin & win" banner (`GET /v1/wallet/spin`): the discounts on
/// the wheel, in order clockwise from the top, and how many spins the user has left today.
class SpinWheel {
  const SpinWheel({
    required this.segments,
    required this.spinsLeft,
    this.version,
    this.maxDiscountPaise = 0,
    this.minRechargePaise = 0,
  });

  factory SpinWheel.fromJson(Json j) {
    final raw = j.raw['segments'];
    if (raw is! List || raw.length < 2) throw const ContractFailure('"segments" must list at least two discounts');
    final segments = [
      for (final s in raw)
        if (s is int && s > 0 && s <= 100) s else throw const ContractFailure('"segments" must be percentages'),
    ];
    final left = j.integer('spins_left');
    if (left < 0) throw const ContractFailure('"spins_left" must not be negative');
    return SpinWheel(
      segments: segments,
      spinsLeft: left,
      version: j.strOrNull('version'),
      maxDiscountPaise: j.raw['max_discount_paise'] is int ? j.integer('max_discount_paise') : 0,
      minRechargePaise: j.raw['min_recharge_paise'] is int ? j.integer('min_recharge_paise') : 0,
    );
  }

  /// Percent off per segment, clockwise from the top ("10% OFF", ...).
  final String? version;
  final int maxDiscountPaise, minRechargePaise;
  final List<int> segments;
  final int spinsLeft;
}

/// What a spin won (`POST /v1/wallet/spin`): the discount the server picked and until when it can
/// be used on a recharge.
class SpinPrize {
  const SpinPrize({
    required this.id,
    required this.discountPercent,
    required this.expiresAt,
    required this.spinsLeft,
    this.segmentId,
    this.maxDiscountPaise = 0,
    this.minRechargePaise = 0,
  });

  factory SpinPrize.fromJson(Json j) {
    final percent = j.integer('discount_percent');
    if (percent <= 0 || percent > 100) throw const ContractFailure('"discount_percent" must be a percentage');
    return SpinPrize(
      id: j.str('id'),
      segmentId: j.strOrNull('segment_id'),
      maxDiscountPaise: j.raw['max_discount_paise'] is int ? j.integer('max_discount_paise') : 0,
      minRechargePaise: j.raw['min_recharge_paise'] is int ? j.integer('min_recharge_paise') : 0,
      discountPercent: percent,
      expiresAt: j.dateTimeOrNull('expires_at'),
      spinsLeft: j.integer('spins_left'),
    );
  }

  final String? segmentId;
  final int maxDiscountPaise, minRechargePaise;
  final String id;
  final int discountPercent;

  /// The last moment the discount applies; null when it does not expire.
  final DateTime? expiresAt;
  final int spinsLeft;
}

/// Over `dioProvider`. Every method throws an [AppFailure]; [ApiFailure.code] `SPIN_USED` means
/// today's spins are gone.
abstract interface class SpinRepository {
  Future<SpinWheel> wheel();
  Future<SpinPrize> spin();
}

class SpinRemote implements SpinRepository {
  SpinRemote(this._dio, {String Function()? idempotencyKey}) : _key = idempotencyKey ?? (() => const Uuid().v4());

  final Dio _dio;
  final String Function() _key;
  String? _version, _pendingKey;

  @override
  Future<SpinWheel> wheel() async {
    try {
      final res = await _dio.get<Object?>('/wallet/spin');
      final result = SpinWheel.fromJson(Json.of(res.data).obj('wheel'));
      _version = result.version;
      return result;
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<SpinPrize> spin() async {
    try {
      final res = await _dio.post<Object?>(
        '/wallet/spin',
        // A retried POST must not spend a second spin.
        data: {if (_version != null) 'version': _version},
        options: Options(headers: {'Idempotency-Key': _pendingKey ??= _key()}),
      );
      final result = SpinPrize.fromJson(Json.of(res.data).obj('prize'));
      _pendingKey = null;
      return result;
    } on Object catch (e) {
      final failure = AppFailure.from(e);
      if (failure is ApiFailure && failure.status != null && failure.status! < 500) _pendingKey = null;
      throw failure;
    }
  }
}

final spinRepositoryProvider = Provider<SpinRepository>((ref) {
  ref.watch(chatAccountProvider);
  return SpinRemote(ref.watch(dioProvider));
});
