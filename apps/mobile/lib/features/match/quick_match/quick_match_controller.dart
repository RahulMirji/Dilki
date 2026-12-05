import 'dart:async';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class QuickMatchState {
  const QuickMatchState({
    this.selected = MatchMode.voice,
    this.matchLanguages = true,
    this.languages = const [],
    this.loading = true,
    this.failure,
    this.voiceRate,
    this.videoRate,
  });
  final MatchMode selected;
  final bool matchLanguages;
  final List<String> languages;
  final bool loading;
  final AppFailure? failure;
  final int? voiceRate, videoRate;
  bool get canStart => !loading && failure == null;
}

class QuickMatchController extends Notifier<QuickMatchState> {
  @override
  QuickMatchState build() {
    unawaited(Future.microtask(load));
    return const QuickMatchState();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    state = QuickMatchState(selected: state.selected, matchLanguages: state.matchLanguages, languages: state.languages);
    try {
      if (!ref.read(appEnvironmentProvider).voiceCalls) {
        throw const ApiFailure(status: 403, code: 'CALL_FEATURE_UNAVAILABLE');
      }
      final defaults = await ref.read(matchRepositoryProvider).preferences();
      if (!ref.mounted) return;
      if (!defaults.enabled) throw const ApiFailure(status: 403, code: 'CALL_FEATURE_UNAVAILABLE');
      if (defaults.inCall) throw const ApiFailure(status: 409, code: 'CALL_ALREADY_IN_CALL');
      final filters = ref.read(feedFiltersProvider).languages;
      state = QuickMatchState(
        selected: state.selected,
        matchLanguages: state.matchLanguages,
        languages: List.unmodifiable(filters.isEmpty ? defaults.languages : filters),
        loading: false,
        voiceRate: defaults.voiceRate,
        videoRate: defaults.videoRate,
      );
    } on AppFailure catch (error) {
      if (ref.mounted) {
        state = QuickMatchState(
          selected: state.selected,
          matchLanguages: state.matchLanguages,
          languages: state.languages,
          loading: false,
          failure: error,
        );
      }
    }
  }

  void select(MatchMode mode) => state = QuickMatchState(
    voiceRate: state.voiceRate,
    videoRate: state.videoRate,
    selected: mode,
    matchLanguages: state.matchLanguages,
    languages: state.languages,
    loading: state.loading,
    failure: state.failure,
  );
  void setMatchLanguages(bool on) => state = QuickMatchState(
    voiceRate: state.voiceRate,
    videoRate: state.videoRate,
    selected: state.selected,
    matchLanguages: on,
    languages: state.languages,
    loading: state.loading,
    failure: state.failure,
  );
}

final quickMatchControllerProvider = NotifierProvider.autoDispose<QuickMatchController, QuickMatchState>(
  QuickMatchController.new,
);
