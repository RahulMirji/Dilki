import 'dart:async';

import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/calls/data/call_session_tracker.dart';
import 'package:dilki_mobile/features/calls/data/calls_repository.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_controller.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Native stores only this non-secret session identity, never an access/refresh token.
class PushCallAction {
  const PushCallAction(this.callId, this.sessionId, this.action, this.expires);
  final String callId;
  final String sessionId;
  final String action;
  final DateTime expires;
  static PushCallAction? parse(Object? value) {
    if (value is! Map) return null;
    final id = value['callId'], session = value['sessionId'], action = value['action'], expires = value['expires'];
    final uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
    if (id is! String ||
        !uuid.hasMatch(id) ||
        session is! String ||
        !uuid.hasMatch(session) ||
        !['answer', 'decline', 'open'].contains(action) ||
        expires is! int) {
      return null;
    }
    return PushCallAction(id, session, action as String, DateTime.fromMillisecondsSinceEpoch(expires));
  }
}

abstract interface class CallPushPlatform {
  Stream<void> get changes;
  Future<String?> token();
  Future<void> configure(String? sessionId, Map<String, String> labels);
  Future<PushCallAction?> takeAction();
  Future<void> dismiss(String callId);
}

/// The full incoming page replaces a heads-up alert only while it is actually visible.
abstract interface class CallPushPresentation {
  Future<void> incomingScreen(String callId, {required bool visible});
}

class AndroidCallPush implements CallPushPlatform, CallPushPresentation {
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
  Future<PushCallAction?> takeAction() async => PushCallAction.parse(await channel.invokeMethod<Object?>('takeAction'));
  @override
  Future<void> dismiss(String callId) => channel.invokeMethod<void>('dismiss', {'callId': callId});
  @override
  Future<void> incomingScreen(String callId, {required bool visible}) =>
      channel.invokeMethod<void>('incomingScreen', {'callId': callId, 'visible': visible});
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
  bool _running = false;
  bool _again = false;
  int _generation = 0;
  String? _registered;
  final _handled = <String>{};
  bool get _visible => !{
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.detached,
  }.contains(WidgetsBinding.instance.lifecycleState);
  bool get _eligible {
    final session = ref.read(sessionProvider);
    return session != null &&
        session.role == UserRole.host &&
        session.status == AccountStatus.active &&
        session.hostStage == HostOnboardingStage.active &&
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
      if (_registered == fingerprint) {
        final sessionId = ref.read(callPushSessionProvider);
        if (sessionId != null) await _dispatchPending(platform, sessionId, generation);
        return;
      }
      final deviceId = await ref.read(secureStoreProvider).deviceId();
      if (!mounted || generation != _generation) return;
      final dio = ref.read(dioProvider);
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
      });
      if (!mounted || generation != _generation) {
        await platform.configure(null, {});
        return;
      }
      ref.read(callPushSessionProvider.notifier).set(sessionId);
      _registered = fingerprint;
      await _dispatchPending(platform, sessionId, generation);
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

  Future<void> _dispatchPending(CallPushPlatform platform, String sessionId, int generation) async {
    final action = await platform.takeAction();
    if (!mounted ||
        generation != _generation ||
        !_visible ||
        action == null ||
        action.sessionId != sessionId ||
        !action.expires.isAfter(DateTime.now())) {
      return;
    }
    final key = '${action.callId}:${action.action}';
    if (!_handled.add(key)) return;
    if (_handled.length > 100) _handled.remove(_handled.first);
    await _handleAction(action, generation);
  }

  Future<void> _handleAction(PushCallAction action, int generation) async {
    final repository = ref.read(callsRepositoryProvider);
    final call = await repository.get(action.callId);
    if (!mounted ||
        generation != _generation ||
        !_eligible ||
        !_visible ||
        call.ended ||
        call.status != CallStatus.ringing ||
        call.role != CallRole.host ||
        ref.read(callDismissalsProvider).containsKey(call.id)) {
      return;
    }
    if (action.action == 'decline') {
      ref.read(callDismissalsProvider)[call.id] = CallEndReason.declined;
      await repository.decline(call.id);
      return;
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
          if (!mounted || generation != _generation || !_visible) return;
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
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sync();
  }

  @override
  void dispose() {
    _generation++;
    _retry?.cancel();
    unawaited(_changes?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
