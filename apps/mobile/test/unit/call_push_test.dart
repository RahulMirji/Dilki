import 'dart:async';

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/platform/call_push.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _session = 'c702e748-07d9-49df-8de0-628c12c04e19';
const _id = 'cfd4d6ec-344d-47ba-912b-6d3aee5e0622';
const _host = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.host,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
  hostStage: HostOnboardingStage.active,
);

class _Store extends SecureStore {
  @override
  Future<String> deviceId() async => 'c83f251a-4872-409c-9481-e0f9c9c879b1';
}

class _Push extends Fake implements CallPushPlatform {
  final events = StreamController<void>.broadcast();
  String currentToken = 'token-1';
  final configured = <String?>[];
  PushCallAction? pending;
  @override
  Stream<void> get changes => events.stream;
  @override
  Future<String?> token() async => currentToken;
  @override
  Future<void> configure(String? sessionId, Map<String, String> labels) async => configured.add(sessionId);
  @override
  Future<PushCallAction?> takeAction() async {
    final result = pending;
    pending = null;
    return result;
  }

  @override
  Future<void> dismiss(String callId) async {}
  Future<void> close() => events.close();
}

class _Permissions extends Fake implements DevicePermissions {
  bool notifications = true;
  bool microphone = true;
  int prompts = 0;
  @override
  Future<PermissionAnswer> status(AppPermission permission) async => switch (permission) {
    AppPermission.notifications when !notifications => PermissionAnswer.blocked,
    AppPermission.microphone when !microphone => PermissionAnswer.blocked,
    _ => PermissionAnswer.granted,
  };
  @override
  Future<PermissionAnswer> request(AppPermission permission) async {
    prompts++;
    return status(permission);
  }
}

class _Calls extends Fake implements CallsRepository {
  int gets = 0, accepts = 0, declines = 0;
  CallStatus status = CallStatus.ringing;
  CallSession get call => CallSession(
    id: _id,
    kind: CallKind.video,
    status: status,
    peer: const CallPeer(id: 'peer', name: 'Peer'),
    ringTimeout: const Duration(seconds: 30),
    nonBillable: true,
    role: CallRole.host,
    serverTime: DateTime.now(),
    ringExpiresAt: DateTime.now().add(const Duration(seconds: 30)),
  );
  @override
  Future<CallSession> get(String id) async {
    gets++;
    return call;
  }

  @override
  Future<CallSession> accept(String id) async {
    accepts++;
    status = CallStatus.connecting;
    return call;
  }

  @override
  Future<void> decline(String id, {CallEndReason reason = CallEndReason.declined}) async {
    declines++;
  }
}

void main() {
  void scenario(
    String name,
    Future<void> Function(
      WidgetTester,
      ProviderContainer,
      _Push,
      _Permissions,
      _Calls,
      List<RequestOptions>,
      void Function(Completer<void>),
    )
    body,
  ) {
    testWidgets(name, (tester) async {
      final push = _Push(), permissions = _Permissions(), calls = _Calls();
      final requests = <RequestOptions>[];
      Completer<void>? gate;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) async {
              requests.add(options);
              if (options.path == '/devices') await gate?.future;
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: options.path == '/devices' ? {'id': _id, 'session_id': _session} : null,
                  statusCode: 200,
                ),
              );
            },
          ),
        );
      final events = CallEventBus();
      final router = GoRouter(
        initialLocation: '/screen/24',
        routes: [GoRoute(path: '/screen/:id', builder: (_, _) => const SizedBox())],
      );
      final container = ProviderContainer(
        overrides: [
          callPushEnabledProvider.overrideWithValue(true),
          callPushPlatformProvider.overrideWithValue(push),
          devicePermissionsProvider.overrideWithValue(permissions),
          secureStoreProvider.overrideWithValue(_Store()),
          dioProvider.overrideWithValue(dio),
          appVersionProvider.overrideWithValue('1.0.0+1'),
          callsRepositoryProvider.overrideWithValue(calls),
          callEventsProvider.overrideWithValue(events),
          routerProvider.overrideWithValue(router),
        ],
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      container.read(sessionProvider.notifier).set(_host);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
        child: CallPushRegistration(child: MaterialApp.router(routerConfig: router)),
        ),
      );
      await tester.pumpAndSettle();
      try {
        await body(tester, container, push, permissions, calls, requests, (value) => gate = value);
      } finally {
        await tester.pumpWidget(const SizedBox());
        container.dispose();
        dio.close();
        router.dispose();
        await push.close();
        await events.close();
      }
    });
  }

  scenario('registers only changed tokens/permissions; revocation clears native scope and backend token', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    expect(container.read(callPushSessionProvider), _session);
    expect(requests.where((r) => r.path == '/devices'), hasLength(1));
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(requests.where((r) => r.path == '/devices'), hasLength(1));
    push.currentToken = 'token-2';
    push.events.add(null);
    await tester.pumpAndSettle();
    expect((requests.where((r) => r.path == '/devices').last.data as Map<String, dynamic>)['push_token'], 'token-2');
    permissions.notifications = false;
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(container.read(callPushSessionProvider), isNull);
    expect(push.configured.last, isNull);
    expect((requests.where((r) => r.path == '/devices').last.data as Map<String, dynamic>)['push_token'], isNull);
    expect(permissions.prompts, 0);
  });
  scenario('logout during token registration cannot restore native notification ownership', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    final gate = Completer<void>();
    setGate(gate);
    push.currentToken = 'token-2';
    push.events.add(null);
    await tester.pumpAndSettle();
    container.read(sessionProvider.notifier).clear();
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();
    expect(container.read(callPushSessionProvider), isNull);
    expect(push.configured.last, isNull);
  });
  scenario('stale and expired actions cannot fetch a call; a valid decline runs once', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    push.pending = PushCallAction(_id, _id, 'decline', DateTime.now().add(const Duration(seconds: 20)));
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.gets, 0);
    push.pending = PushCallAction(_id, _session, 'answer', DateTime.now().subtract(const Duration(seconds: 1)));
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.gets, 0);
    final action = PushCallAction(_id, _session, 'decline', DateTime.now().add(const Duration(seconds: 20)));
    push.pending = action;
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.declines, 1);
    push.pending = action;
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.declines, 1);
  });
  for (final microphone in [true, false]) {
    scenario('notification Answer reuses microphone permission checks: $microphone', (
      tester,
      container,
      push,
      permissions,
      calls,
      requests,
      setGate,
    ) async {
      permissions.microphone = microphone;
      push.pending = PushCallAction(_id, _session, 'answer', DateTime.now().add(const Duration(seconds: 20)));
      push.events.add(null);
      await tester.pumpAndSettle();
      expect(calls.accepts, microphone ? 1 : 0);
      expect(calls.gets, greaterThan(0));
      if (microphone) {
        expect(container.read(routerProvider).state.uri.path, '/screen/19');
      }
    });
  }
}
