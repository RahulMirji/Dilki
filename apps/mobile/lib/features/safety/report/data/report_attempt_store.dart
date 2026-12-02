import 'dart:convert';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ReportAttempt {
  const ReportAttempt(this.draft, this.key, {this.caseId});
  final ReportDraft draft;
  final String key;
  final String? caseId;
}

/// One encrypted attempt per account and context. A completed attempt stays until acknowledged.
class ReportAttemptStore {
  ReportAttemptStore(this._store, this._owner);
  final SecureStore _store;
  final Future<String?> Function() _owner;

  String _key(String owner, ReportSubject subject) => '$owner.${subject.kind.wire}.${Uri.encodeComponent(subject.id)}';

  Future<ReportAttempt?> read(ReportSubject subject) async {
    final revision = _store.tokenRevision;
    final owner = await _owner();
    if (owner == null) return null;
    final raw = await _store.readReportAttempt(_key(owner, subject), expectedRevision: revision);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final body = json['draft'] as Map<String, dynamic>;
      final context = body['context'] as Map<String, dynamic>;
      if (context['kind'] != subject.kind.wire || context['id'] != subject.id) throw const FormatException();
      final reason = ReportReason.values.firstWhere((value) => value.wire == body['reason']);
      final key = json['key'] as String;
      if (!RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(key)) throw const FormatException();
      return ReportAttempt(
        ReportDraft(
          targetId: body['target_id'] as String,
          reason: reason,
          evidenceUploadIds: const [],
          comment: body['comment'] as String?,
          subject: subject,
        ),
        key,
        caseId: json['case_id'] as String?,
      );
    } on Object {
      // Never mint a new retry key for an unreadable, possibly committed attempt.
      throw const StorageFailure('unreadable report attempt');
    }
  }

  Future<void> save(ReportSubject subject, ReportAttempt attempt) async {
    final revision = _store.tokenRevision;
    final owner = await _owner();
    if (owner == null) return;
    await _store.writeReportAttempt(
      _key(owner, subject),
      jsonEncode({'draft': attempt.draft.toJson(), 'key': attempt.key, 'case_id': attempt.caseId}),
      expectedRevision: revision,
    );
  }

  Future<void> clear(ReportSubject subject) async {
    final revision = _store.tokenRevision;
    final owner = await _owner();
    if (owner != null) await _store.writeReportAttempt(_key(owner, subject), null, expectedRevision: revision);
  }
}

final reportAttemptStoreProvider = Provider<ReportAttemptStore>((ref) {
  final session = ref.watch(sessionProvider);
  return ReportAttemptStore(ref.watch(secureStoreProvider), () async {
    if (session == null) return null;
    if (!ref.mounted) throw const StorageFailure('report session changed');
    if (!identical(ref.read(sessionProvider), session)) throw const StorageFailure('report session changed');
    var shell = ref.read(shellControllerProvider);
    if (shell is! ShellLoaded) {
      await ref.read(shellControllerProvider.notifier).refresh();
      if (!ref.mounted) throw const StorageFailure('report session changed');
      shell = ref.read(shellControllerProvider);
    }
    if (!identical(ref.read(sessionProvider), session) || shell is! ShellLoaded) {
      throw const StorageFailure('report account unavailable');
    }
    return shell.summary.publicId;
  });
});
