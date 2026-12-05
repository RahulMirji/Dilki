import 'dart:async';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/features/onboarding/profile/photo_picker.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:dilki_mobile/features/safety/report/data/report_attempt_store.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dilki_mobile/shared/widgets/media/crop_view.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Who the report is about. Exclusive cases.
sealed class ReportTargetBody {
  const ReportTargetBody();
}

class TargetLoading extends ReportTargetBody {
  const TargetLoading();
}

class TargetFailed extends ReportTargetBody {
  const TargetFailed([this.failure]);

  final AppFailure? failure;
}

class TargetLoaded extends ReportTargetBody {
  const TargetLoaded(this.target);

  final ReportTarget target;
}

/// The optional screenshot. Exclusive cases.
sealed class ReportShot {
  const ReportShot();
}

class ShotNone extends ReportShot {
  const ShotNone();
}

class ShotUploading extends ReportShot {
  const ShotUploading(this.bytes, this.fraction);

  final Uint8List bytes;

  /// Sent share of the bytes, 0 to 1.
  final double fraction;
}

class ShotReady extends ReportShot {
  const ShotReady(this.bytes, this.uploadId);

  final Uint8List bytes;
  final String uploadId;
}

class ShotFailed extends ReportShot {
  const ShotFailed({required this.rejected});

  /// Moderation refused the picture (another one may pass); otherwise the upload failed.
  final bool rejected;
}

enum ReportPhase { form, submitting, failed, done }

class ReportState {
  const ReportState({
    required this.target,
    this.reason,
    this.shot = const ShotNone(),
    this.phase = ReportPhase.form,
    this.caseId,
    this.comment = '',
    this.failure,
  });

  final ReportTargetBody target;
  final ReportReason? reason;
  final ReportShot shot;
  final ReportPhase phase;
  final AppFailure? failure;

  /// Set once [phase] is [ReportPhase.done].
  final String? caseId;
  final String comment;

  /// A failed screenshot holds Submit until it is removed or replaced (its message says so); an
  /// upload still running is waited for by [ReportController.submit].
  bool get canSubmit =>
      target is TargetLoaded &&
      reason != null &&
      shot is! ShotFailed &&
      (phase == ReportPhase.form || phase == ReportPhase.failed);

  ReportState copyWith({
    ReportTargetBody? target,
    ReportReason? reason,
    ReportShot? shot,
    ReportPhase? phase,
    String? caseId,
    String? comment,
    AppFailure? failure,
  }) => ReportState(
    target: target ?? this.target,
    reason: reason ?? this.reason,
    shot: shot ?? this.shot,
    phase: phase ?? this.phase,
    caseId: caseId ?? this.caseId,
    comment: comment ?? this.comment,
    failure: phase == ReportPhase.form || phase == ReportPhase.submitting || phase == ReportPhase.done
        ? null
        : failure ?? this.failure,
  );
}

/// Turns a picked screenshot into the bytes that are uploaded as `image/jpeg`: the picker hands
/// PNG back as PNG (every iOS screenshot), which a server that checks magic bytes refuses
/// (`architecture.md` §9.2, §14). Tests replace it.
final reportEvidenceEncoderProvider = Provider<Future<Uint8List> Function(Uint8List bytes)>(
  (ref) =>
      (bytes) => reencodeJpeg(
        bytes,
        maxDimension: ReportController.screenshotMaxDimension,
        maxBytes: ReportController.evidenceMaxBytes,
      ),
);

/// 39 Report Sheet: loads the person of `GET /reports/target`, uploads the optional screenshot
/// (purpose `REPORT_EVIDENCE`, as a JPEG) and files `POST /reports`, which also blocks the person.
class ReportController extends Notifier<ReportState> {
  ReportController(this.subject);

  final ReportSubject subject;

  /// The longest side of the screenshot sent; enough to read a chat or a call frame.
  static const screenshotMaxDimension = 2048;

  /// `report_evidence` limit of `architecture.md` §11.2.
  static const evidenceMaxBytes = 5 * 1024 * 1024;

  /// The server does not accept report evidence yet (issue #30 ships text reports only), so the
  /// sheet shows the screenshot tile disabled and [pickScreenshot] does nothing. Flip this when
  /// `REPORT_EVIDENCE` uploads and `evidence_asset_ids` are served.
  static const evidenceAvailable = false;

  /// Bumped when a screenshot is picked or removed; progress of an older upload is dropped.
  int _shotGeneration = 0;
  Future<void>? _upload;

  /// One key per draft: a retry of the same draft cannot file the report twice.
  String? _idempotencyKey;
  ReportDraft? _keyedDraft;
  int _generation = 0;
  bool _restored = false;

  ReportRepository get _repo => ref.read(reportRepositoryProvider);

  @override
  ReportState build() {
    ref.watch(sessionProvider);
    _generation++;
    _restored = false;
    _keyedDraft = null;
    _idempotencyKey = null;
    unawaited(Future.microtask(loadTarget));
    return const ReportState(target: TargetLoading());
  }

  Future<void> loadTarget() async {
    final generation = _generation;
    state = state.copyWith(target: const TargetLoading());
    ReportTargetBody next;
    try {
      if (!_restored) {
        final attempt = await ref.read(reportAttemptStoreProvider).read(subject);
        if (!ref.mounted || generation != _generation) return;
        _restored = true;
        if (attempt != null) {
          _keyedDraft = attempt.draft;
          _idempotencyKey = attempt.key;
          state = state.copyWith(
            reason: attempt.draft.reason,
            comment: attempt.draft.comment,
            phase: attempt.caseId == null ? ReportPhase.failed : ReportPhase.done,
            caseId: attempt.caseId,
          );
        }
      }
      next = TargetLoaded(await _repo.target(subject));
    } on AppFailure catch (failure) {
      next = TargetFailed(failure);
    }
    if (ref.mounted && generation == _generation) state = state.copyWith(target: next);
  }

  void setReason(ReportReason reason) {
    if (state.phase == ReportPhase.submitting || state.phase == ReportPhase.done) return;
    state = state.copyWith(reason: reason);
  }

  /// Picks a screenshot from the gallery and uploads it at once.
  Future<void> pickScreenshot() async {
    if (!evidenceAvailable) return;
    if (state.phase == ReportPhase.submitting || state.phase == ReportPhase.done) return;
    if (state.shot is ShotUploading) return;
    Uint8List? bytes;
    try {
      bytes = await ref.read(photoPickerProvider).pick(PhotoSource.gallery, maxDimension: screenshotMaxDimension);
    } on PlatformException {
      if (ref.mounted) state = state.copyWith(shot: const ShotFailed(rejected: false));
      return;
    }
    if (bytes == null || bytes.isEmpty || !ref.mounted) return;
    final generation = ++_shotGeneration;
    final picked = bytes;
    state = state.copyWith(shot: ShotUploading(picked, 0));
    _upload = _send(picked, generation);
    await _upload;
  }

  Future<void> _send(Uint8List bytes, int generation) async {
    bool current() => ref.mounted && generation == _shotGeneration;
    final Uint8List jpeg;
    try {
      jpeg = await ref.read(reportEvidenceEncoderProvider)(bytes);
    } on Object {
      // Not a picture, or too large even as a small JPEG: another one is needed.
      if (current()) state = state.copyWith(shot: const ShotFailed(rejected: true));
      return;
    }
    if (!current()) return;
    ReportShot next;
    try {
      final status = await ref
          .read(uploaderProvider)
          .upload(
            purpose: UploadPurpose.reportEvidence,
            bytes: jpeg,
            contentType: UploadMediaType.jpeg,
            onProgress: (f) {
              if (current() && state.shot is ShotUploading) state = state.copyWith(shot: ShotUploading(bytes, f));
            },
          );
      next = status.state == UploadState.ready ? ShotReady(bytes, status.uploadId) : const ShotFailed(rejected: true);
    } on AppFailure {
      next = const ShotFailed(rejected: false);
    }
    if (current()) state = state.copyWith(shot: next);
  }

  void removeScreenshot() {
    if (state.phase == ReportPhase.submitting || state.phase == ReportPhase.done) return;
    _shotGeneration++;
    _upload = null;
    state = state.copyWith(shot: const ShotNone());
  }

  /// Files the report. Waits for a screenshot still uploading; a failed one stops the submit so
  /// the person can remove it or pick another.
  Future<void> submit(String comment) async {
    final generation = _generation;
    final store = ref.read(reportAttemptStoreProvider);
    final s = state;
    final target = s.target;
    final reason = s.reason;
    if (!s.canSubmit || target is! TargetLoaded || reason == null) return;
    state = s.copyWith(phase: ReportPhase.submitting);
    final pending = _upload;
    if (state.shot is ShotUploading && pending != null) await pending;
    if (!ref.mounted) return;
    final shot = state.shot;
    if (shot is ShotFailed || shot is ShotUploading) {
      state = state.copyWith(phase: ReportPhase.form);
      return;
    }
    final text = comment.trim();
    final draft = ReportDraft(
      targetId: target.target.id,
      reason: reason,
      evidenceUploadIds: [if (shot is ShotReady) shot.uploadId],
      comment: text.isEmpty ? null : text,
      subject: subject,
    );
    if (draft != _keyedDraft) {
      _keyedDraft = draft;
      _idempotencyKey = const Uuid().v4();
    }
    final key = _idempotencyKey!;
    try {
      // Persist before the network request: a lost response or killed process reuses this key.
      await store.save(subject, ReportAttempt(draft, key));
      if (!ref.mounted || generation != _generation) return;
      final caseId = await _repo.submit(draft, idempotencyKey: key);
      try {
        await store.save(subject, ReportAttempt(draft, key, caseId: caseId));
      } on AppFailure {
        // The persisted pending attempt still recovers the same server case on retry.
      }
      if (!ref.mounted || generation != _generation) return;
      ref.read(blocksRevisionProvider.notifier).bump();
      state = state.copyWith(phase: ReportPhase.done, caseId: caseId);
    } on AppFailure catch (failure) {
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(
          phase: failure is CancelledFailure ? ReportPhase.form : ReportPhase.failed,
          failure: failure,
        );
      }
    }
  }

  Future<void> acknowledge() async {
    if (state.phase != ReportPhase.done) return;
    try {
      await ref.read(reportAttemptStoreProvider).clear(subject);
    } on AppFailure {
      // Retaining the completed case is safe; it cannot become a second submission.
    }
  }
}

final reportControllerProvider = NotifierProvider.autoDispose.family<ReportController, ReportState, ReportSubject>(
  ReportController.new,
);
