import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _ProfileTransport implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  String? failure;
  Map<String, Object?> saved = {
    'nickname': 'Original account',
    'date_of_birth': '1998-03-12',
    'gender': 'FEMALE',
    'state': 'KA',
    'languages': ['en'],
    'avatar_url': null,
    'phone_masked': '+91******1234',
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (failure != null) {
      return ResponseBody.fromString(
        jsonEncode({
          'error': {'code': failure, 'message': 'Rejected', 'details': null},
        }),
        422,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.method == 'PATCH') {
      final change = options.data as Map<String, Object?>;
      saved = {
        ...saved,
        for (final key in ['nickname', 'state', 'languages'])
          if (change.containsKey(key)) key: change[key],
      };
      if (change.containsKey('avatar_upload_id')) {
        final id = change['avatar_upload_id'];
        saved['avatar_url'] = id == null ? null : 'https://api.test/v1/uploads/$id/image';
        saved['avatar_preset_id'] = null;
      }
      if (change.containsKey('avatar_preset_id')) {
        final id = change['avatar_preset_id'];
        saved['avatar_preset_id'] = id;
        saved['avatar_url'] = 'https://api.test/presets/$id.webp';
      }
    }
    return ResponseBody.fromString(
      jsonEncode(saved),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('a character choice persists its preset ID without uploading an image', () async {
    final transport = _ProfileTransport();
    final dio = Dio()..httpClientAdapter = transport;
    final repo = MyProfileRemote(dio);
    const id = 'v1-female-03';
    final saved = await repo.update(const ProfileChange(avatar: AvatarPresetReplace(id)));
    expect(transport.requests.single.data, {'avatar_preset_id': id});
    expect(saved.avatarPresetId, id);
    expect((await repo.load()).avatarPresetId, id);
    expect((await repo.update(const ProfileChange(avatar: AvatarRemove()))).avatarPresetId, isNull);
  });
  test('generated profile transport persists only edited fields and reads them after reopening', () async {
    final transport = _ProfileTransport();
    final dio = Dio()..httpClientAdapter = transport;
    final repo = MyProfileRemote(dio);
    expect(repo.canUpdate, isTrue);
    final saved = await repo.update(
      const ProfileChange(nickname: 'Saved account', stateCode: 'MH', languageCodes: ['en', 'kn']),
    );
    expect(saved.nickname, 'Saved account');
    expect(saved.stateCode, 'MH');
    expect(saved.languageCodes, ['en', 'kn']);
    final request = transport.requests.single;
    expect(request.method, 'PATCH');
    expect(request.path, '/users/me');
    expect(request.extra['auth'], isTrue);
    expect(request.data, {
      'nickname': 'Saved account',
      'state': 'MH',
      'languages': ['en', 'kn'],
    });
    final reopened = await MyProfileRemote(dio).load();
    expect(reopened.nickname, saved.nickname);
    expect(reopened.dateOfBirth, DateTime(1998, 3, 12));
    expect(reopened.avatarUrl, isNull);
  });

  test('avatar replacement and removal use the approved upload ID and explicit null', () async {
    final transport = _ProfileTransport();
    final repo = MyProfileRemote(Dio()..httpClientAdapter = transport);
    const id = '00000000-0000-4000-8000-000000000001';
    expect((await repo.update(const ProfileChange(avatar: AvatarReplace(id)))).avatarUrl, endsWith('/$id/image'));
    expect(transport.requests.last.data, {'avatar_upload_id': id});
    expect((await repo.update(const ProfileChange(avatar: AvatarRemove()))).avatarUrl, isNull);
    expect(transport.requests.last.data, {'avatar_upload_id': null});
  });

  test('real transport retains server nickname error codes for editable draft feedback', () async {
    for (final code in [MyProfileRepository.nicknameInvalid, MyProfileRepository.nicknameRejected]) {
      final transport = _ProfileTransport()..failure = code;
      final repo = MyProfileRemote(Dio()..httpClientAdapter = transport);
      await expectLater(
        repo.update(const ProfileChange(nickname: 'Rejected name')),
        throwsA(isA<ApiFailure>().having((error) => error.code, 'code', code)),
      );
    }
  });
}
