import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The icons a help category may name (`categories[].icon`); [help] for any other value.
enum HelpIcon { user, phone, wallet, badgeCheck, shieldCheck, messageCircle, help }

HelpIcon _icon(String value) => switch (value) {
  'user' => HelpIcon.user,
  'phone' => HelpIcon.phone,
  'wallet' => HelpIcon.wallet,
  'badge-check' => HelpIcon.badgeCheck,
  'shield-check' => HelpIcon.shieldCheck,
  'message-circle' => HelpIcon.messageCircle,
  _ => HelpIcon.help,
};

class HelpCategory {
  const HelpCategory({required this.id, required this.title, required this.icon});

  final String id;
  final String title;
  final HelpIcon icon;
}

class HelpArticle {
  const HelpArticle({required this.id, required this.categoryId, required this.question, required this.answer});

  final String id;
  final String categoryId;
  final String question;
  final String answer;
}

/// `GET /v1/help/articles` (draft contract: `tool/mock_api/modules/notif_help.md`).
class HelpPage {
  const HelpPage({required this.categories, required this.articles});

  factory HelpPage.fromJson(Json j) {
    final rawCategories = j.raw['categories'];
    final rawArticles = j.raw['articles'];
    if (rawCategories is! List) throw const ContractFailure('"categories" must be a list');
    if (rawArticles is! List) throw const ContractFailure('"articles" must be a list');
    String nonEmpty(Json o, String key, String where) {
      final v = o.str(key);
      if (v.trim().isEmpty) throw ContractFailure('"$where.$key" is empty');
      return v;
    }

    return HelpPage(
      categories: [
        for (final (i, c) in rawCategories.indexed)
          () {
            final cj = Json.of(c, '"categories[$i]"');
            return HelpCategory(
              id: nonEmpty(cj, 'id', 'categories[$i]'),
              title: nonEmpty(cj, 'title', 'categories[$i]'),
              icon: _icon(cj.str('icon')),
            );
          }(),
      ],
      articles: [
        for (final (i, a) in rawArticles.indexed)
          () {
            final aj = Json.of(a, '"articles[$i]"');
            return HelpArticle(
              id: nonEmpty(aj, 'id', 'articles[$i]'),
              categoryId: aj.str('category'),
              question: nonEmpty(aj, 'question', 'articles[$i]'),
              answer: nonEmpty(aj, 'answer', 'articles[$i]'),
            );
          }(),
      ],
    );
  }

  final List<HelpCategory> categories;
  final List<HelpArticle> articles;
}

/// What a request asks for: the home (top questions), one category, or a search.
sealed class HelpQuery {
  const HelpQuery();

  Map<String, String> get params;

  /// The key of the saved copy for 65 Offline-Cached.
  String get cacheKey;
}

class HelpHome extends HelpQuery {
  const HelpHome();

  @override
  Map<String, String> get params => const {};

  @override
  String get cacheKey => 'home';

  @override
  bool operator ==(Object other) => other is HelpHome;

  @override
  int get hashCode => 0;
}

class HelpInCategory extends HelpQuery {
  const HelpInCategory(this.category);

  final HelpCategory category;

  @override
  Map<String, String> get params => {'category': category.id};

  @override
  String get cacheKey => 'category.${category.id}';

  @override
  bool operator ==(Object other) => other is HelpInCategory && other.category.id == category.id;

  @override
  int get hashCode => category.id.hashCode;
}

class HelpSearch extends HelpQuery {
  const HelpSearch(this.text);

  final String text;

  @override
  Map<String, String> get params => {'q': text};

  /// Searches are not saved.
  @override
  String get cacheKey => '';

  @override
  bool operator ==(Object other) => other is HelpSearch && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

abstract interface class HelpRepository {
  Future<HelpPage> articles(HelpQuery query);

  /// "Was this helpful?" for one article.
  Future<void> feedback(String articleId, {required bool helpful});
}

class HelpRemote implements HelpRepository {
  HelpRemote(this._dio, this._cache);

  final Dio _dio;
  final HelpCache _cache;

  @override
  Future<HelpPage> articles(HelpQuery query) async {
    try {
      final res = await _dio.get<Object?>('/help/articles', queryParameters: query.params);
      final page = HelpPage.fromJson(Json.of(res.data));
      // Only a response that matched the contract is saved.
      if (query.cacheKey.isNotEmpty) await _cache.write(query.cacheKey, res.data);
      return page;
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<void> feedback(String articleId, {required bool helpful}) async {
    try {
      await _dio.post<Object?>('/help/articles/${Uri.encodeComponent(articleId)}/feedback', data: {'helpful': helpful});
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

/// The last home and category pages the API returned, per language, for 65 Offline-Cached.
/// Only real responses are saved; nothing is ever invented here.
class HelpCache {
  HelpCache(this._prefs, this._language);

  final Future<SharedPreferences> Function() _prefs;
  final String Function() _language;

  String _key(String key) => 'dilki.help.v20261208.${_language()}.$key';

  Future<HelpPage?> read(String key) async {
    if (key.isEmpty) return null;
    try {
      final saved = (await _prefs()).getString(_key(key));
      return saved == null ? null : HelpPage.fromJson(Json.of(jsonDecode(saved)));
    } on Object {
      return null; // A copy this build cannot read counts as no copy.
    }
  }

  Future<void> write(String key, Object? body) async {
    try {
      await (await _prefs()).setString(_key(key), jsonEncode(body));
    } on Object {
      // Saving is best effort: the screen still shows the fresh page.
    }
  }
}

final helpCacheProvider = Provider<HelpCache>(
  (ref) => HelpCache(SharedPreferences.getInstance, () => ref.read(localeControllerProvider).languageCode),
);

final helpRepositoryProvider = Provider<HelpRepository>(
  (ref) => HelpRemote(ref.watch(dioProvider), ref.watch(helpCacheProvider)),
);
