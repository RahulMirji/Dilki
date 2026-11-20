import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 13.1 Quick Match Picker. [quote] is null while the prices load (Loading-Prices) or when
/// they failed ([failed]); the mode cards stay selectable meanwhile.
class QuickMatchState {
  const QuickMatchState({required this.selected, this.quote, this.matchLanguages, this.failed = false});

  final MatchMode? selected;
  final MatchQuote? quote;

  /// The switch; null until the quote brought the saved choice.
  final bool? matchLanguages;
  final bool failed;

  bool get loading => quote == null && !failed;

  /// The balance covers less than one minute in the selected mode (Balance-Too-Low).
  bool get balanceTooLow {
    final q = quote;
    final m = selected;
    return q != null && m != null && q.of(m).coversMinutes < 1;
  }

  bool get canStart => quote != null && selected != null && !balanceTooLow;

  QuickMatchState copyWith({MatchMode? selected, bool? matchLanguages}) => QuickMatchState(
    selected: selected ?? this.selected,
    quote: quote,
    matchLanguages: matchLanguages ?? this.matchLanguages,
    failed: failed,
  );
}

class QuickMatchController extends Notifier<QuickMatchState> {
  @override
  QuickMatchState build() {
    unawaited(Future.microtask(load));
    return const QuickMatchState(selected: null);
  }

  Future<void> load() async {
    final picked = state.selected;
    state = QuickMatchState(selected: picked);
    try {
      final q = await ref.read(matchRepositoryProvider).quote();
      if (!ref.mounted) return;
      // The last used mode is preselected unless the user already picked one.
      state = QuickMatchState(selected: state.selected ?? q.lastMode, quote: q, matchLanguages: q.matchLanguages);
    } on AppFailure {
      if (ref.mounted) state = QuickMatchState(selected: state.selected, failed: true);
    }
  }

  void select(MatchMode mode) => state = state.copyWith(selected: mode);

  void setMatchLanguages(bool on) {
    if (state.matchLanguages == null) return;
    state = state.copyWith(matchLanguages: on);
  }
}

final quickMatchControllerProvider = NotifierProvider.autoDispose<QuickMatchController, QuickMatchState>(
  QuickMatchController.new,
);
