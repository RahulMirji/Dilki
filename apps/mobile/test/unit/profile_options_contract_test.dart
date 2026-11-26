import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/onboarding/profile/data/profile_api.dart';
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
      overrides: [profileApiProvider.overrideWithValue(_api(adapter))],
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
}
