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

class FilterSearchState {
  const FilterSearchState({
    required this.load,
    this.mode = CallModeFilter.all,
    this.languages = const {},
    this.ageGroups = const {},
  });

  final FiltersLoad load;
  final CallModeFilter mode;
  final Set<String> languages;
  final Set<String> ageGroups;

  /// Something differs from the defaults (Reset enabled).
  bool get changed => mode != CallModeFilter.all || languages.isNotEmpty || ageGroups.isNotEmpty;

  FilterSearchState copyWith({
    FiltersLoad? load,
    CallModeFilter? mode,
    Set<String>? languages,
    Set<String>? ageGroups,
  }) => FilterSearchState(
    load: load ?? this.load,
    mode: mode ?? this.mode,
    languages: languages ?? this.languages,
    ageGroups: ageGroups ?? this.ageGroups,
  );
}

/// 14 Filters.
class FilterSearchController extends Notifier<FilterSearchState> {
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
}

final filterSearchControllerProvider = NotifierProvider.autoDispose<FilterSearchController, FilterSearchState>(
  FilterSearchController.new,
);
