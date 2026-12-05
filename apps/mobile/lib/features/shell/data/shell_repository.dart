import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the app shell (00 bottom bar, 00.1 side drawer) shows about the signed-in account.
/// Draft contract: `tool/mock_api/modules/shell.md`.
class ShellSummary {
  const ShellSummary({
    required this.nickname,
    required this.publicId,
    required this.avatarUrl,
    required this.diamondBalance,
    required this.availableEarnings,
    required this.isApprovedHost,
    required this.unreadChats,
    this.hostId,
    this.balanceSubunits,
    this.subunitsPerDiamond = 1,
  });

  /// Every key is required; `avatar_url` and `available_earnings` are present but may be null
  /// (no photo; not a host).
  factory ShellSummary.fromJson(Json j) {
    for (final key in const ['avatar_url', 'available_earnings']) {
      if (!j.raw.containsKey(key)) throw ContractFailure('"$key" is missing');
    }
    final earnings = j.raw['available_earnings'];
    if (earnings != null && earnings is! int) throw const ContractFailure('"available_earnings" is not an int');
    final unread = j.integer('unread_chats');
    if (unread < 0) throw const ContractFailure('"unread_chats" is negative');
    final subunits = j.raw.containsKey('diamond_balance_subunits') ? j.integer('diamond_balance_subunits') : null;
    final denomination = j.raw.containsKey('subunits_per_diamond') ? j.integer('subunits_per_diamond') : 1;
    if (denomination <= 0 ||
        j.raw.containsKey('diamond_balance_subunits') != j.raw.containsKey('subunits_per_diamond')) {
      throw const ContractFailure('Invalid diamond denomination');
    }
    return ShellSummary(
      nickname: j.str('nickname'),
      publicId: j.str('public_id'),
      hostId: j.strOrNull('host_id'),
      avatarUrl: j.strOrNull('avatar_url'),
      diamondBalance: j.integer('diamond_balance'),
      balanceSubunits: subunits,
      subunitsPerDiamond: denomination,
      availableEarnings: earnings as int?,
      isApprovedHost: j.boolean('is_approved_host'),
      unreadChats: unread,
    );
  }

  final String nickname;
  final String publicId;
  final String? hostId;
  final String? avatarUrl;
  final int diamondBalance;
  final int? balanceSubunits;
  final int subunitsPerDiamond;

  /// The host's withdrawable earnings in diamonds; null for a user account.
  final int? availableEarnings;

  /// A verified host (who can switch between the user view and host mode).
  final bool isApprovedHost;

  /// Chats with unread messages (the Messages tab badge).
  final int unreadChats;
}

abstract interface class ShellRepository {
  /// `GET /v1/shell/summary`. Throws only [AppFailure]s.
  Future<ShellSummary> summary();
}

class ShellRemote implements ShellRepository {
  ShellRemote(this._dio);

  final Dio _dio;

  @override
  Future<ShellSummary> summary() async {
    try {
      final res = await _dio.get<Object?>('/shell/summary');
      return ShellSummary.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final shellRepositoryProvider = Provider<ShellRepository>((ref) => ShellRemote(ref.watch(dioProvider)));
