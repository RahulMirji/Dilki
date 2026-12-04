import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/chat/data/chat_peer_photo.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _chat = '00000000-0000-4000-8000-000000000010';
const _accountA = '00000000-0000-4000-8000-000000000001';
const _accountB = '00000000-0000-4000-8000-000000000002';
const _path = '/chats/$_chat/peer-photo?v=selected-asset';

Uint8List _bytes([String preset = 'v1-female-01']) => File('assets/avatars/$preset.webp').readAsBytesSync();
ResponseBody _body(Uint8List bytes, {int status = 200, String mime = 'image/webp'}) => ResponseBody(
  Stream.value(bytes),
  status,
  headers: {
    Headers.contentTypeHeader: [mime],
  },
);

class _Photos implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  String mime = 'image/webp';
  Future<ResponseBody> Function(RequestOptions options, int index)? reply;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    requests.add(options);
    return reply == null ? _body(_bytes(), status: status, mime: mime) : reply!(options, requests.length);
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Photos api) =>
    Dio(BaseOptions(baseUrl: 'https://api.test/v1', headers: {'Authorization': 'Bearer viewer'}))
      ..httpClientAdapter = api;

SessionInfo _session(String account, {bool strikePending = false}) => SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: strikePending,
  raw: {'account_id': account},
);

void main() {
  testWidgets('all participant-photo origins share the configured authenticated transport and version key', (
    tester,
  ) async {
    final api = _Photos();
    final container = ProviderContainer(overrides: [dioProvider.overrideWithValue(_dio(api))], retry: (_, _) => null);
    addTearDown(container.dispose);
    container.read(sessionProvider.notifier).set(_session(_accountA));
    final photos = <ImageProvider?>[];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (_, ref, _) {
            photos
              ..clear()
              ..addAll([
                chatPeerPhotoImage(ref, 'http://10.0.2.2:8080/v1$_path'),
                chatPeerPhotoImage(ref, 'https://media.other.test/v1$_path'),
                chatPeerPhotoImage(ref, _path),
              ]);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(photos, everyElement(isA<MemoryImage>()));
    expect(photos[0], same(photos[1]));
    expect(photos[1], same(photos[2]));
    expect(api.requests, hasLength(1));
    expect(api.requests.single.path, '/chats/$_chat/peer-photo?v=selected-asset');
    expect(api.requests.single.uri.origin, 'https://api.test');
    expect(api.requests.single.headers['Authorization'], 'Bearer viewer');
    expect(api.requests.single.extra['expectedAccountId'], _accountA);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('unknown routes and normal external images never receive a bearer request', (tester) async {
    final api = _Photos();
    final photos = <ImageProvider?>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(_dio(api))],
        child: Consumer(
          builder: (_, ref, _) {
            photos
              ..clear()
              ..addAll([
                chatPeerPhotoImage(ref, null),
                chatPeerPhotoImage(ref, 'https://cdn.test/private-photo.webp'),
                chatPeerPhotoImage(ref, 'https://untrusted.test/v1/chats/not-a-thread/peer-photo?v=asset'),
                chatPeerPhotoImage(ref, 'https://untrusted.test/v1/chats/$_chat/messages'),
                chatPeerPhotoImage(ref, '/uploads/$_chat/image'),
                chatPeerPhotoImage(ref, '/chats/$_chat/peer-photo/other'),
              ]);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(photos, everyElement(isNull));
    expect(api.requests, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('selected avatar versions produce separate cache keys and preserve query encoding', (tester) async {
    final api = _Photos();
    final photos = <ImageProvider?>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(_dio(api))],
        child: Consumer(
          builder: (_, ref, _) {
            photos
              ..clear()
              ..addAll([
                chatPeerPhotoImage(ref, '/chats/$_chat/peer-photo?v=first-asset'),
                chatPeerPhotoImage(ref, '/chats/$_chat/peer-photo?v=second%2Basset'),
                chatPeerPhotoImage(ref, 'https://other.test/v1/chats/$_chat/peer-photo?v=second%2Basset&ignored=drop'),
              ]);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(photos, everyElement(isA<MemoryImage>()));
    expect(api.requests, hasLength(2));
    expect(api.requests.map((r) => r.uri.queryParameters['v']).toSet(), {'first-asset', 'second+asset'});
    expect(api.requests.every((r) => !r.uri.queryParameters.containsKey('ignored')), isTrue);
    expect(photos[1], same(photos[2]));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final status in [401, 404, 503]) {
    testWidgets('a $status participant-photo response leaves the avatar fallback available', (tester) async {
      final api = _Photos()..status = status;
      ImageProvider? photo;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dioProvider.overrideWithValue(_dio(api))],
          retry: (_, _) => null,
          child: Consumer(
            builder: (_, ref, _) {
              photo = chatPeerPhotoImage(ref, _path);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(photo, isNull);
      expect(api.requests, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('account switches replace photo caches and a delayed old photo cannot populate the new account', (
    tester,
  ) async {
    final api = _Photos();
    final oldResponse = Completer<ResponseBody>();
    final bytesA = _bytes('v1-female-01'), bytesB = _bytes('v1-female-02');
    api.reply = (request, index) => index == 1 ? oldResponse.future : Future.value(_body(bytesB));
    final container = ProviderContainer(overrides: [dioProvider.overrideWithValue(_dio(api))], retry: (_, _) => null);
    addTearDown(container.dispose);
    container.read(sessionProvider.notifier).set(_session(_accountA));
    ImageProvider? photo;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (_, ref, _) {
            photo = chatPeerPhotoImage(ref, _path);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(api.requests, hasLength(1));
    expect(photo, isNull);
    container.read(sessionProvider.notifier).set(_session(_accountB));
    await tester.pumpAndSettle();
    expect(api.requests, hasLength(2));
    expect(api.requests.map((r) => r.extra['expectedAccountId']), [_accountA, _accountB]);
    expect((photo! as MemoryImage).bytes, bytesB);
    oldResponse.complete(_body(bytesA));
    await tester.pumpAndSettle();
    expect(
      (photo! as MemoryImage).bytes,
      bytesB,
      reason: 'A late private response must not replace another account photo',
    );
    container.read(sessionProvider.notifier).set(_session(_accountB, strikePending: true));
    await tester.pumpAndSettle();
    expect(api.requests, hasLength(2), reason: 'Metadata refreshes for the same account reuse the correct cache');
    container.read(sessionProvider.notifier).clear();
    await tester.pumpAndSettle();
    container.read(sessionProvider.notifier).set(_session(_accountB));
    await tester.pumpAndSettle();
    expect(api.requests.length, greaterThan(2));
    expect(api.requests.last.extra['expectedAccountId'], _accountB);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
