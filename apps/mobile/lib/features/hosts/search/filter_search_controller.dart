import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The filter options of 14.
sealed class FiltersLoad {
  const FiltersLoad();
}

class FiltersLoading extends FiltersLoad {
  const FiltersLoading();
}

class FiltersFailed extends FiltersLoad {
  const FiltersFailed();
}

class FiltersReady extends FiltersLoad {
  const FiltersReady(this.filters);
  final HostFilters filters;
}

/// The search under the field; [SearchIdle] while the query is empty (the filters show).
sealed class SearchPhase {
  const SearchPhase();
}

class SearchIdle extends SearchPhase {
  const SearchIdle();
}

class SearchRunning extends SearchPhase {
  const SearchRunning();
}

class SearchResults extends SearchPhase {
  const SearchResults(this.hosts);

  /// Never empty (see [SearchNoResults]).
  final List<HostSummary> hosts;
}

class SearchNoResults extends SearchPhase {
  const SearchNoResults();
}

class SearchFailed extends SearchPhase {
  const SearchFailed();
}

class FilterSearchState {
  const FilterSearchState({
    required this.load,
    this.mode = CallModeFilter.all,
    this.languages = const {},
    this.ageGroups = const {},
    this.query = '',
    this.search = const SearchIdle(),
  });

  final FiltersLoad load;
  final CallModeFilter mode;
  final Set<String> languages;
  final Set<String> ageGroups;
  final String query;
  final SearchPhase search;

  /// Something differs from the defaults (Reset enabled).
  bool get changed => mode != CallModeFilter.all || languages.isNotEmpty || ageGroups.isNotEmpty;

  FilterSearchState copyWith({
    FiltersLoad? load,
    CallModeFilter? mode,
    Set<String>? languages,
    Set<String>? ageGroups,
    String? query,
    SearchPhase? search,
  }) => FilterSearchState(
    load: load ?? this.load,
    mode: mode ?? this.mode,
    languages: languages ?? this.languages,
    ageGroups: ageGroups ?? this.ageGroups,
    query: query ?? this.query,
    search: search ?? this.search,
  );
}

/// 14 Filter & Search.
class FilterSearchController extends Notifier<FilterSearchState> {
  static const debounce = Duration(milliseconds: 300);

  Timer? _debounce;
  int _request = 0;

  @override
  FilterSearchState build() {
    ref.onDispose(() => _debounce?.cancel());
    unawaited(Future.microtask(load));
    final filters = ref.read(feedFiltersProvider);
    return FilterSearchState(
      load: const FiltersLoading(),
      mode: CallModeFilter.values.firstWhere((mode) => mode.wire == filters.mode, orElse: () => CallModeFilter.all),
      languages: filters.languages.toSet(),
    );
  }

  HostsRepository get _repo => ref.read(hostsRepositoryProvider);

  Future<void> load() async {
    state = state.copyWith(load: const FiltersLoading());
    try {
      final filters = await _repo.filters();
      if (ref.mounted) state = state.copyWith(load: FiltersReady(filters));
    } on AppFailure {
      if (ref.mounted) state = state.copyWith(load: const FiltersFailed());
    }
  }

  void setMode(CallModeFilter mode) => state = state.copyWith(mode: mode);

  void toggleLanguage(String code) => state = state.copyWith(languages: _toggle(state.languages, code));

  void toggleAgeGroup(String code) => state = state.copyWith(ageGroups: _toggle(state.ageGroups, code));

  Set<String> _toggle(Set<String> set, String code) => set.contains(code) ? ({...set}..remove(code)) : {...set, code};

  void reset() => state = state.copyWith(mode: CallModeFilter.all, languages: const {}, ageGroups: const {});

  /// Submit the latest draft, including selections made before the next UI frame.
  void apply() => ref
      .read(feedFiltersProvider.notifier)
      .apply(
        FeedFilters(
          mode: state.mode == CallModeFilter.all ? null : state.mode.wire,
          languages: state.languages.toList(),
        ),
      );

  Future<void> clearRecent() async {
    final load = state.load;
    if (load is! FiltersReady) return;
    try {
      await _repo.clearRecentSearches();
      if (!ref.mounted) return;
      final f = load.filters;
      state = state.copyWith(
        load: FiltersReady(HostFilters(recentSearches: const [], languages: f.languages, ageGroups: f.ageGroups)),
      );
    } on AppFailure {
      // The chips stay; nothing else to show.
    }
  }

  /// The query changed: searches after [debounce].
  void setQuery(String query) {
    _debounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      _request++;
      state = state.copyWith(query: '', search: const SearchIdle());
      return;
    }
    state = state.copyWith(query: query, search: const SearchRunning());
    _debounce = Timer(debounce, () => unawaited(_search(q)));
  }

  /// Runs the search for the current query now (recent chip, retry).
  Future<void> searchNow(String query) async {
    _debounce?.cancel();
    state = state.copyWith(query: query, search: const SearchRunning());
    await _search(query.trim());
  }

  Future<void> _search(String q) async {
    final request = ++_request;
    try {
      final hosts = await _repo.search(q, state.mode);
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(search: hosts.isEmpty ? const SearchNoResults() : SearchResults(hosts));
    } on AppFailure {
      if (ref.mounted && request == _request) state = state.copyWith(search: const SearchFailed());
    }
  }
}

final filterSearchControllerProvider = NotifierProvider.autoDispose<FilterSearchController, FilterSearchState>(
  FilterSearchController.new,
);
