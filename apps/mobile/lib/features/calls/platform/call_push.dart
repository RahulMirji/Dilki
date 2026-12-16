import 'dart:async';

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_controller.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Native stores only this non-secret session identity, never an access/refresh token.
class PushCallAction {
  PushCallAction(this.callId, this.sessionId, this.action, this.expires, {required this.deliveryId})
    : _budget = expires.difference(DateTime.now()),
      _elapsed = Stopwatch()..start();
  final String callId;
  final String sessionId;
  final String action;
  final DateTime expires;
  final String deliveryId;
  final Duration _budget;
  final Stopwatch _elapsed;
  bool get expired => _budget <= Duration.zero || _elapsed.elapsed >= _budget;
  static PushCallAction? parse(Object? value) {
    if (value is! Map) return null;
    final id = value['callId'], session = value['sessionId'], action = value['action'];
    final remaining = value['remainingMs'], delivery = value['deliveryId'];
    final uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
    if (id is! String ||
        !uuid.hasMatch(id) ||
        session is! String ||
        !uuid.hasMatch(session) ||
        !['answer', 'decline', 'open'].contains(action) ||
        remaining is! int ||
        remaining <= 0 ||
        remaining > 30000 ||
        delivery is! String ||
        !uuid.hasMatch(delivery)) {
      return null;
    }
    return PushCallAction(
      id,
      session,
      action as String,
      DateTime.now().add(Duration(milliseconds: remaining)),
      deliveryId: delivery,
    );
  }
}

abstract interface class CallPushPlatform {
  Stream<void> get changes;
  Future<String?> token();
  Future<void> configure(String? sessionId, Map<String, String> labels);
  Future<PushCallAction?> takeAction();
  Future<String?> currentSession();
  Future<void> acknowledge(PushCallAction action);
  Future<void> dismiss(String callId);
}

/// The full incoming page replaces a heads-up alert only while it is actually visible.
abstract interface class CallPushPresentation {
  Future<void> incomingScreen(String callId, {required bool visible});
}

/// Calibrates native invitation deadlines without trusting the phone's wall clock.
abstract interface class CallPushClock {
  Future<void> synchronizeClock(DateTime serverTime, Duration roundTrip);
}

class PushChatAction {
  const PushChatAction(this.chatId, this.sessionId, this.deliveryId);
  final String chatId, sessionId, deliveryId;
  static PushChatAction? parse(Object? value) {
    if (value is! Map) return null;
    final uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
    final values = [value['chatId'], value['sessionId'], value['deliveryId']];
    if (values.any((v) => v is! String || !uuid.hasMatch(v))) return null;
    return PushChatAction(values[0] as String, values[1] as String, values[2] as String);
  }
}

abstract interface class ChatPushActions {
  Future<PushChatAction?> takeChatAction();
  Future<void> acknowledgeChat(PushChatAction action);
}

class AndroidCallPush implements CallPushPlatform, CallPushPresentation, ChatPushActions, CallPushClock {
  AndroidCallPush({this.channel = const MethodChannel('in.dilki.mobile/call_push')}) {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'changed' || call.method == 'action') _changes.add(null);
    });
  }
  final MethodChannel channel;
  final _changes = StreamController<void>.broadcast();
  @override
  Stream<void> get changes => _changes.stream;
  @override
  Future<String?> token() => channel.invokeMethod<String>('token');
  @override
  Future<void> configure(String? sessionId, Map<String, String> labels) =>
      channel.invokeMethod<void>('configure', {'sessionId': sessionId, 'labels': labels});
  @override
  Future<void> synchronizeClock(DateTime serverTime, Duration roundTrip) => channel.invokeMethod<void>('clock', {
    'serverTimeMs': serverTime.millisecondsSinceEpoch,
    'ageMs': roundTrip.inMilliseconds,
  });
  @override
  Future<PushCallAction?> takeAction() async => PushCallAction.parse(await channel.invokeMethod<Object?>('takeAction'));
  @override
  Future<String?> currentSession() => channel.invokeMethod<String>('session');
  @override
  Future<void> acknowledge(PushCallAction action) =>
      channel.invokeMethod<void>('ackAction', {'deliveryId': action.deliveryId});
  @override
  Future<void> dismiss(String callId) => channel.invokeMethod<void>('dismiss', {'callId': callId});
  @override
  Future<void> incomingScreen(String callId, {required bool visible}) =>
      channel.invokeMethod<void>('incomingScreen', {'callId': callId, 'visible': visible});
  @override
  Future<PushChatAction?> takeChatAction() async =>
      PushChatAction.parse(await channel.invokeMethod<Object?>('takeChatAction'));
  @override
  Future<void> acknowledgeChat(PushChatAction action) =>
      channel.invokeMethod<void>('ackChatAction', {'deliveryId': action.deliveryId});
  Future<void> close() async {
    channel.setMethodCallHandler(null);
    await _changes.close();
  }
}

final callPushEnabledProvider = Provider<bool>((ref) {
  final env = ref.watch(appEnvironmentProvider);
  return env.flavor == 'dev' &&
      env.voiceCalls &&
      env.callPush &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;
});
final callPushPlatformProvider = Provider<CallPushPlatform>((ref) {
  final platform = AndroidCallPush();
  ref.onDispose(platform.close);
  return platform;
});

class CallPushSession extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? value) => state = value;
}

final callPushSessionProvider = NotifierProvider<CallPushSession, String?>(CallPushSession.new);

/// App lifetime registration; failures retry on resume and a bounded foreground timer.
class CallPushRegistration extends ConsumerStatefulWidget {
  const CallPushRegistration({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<CallPushRegistration> createState() => _CallPushRegistrationState();
}

class _CallPushRegistrationState extends ConsumerState<CallPushRegistration> with WidgetsBindingObserver {
  StreamSubscription<void>? _changes;
  Timer? _retry;
  Timer? _actionRetry;
  bool _dispatching = false;
  bool _dispatchAgain = false;
  int _chatRetryAttempts = 0;
  bool _running = false;
  bool _again = false;
  int _generation = 0;
  String? _registered;
  final _clockAge = Stopwatch();
  final _handled = <String>{};
  bool get _visible => !{
    AppLifecycleState.inactive,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.detached,
  }.contains(WidgetsBinding.instance.lifecycleState);
  bool get _eligible {
    final session = ref.read(sessionProvider);
    return session != null &&
        session.status == AccountStatus.active &&
        (session.onboardingStep == OnboardingStep.done || session.hostStage == HostOnboardingStage.active) &&
        !session.legalAcceptanceRequired;
  }

  @override
  void initState() {
    super.initState();
    if (!ref.read(callPushEnabledProvider)) return;
    WidgetsBinding.instance.addObserver(this);
    _changes = ref.read(callPushPlatformProvider).changes.listen((_) => _sync());
    ref.listenManual(sessionProvider, (previous, next) {
      _generation++;
      _registered = null;
      _actionRetry?.cancel();
      if (previous != null && !_eligible) {
        _handled.clear();
        ref.read(callPushSessionProvider.notifier).set(null);
        unawaited(ref.read(callPushPlatformProvider).configure(null, {}).catchError((Object _) {}));
      }
      _sync();
    });
    ref.listenManual(localeControllerProvider, (_, _) => _sync());
    ref.listenManual(callSessionTrackerProvider, (_, call) {
      if (call != null && call.status != CallStatus.ringing) {
        unawaited(ref.read(callPushPlatformProvider).dismiss(call.id).catchError((Object _) {}));
      }
    });
    _retry = Timer.periodic(const Duration(seconds: 30), (_) => _sync());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  void _sync() {
    if (!mounted || !_eligible || !_visible) return;
    _syncActions();
    if (_running) {
      _again = true;
      return;
    }
    unawaited(_register());
  }

  Future<void> _register() async {
    _running = true;
    final generation = _generation;
    try {
      final platform = ref.read(callPushPlatformProvider);
      final permissions = ref.read(devicePermissionsProvider);
      final notification = await permissions.status(AppPermission.notifications);
      if (!mounted || generation != _generation) return;
      final granted = notification == PermissionAnswer.granted;
      if (!granted) {
        ref.read(callPushSessionProvider.notifier).set(null);
        await platform.configure(null, {});
      }
      final token = granted ? await platform.token() : null;
      if (!mounted || generation != _generation || !_eligible) return;
      if (granted && token == null) return;
      final camera = await permissions.status(AppPermission.camera) == PermissionAnswer.granted;
      final microphone = await permissions.status(AppPermission.microphone) == PermissionAnswer.granted;
      if (!mounted || generation != _generation) return;
      final locale = ref.read(localeControllerProvider).languageCode;
      final fingerprint = '$token:$locale:$camera:$microphone:$granted';
      if (_registered == fingerprint && _clockAge.elapsed < const Duration(minutes: 30)) {
        return;
      }
      final deviceId = await ref.read(secureStoreProvider).deviceId();
      if (!mounted || generation != _generation) return;
      final dio = ref.read(dioProvider);
      final registrationClock = Stopwatch()..start();
      final registered = await dio.post<Map<String, dynamic>>(
        '/devices',
        data: {
          'device_id': deviceId,
          'platform': 'ANDROID',
          'app_version': ref.read(appVersionProvider),
          'push_token': token,
          'locale': locale,
        },
      );
      if (!mounted || generation != _generation || !_eligible) return;
      // Reuse the real permission endpoint. No permission prompt or fabricated availability.
      await dio.post<void>(
        '/users/permissions',
        data: {'camera': camera, 'microphone': microphone, 'notifications': granted},
      );
      if (!mounted || generation != _generation || !_eligible) return;
      if (!granted) {
        _registered = fingerprint;
        return;
      }
      final sessionId = registered.data?['session_id'];
      if (sessionId is! String) return;
      final l = lookupAppLocalizations(ref.read(localeControllerProvider));
      await platform.configure(sessionId, {
        'channel': l.permissionsNotifications,
        'voice': l.incomingVoiceCall,
        'video': l.incomingVideoCall,
        'answer': l.callControlAnswer,
        'decline': l.callDecline,
        'chatChannel': l.chatListTabChats,
        'chatMessage': l.chatPushMessage,
        'chatRequest': l.chatPushRequest,
      });
      final serverTime = DateTime.tryParse('${registered.data?['server_time']}');
      if (serverTime != null && platform is CallPushClock) {
        await (platform as CallPushClock).synchronizeClock(serverTime, registrationClock.elapsed);
      }
      _clockAge
        ..reset()
        ..start();
      if (!mounted || generation != _generation) {
        await platform.configure(null, {});
        return;
      }
      ref.read(callPushSessionProvider.notifier).set(sessionId);
      _registered = fingerprint;
    } on Object {
      // No token/credential logging. Resume and the foreground timer retry registration.
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        _sync();
      }
    }
  }

  void _syncActions({bool automaticRetry = false}) {
    if (!mounted || !_eligible || !_visible) return;
    if (!automaticRetry) _chatRetryAttempts = 0;
    if (_dispatching) {
      _dispatchAgain = true;
      return;
    }
    unawaited(_dispatchPending());
  }

  Future<void> _dispatchPending() async {
    _dispatching = true;
    _actionRetry?.cancel();
    final generation = _generation;
    final platform = ref.read(callPushPlatformProvider);
    PushCallAction? action;
    var retry = false;
    String key(PushCallAction a) => '${a.sessionId}:${a.deliveryId}';
    Future<void> finish(PushCallAction a) async {
      _handled.add(key(a));
      if (_handled.length > 100) _handled.remove(_handled.first);
      // Native clears only this delivery, so a newer Answer cannot be erased by
      // completion of an older Open request.
      await platform.acknowledge(a);
    }

    try {
      // Local native scope is available before token registration/network refresh.
      // GET still validates the current authenticated device/session on the server.
      action = await platform.takeAction();
      if (!mounted || generation != _generation) return;
      if (action == null) {
        retry = await _dispatchChat(platform, generation);
        return;
      }
      final session = await platform.currentSession();
      if (!mounted || generation != _generation || !_eligible) return;
      if (action.expired || session != action.sessionId || _handled.contains(key(action))) {
        await finish(action);
      } else if (!_visible || !await _handleAction(action, generation)) {
        retry = true;
      } else if (mounted && generation == _generation) {
        await finish(action);
      }
    } on ApiFailure catch (error) {
      if (mounted &&
          generation == _generation &&
          action != null &&
          ['CALL_NOT_FOUND', 'CALL_ALREADY_ENDED', 'CALL_DEVICE_MISMATCH'].contains(error.code)) {
        try {
          await finish(action);
        } on Object {
          retry = true;
        }
      } else {
        retry = true;
      }
    } on Object {
      // Leave the durable action untouched during network wake-up or registration
      // failures. Retry only inside its native, monotonic invitation lifetime.
      retry = action != null;
    } finally {
      _dispatching = false;
      if (mounted && _eligible) {
        if (_dispatchAgain) {
          _dispatchAgain = false;
          _syncActions();
        } else if (generation == _generation && retry) {
          if (action != null && !action.expired) {
            _actionRetry = Timer(const Duration(seconds: 1), () => _syncActions(automaticRetry: true));
          } else if (action == null && _chatRetryAttempts < 5) {
            // Chat taps outlive ringing invitations. Bound the wake-up retry burst; resume,
            // a native change or the foreground registration timer can retry the durable tap later.
            _chatRetryAttempts++;
            _actionRetry = Timer(const Duration(seconds: 1), () => _syncActions(automaticRetry: true));
          }
        }
      }
    }
  }

  Future<bool> _handleAction(PushCallAction action, int generation) async {
    final repository = ref.read(callsRepositoryProvider);
    final call = await repository.get(action.callId);
    if (!mounted || generation != _generation || !_eligible || !_visible) return false;
    if (action.expired ||
        call.ended ||
        call.status != CallStatus.ringing ||
        call.role != CallRole.host ||
        (action.action != 'decline' && ref.read(callDismissalsProvider).containsKey(call.id))) {
      return true;
    }
    if (action.action == 'decline') {
      ref.read(callDismissalsProvider)[call.id] = CallEndReason.declined;
      await repository.decline(call.id);
      return true;
    }
    ref.read(routerProvider).go(AppRoutes.screen('18', params: {'call': call.id, 'mode': call.kind.wire}));
    if (action.action == 'answer') {
      // Reuse the existing permission checks and exact server call mode.
      final provider = incomingControllerProvider(call.id);
      final ready = Completer<IncomingState>();
      final subscription = ref.listenManual(provider, (_, next) {
        if (next is! IncomingLoading && !ready.isCompleted) ready.complete(next);
      }, fireImmediately: true);
      try {
        final state = await ready.future.timeout(const Duration(seconds: 10));
        if (mounted && generation == _generation && _visible && state is IncomingRinging) {
          await ref.read(provider.notifier).accept();
          if (!mounted || generation != _generation || !_visible) return false;
          final accepted = ref.read(provider);
          // A fast accept can finish before the incoming screen mounts its listener.
          if (accepted is IncomingAccepted && !accepted.call.ended) {
            ref
                .read(routerProvider)
                .go(
                  AppRoutes.screen(
                    accepted.call.kind == CallKind.video ? '19' : '20',
                    params: {'call': accepted.call.id, 'mode': accepted.call.kind.wire},
                  ),
                );
          }
        }
      } finally {
        subscription.close();
      }
    }
    return true;
  }

  Future<bool> _dispatchChat(CallPushPlatform platform, int generation) async {
    if (platform is! ChatPushActions) return false;
    final chats = platform as ChatPushActions;
    PushChatAction? action;
    try {
      action = await chats.takeChatAction();
      if (action == null || !mounted || generation != _generation || !_eligible) return false;
      final session = await platform.currentSession();
      if (!mounted || generation != _generation || !_eligible) return false;
      if (session != action.sessionId) {
        await chats.acknowledgeChat(action);
        return false;
      }
      if (!_visible) return true;
      final response = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>(
            '/chats/${action.chatId}/messages',
            options: Options(extra: {'expectedAccountId': ref.read(chatAccountProvider)}),
          );
      if (!mounted || generation != _generation || !_eligible) return false;
      if (!_visible) return true;
      final meta = response.data?['chat'];
      if (meta is! Map || meta['id'] != action.chatId || !['HOST', 'USER'].contains(meta['viewer_role'])) {
        throw const ContractFailure('invalid chat notification target');
      }
      final pending = meta['viewer_role'] == 'HOST' && meta['state'] == 'REQUEST_PENDING';
      final router = ref.read(routerProvider);
      final current = router.state.uri;
      final target = AppRoutes.screen(
        pending ? '27' : '28',
        params: pending ? {'tab': 'requests'} : {'chat': action.chatId},
      );
      final alreadyVisible = pending
          ? current.path == '/screen/27' && current.queryParameters['tab'] == 'requests'
          : current.path == '/screen/28' && current.queryParameters['chat'] == action.chatId;
      if (!alreadyVisible) unawaited(router.push<void>(target));
      await chats.acknowledgeChat(action);
      return false;
    } on Object catch (failure) {
      if (!mounted || generation != _generation || !_eligible) return false;
      final error = AppFailure.from(failure);
      if (action != null && error is ApiFailure && [403, 404].contains(error.status)) {
        try {
          await chats.acknowledgeChat(action);
          return false;
        } on Object {
          return true;
        }
      }
      return true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync();
  }

  @override
  void dispose() {
    _generation++;
    _retry?.cancel();
    _actionRetry?.cancel();
    unawaited(_changes?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
