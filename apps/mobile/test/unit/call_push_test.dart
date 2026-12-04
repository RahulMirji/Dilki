import 'dart:async';

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/storage/secure_store.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/platform/call_push.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _session = 'c702e748-07d9-49df-8de0-628c12c04e19';
const _id = 'cfd4d6ec-344d-47ba-912b-6d3aee5e0622';
const _account = 'a81f9e2a-5aec-49da-a1c5-d33e551ab4ac';
const _chat = 'a2be3cab-6ec0-476b-8667-78c0e5765c4c';
const _user = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.user,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
  raw: {
    'user': {'id': _account},
  },
);
const _host = SessionInfo(
  status: AccountStatus.active,
  role: UserRole.host,
  onboardingStep: OnboardingStep.done,
  legalAcceptanceRequired: false,
  strikePending: false,
  hostStage: HostOnboardingStage.active,
  raw: {
    'user': {'id': _account},
  },
);

PushCallAction _action(String callId, String session, String action, DateTime expires, {String? deliveryId}) =>
    PushCallAction(callId, session, action, expires, deliveryId: deliveryId ?? '$callId:$action');

class _Store extends SecureStore {
  @override
  Future<String> deviceId() async => 'c83f251a-4872-409c-9481-e0f9c9c879b1';
}

class _Push extends Fake implements CallPushPlatform, ChatPushActions {
  final events = StreamController<void>.broadcast();
  String currentToken = 'token-1';
  final configured = <String?>[];
  PushCallAction? pending;
  String? nativeSession = _session;
  final acknowledged = <String>[];
  PushChatAction? pendingChat;
  final acknowledgedChats = <String>[];
  String chatRole = 'USER', chatState = 'OPEN';
  int? chatDeniedStatus;
  int chatNetworkFailures = 0;
  int chatAcknowledgeFailures = 0;
  Completer<void>? chatGate;
  @override
  Stream<void> get changes => events.stream;
  @override
  Future<String?> token() async => currentToken;
  @override
  Future<void> configure(String? sessionId, Map<String, String> labels) async {
    configured.add(sessionId);
    nativeSession = sessionId;
  }

  @override
  Future<PushCallAction?> takeAction() async {
    return pending;
  }

  @override
  Future<void> dismiss(String callId) async {}
  @override
  Future<String?> currentSession() async => nativeSession;
  @override
  Future<void> acknowledge(PushCallAction action) async {
    acknowledged.add(action.deliveryId);
    if (pending?.deliveryId == action.deliveryId) pending = null;
  }

  @override
  Future<PushChatAction?> takeChatAction() async => pendingChat;

  @override
  Future<void> acknowledgeChat(PushChatAction action) async {
    if (chatAcknowledgeFailures > 0) {
      chatAcknowledgeFailures--;
      throw const NetworkFailure();
    }
    acknowledgedChats.add(action.deliveryId);
    if (pendingChat?.deliveryId == action.deliveryId) pendingChat = null;
  }

  Future<void> close() => events.close();
}

class _Permissions extends Fake implements DevicePermissions {
  bool notifications = true;
  bool camera = true;
  bool microphone = true;
  int prompts = 0;
  @override
  Future<PermissionAnswer> status(AppPermission permission) async => switch (permission) {
    AppPermission.notifications when !notifications => PermissionAnswer.blocked,
    AppPermission.camera when !camera => PermissionAnswer.blocked,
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
  int getFailures = 0, declineFailures = 0;
  Completer<void>? getGate;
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
    await getGate?.future;
    if (getFailures > 0) {
      getFailures--;
      throw const NetworkFailure();
    }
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
    if (declineFailures > 0) {
      declineFailures--;
      throw const NetworkFailure();
    }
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
    body, {
    SessionInfo session = _host,
  }) {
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
              if (options.path.startsWith('/chats/')) {
                await push.chatGate?.future;
                if (push.chatNetworkFailures > 0) {
                  push.chatNetworkFailures--;
                  handler.reject(DioException.connectionError(requestOptions: options, reason: 'offline'));
                  return;
                }
                final denied = push.chatDeniedStatus;
                if (denied != null) {
                  handler.reject(
                    DioException(
                      requestOptions: options,
                      type: DioExceptionType.badResponse,
                      response: Response<Object?>(
                        requestOptions: options,
                        statusCode: denied,
                        data: {
                          'error': {'code': denied == 403 ? 'CHAT_FORBIDDEN' : 'CHAT_NOT_FOUND'},
                        },
                      ),
                    ),
                  );
                  return;
                }
                handler.resolve(
                  Response<Map<String, dynamic>>(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'chat': {'id': _chat, 'viewer_role': push.chatRole, 'state': push.chatState},
                      'items': <Object?>[],
                    },
                  ),
                );
                return;
              }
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
      container.read(sessionProvider.notifier).set(session);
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

  test('chat actions require UUID thread, session and delivery identifiers', () {
    final body = <String, Object?>{'chatId': _chat, 'sessionId': _session, 'deliveryId': _id};
    final parsed = PushChatAction.parse(body)!;
    expect((parsed.chatId, parsed.sessionId, parsed.deliveryId), (_chat, _session, _id));
    expect(PushChatAction.parse(null), isNull);
    expect(PushChatAction.parse('not a native action'), isNull);
    for (final key in body.keys) {
      expect(PushChatAction.parse({...body}..remove(key)), isNull);
      for (final invalid in <Object?>[null, 1, '', '../screen/28', 'not-a-uuid']) {
        expect(PushChatAction.parse({...body, key: invalid}), isNull, reason: '$key=$invalid');
      }
    }
  });

  testWidgets('Android chat actions preserve the native delivery ID when acknowledged', (tester) async {
    const channel = MethodChannel('test.dilki.chat_push');
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'takeChatAction') return {'chatId': _chat, 'sessionId': _session, 'deliveryId': _id};
      return null;
    });
    final push = AndroidCallPush(channel: channel);
    final action = (await push.takeChatAction())!;
    await push.acknowledgeChat(action);
    expect(calls.map((call) => call.method), ['takeChatAction', 'ackChatAction']);
    expect(calls.last.arguments, {'deliveryId': _id});
    await push.close();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  scenario('active users register chat tokens without requesting camera or microphone permission', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    expect(container.read(callPushSessionProvider), _session);
    expect(requests.where((request) => request.path == '/devices'), hasLength(1));
    expect((requests.firstWhere((request) => request.path == '/devices').data as Map)['push_token'], 'token-1');
    expect(permissions.prompts, 0);
    expect(calls.gets, 0);
    expect(push.configured.last, _session);
    permissions.camera = false;
    permissions.microphone = false;
    push.currentToken = 'user-token-without-media-permission';
    push.events.add(null);
    await tester.pumpAndSettle();
    final savedPermissions = requests.lastWhere((request) => request.path == '/users/permissions').data;
    expect(savedPermissions, {'camera': false, 'microphone': false, 'notifications': true});
    expect(container.read(callPushSessionProvider), _session);
    expect(permissions.prompts, 0);
  }, session: _user);

  scenario('a user chat tap authorizes the thread before opening its conversation', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    const action = PushChatAction(_chat, _session, _id);
    push.pendingChat = action;
    push.events.add(null);
    await tester.pumpAndSettle();
    final lookup = requests.singleWhere((request) => request.path == '/chats/$_chat/messages');
    expect(lookup.method, 'GET');
    expect(lookup.extra['expectedAccountId'], _account);
    final location = container.read(routerProvider).state.uri;
    expect(location.path, '/screen/28');
    expect(location.queryParameters, {'chat': _chat});
    expect(push.acknowledgedChats, [_id]);
    expect(push.pendingChat, isNull);
    expect(calls.gets, 0);
  }, session: _user);

  scenario('a host pending-request tap opens Requests after server authorization', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    push.chatRole = 'HOST';
    push.chatState = 'REQUEST_PENDING';
    push.pendingChat = const PushChatAction(_chat, _session, _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(requests.where((request) => request.path == '/chats/$_chat/messages'), hasLength(1));
    final location = container.read(routerProvider).state.uri;
    expect(location.path, '/screen/27');
    expect(location.queryParameters, {'tab': 'requests'});
    expect(push.acknowledgedChats, [_id]);
  });

  scenario('a stale native chat session is consumed without fetching or navigation', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    push.pendingChat = const PushChatAction(_chat, _id, _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(requests.where((request) => request.path.startsWith('/chats/')), isEmpty);
    expect(container.read(routerProvider).state.uri.path, '/screen/24');
    expect(push.acknowledgedChats, [_id]);
  });

  scenario('logout during chat authorization cannot navigate into the old account', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    push.chatGate = Completer<void>();
    push.pendingChat = const PushChatAction(_chat, _session, _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(requests.where((request) => request.path.startsWith('/chats/')), hasLength(1));
    container.read(sessionProvider.notifier).clear();
    await tester.pump();
    push.chatGate!.complete();
    await tester.pumpAndSettle();
    expect(container.read(routerProvider).state.uri.path, '/screen/24');
    expect(push.acknowledgedChats, isEmpty);
  });

  for (final denied in [403, 404]) {
    scenario('a denied chat lookup ($denied) consumes the tap without opening a thread', (
      tester,
      container,
      push,
      permissions,
      calls,
      requests,
      setGate,
    ) async {
      push.chatDeniedStatus = denied;
      push.pendingChat = const PushChatAction(_chat, _session, _id);
      push.events.add(null);
      await tester.pumpAndSettle();
      expect(container.read(routerProvider).state.uri.path, '/screen/24');
      expect(push.pendingChat, isNull);
      expect(push.acknowledgedChats, [_id]);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(requests.where((request) => request.path.startsWith('/chats/')), hasLength(1));
    });
  }

  for (final failure in ['network', 'server']) {
    scenario('transient $failure chat lookup retries automatically and opens one canonical target', (
      tester,
      container,
      push,
      permissions,
      calls,
      requests,
      setGate,
    ) async {
      const action = PushChatAction(_chat, _session, _id);
      push.chatRole = failure == 'server' ? 'HOST' : 'USER';
      push.chatState = failure == 'server' ? 'REQUEST_PENDING' : 'OPEN';
      if (failure == 'network') {
        push.chatNetworkFailures = 1;
      } else {
        push.chatDeniedStatus = 503;
      }
      push.pendingChat = action;
      push.events.add(null);
      await tester.pumpAndSettle();
      expect(push.pendingChat, same(action));
      expect(push.acknowledgedChats, isEmpty);
      expect(container.read(routerProvider).state.uri.path, '/screen/24');
      push.chatDeniedStatus = null;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(requests.where((request) => request.path.startsWith('/chats/')), hasLength(2));
      final router = container.read(routerProvider);
      expect(router.state.uri.path, failure == 'server' ? '/screen/27' : '/screen/28');
      expect(router.state.uri.queryParameters, failure == 'server' ? {'tab': 'requests'} : {'chat': _chat});
      expect(push.pendingChat, isNull);
      expect(push.acknowledgedChats, [_id]);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/screen/24', reason: 'Wake-up retries must add one route only');
    });
  }

  for (final pending in [false, true]) {
    scenario('chat tap coalesces an already visible ${pending ? 'Requests' : 'conversation'} target', (
      tester,
      container,
      push,
      permissions,
      calls,
      requests,
      setGate,
    ) async {
      push.chatRole = pending ? 'HOST' : 'USER';
      push.chatState = pending ? 'REQUEST_PENDING' : 'OPEN';
      final router = container.read(routerProvider);
      final target = pending ? '/screen/27?tab=requests' : '/screen/28?chat=$_chat';
      unawaited(router.push<void>(target));
      await tester.pumpAndSettle();
      push.pendingChat = const PushChatAction(_chat, _session, _id);
      push.events.add(null);
      await tester.pumpAndSettle();
      expect(
        requests.where((r) => r.path == '/chats/$_chat/messages'),
        hasLength(1),
        reason: 'Visible targets still require authorization',
      );
      expect(push.acknowledgedChats, [_id]);
      expect(router.state.uri.toString(), target);
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/screen/24', reason: 'No duplicate target may remain under the visible page');
      expect(router.canPop(), isFalse);
    });
  }

  scenario('chat wake-up retries are bounded and a later native change can resume them', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    push.chatNetworkFailures = 100;
    push.pendingChat = const PushChatAction(_chat, _session, _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }
    expect(requests.where((r) => r.path == '/chats/$_chat/messages'), hasLength(6));
    expect(push.pendingChat, isNotNull);
    expect(push.acknowledgedChats, isEmpty);
    expect(container.read(routerProvider).state.uri.path, '/screen/24');
    push.chatNetworkFailures = 0;
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(container.read(routerProvider).state.uri.path, '/screen/28');
    expect(push.acknowledgedChats, [_id]);
  });

  scenario('a chat acknowledgement retry does not push the same conversation twice', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    push.chatAcknowledgeFailures = 1;
    push.pendingChat = const PushChatAction(_chat, _session, _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    final router = container.read(routerProvider);
    expect(router.state.uri.path, '/screen/28');
    expect(push.pendingChat, isNotNull);
    expect(push.acknowledgedChats, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(requests.where((r) => r.path.startsWith('/chats/')), hasLength(2));
    expect(push.acknowledgedChats, [_id]);
    expect(push.pendingChat, isNull);
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/screen/24');
    expect(router.canPop(), isFalse);
  });

  scenario('finishing an old chat tap never erases a newer delivery', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    push.chatGate = Completer<void>();
    push.pendingChat = const PushChatAction(_chat, _session, _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(requests.where((r) => r.path.startsWith('/chats/')), hasLength(1));
    push.pendingChat = const PushChatAction(_chat, _session, _session);
    push.events.add(null);
    push.chatGate!.complete();
    await tester.pumpAndSettle();
    expect(push.acknowledgedChats, [_id, _session]);
    expect(push.pendingChat, isNull);
    final router = container.read(routerProvider);
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/screen/24');
    expect(router.canPop(), isFalse);
  });

  scenario('a pending call action keeps priority over a chat notification tap', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    calls.getGate = Completer<void>();
    push.pending = _action(_id, _session, 'decline', DateTime.now().add(const Duration(seconds: 20)));
    push.pendingChat = const PushChatAction(_chat, _session, _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.gets, 1);
    expect(requests.where((r) => r.path.startsWith('/chats/')), isEmpty);
    expect(push.acknowledgedChats, isEmpty);
    calls.getGate!.complete();
    await tester.pumpAndSettle();
    expect(calls.declines, 1);
    expect(push.pendingChat, isNotNull);
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(container.read(routerProvider).state.uri.path, '/screen/28');
    expect(push.acknowledgedChats, [_id]);
  });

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
    push.pending = _action(_id, _id, 'decline', DateTime.now().add(const Duration(seconds: 20)));
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.gets, 0);
    push.pending = _action(_id, _session, 'answer', DateTime.now().subtract(const Duration(seconds: 1)));
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.gets, 0);
    final action = _action(_id, _session, 'decline', DateTime.now().add(const Duration(seconds: 20)));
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
      push.pending = _action(_id, _session, 'answer', DateTime.now().add(const Duration(seconds: 20)));
      push.events.add(null);
      await tester.pumpAndSettle();
      expect(calls.accepts, microphone ? 1 : 0);
      expect(calls.gets, greaterThan(0));
      if (microphone) {
        expect(container.read(routerProvider).state.uri.path, '/screen/19');
      }
    });
  }

  scenario('a tap bypasses blocked device registration, including a restored native scope', (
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
    container.read(callPushSessionProvider.notifier).set(null);
    push.currentToken = 'changed';
    push.events.add(null);
    await tester.pumpAndSettle();
    push.pending = _action(_id, _session, 'decline', DateTime.now().add(const Duration(seconds: 20)));
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.declines, 1);
    expect(push.pending, isNull);
    gate.complete();
    await tester.pumpAndSettle();
  });

  for (final failing in ['get', 'decline']) {
    scenario('a transient $failing failure preserves and retries the native tap', (
      tester,
      container,
      push,
      permissions,
      calls,
      requests,
      setGate,
    ) async {
      if (failing == 'get') {
        calls.getFailures = 1;
      } else {
        calls.declineFailures = 1;
      }
      final action = _action(_id, _session, 'decline', DateTime.now().add(const Duration(seconds: 20)));
      push.pending = action;
      push.events.add(null);
      await tester.pumpAndSettle();
      expect(push.pending, same(action));
      expect(push.acknowledged, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(calls.declines, failing == 'get' ? 1 : 2);
      expect(push.pending, isNull);
      expect(push.acknowledged, [action.deliveryId]);
    });
  }

  scenario('acknowledging an old Open cannot erase a newer Answer', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    calls.getGate = Completer<void>();
    final opened = _action(_id, _session, 'open', DateTime.now().add(const Duration(seconds: 20)), deliveryId: _id);
    final answered = _action(
      _id,
      _session,
      'answer',
      DateTime.now().add(const Duration(seconds: 20)),
      deliveryId: _session,
    );
    push.pending = opened;
    push.events.add(null);
    await tester.pumpAndSettle();
    push.pending = answered;
    push.events.add(null);
    calls.getGate!.complete();
    await tester.pumpAndSettle();
    expect(push.acknowledged, [opened.deliveryId, answered.deliveryId]);
    expect(calls.accepts, 1);
    expect(push.pending, isNull);
  });

  scenario('backgrounding during a tap lookup does not accept invisibly or lose the tap', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    calls.getGate = Completer<void>();
    push.pending = _action(_id, _session, 'answer', DateTime.now().add(const Duration(seconds: 20)));
    push.events.add(null);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    calls.getGate!.complete();
    await tester.pumpAndSettle();
    expect(calls.accepts, 0);
    expect(push.pending, isNotNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(calls.accepts, 1);
  });

  test('native remaining lifetime does not depend on a device UTC expiry', () {
    final data = <String, Object>{
      'callId': _id,
      'sessionId': _session,
      'action': 'open',
      'deliveryId': _id,
      'remainingMs': 20000,
      'expires': 1,
    };
    expect(PushCallAction.parse(data)!.expired, isFalse);
    expect(PushCallAction.parse({...data, 'remainingMs': 0}), isNull);
    expect(PushCallAction.parse({...data, 'remainingMs': 30001}), isNull);
  });

  scenario('a new Answer tap can retry a permission-blocked decision', (
    tester,
    container,
    push,
    permissions,
    calls,
    requests,
    setGate,
  ) async {
    permissions.microphone = false;
    push.pending = _action(_id, _session, 'answer', DateTime.now().add(const Duration(seconds: 20)), deliveryId: _id);
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.accepts, 0);
    permissions.microphone = true;
    push.pending = _action(
      _id,
      _session,
      'answer',
      DateTime.now().add(const Duration(seconds: 20)),
      deliveryId: _session,
    );
    push.events.add(null);
    await tester.pumpAndSettle();
    expect(calls.accepts, 1);
    expect(push.acknowledged, [_id, _session]);
  });
}
