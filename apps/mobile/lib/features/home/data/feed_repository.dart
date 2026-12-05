import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Feed category (`POPULAR`, `NEW`, `VIDEO`, `AUDIO`, `NEARBY` on the wire). The server lists
/// the ones it offers (Nearby may be cut, tasks.md T-31); labels live in the ARB files.
enum FeedCategory {
  popular('POPULAR'),
  fresh('NEW'),
  video('VIDEO'),
  audio('AUDIO'),
  nearby('NEARBY');

  const FeedCategory(this.wire);
  final String wire;

  static FeedCategory fromWire(String v) =>
      values.firstWhere((c) => c.wire == v, orElse: () => throw ContractFailure('unknown category "$v"'));
}

HostPresence presenceFromWire(String v) => switch (v) {
  'ONLINE' => HostPresence.online,
  'BUSY' => HostPresence.busy,
  'OFFLINE' => HostPresence.offline,
  _ => throw ContractFailure('unknown presence "$v"'),
};

/// A host in the feed (`GET /hosts` item).
class FeedHost {
  const FeedHost({
    required this.id,
    required this.name,
    required this.photoUrl,
    required this.presence,
    required this.countryCode,
    this.state,
    this.age,
    required this.languages,
    this.rating,
    this.followerCount,
    this.followers,
    required this.voiceRate,
    required this.videoRate,
    this.chatEnabled = false,
    this.nonBillableVoice = false,
    this.nonBillableVideo = false,
    this.wentOnlineAt,
    this.avatarPresetId,
  });

  factory FeedHost.fromJson(Json j) {
    if (!j.raw.containsKey('photo_url')) throw const ContractFailure('"photo_url" is missing');
    if (!j.raw.containsKey('voice_rate') || !j.raw.containsKey('video_rate')) {
      throw const ContractFailure('"voice_rate" and "video_rate" are required (null when the mode is off)');
    }
    final ratingRaw = j.raw['rating'];
    if (ratingRaw != null && ratingRaw is! num) throw const ContractFailure('"rating" must be a number or null');
    final rating = (ratingRaw as num?)?.toDouble();
    final voice = j.raw['voice_rate'] == null ? null : j.integer('voice_rate');
    final video = j.raw['video_rate'] == null ? null : j.integer('video_rate');
    final age = j.raw['age'] == null ? null : j.integer('age');
    final followerCount = j.raw['follower_count'] == null ? null : j.integer('follower_count');
    final followersRaw = j.strOrNull('followers');
    final followers =
        followersRaw ??
        (followerCount != null
            ? (followerCount >= 1000 ? '${(followerCount / 1000).toStringAsFixed(1)}K' : '$followerCount')
            : null);
    return FeedHost(
      id: j.str('id'),
      name: j.str('name'),
      photoUrl: j.strOrNull('photo_url'),
      avatarPresetId: j.strOrNull('avatar_preset_id'),
      presence: presenceFromWire(j.str('presence')),
      wentOnlineAt: j.dateTimeOrNull('went_online_at'),
      countryCode: j.strOrNull('country'),
      state: j.strOrNull('state'),
      age: age,
      languages: j.strings('languages'),
      rating: rating,
      followerCount: followerCount,
      followers: followers,
      voiceRate: voice,
      videoRate: video,
      chatEnabled: j.raw.containsKey('chat_enabled') ? j.boolean('chat_enabled') : false,
      nonBillableVideo: j.raw['non_billable_video'] == true,
      nonBillableVoice: j.raw.containsKey('non_billable_voice') ? j.boolean('non_billable_voice') : false,
    );
  }

  final String id;
  final String name;
  final String? photoUrl;
  final String? avatarPresetId;
  final HostPresence presence;
  final DateTime? wentOnlineAt;
  final String? countryCode;

  /// The Indian state the host is from (`state`, a display name); null hides it on the card.
  final String? state;
  final int? age;
  final List<String> languages;
  final double? rating;
  final int? followerCount;
  final String? followers;
  final int? voiceRate;
  final int? videoRate;
  final bool chatEnabled;
  final bool nonBillableVoice;
  final bool nonBillableVideo;

  FeedHost withPresence(HostPresence p, {DateTime? wentOnlineAt}) => FeedHost(
    id: id,
    name: name,
    photoUrl: photoUrl,
    avatarPresetId: avatarPresetId,
    presence: p,
    wentOnlineAt: wentOnlineAt ?? this.wentOnlineAt,
    countryCode: countryCode,
    state: state,
    age: age,
    languages: languages,
    rating: rating,
    followerCount: followerCount,
    followers: followers,
    voiceRate: voiceRate,
    videoRate: videoRate,
    chatEnabled: chatEnabled,
    nonBillableVoice: nonBillableVoice,
    nonBillableVideo: nonBillableVideo,
  );
}

class HostPresenceUpdate {
  const HostPresenceUpdate(this.presence, {this.wentOnlineAt});

  final HostPresence presence;
  final DateTime? wentOnlineAt;
}

/// A server banner (`GET /home` `banners`); [target] is the design screen ID it opens.
/// What a banner promotes, which decides its picture and what a tap does. Unknown or absent
/// values are [standard] (the server's picture, a tap opens [FeedBanner.target]).
enum BannerKind {
  standard,

  /// A diamond offer: gems in place of the picture.
  offer,

  /// Spin & win: a prize wheel in place of the picture; a tap opens the wheel.
  spin;

  static BannerKind parse(Object? value) => switch (value) {
    'OFFER' => BannerKind.offer,
    'SPIN' => BannerKind.spin,
    _ => BannerKind.standard,
  };
}

class FeedBanner {
  const FeedBanner({
    required this.id,
    required this.title,
    required this.body,
    required this.cta,
    required this.imageUrl,
    required this.target,
    required this.hostId,
    this.kind = BannerKind.standard,
  });

  factory FeedBanner.fromJson(Json j) => FeedBanner(
    id: j.str('id'),
    title: j.str('title'),
    body: j.str('body'),
    cta: j.str('cta'),
    imageUrl: j.strOrNull('image_url'),
    target: j.str('target'),
    hostId: j.strOrNull('host_id'),
    kind: BannerKind.parse(j.raw['kind']),
  );

  final BannerKind kind;

  final String id;
  final String title;
  final String body;
  final String cta;
  final String? imageUrl;
  final String target;
  final String? hostId;
}

/// `GET /home`: the header and the parts of 13 above the hosts.
class HomeSummary {
  const HomeSummary({
    this.balanceSubunits,
    this.subunitsPerDiamond = 1,
    required this.balance,
    required this.nickname,
    required this.avatarUrl,
    required this.banners,
    required this.categories,
    required this.verificationPending,
  });

  factory HomeSummary.fromJson(Json j) {
    final me = j.obj('me');
    final banners = j.raw['banners'];
    if (banners is! List) throw const ContractFailure('"banners" must be a list');
    return HomeSummary(
      balance: j.integer('balance'),
      balanceSubunits: j.raw['balance_subunits'] is int ? j.integer('balance_subunits') : null,
      subunitsPerDiamond: j.raw['subunits_per_diamond'] is int ? j.integer('subunits_per_diamond') : 1,
      nickname: me.str('nickname'),
      avatarUrl: me.strOrNull('avatar_url'),
      banners: [for (final b in banners) FeedBanner.fromJson(Json.of(b, 'banner'))],
      categories: [for (final c in j.strings('categories')) FeedCategory.fromWire(c)],
      verificationPending: j.boolean('host_verification_pending'),
    );
  }

  final int balance;
  final int? balanceSubunits;
  final int subunitsPerDiamond;
  final String nickname;
  final String? avatarUrl;
  final List<FeedBanner> banners;
  final List<FeedCategory> categories;
  final bool verificationPending;
}

/// One page of `GET /hosts`. [featured] comes with the first page only; 13 lists it above [items].
class HostsPage {
  const HostsPage({required this.featured, required this.items, required this.nextCursor, this.observedAt});

  factory HostsPage.fromJson(Json j) {
    List<FeedHost> list(String key) {
      final v = j.raw[key];
      if (v is! List) throw ContractFailure('"$key" must be a list');
      return [for (final h in v) FeedHost.fromJson(Json.of(h, 'host'))];
    }

    if (!j.raw.containsKey('next_cursor')) throw const ContractFailure('"next_cursor" is missing');
    return HostsPage(
      featured: j.raw['featured'] == null ? const [] : list('featured'),
      items: list('items'),
      nextCursor: j.strOrNull('next_cursor'),
      observedAt: j.dateTimeOrNull('observed_at'),
    );
  }

  final List<FeedHost> featured;
  final List<FeedHost> items;
  final String? nextCursor;
  final DateTime? observedAt;
}

/// The feed filters set in 14 (Filter & Search) and applied to `GET /hosts`.
class FeedFilters {
  const FeedFilters({this.mode, this.languages = const []});

  /// `VIDEO` or `VOICE`; null for all modes.
  final String? mode;
  final List<String> languages;

  int get activeCount => (mode == null ? 0 : 1) + languages.length;

  bool matches(FeedFilters other) => mode == other.mode && setEquals(languages.toSet(), other.languages.toSet());
}

/// The saved feed shown offline (13 Offline-Cached).
class CachedFeed {
  const CachedFeed({required this.summary, required this.page});
  final HomeSummary summary;
  final HostsPage page;
}

abstract class FeedRepository {
  Future<List<FeedHost>> recentOnline({
    required DateTime since,
    required FeedCategory category,
    required FeedFilters filters,
  });
  Future<HomeSummary> home();
  Future<HostsPage> hosts({required FeedCategory category, required FeedFilters filters, String? cursor});

  /// Current presence of [ids] (`GET /hosts/presence`).
  Future<Map<String, HostPresenceUpdate>> presence(List<String> ids);

  /// The last real answers of [home] and the first page of [hosts], or null.
  Future<CachedFeed?> cached();
}

/// Over `dioProvider`. Every method throws an [AppFailure]. Only real responses are saved
/// for offline use (never sample or partial data).
class FeedRemote implements FeedRepository {
  FeedRemote(this._dio, [SharedPreferencesAsync? prefs]) : _prefs = prefs ?? SharedPreferencesAsync();

  final Dio _dio;
  final SharedPreferencesAsync _prefs;

  static const _homeKey = 'dilki.feed.home';
  static const _hostsKey = 'dilki.feed.hosts';

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  Future<void> _save(String key, Object? data) async {
    try {
      await _prefs.setString(key, jsonEncode(data));
    } on Object {
      // Saving is best effort: the live answer is still shown.
    }
  }

  @override
  Future<HomeSummary> home() => _call(() async {
    final res = await _dio.get<Object?>('/home');
    final summary = HomeSummary.fromJson(Json.of(res.data));
    await _save(_homeKey, res.data);
    return summary;
  });

  @override
  Future<HostsPage> hosts({required FeedCategory category, required FeedFilters filters, String? cursor}) =>
      _call(() async {
        final res = await _dio.get<Object?>(
          '/hosts',
          queryParameters: {
            'category': category.wire,
            'mode': ?filters.mode,
            if (filters.languages.isNotEmpty) 'languages': filters.languages.join(','),
            'cursor': ?cursor,
          },
        );
        final page = HostsPage.fromJson(Json.of(res.data));
        if (cursor == null && category == FeedCategory.popular && filters.activeCount == 0) {
          await _save(_hostsKey, res.data);
        }
        return page;
      });

  @override
  Future<List<FeedHost>> recentOnline({
    required DateTime since,
    required FeedCategory category,
    required FeedFilters filters,
  }) => _call(() async {
    final res = await _dio.get<Object?>(
      '/hosts',
      queryParameters: {
        'recent_since': since.toUtc().toIso8601String(),
        'category': category.wire,
        'mode': ?filters.mode,
        if (filters.languages.isNotEmpty) 'languages': filters.languages.join(','),
      },
    );
    // A notification snapshot must never replace the cached full feed page.
    return HostsPage.fromJson(Json.of(res.data)).items;
  });

  @override
  Future<Map<String, HostPresenceUpdate>> presence(List<String> ids) => _call(() async {
    final res = await _dio.get<Object?>('/hosts/presence', queryParameters: {'ids': ids.join(',')});
    final body = Json.of(res.data);
    final m = body.obj('presence').raw;
    final times = body.objOrNull('went_online_at');
    return {
      for (final e in m.entries)
        e.key: e.value is String
            ? HostPresenceUpdate(presenceFromWire(e.value! as String), wentOnlineAt: times?.dateTimeOrNull(e.key))
            : throw ContractFailure('"presence.${e.key}" must be a string'),
    };
  });

  @override
  Future<CachedFeed?> cached() async {
    try {
      final home = await _prefs.getString(_homeKey);
      final hosts = await _prefs.getString(_hostsKey);
      if (home == null || hosts == null) return null;
      return CachedFeed(
        summary: HomeSummary.fromJson(Json.of(jsonDecode(home))),
        page: HostsPage.fromJson(Json.of(jsonDecode(hosts))),
      );
    } on Object {
      return null;
    }
  }
}

final feedRepositoryProvider = Provider<FeedRepository>((ref) => FeedRemote(ref.watch(dioProvider)));
