import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_models.dart';
import 'package:dilki_mobile/shared/data/uploads_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _OptionsAdapter implements HttpClientAdapter {
  _OptionsAdapter(this.body, {this.status = 200});
  Object? body;
  final int status;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (body is Uint8List) {
      return ResponseBody.fromBytes(
        body as Uint8List,
        status,
        headers: {
          Headers.contentTypeHeader: ['image/webp'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _options() =>
    (jsonDecode(File('test/fixtures/profile/options.json').readAsStringSync()) as Map<String, Object?>)
      ..remove('avatar')
      ..remove('referral');
ProfileApi _api(_OptionsAdapter adapter) =>
    ProfileApi(Dio(BaseOptions(baseUrl: 'https://api.test/v1'))..httpClientAdapter = adapter);

void main() {
  test('generated options transport keeps authentication and parses required form metadata', () async {
    final adapter = _OptionsAdapter(_options());
    final options = await _api(adapter).options();
    expect(adapter.requests.single.path, '/profile/options');
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.extra['auth'], isTrue);
    expect(options.nicknameMaxLength, 20);
    expect(options.minAge, 18);
    expect(options.maxAge, 100);
    expect(options.languages, hasLength(12));
    expect(options.states, hasLength(36));
    expect(options.stateByCode('KA')?.name, 'Karnataka');
    expect(options.avatar, isNull);
    expect(options.referral, isNull);
  });

  test('the form options provider loads through the actual API adapter', () async {
    final adapter = _OptionsAdapter(_options());
    final container = ProviderContainer(
      overrides: [profileApiProvider.overrideWithValue(_api(adapter)), savedLocaleCodeProvider.overrideWithValue('en')],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final options = await container.read(profileOptionsProvider.future);
    expect(options.languagesMin, 1);
    expect(options.languagesMax, 5);
    expect(adapter.requests, hasLength(1));
  });

  test('missing required form options remain a contract failure', () async {
    final body = _options()..remove('states');
    await expectLater(_api(_OptionsAdapter(body)).options(), throwsA(isA<ContractFailure>()));
  });

  test('HTTP failures preserve their status and code for the existing retry state', () async {
    final api = _api(
      _OptionsAdapter({
        'error': {'code': 'SERVICE_UNAVAILABLE', 'message': 'Try later'},
      }, status: 503),
    );
    await expectLater(
      api.options(),
      throwsA(
        isA<ApiFailure>()
            .having((error) => error.status, 'status', 503)
            .having((error) => error.code, 'code', 'SERVICE_UNAVAILABLE'),
      ),
    );
  });
  test('nickname check uses generated authenticated transport and accepts an empty 204', () async {
    final adapter = _OptionsAdapter(null, status: 204);
    await _api(adapter).checkNickname('Aarav_22');
    final request = adapter.requests.single;
    expect(request.path, '/users/nickname/check');
    expect(request.method, 'POST');
    expect(request.extra['auth'], isTrue);
    expect(request.data, {'nickname': 'Aarav_22'});
  });

  test('profile preset selection sends an ID and keeps server host intent separate from privileges', () async {
    final adapter = _OptionsAdapter({
      'session': {
        'status': 'ACTIVE',
        'role': 'USER',
        'intended_role': 'HOST',
        'onboarding_step': 'HOST_VERIFICATION',
        'legal_acceptance_required': false,
        'strike_pending': false,
      },
    });
    final session = await _api(adapter).save(
      ProfileSubmission(
        nickname: 'Aarav_22',
        dateOfBirth: DateTime(1998, 3, 12),
        stateCode: 'KA',
        avatarPresetId: 'v1-male-01',
      ),
    );
    final request = adapter.requests.single;
    expect(request.path, '/users/profile');
    expect(request.extra['auth'], isTrue);
    expect((request.data as Map<String, Object?>)['avatar_preset_id'], 'v1-male-01');
    expect((request.data as Map).containsKey('avatar_upload_id'), isFalse);
    expect((request.data as Map).containsKey('languages'), isFalse);
    expect(session.raw['intended_role'], 'HOST');
  });

  test('private avatar bytes use authenticated generated streaming transport with a strict output cap', () async {
    final bytes = File('assets/avatars/v1-male-01.webp').readAsBytesSync();
    final adapter = _OptionsAdapter(bytes);
    final api = Dio(BaseOptions(baseUrl: 'https://api.test/v1', headers: {'Authorization': 'Bearer owner-token'}))
      ..httpClientAdapter = adapter;
    final storageAdapter = _OptionsAdapter(null);
    final storage = Dio()..httpClientAdapter = storageAdapter;
    final uploads = UploadsApi(api, storage);
    const id = '019a0000-0000-7000-8000-000000000001';
    expect(await uploads.avatarBytes(id), bytes);
    final request = adapter.requests.single;
    expect(request.path, '/uploads/$id/image');
    expect(request.responseType, ResponseType.stream);
    expect(request.extra['auth'], isTrue);
    expect(request.headers['Authorization'], 'Bearer owner-token');
    expect(storageAdapter.requests, isEmpty, reason: 'private bytes never use the unsigned object-store client');
    adapter.body = Uint8List(100001);
    await expectLater(uploads.avatarBytes(id), throwsA(isA<ContractFailure>()));
  });

  test('upload signing sends a checksum and actual byte field through the generated client', () async {
    final adapter = _OptionsAdapter({
      'upload_id': 'asset-id',
      'method': 'PUT',
      'url': 'https://storage.test/upload',
      'headers': {'Content-Type': 'image/jpeg'},
      'expires_in': 300,
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'))..httpClientAdapter = adapter;
    final api = UploadsApi(dio, Dio());
    await api.sign(purpose: UploadPurpose.avatar, contentType: UploadMediaType.jpeg, size: 1234, checksum: 'a' * 64);
    final request = adapter.requests.single;
    expect(request.path, '/uploads/sign');
    expect(request.extra['auth'], isTrue);
    expect(request.data, {'purpose': 'AVATAR', 'content_type': 'image/jpeg', 'size_bytes': 1234, 'sha256': 'a' * 64});
    expect(UploadStatus.fromJson({'upload_id': 'asset-id', 'status': 'SCANNING'}).state, UploadState.processing);
    expect(
      UploadStatus.fromJson({
        'upload_id': 'asset-id',
        'status': 'APPROVED',
        'url': 'https://cdn.test/asset.webp',
      }).state,
      UploadState.ready,
    );
    expect(
      UploadStatus.fromJson({
        'upload_id': 'asset-id',
        'status': 'NEEDS_REVIEW',
        'reason_code': 'CONTENT_REVIEW_REQUIRED',
      }).state,
      UploadState.rejected,
    );
  });
}
