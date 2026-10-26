import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

/// A host's presence (`ONLINE` / `BUSY` / `OFFLINE` on the wire).
enum HostStatus {
  online('ONLINE'),
  busy('BUSY'),
  offline('OFFLINE');

  const HostStatus(this.wire);
  final String wire;

  static HostStatus fromWire(String value) {
    for (final s in values) {
      if (s.wire == value) return s;
    }
    throw ContractFailure('unknown host status "$value"');
  }
}

/// The call mode filter of 14 (`ALL` / `VIDEO` / `VOICE`).
enum CallModeFilter {
  all('ALL'),
  video('VIDEO'),
  voice('VOICE');

  const CallModeFilter(this.wire);
  final String wire;
}

double _number(Json j, String key) {
  final v = j.raw[key];
  if (v is num) return v.toDouble();
  throw ContractFailure('"$key" must be a number');
}

List<Json> _list(Json j, String key) {
  final v = j.raw[key];
  if (v is! List) throw ContractFailure('"$key" must be a list');
  return [for (final e in v) Json.of(e, '"$key"')];
}

/// An option of a filter section: [code] goes to the API, [label] is shown.
class FilterOption {
  const FilterOption({required this.code, required this.label});

  factory FilterOption.fromJson(Json j) => FilterOption(code: j.str('code'), label: j.str('label'));

  final String code;
  final String label;
}

/// `GET /v1/hosts/filters`: what 14 offers. [ageGroups] is null while the API does not
/// offer the age group filter (Q2).
class HostFilters {
  const HostFilters({required this.recentSearches, required this.languages, required this.ageGroups});

  factory HostFilters.fromJson(Json j) {
    if (!j.raw.containsKey('age_groups')) throw const ContractFailure('"age_groups" is missing');
    return HostFilters(
      recentSearches: j.strings('recent_searches'),
      languages: [for (final l in _list(j, 'languages')) FilterOption.fromJson(l)],
      ageGroups: j.raw['age_groups'] == null
          ? null
          : [for (final a in _list(j, 'age_groups')) FilterOption.fromJson(a)],
    );
  }

  final List<String> recentSearches;
  final List<FilterOption> languages;
  final List<FilterOption>? ageGroups;
}

/// One row of the search results.
class HostSummary {
  const HostSummary({
    required this.id,
    required this.name,
    required this.publicId,
    required this.photoUrl,
    required this.status,
  });

  factory HostSummary.fromJson(Json j) => HostSummary(
    id: j.str('id'),
    name: j.str('name'),
    publicId: j.str('public_id'),
    photoUrl: j.strOrNull('photo_url'),
    status: HostStatus.fromWire(j.str('status')),
  );

  final String id;
  final String name;
  final String publicId;
  final String? photoUrl;
  final HostStatus status;
}

/// A review on 16.
class HostReview {
  const HostReview({required this.author, required this.rating, required this.text, required this.createdAt});

  factory HostReview.fromJson(Json j) => HostReview(
    author: j.str('author'),
    rating: j.integer('rating'),
    text: j.str('text'),
    createdAt: j.dateTimeOrNull('created_at') ?? (throw const ContractFailure('"created_at" is missing')),
  );

  final String author;
  final int rating;
  final String text;
  final DateTime createdAt;
}

/// `GET /v1/hosts/:id`: the public profile of 16.
class HostProfile {
  const HostProfile({
    required this.id,
    required this.name,
    required this.publicId,
    required this.status,
    required this.age,
    required this.countryCode,
    required this.countryName,
    required this.languages,
    required this.photos,
    required this.introUrl,
    required this.bio,
    required this.rating,
    required this.reviewCount,
    required this.talkHours,
    required this.voiceRate,
    required this.videoRate,
    required this.chatEnabled,
    required this.favorite,
    required this.ratingCounts,
    required this.reviews,
    required this.reviewsCursor,
    required this.balance,
  });

  factory HostProfile.fromJson(Json j) {
    final country = j.obj('country');
    final counts = j.obj('rating_counts');
    for (final k in ['photos', 'voice_rate', 'video_rate', 'intro_url', 'reviews_cursor']) {
      if (!j.raw.containsKey(k)) throw ContractFailure('"$k" is missing');
    }
    final photos = j.raw['photos'];
    if (photos is! List || !photos.every((e) => e is String)) throw const ContractFailure('"photos" must be a list');
    int? rate(String key) => j.raw[key] == null ? null : j.integer(key);
    return HostProfile(
      id: j.str('id'),
      name: j.str('name'),
      publicId: j.str('public_id'),
      status: HostStatus.fromWire(j.str('status')),
      age: j.integer('age'),
      countryCode: country.str('code'),
      countryName: country.str('name'),
      languages: j.strings('languages'),
      photos: photos.cast<String>(),
      introUrl: j.strOrNull('intro_url'),
      bio: j.str('bio'),
      rating: _number(j, 'rating'),
      reviewCount: j.integer('review_count'),
      talkHours: j.integer('talk_hours'),
      voiceRate: rate('voice_rate'),
      videoRate: rate('video_rate'),
      chatEnabled: j.boolean('chat_enabled'),
      favorite: j.boolean('favorite'),
      ratingCounts: [for (var s = 5; s >= 1; s--) counts.integer('$s')],
      reviews: [for (final r in _list(j, 'reviews')) HostReview.fromJson(r)],
      reviewsCursor: j.strOrNull('reviews_cursor'),
      balance: j.integer('viewer_balance'),
    );
  }

  final String id;
  final String name;
  final String publicId;
  final HostStatus status;
  final int age;
  final String countryCode;
  final String countryName;
  final List<String> languages;

  /// Gallery photo URLs; empty when the host has none (Missing-Photos).
  final List<String> photos;
  final String? introUrl;
  final String bio;
  final double rating;
  final int reviewCount;
  final int talkHours;

  /// Diamonds per minute; null when the host has the mode off.
  final int? voiceRate;
  final int? videoRate;
  final bool chatEnabled;
  final bool favorite;

  /// Review counts for 5, 4, 3, 2 and 1 stars.
  final List<int> ratingCounts;
  final List<HostReview> reviews;
  final String? reviewsCursor;

  /// The viewer's diamond balance (decides 17 or 30).
  final int balance;

  HostProfile withFavorite(bool value) => HostProfile(
    id: id,
    name: name,
    publicId: publicId,
    status: status,
    age: age,
    countryCode: countryCode,
    countryName: countryName,
    languages: languages,
    photos: photos,
    introUrl: introUrl,
    bio: bio,
    rating: rating,
    reviewCount: reviewCount,
    talkHours: talkHours,
    voiceRate: voiceRate,
    videoRate: videoRate,
    chatEnabled: chatEnabled,
    favorite: value,
    ratingCounts: ratingCounts,
    reviews: reviews,
    reviewsCursor: reviewsCursor,
    balance: balance,
  );
}
