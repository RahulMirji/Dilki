import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/hosts/hosts_fixtures.dart';
import '../support/frame_harness.dart';

Future<void> _pump(
  WidgetTester t,
  HostProfileState state, {
  bool online = true,
  Locale locale = const Locale('en'),
  VoidCallback? onRetry,
  VoidCallback? onBack,
  ValueChanged<CallMode>? onCall,
  Size size = frameSize,
}) async {
  final controller = ScrollController();
  addTearDown(controller.dispose);
  await pumpFrame(
    t,
    Scaffold(
      body: HostProfileView(
        state: state,
        online: online,
        scrollController: controller,
        photoOf: (_) => null,
        onBack: onBack ?? () {},
        onFavorite: () {},
        onMore: () {},
        onPlayIntro: () {},
        onReadMore: () {},
        onMessage: () {},
        onCall: onCall ?? (_) {},
        onRetry: onRetry ?? () {},
      ),
    ),
    locale: locale,
    size: size,
  );
}

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('profile cooldown keeps one disabled retry and a working Back in ${locale.languageCode}', (t) async {
      final l = lookupAppLocalizations(locale);
      var retries = 0, backs = 0;
      Future<void> pump(int seconds) => _pump(
        t,
        HostProfileState(load: const ProfileFailed(), retrySeconds: seconds),
        locale: locale,
        onRetry: () => retries++,
        onBack: () => backs++,
      );

      await pump(30);
      expect(find.text(l.failureRateLimitBody('00:30')), findsOneWidget);
      expect(find.text(l.hostsVoice), findsNothing);
      expect(find.text(l.hostsVideo), findsNothing);
      expect(find.byType(Skeleton), findsNothing);
      final retry = find.widgetWithText(DilkiButton, l.failureRetryIn('00:30'));
      expect(retry, findsOneWidget);
      expect(t.widget<DilkiButton>(retry).onPressed, isNull);
      await t.tap(find.text(l.failureRetryIn('00:30')));
      expect(retries, 0);
      await t.tap(find.widgetWithText(DilkiButton, l.hostsBack));
      expect(backs, 1);

      await pump(0);
      expect(find.text(l.hostsProfileLoadFailedTitle), findsOneWidget);
      expect(find.text(l.hostsProfileError), findsOneWidget);
      await t.tap(find.text(l.hostsTryAgain));
      expect(retries, 1);
      expect(t.takeException(), isNull);
    });
  }

  for (final failure in <AppFailure>[
    const NetworkFailure(),
    const NetworkFailure(timedOut: true),
    const ApiFailure(status: 403, code: 'FORBIDDEN'),
    const ApiFailure(status: 404, code: 'NOT_FOUND'),
    const ApiFailure(status: 429, code: 'RATE_LIMITED'),
    const ApiFailure(status: 503, code: 'UNAVAILABLE'),
  ]) {
    testWidgets('profile failure explains $failure and offers a working Back', (t) async {
      final l = lookupAppLocalizations(const Locale('en'));
      var backs = 0;
      await _pump(
        t,
        HostProfileState(load: ProfileFailed(failure: failure)),
        onBack: () => backs++,
        size: const Size(320, 640),
      );
      final message = FailureMessage.resolve(l, failure: failure, title: l.hostsProfileLoadFailedTitle, online: true);
      expect(find.text(message.body), findsOneWidget);
      expect(find.text(l.hostsTryAgain), message.retryable ? findsOneWidget : findsNothing);
      expect(find.byType(Skeleton), findsNothing);
      expect(find.text(l.hostsVoice), findsNothing);
      await t.ensureVisible(find.widgetWithText(DilkiButton, l.hostsBack));
      await t.tap(find.widgetWithText(DilkiButton, l.hostsBack));
      expect(backs, 1);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('profile call controls disable for device offline, uncertainty, cooldown, refresh and host status', (
    t,
  ) async {
    final l = lookupAppLocalizations(const Locale('en'));
    var calls = 0;
    for (final scenario in [
      (false, HostProfileState(load: ProfileReady(sampleProfile()))),
      (true, HostProfileState(load: ProfileReady(sampleProfile()), presenceUncertain: true)),
      (true, HostProfileState(load: ProfileReady(sampleProfile()), retrySeconds: 3)),
      (true, HostProfileState(load: ProfileReady(sampleProfile()), refreshing: true)),
      (true, HostProfileState(load: ProfileReady(sampleProfile(status: HostStatus.busy)))),
      (true, HostProfileState(load: ProfileReady(sampleProfile(status: HostStatus.offline)))),
    ]) {
      await _pump(t, scenario.$2, online: scenario.$1, onCall: (_) => calls++);
      for (final label in [l.hostsVoice, l.hostsVideo]) {
        final button = find.widgetWithText(DilkiButton, label);
        expect(t.widget<DilkiButton>(button).onPressed, isNull);
        await t.tap(button);
      }
      expect(calls, 0);
    }
    await _pump(t, HostProfileState(load: ProfileReady(sampleProfile(video: false))), onCall: (_) => calls++);
    expect(t.widget<DilkiButton>(find.widgetWithText(DilkiButton, l.hostsVoice)).onPressed, isNotNull);
    expect(t.widget<DilkiButton>(find.widgetWithText(DilkiButton, l.hostsVideo)).onPressed, isNull);
    await t.tap(find.widgetWithText(DilkiButton, l.hostsVoice));
    expect(calls, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('failed refresh keeps profile data, explains the cause and disables calls', (t) async {
    final l = lookupAppLocalizations(const Locale('en'));
    await _pump(
      t,
      HostProfileState(
        load: ProfileReady(sampleProfile()),
        presenceUncertain: true,
        failure: const NetworkFailure(timedOut: true),
      ),
    );
    expect(find.textContaining('Priya'), findsWidgets);
    expect(find.text(l.failureTimeoutBody), findsOneWidget);
    expect(t.widget<DilkiButton>(find.widgetWithText(DilkiButton, l.hostsVoice)).onPressed, isNull);
    expect(find.byType(Skeleton), findsNothing);
    expect(t.takeException(), isNull);
  });
}
