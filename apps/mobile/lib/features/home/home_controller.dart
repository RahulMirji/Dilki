import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The filters applied from 14 (Filter & Search): 14 sets them, 13 reloads with them.
class FeedFiltersController extends Notifier<FeedFilters> {
  @override
  FeedFilters build() => const FeedFilters();

  void apply(FeedFilters filters) {
    final normalized = FeedFilters(
      mode: filters.mode,
      languages: List.unmodifiable(filters.languages.toSet().toList()..sort()),
    );
    if (!state.matches(normalized)) state = normalized;
  }

  void reset() => apply(const FeedFilters());
}

final feedFiltersProvider = NotifierProvider<FeedFiltersController, FeedFilters>(FeedFiltersController.new);

sealed class HomeState {
  const HomeState();
}

/// First load (13 Loading).
class HomeLoading extends HomeState {
  const HomeLoading();
}

/// Nothing to show: the first load failed and nothing is saved.
class HomeFailed extends HomeState {
  const HomeFailed({this.refreshing = false, this.failure});
  final bool refreshing;
  final AppFailure? failure;
}

/// The feed (live, or the saved feed when [offline]).
class HomeLoaded extends HomeState {
  const HomeLoaded({
    required this.summary,
    required this.featured,
    required this.hosts,
    required this.nextCursor,
    required this.category,
    required this.offline,
    this.refreshing = false,
    this.loadingMore = false,
    this.presenceUncertain = false,
    this.newlyOnline = const [],
    this.filters = const FeedFilters(),
    this.failure,
    this.presenceFailure,
  });

  final HomeSummary summary;
  final List<FeedHost> featured;
  final List<FeedHost> hosts;
  final String? nextCursor;
  final FeedCategory category;

  /// The saved feed is shown because the network failed (13 Offline-Cached).
  final bool offline;
  final bool refreshing;
  final bool loadingMore;
  final bool presenceUncertain;
  final List<FeedHost> newlyOnline;
  final FeedFilters filters;
  final AppFailure? failure;
  final AppFailure? presenceFailure;

  bool get isEmpty => featured.isEmpty && hosts.isEmpty;

  /// The one list 13 shows: combine [featured] and [hosts], each host once, then show
  /// online hosts first with the most recent server-recorded Online transition first.
  List<FeedHost> get listed {
    final seen = <String>{};
    final combined = [
      for (final h in [...featured, ...hosts])
        if (seen.add(h.id)) h,
    ];
    final position = {for (var i = 0; i < combined.length; i++) combined[i].id: i};
    int rank(HostPresence presence) => switch (presence) {
      HostPresence.online => 0,
      HostPresence.busy => 1,
      HostPresence.offline => 2,
    };
    combined.sort((a, b) {
      final group = rank(a.presence).compareTo(rank(b.presence));
      if (group != 0) return group;
      if (a.presence != HostPresence.offline) {
        final at = a.wentOnlineAt, bt = b.wentOnlineAt;
        if (at != null && bt != null) {
          final time = bt.compareTo(at);
          return time != 0 ? time : b.id.compareTo(a.id);
        }
        if (at != null) return -1;
        if (bt != null) return 1;
      }
      return position[a.id]!.compareTo(position[b.id]!);
    });
    return combined;
  }

  HomeLoaded copyWith({
    HomeSummary? summary,
    List<FeedHost>? featured,
    List<FeedHost>? hosts,
    String? Function()? nextCursor,
    bool? refreshing,
    bool? loadingMore,
    bool? presenceUncertain,
    List<FeedHost>? newlyOnline,
    AppFailure? Function()? failure,
    AppFailure? Function()? presenceFailure,
  }) => HomeLoaded(
    summary: summary ?? this.summary,
    featured: featured ?? this.featured,
    hosts: hosts ?? this.hosts,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    category: category,
    offline: offline,
    refreshing: refreshing ?? this.refreshing,
    loadingMore: loadingMore ?? this.loadingMore,
    presenceUncertain: presenceUncertain ?? this.presenceUncertain,
    newlyOnline: newlyOnline ?? this.newlyOnline,
    filters: filters,
    failure: failure == null ? this.failure : failure(),
    presenceFailure: presenceFailure == null ? this.presenceFailure : presenceFailure(),
  );
}

/// 13 Home Feed: `GET /home` plus `GET /hosts` (cursor pagination), pull to refresh, the saved
/// feed offline, and presence updates.
class HomeController extends Notifier<HomeState> {
  Timer? _presenceTimer;
  int _generation = 0;
  int? _pollingGeneration;
  Future<void>? _loading;
  String? _loadKey;
  bool _watchNewOnline = false;
  DateTime? _arrivalBaseline;
  final _initialOnlineTimes = <String, DateTime?>{};
  FeedHost? _arrivalFloor;

  static const presenceInterval = Duration(seconds: 15);

  @override
  HomeState build() {
    ref.listen(feedFiltersProvider, (_, _) => unawaited(refresh()));
    // The server names languages, states and banners in the app language: reload on a switch.
    ref.listen(localeControllerProvider, (_, _) => unawaited(refresh()));
    ref.onDispose(() => _presenceTimer?.cancel());
    // After build: the load sets the state.
    unawaited(Future.microtask(refresh));
    return const HomeLoading();
  }

  FeedRepository get _repo => ref.read(feedRepositoryProvider);

  FeedCategory get _category => switch (state) {
    HomeLoaded(:final category) => category,
    _ => FeedCategory.popular,
  };

  Future<void> _load(FeedCategory category) async {
    final gen = ++_generation;
    final filters = ref.read(feedFiltersProvider);
    try {
      final results = await Future.wait<Object>([_repo.home(), _repo.hosts(category: category, filters: filters)]);
      if (!ref.mounted || gen != _generation) return;
      final page = results[1] as HostsPage;
      _arrivalBaseline = page.observedAt;
      _initialOnlineTimes
        ..clear()
        ..addEntries([...page.featured, ...page.items].map((h) => MapEntry(h.id, h.wentOnlineAt)));
      _arrivalFloor = null;
      state = HomeLoaded(
        summary: results[0] as HomeSummary,
        featured: page.featured,
        hosts: page.items,
        nextCursor: page.nextCursor,
        category: category,
        offline: false,
        filters: filters,
      );
    } on AppFailure catch (e) {
      if (!ref.mounted || gen != _generation) return;
      final current = state;
      if (e is CancelledFailure) {
        if (current is HomeLoaded) state = current.copyWith(refreshing: false);
        if (current is HomeFailed) state = HomeFailed(failure: current.failure);
        return;
      }
      // Preserve the current selection and page through transient refresh failures.
      final transient = e is NetworkFailure || (e is ApiFailure && (e.status == 429 || (e.status ?? 0) >= 500));
      if (current is HomeLoaded && transient) {
        state = current.copyWith(refreshing: false, presenceUncertain: true, failure: () => e);
        return;
      }
      // The saved page contains the unfiltered Popular feed only.
      if (e is NetworkFailure && category == FeedCategory.popular && filters.activeCount == 0) {
        final saved = await _repo.cached();
        if (!ref.mounted || gen != _generation) return;
        if (saved != null) {
          state = HomeLoaded(
            summary: saved.summary,
            featured: [for (final host in saved.page.featured) host.withPresence(HostPresence.offline)],
            hosts: [for (final host in saved.page.items) host.withPresence(HostPresence.offline)],
            nextCursor: null,
            category: FeedCategory.popular,
            offline: true,
            failure: e,
          );
          return;
        }
      }
      state = HomeFailed(failure: e);
    }
  }

  /// Pull to refresh (and after the filters changed).
  Future<void> refresh() {
    final filters = ref.read(feedFiltersProvider);
    final category = _category;
    final languages = filters.languages.toList()..sort();
    final key = '${category.wire}|${filters.mode}|${languages.join(',')}|${ref.read(localeControllerProvider)}';
    if (_loading != null && key == _loadKey) return _loading!;
    _loadKey = key;
    final s = state;
    if (s is HomeLoaded) {
      // Old cards and cursors belong to the previous filter selection.
      state = s.filters.matches(filters) ? s.copyWith(refreshing: true) : const HomeLoading();
    } else if (s is HomeFailed) {
      state = HomeFailed(refreshing: true, failure: s.failure);
    }
    final pending = _load(category);
    _loading = pending;
    return pending.whenComplete(() {
      if (identical(_loading, pending)) {
        _loading = null;
        _loadKey = null;
      }
    });
  }

  /// Next page, when the list nears its end.
  Future<void> loadMore() async {
    final s = state;
    if (s is! HomeLoaded || s.loadingMore || s.refreshing || s.offline || s.nextCursor == null) return;
    final gen = _generation;
    state = s.copyWith(loadingMore: true);
    try {
      final page = await _repo.hosts(
        category: s.category,
        filters: ref.read(feedFiltersProvider),
        cursor: s.nextCursor,
      );
      final now = state;
      if (!ref.mounted || gen != _generation || now is! HomeLoaded) return;
      state = now.copyWith(hosts: [...now.hosts, ...page.items], nextCursor: () => page.nextCursor, loadingMore: false);
    } on AppFailure catch (error) {
      final now = state;
      if (ref.mounted && gen == _generation && now is HomeLoaded) {
        if (error is ApiFailure && error.code == 'HOST_CURSOR_INVALID') {
          await refresh();
        } else {
          state = now.copyWith(loadingMore: false, failure: error is CancelledFailure ? null : () => error);
        }
      }
    }
  }

  /// Applies presence changes (the cards cross-fade their badge).
  void applyPresence(Map<String, HostPresenceUpdate> changes) {
    final s = state;
    if (s is! HomeLoaded || changes.isEmpty) return;
    List<FeedHost> map(List<FeedHost> list) => [
      for (final h in list)
        if (changes[h.id] case final update?) h.withPresence(update.presence, wentOnlineAt: update.wentOnlineAt) else h,
    ];
    state = s.copyWith(featured: map(s.featured), hosts: map(s.hosts));
  }

  /// Polls `GET /hosts/presence` while 13 is open ([stopPresenceUpdates] when it closes).
  void startPresenceUpdates({bool Function()? isVisible}) {
    _presenceTimer?.cancel();
    _presenceTimer = Timer.periodic(presenceInterval, (_) {
      if (isVisible?.call() ?? true) unawaited(pollPresence());
    });
  }

  void stopPresenceUpdates() {
    _presenceTimer?.cancel();
    _presenceTimer = null;
  }

  /// Global discovery snapshots run only while the viewer is past the first three hosts.
  void watchNewOnline(bool watching) {
    if (_watchNewOnline == watching) return;
    _watchNewOnline = watching;
    if (watching) {
      if (state case final HomeLoaded current) state = current.copyWith(newlyOnline: const []);
      unawaited(pollPresence());
    }
  }

  static int _arrivalOrder(FeedHost a, FeedHost b) {
    final time = a.wentOnlineAt!.compareTo(b.wentOnlineAt!);
    return time != 0 ? time : a.id.compareTo(b.id);
  }

  void _applyArrivals(List<FeedHost> snapshot) {
    final current = state;
    final baseline = _arrivalBaseline;
    if (current is! HomeLoaded || baseline == null) return;
    final seen = <String>{};
    final fresh = [
      for (final host in snapshot)
        if (host.presence == HostPresence.online &&
            host.wentOnlineAt != null &&
            host.wentOnlineAt!.isAfter(baseline) &&
            _initialOnlineTimes[host.id] != host.wentOnlineAt &&
            (_arrivalFloor == null || _arrivalOrder(host, _arrivalFloor!) >= 0) &&
            seen.add(host.id))
          host,
    ]..sort((a, b) => _arrivalOrder(b, a));
    final recent = fresh.take(5).toList();
    // Once five newer arrivals displace an older one, it cannot reappear merely
    // because another host goes offline. A genuine new Online event can rejoin.
    if (recent.length == 5 && (_arrivalFloor == null || _arrivalOrder(recent.last, _arrivalFloor!) > 0)) {
      _arrivalFloor = recent.last;
    }
    state = current.copyWith(newlyOnline: recent);
  }

  Future<void> refreshBalance() async {
    final generation = _generation;
    try {
      final summary = await _repo.home();
      final current = state;
      if (ref.mounted && generation == _generation && current is HomeLoaded) {
        state = current.copyWith(summary: summary);
      }
    } on AppFailure {
      /* Keep the last canonical balance until the next refresh. */
    }
  }

  Future<void> pollPresence() async {
    final s = state;
    if (s is! HomeLoaded || s.offline || s.refreshing || _pollingGeneration == _generation) return;
    final generation = _generation;
    final ids = {
      for (final h in [...s.featured, ...s.hosts]) h.id,
    }.toList();
    if (ids.isEmpty) return;
    _pollingGeneration = generation;
    try {
      for (var offset = 0; offset < ids.length; offset += 50) {
        final changes = await _repo.presence(ids.sublist(offset, (offset + 50).clamp(0, ids.length)));
        if (!ref.mounted || generation != _generation) return;
        applyPresence(changes);
      }
      final baseline = _arrivalBaseline;
      if (_watchNewOnline && baseline != null) {
        final arrivals = await _repo.recentOnline(
          since: baseline,
          category: s.category,
          filters: ref.read(feedFiltersProvider),
        );
        if (!ref.mounted || generation != _generation) return;
        if (_watchNewOnline) _applyArrivals(arrivals);
      }
      if (state case final HomeLoaded current when ref.mounted && generation == _generation) {
        state = current.copyWith(presenceUncertain: false, presenceFailure: () => null);
      }
    } on AppFailure catch (error) {
      if (error is CancelledFailure) return;
      // The next poll tries again.
      if (state case final HomeLoaded current when ref.mounted && generation == _generation) {
        state = current.copyWith(presenceUncertain: true, presenceFailure: () => error);
      }
    } finally {
      if (_pollingGeneration == generation) _pollingGeneration = null;
    }
  }
}

final homeControllerProvider = NotifierProvider.autoDispose<HomeController, HomeState>(HomeController.new);
