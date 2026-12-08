import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:dilki_mobile/shared/data/preset_avatar_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = '00000000-0000-4000-8000-000000000001';
const _path = '/hosts/$_id/photo?v=asset';

class _Photos implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  String mime = 'image/webp';
  List<Uint8List>? chunks;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody(
      Stream.fromIterable(chunks ?? [File('assets/avatars/v1-female-01.webp').readAsBytesSync()]),
      status,
      headers: {
        Headers.contentTypeHeader: [mime],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Photos api, [String baseUrl = 'https://api.test/v1']) =>
    Dio(BaseOptions(baseUrl: baseUrl, headers: {'Authorization': 'Bearer viewer'}))..httpClientAdapter = api;

SessionInfo _session({bool strikePending = false}) => SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: strikePending,
);

void main() {
  test('all versioned presets resolve locally despite emulator-only or old server origins', () {
    for (final preset in AvatarPalette.presets) {
      for (final origin in ['http://10.0.2.2:8080/v1/media', 'http://127.0.0.1:8080/v1/media', 'https://cdn.test']) {
        final image = presetAvatarImage('$origin/presets/${preset.id}.webp');
        expect(image, isA<AssetImage>());
        expect(image!.assetName, preset.assetPath);
      }
    }
    expect(presetAvatarImage('https://cdn.test/presets/unknown.webp'), isNull);
    expect(presetAvatarImage('https://cdn.test/photos/v1-female-01.webp'), isNull);
  });

  testWidgets('preset profile pictures work on phones without a media network request', (tester) async {
    final api = _Photos();
    final images = <ImageProvider?>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(_dio(api))],
        child: Consumer(
          builder: (_, ref, _) {
            images.addAll([
              accountAvatarImage(ref, 'http://10.0.2.2:8080/v1/media/presets/v1-male-01.webp'),
              hostPhotoImage(ref, 'http://10.0.2.2:8080/v1/media/presets/v1-female-01.webp'),
            ]);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(images, everyElement(isA<AssetImage>()));
    expect(api.requests, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed host photos retry when connectivity returns', (tester) async {
    final api = _Photos()..status = 503;
    final online = StreamController<bool>();
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => online.stream)],
      retry: (_, _) => null,
    );
    addTearDown(() async {
      container.dispose();
      await online.close();
    });
    ImageProvider? photo;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (_, ref, _) {
            photo = hostPhotoImage(ref, 'http://10.0.2.2:8080/v1$_path');
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    online.add(false);
    await tester.pumpAndSettle();
    expect(photo, isNull);
    api.status = 200;
    online.add(true);
    await tester.pumpAndSettle();
    expect(photo, isA<MemoryImage>());
    expect(api.requests, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('photo cache deduplicates concurrent reads and evicts least recently used successes', () async {
    final api = _Photos();
    final cache = HostPhotoCache(_dio(api), capacity: 2);
    addTearDown(cache.clear);
    final first = cache.load(_path), concurrent = cache.load(_path);
    expect(await first, same(await concurrent));
    await cache.load('$_path-2');
    await cache.load(_path);
    await cache.load('$_path-3');
    await cache.load('$_path-2');
    expect(api.requests, hasLength(4));
  });

  test('photo cache expires successes after five minutes', () async {
    final api = _Photos();
    var now = DateTime(2026);
    final cache = HostPhotoCache(_dio(api), now: () => now);
    addTearDown(cache.clear);
    await cache.load(_path);
    now = now.add(HostPhotoCache.lifetime);
    await cache.load(_path);
    expect(api.requests, hasLength(2));
  });

  for (final status in [401, 429, 503]) {
    test('a $status photo failure is not retained in the cache', () async {
      final api = _Photos()..status = status;
      final cache = HostPhotoCache(_dio(api));
      addTearDown(cache.clear);
      await expectLater(cache.load(_path), throwsA(isA<DioException>()));
      api.status = 200;
      expect(await cache.load(_path), isA<MemoryImage>());
      expect(api.requests, hasLength(2));
    });
  }

  test('streamed photos reject wrong MIME, empty bodies and oversized output', () async {
    final api = _Photos()..mime = 'text/html';
    final cache = HostPhotoCache(_dio(api));
    addTearDown(cache.clear);
    await expectLater(cache.load(_path), throwsA(isA<ContractFailure>()));
    api
      ..mime = 'image/webp'
      ..chunks = [Uint8List(60000), Uint8List(40001), Uint8List(900000)];
    await expectLater(cache.load(_path), throwsA(isA<ContractFailure>()));
    api.chunks = [];
    await expectLater(cache.load(_path), throwsA(isA<ContractFailure>()));
  });

  test('tab disposal and session metadata changes reuse photos; sign-out clears them', () async {
    final api = _Photos();
    final container = ProviderContainer(overrides: [dioProvider.overrideWithValue(_dio(api))], retry: (_, _) => null);
    addTearDown(container.dispose);
    container.read(sessionProvider.notifier).set(_session());
    final provider = hostPhotoProvider(_path);
    final subscription = container.listen(provider, (_, _) {});
    await container.read(provider.future);
    subscription.close();
    await pumpEventQueue();
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    container.read(sessionProvider.notifier).set(_session(strikePending: true));
    await pumpEventQueue();
    await container.read(provider.future);
    expect(api.requests, hasLength(1));
    container.read(sessionProvider.notifier).clear();
    await pumpEventQueue();
    container.read(sessionProvider.notifier).set(_session());
    await pumpEventQueue();
    await container.read(provider.future);
    expect(api.requests.length, greaterThan(1));
  });

  for (final baseUrl in ['https://api.test/v1', '']) {
    testWidgets('host photo URLs rebase onto the configured API ($baseUrl)', (tester) async {
      final api = _Photos();
      final photos = <ImageProvider?>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [dioProvider.overrideWithValue(_dio(api, baseUrl))],
          retry: (_, _) => null,
          child: Consumer(
            builder: (_, ref, _) {
              photos
                ..clear()
                ..addAll([
                  hostPhotoImage(ref, 'http://10.0.2.2:8080/v1$_path'),
                  hostPhotoImage(ref, 'https://media.other.test/v1$_path'),
                  hostPhotoImage(ref, _path),
                ]);
              expect(hostPhotoImage(ref, 'https://media.other.test/v1/hosts/bad/photo'), isNull);
              expect(hostPhotoImage(ref, 'https://cdn.test/photo.webp'), isA<NetworkImage>());
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(photos, everyElement(isA<MemoryImage>()));
      expect(api.requests, hasLength(1));
      expect(api.requests.single.headers['Authorization'], 'Bearer viewer');
      expect(api.requests.single.uri.host, baseUrl.isEmpty ? '' : 'api.test');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('dashboard personal photos use authenticated transport across emulator and server origins', (
    tester,
  ) async {
    final api = _Photos();
    ImageProvider? photo;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(_dio(api))],
        child: Consumer(
          builder: (_, ref, _) {
            photo = accountAvatarImage(ref, 'http://127.0.0.1:8080/v1/uploads/$_id/image');
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(photo, isA<MemoryImage>());
    expect(api.requests.single.uri.origin, 'https://api.test');
    expect(api.requests.single.path, '/uploads/$_id/image');
    expect(api.requests.single.headers['Authorization'], 'Bearer viewer');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('personal avatar retries after connectivity returns without leaving the screen', (tester) async {
    final api = _Photos()..status = 503;
    final online = StreamController<bool>();
    final container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(_dio(api)), onlineProvider.overrideWith((ref) => online.stream)],
      retry: (_, _) => null,
    );
    addTearDown(() async {
      container.dispose();
      await online.close();
    });
    ImageProvider? photo;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (_, ref, _) {
            photo = accountAvatarImage(ref, 'http://127.0.0.1:8080/v1/uploads/$_id/image');
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    online.add(false);
    await tester.pumpAndSettle();
    expect(photo, isNull);
    expect(api.requests, hasLength(1));
    api.status = 200;
    online.add(true);
    await tester.pumpAndSettle();
    expect(photo, isA<MemoryImage>());
    expect(api.requests, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('profile photo decode failures render the missing-photo fallback', (tester) async {
    await tester.pumpWidget(MaterialApp(home: HostPhoto(image: MemoryImage(Uint8List.fromList([0, 1, 2])))));
    await tester.pumpAndSettle();
    expect(find.byType(HostPhoto), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
