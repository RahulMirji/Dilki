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

  void apply(FeedFilters filters) => state = filters;
  void reset() => state = const FeedFilters();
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
  const HomeFailed({this.refreshing = false});
  final bool refreshing;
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

  bool get isEmpty => featured.isEmpty && hosts.isEmpty;

  /// The one list 13 shows: [featured] first, then [hosts], each host once.
  List<FeedHost> get listed {
    final seen = <String>{};
    return [
      for (final h in [...featured, ...hosts])
        if (seen.add(h.id)) h,
    ];
  }

  HomeLoaded copyWith({
    List<FeedHost>? featured,
    List<FeedHost>? hosts,
    String? Function()? nextCursor,
    bool? refreshing,
    bool? loadingMore,
    bool? presenceUncertain,
  }) => HomeLoaded(
    summary: summary,
    featured: featured ?? this.featured,
    hosts: hosts ?? this.hosts,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    category: category,
    offline: offline,
    refreshing: refreshing ?? this.refreshing,
    loadingMore: loadingMore ?? this.loadingMore,
    presenceUncertain: presenceUncertain ?? this.presenceUncertain,
  );
}

/// 13 Home Feed: `GET /home` plus `GET /hosts` (cursor pagination), pull to refresh, the saved
/// feed offline, and presence updates.
class HomeController extends Notifier<HomeState> {
  Timer? _presenceTimer;
  int _generation = 0;
  bool _polling = false;
  Future<void>? _loading;
  String? _loadKey;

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
      state = HomeLoaded(
        summary: results[0] as HomeSummary,
        featured: page.featured,
        hosts: page.items,
        nextCursor: page.nextCursor,
        category: category,
        offline: false,
      );
    } on AppFailure catch (e) {
      if (!ref.mounted || gen != _generation) return;
      final current = state;
      if (e is NetworkFailure) {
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
          );
          return;
        }
      }
      // A failed refresh keeps what is on screen.
      state = current is HomeLoaded ? current.copyWith(refreshing: false, presenceUncertain: true) : const HomeFailed();
    }
  }

  /// Pull to refresh (and after the filters changed).
  Future<void> refresh() {
    final filters = ref.read(feedFiltersProvider);
    final languages = filters.languages.toList()..sort();
    final key = '${_category.wire}|${filters.mode}|${languages.join(',')}|${ref.read(localeControllerProvider)}';
    if (_loading != null && key == _loadKey) return _loading!;
    _loadKey = key;
    final s = state;
    if (s is HomeLoaded) {
      state = s.copyWith(refreshing: true);
    } else if (s is HomeFailed) {
      state = const HomeFailed(refreshing: true);
    }
    final pending = _load(_category);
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
    } on AppFailure {
      final now = state;
      if (ref.mounted && gen == _generation && now is HomeLoaded) state = now.copyWith(loadingMore: false);
    }
  }

  /// Applies presence changes (the cards cross-fade their badge).
  void applyPresence(Map<String, HostPresence> changes) {
    final s = state;
    if (s is! HomeLoaded || changes.isEmpty) return;
    List<FeedHost> map(List<FeedHost> list) => [
      for (final h in list)
        if (changes[h.id] case final p? when p != h.presence) h.withPresence(p) else h,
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

  Future<void> pollPresence() async {
    final s = state;
    if (s is! HomeLoaded || s.offline || s.refreshing || _polling) return;
    final generation = _generation;
    final ids = {
      for (final h in [...s.featured, ...s.hosts]) h.id,
    }.toList();
    if (ids.isEmpty) return;
    _polling = true;
    try {
      for (var offset = 0; offset < ids.length; offset += 50) {
        final changes = await _repo.presence(ids.sublist(offset, (offset + 50).clamp(0, ids.length)));
        if (!ref.mounted || generation != _generation) return;
        applyPresence(changes);
      }
      if (state case final HomeLoaded current when ref.mounted && generation == _generation) {
        state = current.copyWith(presenceUncertain: false);
      }
    } on AppFailure {
      // The next poll tries again.
      if (state case final HomeLoaded current when ref.mounted && generation == _generation) {
        state = current.copyWith(presenceUncertain: true);
      }
    } finally {
      _polling = false;
    }
  }
}

final homeControllerProvider = NotifierProvider.autoDispose<HomeController, HomeState>(HomeController.new);
