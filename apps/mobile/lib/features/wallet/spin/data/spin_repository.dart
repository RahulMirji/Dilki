import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:uuid/uuid.dart';

/// The prize wheel of the Explore "Spin & win" banner (`GET /v1/wallet/spin`): the discounts on
/// the wheel, in order clockwise from the top, and how many spins the user has left today.
class SpinWheel {
  const SpinWheel({required this.segments, required this.spinsLeft});

  factory SpinWheel.fromJson(Json j) {
    final raw = j.raw['segments'];
    if (raw is! List || raw.length < 2) throw const ContractFailure('"segments" must list at least two discounts');
    final segments = [
      for (final s in raw)
        if (s is int && s > 0 && s <= 100) s else throw const ContractFailure('"segments" must be percentages'),
    ];
    final left = j.integer('spins_left');
    if (left < 0) throw const ContractFailure('"spins_left" must not be negative');
    return SpinWheel(segments: segments, spinsLeft: left);
  }

  /// Percent off per segment, clockwise from the top ("10% OFF", ...).
  final List<int> segments;
  final int spinsLeft;
}

/// What a spin won (`POST /v1/wallet/spin`): the discount the server picked and until when it can
/// be used on a recharge.
class SpinPrize {
  const SpinPrize({required this.id, required this.discountPercent, required this.expiresAt, required this.spinsLeft});

  factory SpinPrize.fromJson(Json j) {
    final percent = j.integer('discount_percent');
    if (percent <= 0 || percent > 100) throw const ContractFailure('"discount_percent" must be a percentage');
    return SpinPrize(
      id: j.str('id'),
      discountPercent: percent,
      expiresAt: j.dateTimeOrNull('expires_at'),
      spinsLeft: j.integer('spins_left'),
    );
  }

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

  @override
  Future<SpinWheel> wheel() async {
    try {
      final res = await _dio.get<Object?>('/wallet/spin');
      return SpinWheel.fromJson(Json.of(res.data).obj('wheel'));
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
        options: Options(headers: {'Idempotency-Key': _key()}),
      );
      return SpinPrize.fromJson(Json.of(res.data).obj('prize'));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final spinRepositoryProvider = Provider<SpinRepository>((ref) => SpinRemote(ref.watch(dioProvider)));
