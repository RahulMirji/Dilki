import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/auth/data/auth_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_controller.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_screen.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_views.dart';
import 'package:dilki_mobile/features/host_onboarding/status/verification_success_mark.dart';
import 'package:dilki_mobile/features/host_onboarding/tutorial/host_tutorial_screen.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_screen.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as image;

import '../fixtures/host_tutorial/host_tutorial_fixtures.dart';
import '../support/frame_harness.dart';

Map<String, Object?> _session(String stage) => {
  'status': 'ACTIVE',
  'role': stage == 'ACTIVE' ? 'HOST' : 'USER',
  'intended_role': 'HOST',
  'onboarding_step': stage == 'ACTIVE' ? 'DONE' : 'HOST_VERIFICATION',
  'legal_acceptance_required': false,
  'strike_pending': false,
  'host_onboarding': {
    'stage': stage,
    'application_id': 'test-application',
    'verification_status': stage == 'PENDING' ? 'PENDING' : 'APPROVED',
    'languages_confirmed': true,
    'terms_accepted': stage == 'ACTIVE',
  },
};

class _Api implements HttpClientAdapter {
  bool approved = false;
  bool active = false;
  bool failAcceptance = true;
  bool failStatus = false;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions request, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    requests.add(request);
    expect(request.uri.path, startsWith('/v1/'));
    expect(request.headers['Authorization'], 'Bearer test-session');
    final Object response;
    switch (request.path) {
      case '/host/verification/status':
        if (failStatus) {
          failStatus = false;
          return ResponseBody.fromString(
            '{"error":{"code":"SERVICE_UNAVAILABLE"}}',
            503,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        response = {
          'status': approved ? 'APPROVED' : 'PENDING',
          'taking_longer': false,
          // Terms evidence alone must never bypass server-confirmed host activation.
          'tutorial_done': approved,
          'session': _session(approved ? 'APPROVED' : 'PENDING'),
        };
      case '/host/tutorial':
        response = sampleTutorialJson();
      case '/host/terms/accept':
        expect(request.method, 'POST');
        expect(request.data, {'version': '2.1'});
        if (failAcceptance) {
          failAcceptance = false;
          return ResponseBody.fromString(
            '{"error":{"code":"SERVICE_UNAVAILABLE"}}',
            503,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        active = true;
        response = {'session': _session('ACTIVE')};
      case '/shell/summary':
        expect(active, isTrue);
        response = {
          'nickname': 'Test host',
          'public_id': '90000001',
          'avatar_url': null,
          'diamond_balance': 0,
          'available_earnings': 0,
          'is_approved_host': true,
          'unread_chats': 0,
        };
      case '/host/availability':
        expect(active, isTrue);
        response = {
          'owned_by_this_device': false,
          'lease_id': '00000000-0000-4000-8000-000000000001',
          'expires_at': null,
          'server_time': '2026-11-28T00:00:00Z',
          'online': false,
          'on_call': false,
          'channels': {'voice': true, 'video': true, 'chat': true},
          'requirements': {
            'languages': ['English'],
            'terms_accepted': true,
            'languages_confirmed': true,
            'missing': <String>[],
          },
          'auto_offline': null,
        };
      case '/host/stats':
        expect(active, isTrue);
        response = {
          'available': false,
          'today': {'diamonds': 0, 'calls_completed': 0, 'talk_seconds': 0, 'missed_calls': 0},
        };
      default:
        throw StateError('Unexpected request ${request.method} ${request.path}');
    }
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Permissions implements DevicePermissions {
  @override
  Future<PermissionAnswer> status(AppPermission permission) async => PermissionAnswer.granted;
  @override
  Future<PermissionAnswer> request(AppPermission permission) async => PermissionAnswer.granted;
  @override
  Future<void> openSettings() async {}
}

class _Statuses implements HostStatusRepository {
  int calls = 0;
  bool approved = false;
  @override
  Future<VerificationStatus> status() async {
    calls++;
    return approved ? const VerificationApproved(tutorialDone: false) : const VerificationPending(takingLonger: false);
  }
}

Future<void> _preview(WidgetTester tester, String name) async {
  if (Platform.environment['HOST_COMPLETION_PREVIEWS'] != '1') return;
  final frame = await captureFrame(tester);
  await tester.runAsync(() async {
    final file = File('build/host-completion/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(image.encodePng(frame));
  });
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  for (final size in [const Size(320, 568), frameSize, const Size(448, 997)]) {
    testWidgets('every status card and action uses the standard 24px side margins at $size', (t) async {
      final notification = find.ancestor(of: find.text(en.pendingNotify), matching: find.byType(Stack)).first;
      final reason = find.byKey(const ValueKey('verification-rejection-reason'));
      final cases = <(String, Widget, Finder)>[
        ('pending', const PendingView(takingLonger: false, offline: false), notification),
        ('overdue', const PendingView(takingLonger: true, offline: false), notification),
        ('offline', const PendingView(takingLonger: false, offline: true), notification),
        ('approved', ApprovedView(onLaunch: () {}), find.byType(DilkiButton)),
        (
          'rejected',
          RejectedView(reason: RejectReason.livenessFailed, onReapply: () {}, onContactSupport: null),
          reason,
        ),
        (
          'cooldown',
          RejectedView(
            reason: RejectReason.livenessFailed,
            retryAt: DateTime(2100),
            onReapply: null,
            onContactSupport: null,
          ),
          reason,
        ),
        (
          'permanent',
          RejectedView(
            reason: RejectReason.duplicateAccount,
            permanent: true,
            onReapply: null,
            onContactSupport: () {},
          ),
          reason,
        ),
      ];
      for (final (name, view, surface) in cases) {
        await pumpFrame(t, Scaffold(body: view), size: size);
        final rect = t.getRect(surface);
        expect(rect.left, 24, reason: name);
        expect(rect.right, size.width - 24, reason: name);
        for (final button in find.byType(DilkiButton).evaluate()) {
          final bounds = t.getRect(find.byWidget(button.widget));
          expect(bounds.left, 24, reason: name);
          expect(bounds.right, size.width - 24, reason: name);
        }
        expect(t.takeException(), isNull, reason: name);
      }
    });
  }

  testWidgets('pending content is centered in the safe area and offers no guest exit', (t) async {
    await pumpFrame(t, const Scaffold(body: PendingView(takingLonger: false, offline: false)));
    final content = find.ancestor(of: find.text(en.pendingTitle), matching: find.byType(Column)).first;
    expect(t.getCenter(content).dy, closeTo((844 + 47 - 34) / 2, 1));
    expect(find.text(en.pendingExploreGuest), findsNothing);
    expect(t.takeException(), isNull);
    await _preview(t, 'pending');
  });

  testWidgets('pending host can cancel logout or confirm account sign-out without a guest exit', (t) async {
    var signedOut = 0;
    await pumpFrame(
      t,
      const HostStatusScreen(id: '10'),
      overrides: [
        hostStatusRepositoryProvider.overrideWithValue(_Statuses()),
        signOutProvider.overrideWithValue(() async {
          signedOut++;
        }),
        remoteConfigProvider.overrideWith(
          (_) async => const RemoteConfig(
            minSupportedVersion: '1.0.0',
            maintenance: Maintenance(active: false),
            features: {},
            otpLength: 6,
          ),
        ),
      ],
    );
    await t.pumpAndSettle();
    expect(find.text(en.pendingExploreGuest), findsNothing);
    await t.tap(find.text(en.settingsLogOut));
    await t.pumpAndSettle();
    expect(find.text(en.settingsLogOutTitle), findsOneWidget);
    await t.tap(find.text(en.settingsCancel));
    await t.pumpAndSettle();
    expect(signedOut, 0);
    await t.tap(find.text(en.settingsLogOut));
    await t.pumpAndSettle();
    await t.tap(find.byWidgetPredicate((w) => w is DilkiButton && w.label == en.settingsLogOut));
    await t.pumpAndSettle();
    expect(signedOut, 1);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('success presents original artwork, completion mark and setup action', (t) async {
    var continued = false;
    await pumpFrame(t, Scaffold(body: ApprovedView(onLaunch: () => continued = true)));
    expect(find.text(en.resultVerified), findsOneWidget);
    expect(find.byType(VerificationSuccessMark), findsOneWidget);
    expect(t.widget<Opacity>(find.byKey(const ValueKey('verification-illustration'))).opacity, 1);
    expect(find.byKey(const ValueKey('verification-overlay')), findsNothing);
    expect(find.text(en.resultLaunchDashboard), findsNothing);
    await _preview(t, 'approved');
    await t.tap(find.text(en.resultContinueSetup));
    expect(continued, isTrue);
    expect(t.takeException(), isNull);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('status screens scroll safely on small screens with large ${locale.languageCode} text', (t) async {
      for (final approved in [false, true]) {
        await pumpFrame(
          t,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.8)),
              child: Scaffold(
                body: approved ? ApprovedView(onLaunch: () {}) : const PendingView(takingLonger: true, offline: true),
              ),
            ),
          ),
          size: const Size(320, 568),
          locale: locale,
        );
        expect(t.takeException(), isNull);
        if (approved) {
          final label = lookupAppLocalizations(locale).resultContinueSetup;
          await t.ensureVisible(find.text(label));
          await t.pumpAndSettle();
          expect(t.getRect(find.text(label)).bottom, lessThan(568 - 34));
          expect(t.takeException(), isNull);
          if (locale.languageCode == 'en') await _preview(t, 'approved-small-large-text');
        }
      }
    });
  }

  testWidgets('verification ring, solid success badge and immediate illustration handoff preserve layout', (t) async {
    await pumpFrame(t, Scaffold(body: ApprovedView(onLaunch: () {})), reduceMotion: false);
    final overlay = find.byKey(const ValueKey('verification-overlay'));
    double illustrationOpacity() => t.widget<Opacity>(find.byKey(const ValueKey('verification-illustration'))).opacity;
    final titleRect = t.getRect(find.text(en.resultVerified));
    final actionRect = t.getRect(find.text(en.resultContinueSetup));
    expect(illustrationOpacity(), 1);
    expect(find.byKey(const ValueKey('verification-progress')), findsOneWidget);
    expect(overlay, findsNothing);
    await t.pump(const Duration(milliseconds: 750));
    await _preview(t, 'approval-verifying');
    await t.pump(const Duration(milliseconds: 750));
    expect(illustrationOpacity(), 0);
    expect(find.byKey(const ValueKey('verification-progress')), findsNothing);
    expect(overlay, findsOneWidget);
    await t.pump(const Duration(milliseconds: 300));
    final badge = t.widget<DecoratedBox>(overlay).decoration as BoxDecoration;
    expect(badge.color, AppColors.success);
    expect(badge.shape, BoxShape.circle);
    expect(badge.border, isNull);
    final check = t.widget<LucideIcon>(find.descendant(of: overlay, matching: find.byType(LucideIcon)));
    expect(check.glyph, LucideGlyph.check);
    expect(check.color, AppColors.white);
    expect(find.descendant(of: overlay, matching: find.byType(Image)), findsNothing);
    expect(t.getSize(overlay), const Size(176, 176));
    expect(t.getCenter(overlay), t.getCenter(find.byType(VerificationSuccessMark)));
    await _preview(t, 'approval-overlay');
    await t.pump(const Duration(milliseconds: 1190));
    expect(illustrationOpacity(), 0);
    expect(overlay, findsOneWidget);
    expect(t.getRect(find.text(en.resultVerified)), titleRect);
    expect(t.getRect(find.text(en.resultContinueSetup)), actionRect);
    // The completed badge switches to the illustration within this 10 ms frame, with no fade or loading gap.
    await t.pump(const Duration(milliseconds: 10));
    expect(overlay, findsNothing);
    expect(illustrationOpacity(), 1);
    expect(t.getRect(find.text(en.resultVerified)), titleRect);
    expect(t.getRect(find.text(en.resultContinueSetup)), actionRect);
    await _preview(t, 'approval-revealed');
    t.element(find.byType(ApprovedView)).markNeedsBuild();
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    expect(overlay, findsNothing);
    expect(illustrationOpacity(), 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('pending polling pauses in background and checks immediately on resume', (t) async {
    final statuses = _Statuses();
    final container = ProviderContainer(overrides: [hostStatusRepositoryProvider.overrideWithValue(statuses)]);
    final subscription = container.listen(hostStatusControllerProvider, (_, next) {});
    addTearDown(() {
      subscription.close();
      container.dispose();
    });
    await t.pump();
    expect(container.read(hostStatusControllerProvider), isA<VerificationPending>());
    final controller = container.read(hostStatusControllerProvider.notifier);
    controller.setActive(false);
    await t.pump(const Duration(minutes: 1));
    expect(statuses.calls, 1);
    statuses.approved = true;
    controller.setActive(true);
    await t.pump();
    expect(container.read(hostStatusControllerProvider), isA<VerificationApproved>());
    await t.pump(const Duration(minutes: 1));
    expect(statuses.calls, 2);
  });

  testWidgets('approval poll, success, terms retry and active dashboard use real repositories', (t) async {
    final api = _Api();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1', headers: {'Authorization': 'Bearer test-session'}))
      ..httpClientAdapter = api;
    final container = ProviderContainer(
      overrides: [
        dioProvider.overrideWithValue(dio),
        onlineProvider.overrideWith((ref) => Stream.value(true)),
        devicePermissionsProvider.overrideWithValue(_Permissions()),
        remoteConfigProvider.overrideWith(
          (ref) async => const RemoteConfig(
            minSupportedVersion: '1.0.0',
            maintenance: Maintenance(active: false),
            features: {},
            otpLength: 6,
          ),
        ),
      ],
    );
    container.read(sessionProvider.notifier).set(SessionInfo.fromJson(Json.of(_session('PENDING'))));
    final refresh = ValueNotifier(0);
    final subscription = container.listen(sessionProvider, (_, next) => refresh.value++);
    final router = GoRouter(
      initialLocation: '/screen/10',
      refreshListenable: refresh,
      redirect: (context, state) => sessionRedirect(container.read(sessionProvider), state.uri),
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (context, state) => switch (state.pathParameters['id']) {
            '10' => const HostStatusScreen(id: '10'),
            '11' => const HostStatusScreen(id: '11'),
            '11A' => const HostTutorialScreen(),
            '24' => const DashboardScreen(),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
    addTearDown(() {
      subscription.close();
      router.dispose();
      refresh.dispose();
      container.dispose();
      dio.close();
    });
    t.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await loadAppFonts();
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildAppTheme(),
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(en.pendingTitle), findsOneWidget);
    api.failStatus = true;
    await t.pump(HostStatusController.pollEvery);
    await t.pumpAndSettle();
    expect(find.text(en.pendingTitle), findsOneWidget);
    api.approved = true;
    await t.pump(HostStatusController.pollEvery);
    await t.pumpAndSettle();
    await settleAssets(t);
    expect(find.text(en.resultVerified), findsOneWidget);
    expect(api.requests.where((r) => r.path == '/host/terms/accept'), isEmpty);
    expect(api.requests.where((r) => r.path == '/host/availability'), isEmpty);
    await t.tap(find.text(en.resultContinueSetup));
    await t.pumpAndSettle();
    expect(find.byType(HostTutorialScreen), findsOneWidget);
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel(RegExp('I accept the')));
    await t.pumpAndSettle();
    await t.tap(find.text(en.tutorialProceed));
    await t.pumpAndSettle();
    expect(api.active, isFalse);
    expect(find.byType(HostTutorialScreen), findsOneWidget);
    await t.tap(find.text(en.tutorialProceed));
    await t.pumpAndSettle();
    expect(container.read(sessionProvider)!.hostStage, HostOnboardingStage.active);
    expect(find.byType(DashboardScreen), findsOneWidget);
    for (final path in ['/shell/summary', '/host/availability', '/host/stats']) {
      expect(api.requests.where((r) => r.path == path), isNotEmpty);
    }
    expect(api.requests.where((r) => r.path == '/host/availability').every((r) => r.method == 'GET'), isTrue);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
