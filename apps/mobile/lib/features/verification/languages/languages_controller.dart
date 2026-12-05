import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 09A Host Languages.
sealed class LanguagesState {
  const LanguagesState();
}

final class LanguagesLoading extends LanguagesState {
  const LanguagesLoading();
}

final class LanguagesFailed extends LanguagesState {
  const LanguagesFailed({this.failure});
  final AppFailure? failure;
}

final class LanguagesLoaded extends LanguagesState {
  const LanguagesLoaded({
    required this.options,
    required this.max,
    required this.selected,
    required this.query,
    required this.visible,
    this.saving = false,
    this.saveFailed = false,
    this.failure,
  });

  final List<HostLanguage> options;
  final int max;

  /// Codes, in the order they were picked.
  final List<String> selected;
  final String query;

  /// [options] whose name starts with [query] (case-insensitive).
  final List<HostLanguage> visible;
  final bool saving;
  final bool saveFailed;
  final AppFailure? failure;

  bool get atLimit => selected.length >= max;
  bool get canSave => selected.isNotEmpty && !saving;

  LanguagesLoaded copyWith({
    List<String>? selected,
    String? query,
    bool? saving,
    bool? saveFailed,
    AppFailure? failure,
  }) {
    final q = query ?? this.query;
    return LanguagesLoaded(
      options: options,
      max: max,
      selected: selected ?? this.selected,
      query: q,
      visible: q == this.query ? visible : filter(options, q),
      saving: saving ?? this.saving,
      saveFailed: saveFailed ?? this.saveFailed,
      failure: saveFailed == false ? null : failure ?? this.failure,
    );
  }

  static List<HostLanguage> filter(List<HostLanguage> options, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return options;
    return List.unmodifiable(options.where((o) => o.name.toLowerCase().startsWith(q)));
  }
}

class LanguagesController extends Notifier<LanguagesState> {
  @override
  LanguagesState build() {
    unawaited(Future.microtask(load));
    return const LanguagesLoading();
  }

  Future<void> load() async {
    final previous = state;
    state = const LanguagesLoading();
    try {
      final data = await ref.read(verificationRepositoryProvider).languages();
      if (!ref.mounted) return;
      final known = {for (final o in data.options) o.code};
      state = LanguagesLoaded(
        options: data.options,
        max: data.max,
        selected: List.unmodifiable(data.selected.where(known.contains).take(data.max)),
        query: '',
        visible: data.options,
      );
    } on CancelledFailure {
      if (ref.mounted) state = previous;
    } on AppFailure catch (failure) {
      if (ref.mounted) state = LanguagesFailed(failure: failure);
    }
  }

  void search(String query) {
    if (state case final LanguagesLoaded s) state = s.copyWith(query: query);
  }

  void toggle(String code) {
    final s = state;
    if (s is! LanguagesLoaded || s.saving) return;
    if (s.selected.contains(code)) {
      state = s.copyWith(selected: List.unmodifiable(s.selected.where((c) => c != code)));
    } else if (!s.atLimit) {
      state = s.copyWith(selected: List.unmodifiable([...s.selected, code]));
    }
  }

  /// Saves the selection. True when saved.
  Future<bool> save() async {
    final s = state;
    if (s is! LanguagesLoaded || !s.canSave) return false;
    state = s.copyWith(saving: true, saveFailed: false);
    try {
      await ref.read(verificationRepositoryProvider).saveLanguages(s.selected);
      return true;
    } on CancelledFailure {
      if (ref.mounted) state = s;
      return false;
    } on AppFailure catch (failure) {
      if (ref.mounted) state = s.copyWith(saveFailed: true, failure: failure);
      return false;
    } finally {
      if (ref.mounted) {
        if (state case final LanguagesLoaded now when now.saving) state = now.copyWith(saving: false);
      }
    }
  }
}

final languagesControllerProvider = NotifierProvider.autoDispose<LanguagesController, LanguagesState>(
  LanguagesController.new,
);
