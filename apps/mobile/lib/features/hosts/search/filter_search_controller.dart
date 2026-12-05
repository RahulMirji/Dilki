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
  const FiltersFailed({this.failure});
  final AppFailure? failure;
}

class FiltersReady extends FiltersLoad {
  const FiltersReady(this.filters);
  final HostFilters filters;
}

class FilterSearchState {
  const FilterSearchState({
    required this.load,
    this.mode = CallModeFilter.all,
    this.languages = const {},
    this.ageGroups = const {},
    this.failure,
    this.refreshing = false,
  });

  final FiltersLoad load;
  final CallModeFilter mode;
  final Set<String> languages;
  final Set<String> ageGroups;
  final AppFailure? failure;
  final bool refreshing;

  /// Something differs from the defaults (Reset enabled).
  bool get changed => mode != CallModeFilter.all || languages.isNotEmpty || ageGroups.isNotEmpty;

  FilterSearchState copyWith({
    FiltersLoad? load,
    CallModeFilter? mode,
    Set<String>? languages,
    Set<String>? ageGroups,
    AppFailure? Function()? failure,
    bool? refreshing,
  }) => FilterSearchState(
    load: load ?? this.load,
    mode: mode ?? this.mode,
    languages: languages ?? this.languages,
    ageGroups: ageGroups ?? this.ageGroups,
    failure: failure == null ? this.failure : failure(),
    refreshing: refreshing ?? this.refreshing,
  );
}

/// 14 Filters.
class FilterSearchController extends Notifier<FilterSearchState> {
  Future<void>? _loading;
  @override
  FilterSearchState build() {
    unawaited(Future.microtask(load));
    final filters = ref.read(feedFiltersProvider);
    return FilterSearchState(
      load: const FiltersLoading(),
      mode: CallModeFilter.values.firstWhere((mode) => mode.wire == filters.mode, orElse: () => CallModeFilter.all),
      languages: filters.languages.toSet(),
    );
  }

  HostsRepository get _repo => ref.read(hostsRepositoryProvider);

  Future<void> load() => _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    final previous = state.load;
    state = state.copyWith(refreshing: true);
    try {
      final filters = await _repo.filters();
      if (ref.mounted) state = state.copyWith(load: FiltersReady(filters), failure: () => null, refreshing: false);
    } on AppFailure catch (error) {
      if (!ref.mounted) return;
      if (error is CancelledFailure) {
        state = state.copyWith(refreshing: false);
        return;
      }
      final transient =
          error is NetworkFailure || (error is ApiFailure && (error.status == 429 || (error.status ?? 0) >= 500));
      state = state.copyWith(
        load: previous is FiltersReady && transient ? previous : FiltersFailed(failure: error),
        failure: () => error,
        refreshing: false,
      );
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
}

final filterSearchControllerProvider = NotifierProvider.autoDispose<FilterSearchController, FilterSearchState>(
  FilterSearchController.new,
);
