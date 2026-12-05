import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/legal/data/legal_api.dart';
import 'package:dilki_mobile/features/legal/data/legal_cache.dart';
import 'package:dilki_mobile/features/legal/data/legal_models.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which document 68 shows, and whether it is the blocking variant (new terms to accept).
class LegalArgs {
  const LegalArgs({required this.type, required this.blocking});

  /// From the route: `type` (the API name), else the frame `reason` (Default: terms,
  /// Privacy-Policy: privacy). Without either, a session that must accept new terms opens
  /// the blocking variant (`screenForSession` sends it to 68 with no parameters).
  factory LegalArgs.fromRoute(Map<String, String> params, SessionInfo? session) {
    final reason = params['reason'];
    return LegalArgs(
      type: params['type'] ?? (reason == 'Privacy-Policy' ? LegalTypes.privacy : LegalTypes.terms),
      blocking: params['type'] == null && reason == null && session?.legalAcceptanceRequired == true,
    );
  }

  final String type;
  final bool blocking;

  @override
  bool operator ==(Object other) => other is LegalArgs && other.type == type && other.blocking == blocking;

  @override
  int get hashCode => Object.hash(type, blocking);
}

sealed class LegalContent {
  const LegalContent();
}

class LegalLoading extends LegalContent {
  const LegalLoading();
}

/// The document; [saved] when it is the offline copy (the request failed for lack of network).
class LegalReady extends LegalContent {
  const LegalReady(this.document, {this.saved = false});

  final LegalDocument document;
  final bool saved;
}

/// Nothing to show: offline with no saved copy, or the server failed or broke the contract.
class LegalFailed extends LegalContent {
  const LegalFailed({required this.offline, this.failure});

  final AppFailure? failure;

  final bool offline;
}

enum LegalAcceptError { offline, failed }

class LegalState {
  const LegalState({
    required this.language,
    required this.content,
    this.large,
    this.agreed = false,
    this.accepting = false,
    this.acceptError,
    this.acceptFailure,
  });

  /// The document language (the language tabs), an app language code.
  final String language;
  final LegalContent content;

  /// The reader's text size choice; null follows the system text size.
  final bool? large;

  /// Blocking variant: the "I have read and agree" box.
  final bool agreed;
  final bool accepting;
  final LegalAcceptError? acceptError;
  final AppFailure? acceptFailure;

  LegalState copyWith({
    String? language,
    LegalContent? content,
    bool? large,
    bool? agreed,
    bool? accepting,
    LegalAcceptError? Function()? acceptError,
    AppFailure? acceptFailure,
  }) => LegalState(
    language: language ?? this.language,
    content: content ?? this.content,
    large: large ?? this.large,
    agreed: agreed ?? this.agreed,
    accepting: accepting ?? this.accepting,
    acceptError: acceptError != null ? acceptError() : this.acceptError,
    acceptFailure: acceptError != null && acceptError() == null ? null : acceptFailure ?? this.acceptFailure,
  );
}

/// 68 Legal Viewer: loads the document in the chosen language, falls back to the saved copy
/// when offline, and records the acceptance in the blocking variant.
class LegalController extends Notifier<LegalState> {
  LegalController(this.args);

  final LegalArgs args;

  /// Only the newest request may set the content (the language can change while one runs).
  int _request = 0;

  @override
  LegalState build() {
    final language = ref.read(localeControllerProvider).languageCode;
    unawaited(_load(language));
    return LegalState(language: language, content: const LegalLoading());
  }

  Future<void> _load(String language) async {
    final id = ++_request;
    final cache = ref.read(legalCacheProvider);
    LegalContent next;
    var loadedLanguage = language;
    try {
      final fetched = await ref.read(legalApiProvider).document(args.type, language);
      next = LegalReady(fetched.document);
      loadedLanguage = fetched.document.locale ?? language;
      unawaited(_save(cache, language, fetched.body));
    } on NetworkFailure catch (failure) {
      final saved = await cache.read(args.type, language);
      next = saved == null ? LegalFailed(offline: !failure.timedOut, failure: failure) : LegalReady(saved, saved: true);
      loadedLanguage = saved?.locale ?? language;
    } on AppFailure catch (failure) {
      next = LegalFailed(offline: false, failure: failure);
    }
    if (ref.mounted && id == _request) state = state.copyWith(content: next, language: loadedLanguage);
  }

  Future<void> _save(LegalCache cache, String language, Object? body) async {
    try {
      await cache.write(args.type, language, body);
    } on Object {
      // The offline copy is best effort: the document is on screen either way.
    }
  }

  void selectLanguage(String language) {
    if (state.accepting || language == state.language) return;
    state = state.copyWith(language: language, content: const LegalLoading(), agreed: false);
    unawaited(_load(language));
  }

  void retry() {
    if (state.accepting) return;
    state = state.copyWith(content: const LegalLoading(), agreed: false);
    unawaited(_load(state.language));
  }

  void setLarge(bool large) => state = state.copyWith(large: large);

  void setAgreed(bool agreed) {
    if (!state.accepting) state = state.copyWith(agreed: agreed);
  }

  void clearAcceptError() => state = state.copyWith(acceptError: () => null);

  bool get canAccept => args.blocking && state.content is LegalReady && state.agreed && !state.accepting;

  /// Records the acceptance of the version on screen; returns the next session, or null.
  Future<SessionInfo?> accept() async {
    final content = state.content;
    if (!canAccept || content is! LegalReady) return null;
    state = state.copyWith(accepting: true, acceptError: () => null);
    try {
      final session = await ref.read(legalApiProvider).accept(args.type, content.document.version);
      if (ref.mounted) state = state.copyWith(accepting: false);
      return session;
    } on ApiFailure catch (f) {
      if (!ref.mounted) return null;
      if (f.code == 'LEGAL_VERSION_MISMATCH') {
        // A newer version went live while this one was open: show it, to be read and agreed again.
        state = state.copyWith(accepting: false, agreed: false, content: const LegalLoading());
        unawaited(_load(state.language));
      } else if (f.status == 401 || f.code == 'ACCOUNT_RESTRICTED') {
        try {
          final session = await ref.read(authRepositoryProvider).getSession();
          if (ref.mounted) state = state.copyWith(accepting: false, agreed: false);
          return session;
        } on ApiFailure catch (refreshFailure) {
          if (ref.mounted && refreshFailure.status == 401) {
            await ref.read(sessionProvider.notifier).signOut();
          }
          if (ref.mounted) {
            state = state.copyWith(
              accepting: false,
              acceptError: () => LegalAcceptError.failed,
              acceptFailure: refreshFailure,
            );
          }
        } on AppFailure catch (failure) {
          if (ref.mounted) {
            state = state.copyWith(
              accepting: false,
              acceptError: () => failure is CancelledFailure ? null : LegalAcceptError.failed,
              acceptFailure: failure,
            );
          }
        }
      } else {
        state = state.copyWith(accepting: false, acceptError: () => LegalAcceptError.failed, acceptFailure: f);
      }
    } on NetworkFailure catch (failure) {
      if (ref.mounted) {
        state = state.copyWith(
          accepting: false,
          acceptError: () => failure.timedOut ? LegalAcceptError.failed : LegalAcceptError.offline,
          acceptFailure: failure,
        );
      }
    } on AppFailure catch (failure) {
      if (ref.mounted) {
        state = state.copyWith(
          accepting: false,
          acceptError: () => failure is CancelledFailure ? null : LegalAcceptError.failed,
          acceptFailure: failure,
        );
      }
    }
    return null;
  }
}

final legalControllerProvider = NotifierProvider.autoDispose.family<LegalController, LegalState, LegalArgs>(
  LegalController.new,
);

/// Share of the document that has been on screen (the 3 px line under the top bar). The
/// scroll extent includes the document and its inline acceptance controls.
double readingProgress(ScrollMetrics m) {
  if (m.maxScrollExtent <= 0) return 1;
  return ((m.pixels + m.viewportDimension) / (m.maxScrollExtent + m.viewportDimension)).clamp(0.0, 1.0);
}
