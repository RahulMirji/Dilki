import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/features/settings/help/data/help_repository.dart';

sealed class HelpBody {
  const HelpBody();
}

class HelpLoading extends HelpBody {
  const HelpLoading();
}

class HelpFailed extends HelpBody {
  const HelpFailed(this.failure);

  final AppFailure failure;
}

class HelpLoaded extends HelpBody {
  const HelpLoaded(this.page, {this.cached = false});

  final HelpPage page;

  /// Shown from the saved copy because the network failed (65 Offline-Cached).
  final bool cached;
}

class HelpState {
  const HelpState({
    this.query = const HelpHome(),
    this.body = const HelpLoading(),
    this.openArticle,
    this.feedback = const {},
    this.categories = const [],
  });

  final HelpQuery query;
  final HelpBody body;
  final String? openArticle;

  /// The answer given per article id (sent or being sent).
  final Map<String, bool> feedback;

  /// The categories of the last loaded page, so a search can still go back to them.
  final List<HelpCategory> categories;

  HelpState copyWith({
    HelpQuery? query,
    HelpBody? body,
    String? Function()? openArticle,
    Map<String, bool>? feedback,
    List<HelpCategory>? categories,
  }) => HelpState(
    query: query ?? this.query,
    body: body ?? this.body,
    openArticle: openArticle == null ? this.openArticle : openArticle(),
    feedback: feedback ?? this.feedback,
    categories: categories ?? this.categories,
  );
}

/// 65's articles: the home, a category or a search, each read from `GET /help/articles`. A
/// failed home or category read falls back to the saved copy when there is one.
class HelpController extends Notifier<HelpState> {
  static const searchDelay = Duration(milliseconds: 350);

  Timer? _debounce;

  /// Bumped on every request; an answer for an older one is dropped.
  var _generation = 0;

  @override
  HelpState build() {
    ref.onDispose(() => _debounce?.cancel());
    unawaited(Future.microtask(() => _load(const HelpHome())));
    return const HelpState();
  }

  HelpRepository get _repo => ref.read(helpRepositoryProvider);

  Future<void> _load(HelpQuery query) async {
    _debounce?.cancel();
    final generation = ++_generation;
    state = state.copyWith(query: query, body: const HelpLoading(), openArticle: () => null);
    HelpBody body;
    try {
      body = HelpLoaded(await _repo.articles(query));
    } on Object catch (e) {
      final failure = AppFailure.from(e);
      final saved = failure is NetworkFailure ? await ref.read(helpCacheProvider).read(query.cacheKey) : null;
      body = saved == null ? HelpFailed(failure) : HelpLoaded(saved, cached: true);
    }
    if (!ref.mounted || generation != _generation) return;
    state = state.copyWith(
      body: body,
      categories: body is HelpLoaded && body.page.categories.isNotEmpty ? body.page.categories : null,
    );
  }

  Future<void> retry() => _load(state.query);

  Future<void> openCategory(HelpCategory category) => _load(HelpInCategory(category));

  Future<void> home() => _load(const HelpHome());

  /// The search field changed: an empty text goes back home, anything else searches after a pause.
  void search(String text) {
    _debounce?.cancel();
    final q = text.trim();
    if (q.isEmpty) {
      if (state.query is! HelpHome) unawaited(home());
      return;
    }
    if (state.query case HelpSearch(:final text) when text == q) return;
    _debounce = Timer(searchDelay, () => unawaited(_load(HelpSearch(q))));
  }

  void toggle(String articleId) {
    state = state.copyWith(openArticle: () => state.openArticle == articleId ? null : articleId);
  }

  /// Sends "Was this helpful?". Returns true when it was saved; the chip goes back otherwise.
  Future<bool> feedback(String articleId, {required bool helpful}) async {
    if (state.feedback.containsKey(articleId)) return false;
    state = state.copyWith(feedback: {...state.feedback, articleId: helpful});
    try {
      await _repo.feedback(articleId, helpful: helpful);
      return true;
    } on Object catch (_) {
      if (ref.mounted) state = state.copyWith(feedback: {...state.feedback}..remove(articleId));
      return false;
    }
  }
}

final helpControllerProvider = NotifierProvider.autoDispose<HelpController, HelpState>(HelpController.new);
