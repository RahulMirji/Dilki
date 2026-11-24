import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why a host application was turned down (`reason` of `GET /host/verification/status`).
enum RejectReason {
  poorLighting('POOR_LIGHTING'),
  scriptMismatch('SCRIPT_MISMATCH'),
  livenessFailed('LIVENESS_FAILED'),
  faceNotVisible('FACE_NOT_VISIBLE'),
  suspectedMinor('SUSPECTED_MINOR'),
  duplicateAccount('DUPLICATE_ACCOUNT');

  const RejectReason(this.wire);
  final String wire;

  static RejectReason fromWire(String v) =>
      values.firstWhere((r) => r.wire == v, orElse: () => throw ContractFailure('unknown reject reason "$v"'));
}

/// `GET /host/verification/status`.
sealed class VerificationStatus {
  const VerificationStatus();

  factory VerificationStatus.fromJson(Json j) => switch (j.str('status')) {
    'PENDING' => VerificationPending(takingLonger: j.boolean('taking_longer')),
    'APPROVED' => VerificationApproved(tutorialDone: j.boolean('tutorial_done')),
    'REJECTED' =>
      j.boolean('permanent')
          ? const VerificationRejectedPermanently()
          : VerificationRejected(RejectReason.fromWire(j.str('reason'))),
    final s => throw ContractFailure('unknown verification status "$s"'),
  };
}

class VerificationPending extends VerificationStatus {
  const VerificationPending({required this.takingLonger});

  /// Past the usual review time (10 Taking-Longer).
  final bool takingLonger;
}

class VerificationApproved extends VerificationStatus {
  const VerificationApproved({required this.tutorialDone});

  /// False the first time: Launch Host Dashboard opens 11A before 24.
  final bool tutorialDone;
}

class VerificationRejected extends VerificationStatus {
  const VerificationRejected(this.reason);

  final RejectReason reason;
}

class VerificationRejectedPermanently extends VerificationStatus {
  const VerificationRejectedPermanently();
}

abstract interface class HostStatusRepository {
  /// Throws only [AppFailure]s.
  Future<VerificationStatus> status();
}

class HostStatusRemote implements HostStatusRepository {
  HostStatusRemote(this._dio);

  final Dio _dio;

  @override
  Future<VerificationStatus> status() async {
    try {
      final res = await _dio.get<Object?>('/host/verification/status');
      return VerificationStatus.fromJson(Json.of(res.data));
    } on Object catch (e) {
      throw AppFailure.from(e);
    }
  }
}

final hostStatusRepositoryProvider = Provider<HostStatusRepository>((ref) => HostStatusRemote(ref.watch(dioProvider)));
