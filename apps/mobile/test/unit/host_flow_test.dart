import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_reply.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_terms_repository.dart';
import 'package:dilki_mobile/features/verification/data/verification_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _session({
  String role = 'USER',
  String step = 'HOST_VERIFICATION',
  String? stage,
  String intendedRole = 'HOST',
  bool legal = false,
  String status = 'ACTIVE',
}) => {
  'status': status,
  'role': role,
  'intended_role': intendedRole,
  'onboarding_step': step,
  'legal_acceptance_required': legal,
  'strike_pending': false,
  if (stage != null)
    'host_onboarding': {
      'stage': stage,
      'application_id': stage == 'METHOD' ? null : 'application-id',
      'verification_status': stage == 'METHOD'
          ? 'NONE'
          : stage == 'PENDING' || stage == 'LANGUAGES'
          ? 'PENDING'
          : 'APPROVED',
      'languages_confirmed': stage != 'LANGUAGES',
      'terms_accepted': stage == 'ACTIVE',
    },
};
SessionInfo _info(Map<String, Object?> body) => SessionInfo.fromJson(Json.of(body));

class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);
  final FutureOr<ResponseBody> Function(RequestOptions) answer;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    await requestStream?.drain<void>();
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);
Dio _dio(_Adapter adapter, {bool api = true}) => Dio(
  BaseOptions(
    baseUrl: api ? 'https://api.test/v1' : '',
    headers: api ? {'Authorization': 'Bearer api-only-token'} : {},
  ),
)..httpClientAdapter = adapter;

void main() {
  test('female Explore as User follows the existing normal-user screens and rejects host routes', () {
    for (final entry in {'PROFILE': '06', 'PERMISSIONS': '12', 'DONE': '13'}.entries) {
      final session = _info(_session(step: entry.key, intendedRole: 'USER'));
      expect(screenForSession(session), entry.value);
      expect(session.hostStage, isNull);
      expect(sessionRedirect(session, Uri.parse('/screen/07')), '/screen/${entry.value}');
      expect(sessionRedirect(session, Uri.parse('/screen/24')), '/screen/${entry.value}');
    }
  });

  test('host onboarding resumes each durable stage and approval cannot bypass terms', () {
    for (final entry in {
      'METHOD': '07',
      'LANGUAGES': '09A',
      'PENDING': '10',
      'APPROVED': '11',
      'REJECTED': '11',
      'TERMS': '11A',
      'ACTIVE': '24',
    }.entries) {
      final active = entry.key == 'ACTIVE' || entry.key == 'TERMS';
      final session = _info(
        _session(stage: entry.key, role: active ? 'HOST' : 'USER', step: active ? 'DONE' : 'HOST_VERIFICATION'),
      );
      expect(screenForSession(session), entry.value);
      expect(isApprovedHost(session), entry.key == 'ACTIVE');
      if (entry.key != 'ACTIVE') expect(sessionRedirect(session, Uri.parse('/screen/24')), '/screen/${entry.value}');
    }
    final approved = _info(_session(stage: 'APPROVED'));
    expect(sessionRedirect(approved, Uri.parse('/screen/11A')), isNull);
    expect(sessionRedirect(_info(_session(stage: 'PENDING')), Uri.parse('/screen/08')), '/screen/10');
    expect(sessionRedirect(_info(_session(stage: 'LANGUAGES')), Uri.parse('/screen/10')), '/screen/09A');
    expect(sessionRedirect(_info(_session(stage: 'PENDING')), Uri.parse('/screen/13')), '/screen/10');
    expect(sessionRedirect(_info(_session(stage: 'PENDING')), Uri.parse('/screen/68')), isNull);
    expect(sessionRedirect(_info(_session(stage: 'PENDING')), Uri.parse('/screen/64')), isNull);
    expect(screenForSession(_info(_session(stage: 'ACTIVE', legal: true))), '68');
    expect(screenForSession(_info(_session(stage: 'ACTIVE', status: 'UNDERAGE_BLOCKED'))), '06.1');
  });

  test('late host responses cannot restore a signed-out session or overwrite a newer session', () {
    SessionInfo? current = _info(_session(stage: 'METHOD'));
    final replies = SessionReply(() => current, (next) => current = next);
    final beforeSignOut = replies.capture();
    current = null;
    replies.apply({'session': _session(stage: 'ACTIVE', role: 'HOST', step: 'DONE')}, beforeSignOut);
    expect(current, isNull);
    current = _info(_session(stage: 'METHOD'));
    final beforeTransition = replies.capture();
    current = _info(_session(stage: 'PENDING'));
    replies.apply({'session': _session(stage: 'LANGUAGES')}, beforeTransition);
    expect(current!.hostStage, HostOnboardingStage.pending);
  });

  test(
    'verification uses the generated real endpoints, preserves upload identity on retry, and keeps API tokens out of storage',
    () async {
      SessionInfo? current = _info(_session(stage: 'METHOD'));
      final replies = SessionReply(() => current, (next) => current = next);
      var submits = 0;
      var completions = 0;
      final api = _Adapter((request) {
        switch (request.path) {
          case '/host/verification/status':
            return _json({'status': 'NONE', 'session': _session(stage: 'METHOD')});
          case '/verification/script-languages':
            return _json({
              'options': [
                {'code': 'en', 'name': 'English', 'native_name': 'English'},
              ],
              'default': 'en',
            });
          case '/verification/challenge':
            expect(request.queryParameters, {'language': 'en'});
            return _json({
              'challenge_id': 'challenge',
              'language': 'en',
              'sentences': ['One.', 'Two.', 'Three.'],
              'duration_seconds': 15,
              'attempts_left': 5,
            });
          case '/uploads/sign':
            expect((request.data as Map)['purpose'], 'HOST_VERIFICATION_VIDEO');
            expect((request.data as Map)['sha256'], matches(RegExp('^[a-f0-9]{64}\$')));
            return _json({
              'upload_id': 'asset',
              'url': 'https://storage.test/private-ticket',
              'method': 'PUT',
              'headers': {'Content-Type': 'video/mp4'},
              'expires_in': 300,
            }, 201);
          case '/uploads/asset/complete':
            if (++completions == 1) {
              return _json({
                'error': {'code': 'BAD_REQUEST'},
              }, 400);
            }
            return _json({'upload_id': 'asset', 'status': 'APPROVED', 'url': null, 'reason_code': null}, 202);
          case '/host/verification':
            expect(request.data, {'asset_id': 'asset', 'challenge_id': 'challenge', 'method': 'VIDEO'});
            submits++;
            if (submits == 1) {
              return _json({
                'error': {'code': 'SERVICE_UNAVAILABLE'},
              }, 503);
            }
            return _json({'id': 'application', 'status': 'PENDING', 'session': _session(stage: 'LANGUAGES')}, 201);
          case '/host/languages':
            if (request.method == 'GET') {
              return _json({
                'options': [
                  {'code': 'en', 'name': 'English'},
                ],
                'max_selected': 8,
                'selected': ['en'],
              });
            }
            expect(request.method, 'POST');
            expect(request.data, {
              'languages': ['en'],
            });
            return _json({'session': _session(stage: 'PENDING')});
        }
        fail('Unexpected request ${request.method} ${request.path}');
      });
      final storage = _Adapter((request) {
        expect(request.uri.host, 'storage.test');
        expect(request.headers.keys.map((key) => key.toLowerCase()), isNot(contains('authorization')));
        expect(request.method, 'PUT');
        return ResponseBody.fromString('', 204);
      });
      final repository = VerificationRemote(
        _dio(api),
        _dio(storage, api: false),
        sessions: replies,
        wait: (_) async {},
      );
      expect(await repository.applicationStatus(), ApplicationStatus.none);
      expect((await repository.scriptLanguages()).defaultCode, 'en');
      expect((await repository.challenge('en')).duration, const Duration(seconds: 15));
      final progress = <double>[];
      Future<void> submit() => repository.submitVideo(
        challengeId: 'challenge',
        bytes: Uint8List.fromList([1, 2, 3]),
        contentType: 'video/mp4',
        onProgress: progress.add,
      );
      await expectLater(submit(), throwsA(isA<ApiFailure>()));
      expect(progress.last, 1);
      progress.clear();
      await expectLater(submit(), throwsA(isA<ApiFailure>()));
      expect(progress, [1], reason: 'Already uploaded bytes must not appear as a fresh 0% upload.');
      progress.clear();
      await submit();
      expect(progress, [1]);
      expect(current!.hostStage, HostOnboardingStage.languages);
      expect(api.requests.where((r) => r.path == '/uploads/sign'), hasLength(1));
      expect(storage.requests, hasLength(1));
      expect((await repository.languages()).max, 8);
      await repository.saveLanguages(['en']);
      expect(current!.hostStage, HostOnboardingStage.pending);
    },
  );

  test('a storage 412 after a lost PUT response recovers through completion and validation', () async {
    final api = _Adapter(
      (request) => switch (request.path) {
        '/uploads/sign' => _json({
          'upload_id': 'asset',
          'url': 'https://storage.test/ticket',
          'method': 'PUT',
          'headers': <String, String>{},
          'expires_in': 300,
        }, 201),
        '/uploads/asset/complete' => _json({
          'upload_id': 'asset',
          'status': 'APPROVED',
          'url': null,
          'reason_code': null,
        }, 202),
        '/host/verification' => _json({'status': 'PENDING'}, 201),
        _ => throw StateError(request.path),
      },
    );
    final storage = _Adapter((_) => ResponseBody.fromString('PreconditionFailed', 412));
    final repository = VerificationRemote(_dio(api), _dio(storage, api: false), wait: (_) async {});
    await repository.submitVideo(
      challengeId: 'challenge',
      bytes: Uint8List.fromList([1, 2, 3]),
      contentType: 'video/mp4',
      onProgress: (_) {},
    );
    expect(api.requests.last.path, '/host/verification');
  });

  test('review status and terms acceptance apply the server session transition', () async {
    SessionInfo? current = _info(_session(stage: 'PENDING'));
    final replies = SessionReply(() => current, (next) => current = next);
    final api = _Adapter(
      (request) => switch (request.path) {
        '/host/verification/status' => _json({
          'status': 'APPROVED',
          'tutorial_done': false,
          'session': _session(stage: 'APPROVED'),
        }),
        '/host/terms/accept' => _json({'session': _session(stage: 'ACTIVE', role: 'HOST', step: 'DONE')}),
        _ => throw StateError(request.path),
      },
    );
    expect(await HostStatusRemote(_dio(api), sessions: replies).status(), isA<VerificationApproved>());
    expect(current!.hostStage, HostOnboardingStage.approved);
    await HostTermsRemote(_dio(api), sessions: replies).accept('host-2');
    expect(current!.role, UserRole.host);
    expect(screenForSession(current!), '24');
    expect(api.requests.last.data, {'version': 'host-2'});
  });

  test('an expired signed PUT ticket is replaced on the next upload attempt', () async {
    var signs = 0;
    final api = _Adapter((request) {
      if (request.path == '/uploads/sign') {
        signs++;
        return _json({
          'upload_id': 'asset-$signs',
          'url': 'https://storage.test/ticket-$signs',
          'method': 'PUT',
          'headers': <String, String>{},
          'expires_in': 300,
        }, 201);
      }
      if (request.path == '/uploads/asset-2/complete') {
        return _json({'upload_id': 'asset-2', 'status': 'APPROVED', 'url': null, 'reason_code': null}, 202);
      }
      if (request.path == '/host/verification') return _json({'status': 'PENDING'}, 201);
      throw StateError(request.path);
    });
    final storage = _Adapter(
      (request) => request.uri.path == '/ticket-1'
          ? ResponseBody.fromString('ExpiredTicket', 403)
          : ResponseBody.fromString('', 204),
    );
    final repository = VerificationRemote(_dio(api), _dio(storage, api: false), wait: (_) async {});
    Future<void> submit() => repository.submitVideo(
      challengeId: 'challenge',
      bytes: Uint8List.fromList([1, 2, 3]),
      contentType: 'video/mp4',
      onProgress: (_) {},
    );
    await expectLater(submit(), throwsA(isA<ApiFailure>()));
    await submit();
    expect(signs, 2);
    expect((api.requests.last.data as Map)['asset_id'], 'asset-2');
  });
}
