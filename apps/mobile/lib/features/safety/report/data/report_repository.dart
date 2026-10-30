import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/network/json.dart';

// 39 Report Sheet (architecture.md section 7.3; draft contract in tool/mock_api/modules/reports.md).

/// Where the report was opened from; the server finds the person behind a call or chat.
enum ReportContextKind {
  profile('PROFILE'),
  call('CALL'),
  chat('CHAT');

  const ReportContextKind(this.wire);

  final String wire;
}

/// What 39 was opened for: a profile (`host` / `user`), a call or a conversation.
class ReportSubject {
  const ReportSubject(this.kind, this.id);

  final ReportContextKind kind;
  final String id;

  /// From the route parameters, or null. The most specific context wins: `call`, then `chat`,
  /// then the profile (`host` / `user`), so a report from 28 (`{host, chat}`) carries the chat
  /// the moderators need to read.
  static ReportSubject? fromParams(Map<String, String> params) {
    for (final (key, kind) in const [
      ('call', ReportContextKind.call),
      ('chat', ReportContextKind.chat),
      ('host', ReportContextKind.profile),
      ('user', ReportContextKind.profile),
    ]) {
      final id = params[key]?.trim();
      if (id != null && id.isNotEmpty) return ReportSubject(kind, id);
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is ReportSubject && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}

/// The person a report is about (`GET /reports/target`).
class ReportTarget {
  const ReportTarget({required this.id, required this.name});

  factory ReportTarget.fromJson(Object? body) {
    final t = Json.of(body).obj('target');
    final name = t.str('name');
    if (name.trim().isEmpty) throw const ContractFailure('"target.name" must not be empty');
    return ReportTarget(id: t.str('id'), name: name);
  }

  final String id;
  final String name;
}

/// The reasons of 39, in the order drawn. Labels live in the ARB files.
enum ReportReason {
  nudity('NUDITY'),
  harassment('HARASSMENT'),
  underage('UNDERAGE'),
  fraud('FRAUD'),
  impersonation('IMPERSONATION');

  const ReportReason(this.wire);

  final String wire;
}

class ReportDraft {
  const ReportDraft({
    required this.targetId,
    required this.reason,
    required this.evidenceUploadIds,
    required this.comment,
    required this.subject,
  });

  final String targetId;
  final ReportReason reason;
  final List<String> evidenceUploadIds;

  /// Null when left empty.
  final String? comment;
  final ReportSubject subject;

  Map<String, Object?> toJson() => {
    'target_id': targetId,
    'reason': reason.wire,
    'evidence_asset_ids': evidenceUploadIds,
    'comment': comment,
    'context': {'kind': subject.kind.wire, 'id': subject.id},
  };

  @override
  bool operator ==(Object other) =>
      other is ReportDraft &&
      other.targetId == targetId &&
      other.reason == reason &&
      other.comment == comment &&
      other.subject == subject &&
      other.evidenceUploadIds.join('\n') == evidenceUploadIds.join('\n');

  @override
  int get hashCode => Object.hash(targetId, reason, comment, subject, evidenceUploadIds.join('\n'));
}

/// Every method throws only [AppFailure]s.
abstract interface class ReportRepository {
  /// The longest comment the server keeps, in characters (graphemes).
  static const commentMax = 500;

  /// `GET /reports/target?context=&id=`: who the report would be about.
  Future<ReportTarget> target(ReportSubject subject);

  /// `POST /reports`: files the report and blocks the person. Answers with the case ID.
  Future<String> submit(ReportDraft draft, {required String idempotencyKey});
}

class ReportRemote implements ReportRepository {
  ReportRemote(this._dio);

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }

  @override
  Future<ReportTarget> target(ReportSubject subject) => _call(() async {
    final res = await _dio.get<Object?>(
      '/reports/target',
      queryParameters: {'context': subject.kind.wire, 'id': subject.id},
    );
    return ReportTarget.fromJson(res.data);
  });

  @override
  Future<String> submit(ReportDraft draft, {required String idempotencyKey}) => _call(() async {
    final res = await _dio.post<Object?>(
      '/reports',
      data: draft.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final caseId = Json.of(res.data).str('case_id');
    if (caseId.trim().isEmpty) throw const ContractFailure('"case_id" must not be empty');
    return caseId;
  });
}

final reportRepositoryProvider = Provider<ReportRepository>((ref) => ReportRemote(ref.watch(dioProvider)));
