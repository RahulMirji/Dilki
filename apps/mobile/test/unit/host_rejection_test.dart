import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/config/remote_config.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/host_onboarding/data/host_status_repository.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_controller.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_screen.dart';
import 'package:dilki_mobile/features/host_onboarding/status/host_status_views.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/frame_harness.dart';

const _titles = {
  RejectReason.poorLighting: 'Poor lighting',
  RejectReason.scriptMismatch: 'Script does not match',
  RejectReason.livenessFailed: 'Liveness check failed',
  RejectReason.faceNotVisible: 'Face is not clearly visible',
  RejectReason.suspectedMinor: 'Applicant may be under 18',
  RejectReason.duplicateAccount: 'Duplicate account',
};

Map<String, Object?> _reply({
  RejectReason reason = RejectReason.livenessFailed,
  bool permanent = false,
  bool canReapply = true,
  int? retryAfter,
}) => {
  'status': 'REJECTED',
  'reason': reason.wire,
  'permanent': permanent,
  'can_reapply': canReapply,
  'retry_after': retryAfter,
};

class _Api implements HttpClientAdapter {
  bool pending = true;
  bool canReapply = true;
  int? retryAfter;
  int requests = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions request, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    expect(request.path, '/host/verification/status');
    requests++;
    return ResponseBody.fromString(
      jsonEncode(
        pending
            ? {'status': 'PENDING', 'taking_longer': false}
            : _reply(canReapply: canReapply, retryAfter: retryAfter),
      ),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Cooldowns implements HostStatusRepository {
  bool canReapply = false;
  int requests = 0;

  @override
  Future<VerificationStatus> status() async {
    requests++;
    return VerificationRejected(
      RejectReason.livenessFailed,
      canReapply: canReapply,
      retryAt: canReapply ? null : DateTime.now().add(const Duration(seconds: 2)),
    );
  }
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  for (final entry in _titles.entries) {
    testWidgets('API reason ${entry.key.wire} displays its title and recording guidance', (t) async {
      final result = VerificationStatus.fromJson(Json(_reply(reason: entry.key))) as VerificationRejected;
      var recorded = false;
      await pumpFrame(
        t,
        Scaffold(
          body: RejectedView(reason: result.reason, onReapply: () => recorded = true, onContactSupport: null),
        ),
      );
      expect(find.text(en.resultReasonLabel), findsOneWidget);
      expect(find.text('Check the reason below before recording a new video.'), findsNothing);
      expect(find.text(entry.value), findsOneWidget);
      expect(find.text(RejectedView.reasonText(en, entry.key)), findsOneWidget);
      final card = t.getRect(find.byKey(const ValueKey('verification-rejection-reason')));
      final button = t.getRect(find.byType(DilkiButton));
      expect(button.top - card.bottom, 16);
      expect(button.bottom, lessThan(844 - 34));
      expect(t.widget<DilkiButton>(find.byType(DilkiButton)).kind, DilkiButtonKind.coral);
      final content = find.ancestor(of: find.text(en.resultRejectedTitle), matching: find.byType(Column)).first;
      expect(t.getCenter(content).dy, closeTo((844 + 47 - 34) / 2, 1));
      await t.tap(find.text(en.resultReapply));
      expect(recorded, isTrue);
      expect(t.takeException(), isNull);
    });

    testWidgets('permanent ${entry.key.wire} retains the admin reason and offers support only', (t) async {
      final result =
          VerificationStatus.fromJson(Json(_reply(reason: entry.key, permanent: true, canReapply: false)))
              as VerificationRejectedPermanently;
      var contacted = false;
      await pumpFrame(
        t,
        Scaffold(
          body: RejectedView(
            reason: result.reason,
            permanent: true,
            onReapply: null,
            onContactSupport: () => contacted = true,
          ),
        ),
      );
      expect(find.text(entry.value), findsOneWidget);
      expect(find.text(en.resultPermanentTitle), findsOneWidget);
      expect(find.text(en.resultReapply), findsNothing);
      expect(find.text(RejectedView.reasonText(en, entry.key)), findsNothing);
      await t.tap(find.text(en.resultContactSupport));
      expect(contacted, isTrue);
      expect(t.takeException(), isNull);
    });
  }

  test('rejection parser rejects missing and unknown reason codes instead of showing another reason', () {
    for (final permanent in [false, true]) {
      for (final reason in [null, 'UNKNOWN_REASON']) {
        expect(
          () => VerificationStatus.fromJson(Json({..._reply(permanent: permanent), 'reason': reason})),
          throwsA(isA<ContractFailure>()),
        );
      }
    }
  });

  testWidgets('cooldown displays server retry time and disables recording', (t) async {
    final before = DateTime.now();
    final result =
        VerificationStatus.fromJson(Json(_reply(canReapply: false, retryAfter: 7200))) as VerificationRejected;
    expect(result.canReapply, isFalse);
    expect(result.retryAt!.difference(before).inSeconds, closeTo(7200, 1));
    await pumpFrame(
      t,
      Scaffold(
        body: RejectedView(reason: result.reason, retryAt: result.retryAt, onReapply: null, onContactSupport: null),
      ),
    );
    expect(t.widget<DilkiButton>(find.byType(DilkiButton)).onPressed, isNull);
    expect(find.textContaining('You can record again after'), findsOneWidget);
    expect(find.text(en.resultRetryUnavailable), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('rejection remains readable and actionable with large ${locale.languageCode} text', (t) async {
      final l = lookupAppLocalizations(locale);
      for (final mode in ['retry', 'permanent', 'cooldown']) {
        final permanent = mode == 'permanent';
        final cooldown = mode == 'cooldown';
        await pumpFrame(
          t,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.8)),
              child: Scaffold(
                body: RejectedView(
                  reason: RejectReason.livenessFailed,
                  permanent: permanent,
                  retryAt: cooldown ? DateTime(2100, 1, 2, 13, 30) : null,
                  onReapply: cooldown ? null : () {},
                  onContactSupport: () {},
                ),
              ),
            ),
          ),
          size: const Size(320, 568),
          locale: locale,
        );
        expect(find.text(l.resultReasonLivenessFailedTitle), findsOneWidget);
        expect(t.takeException(), isNull);
        final action = find.text(permanent ? l.resultContactSupport : l.resultReapply);
        await t.ensureVisible(action);
        await t.pumpAndSettle();
        expect(t.getRect(action).bottom, lessThan(568 - 34));
        if (cooldown) {
          expect(t.widget<DilkiButton>(find.byType(DilkiButton)).onPressed, isNull);
          expect(find.text(l.resultRetryUnavailable), findsNothing);
          expect(find.textContaining('2100'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
      }
    });
  }

  testWidgets('real status transport moves pending to rejection and reopens the existing verification route', (
    t,
  ) async {
    final api = _Api();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'))..httpClientAdapter = api;
    final repository = HostStatusRemote(dio);
    final router = GoRouter(
      initialLocation: '/screen/10',
      routes: [
        GoRoute(
          path: '/screen/:id',
          builder: (_, state) {
            final id = state.pathParameters['id']!;
            return id == '07' ? const Scaffold(body: Text('recording-start')) : HostStatusScreen(id: id);
          },
        ),
      ],
    );
    addTearDown(() {
      router.dispose();
      dio.close();
    });
    await loadAppFonts();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          hostStatusRepositoryProvider.overrideWithValue(repository),
          remoteConfigProvider.overrideWith(
            (_) async => const RemoteConfig(
              minSupportedVersion: '1.0.0',
              maintenance: Maintenance(active: false),
              features: {},
              otpLength: 6,
            ),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: buildAppTheme(),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(en.pendingTitle), findsOneWidget);
    api.pending = false;
    await t.pump(HostStatusController.pollEvery);
    await t.pumpAndSettle();
    await settleAssets(t);
    expect(find.text(en.resultReasonLivenessFailedTitle), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/screen/11');
    await t.tap(find.text(en.resultReapply));
    await t.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/screen/07');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('retry deadline triggers an authoritative status refresh', (t) async {
    final repository = _Cooldowns();
    final container = ProviderContainer(overrides: [hostStatusRepositoryProvider.overrideWithValue(repository)]);
    final subscription = container.listen(hostStatusControllerProvider, (_, _) {});
    addTearDown(() {
      subscription.close();
      container.dispose();
    });
    await container.read(hostStatusControllerProvider.notifier).refresh();
    expect((container.read(hostStatusControllerProvider) as VerificationRejected).canReapply, isFalse);
    repository.canReapply = true;
    await t.pump(const Duration(seconds: 3));
    expect((container.read(hostStatusControllerProvider) as VerificationRejected).canReapply, isTrue);
    expect(repository.requests, 2);
  });
}
