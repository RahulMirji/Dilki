import 'package:dilki_api/dilki_auth_client.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_reply.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The topic of a guideline card on 11A; picks the card's icon.
enum TutorialTopic {
  hostGuidelines('HOST_GUIDELINES'),
  payout('PAYOUT'),
  conduct('CONDUCT'),
  callHandling('CALL_HANDLING');

  const TutorialTopic(this.wire);
  final String wire;

  static TutorialTopic fromWire(String v) =>
      values.firstWhere((t) => t.wire == v, orElse: () => throw ContractFailure('unknown tutorial topic "$v"'));
}

/// One guideline card: title and text come from the client's content (CMS).
class TutorialSection {
  const TutorialSection({required this.id, required this.topic, required this.title, required this.body});

  factory TutorialSection.fromJson(Json j) {
    final id = j.str('id');
    final title = j.str('title');
    final body = j.str('body');
    if (id.isEmpty || title.isEmpty) throw const ContractFailure('tutorial section without id or title');
    return TutorialSection(id: id, topic: TutorialTopic.fromWire(j.str('topic')), title: title, body: body);
  }

  final String id;
  final TutorialTopic topic;
  final String title;
  final String body;
}

/// The optional tutorial video: shown only when the client supplies one.
class TutorialVideoSource {
  const TutorialVideoSource({required this.url, required this.unlockAt});

  factory TutorialVideoSource.fromJson(Json j) {
    final url = Uri.tryParse(j.str('url'));
    if (url == null || !url.hasScheme) throw const ContractFailure('"video.url" must be an absolute URL');
    final unlockAt = j.raw['unlock_at'];
    if (unlockAt is! num || unlockAt <= 0 || unlockAt > 1) {
      throw const ContractFailure('"video.unlock_at" must be a number in (0, 1]');
    }
    return TutorialVideoSource(url: url, unlockAt: unlockAt.toDouble());
  }

  final Uri url;

  /// Watched fraction that unlocks the terms checkbox (0.9 in the PRD).
  final double unlockAt;
}

/// `GET /host/tutorial` (draft contract, `tool/mock_api/modules/host_terms.md`).
class HostTutorial {
  const HostTutorial({
    required this.sections,
    required this.termsType,
    required this.termsVersion,
    required this.termsUpdated,
    required this.video,
  });

  factory HostTutorial.fromJson(Json j) {
    final raw = j.raw['sections'];
    if (raw is! List || raw.isEmpty) throw const ContractFailure('"sections" must be a non-empty list');
    final terms = j.obj('terms');
    final version = terms.str('version');
    final type = terms.str('type');
    if (version.isEmpty || type.isEmpty) throw const ContractFailure('"terms" needs a type and a version');
    final video = j.objOrNull('video');
    return HostTutorial(
      sections: List.unmodifiable([for (final s in raw) TutorialSection.fromJson(Json.of(s, 'section'))]),
      termsType: type,
      termsVersion: version,
      termsUpdated: terms.boolean('updated'),
      video: video == null ? null : TutorialVideoSource.fromJson(video),
    );
  }

  final List<TutorialSection> sections;

  /// The legal document type 68 opens for the "Host Terms & Conditions" link.
  final String termsType;

  /// Sent back with `POST /host/terms/accept`.
  final String termsVersion;

  /// True when the host accepted an older version (11A Terms-Updated).
  final bool termsUpdated;
  final TutorialVideoSource? video;
}

abstract interface class HostTermsRepository {
  /// Throws only [AppFailure]s.
  Future<HostTutorial> tutorial();

  /// Records the acceptance of [version]. Throws only [AppFailure]s.
  Future<void> accept(String version);
}

class HostTermsRemote implements HostTermsRepository {
  HostTermsRemote(Dio dio, {this.sessions}) : _client = DilkiAuthClient(dio);
  final DilkiAuthClient _client;
  final SessionReply? sessions;

  @override
  Future<HostTutorial> tutorial() async {
    try {
      return HostTutorial.fromJson(Json.of(await _client.hostGetTutorial()));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<void> accept(String version) async {
    try {
      final scope = sessions?.capture();
      final body = await _client.hostAcceptTerms({'version': version});
      sessions?.apply(body, scope);
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final hostTermsRepositoryProvider = Provider<HostTermsRepository>(
  (ref) => HostTermsRemote(ref.watch(dioProvider), sessions: ref.watch(sessionReplyProvider)),
);
