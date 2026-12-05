import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_view.dart';
import 'package:dilki_mobile/features/verification/video/video_view.dart';
import 'package:dilki_mobile/features/verification/video/video_viewfinder.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void noop() {}
Future<void> refresh() async {}
const failure = ApiFailure(status: 503, code: 'UNAVAILABLE');

void expectCentered(WidgetTester t) {
  final area = t.getRect(find.byType(FailureStateRegion));
  final panel = t.getRect(find.byType(FailureStateCard));
  expect(panel.center.dx, closeTo(area.center.dx, 0.1));
  expect(panel.center.dy, closeTo(area.center.dy, 0.1));
}

void main() {
  for (final size in [const Size(320, 568), frameSize, const Size(448, 997)]) {
    for (final page in ['home', 'profile', 'upload', 'paused', 'prepare', 'setup']) {
      testWidgets('$page error centers in its parent at $size', (t) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        final Widget view = switch (page) {
          'home' => HomeView(
            name: null,
            initial: 'A',
            avatar: null,
            balance: null,
            feed: null,
            notice: HomeNotice.error,
            filterCount: 0,
            image: (_) => null,
            onAvatar: noop,
            onBalance: noop,
            onFilters: noop,
            onBanner: (_) {},
            onHost: (_) {},
            onCall: (_, _) {},
            onMessage: (_) {},
            onQuickMatch: noop,
            onRefresh: refresh,
            onNearEnd: noop,
            scrollController: scroll,
            failure: failure,
          ),
          'profile' => HostProfileView(
            state: const HostProfileState(load: ProfileFailed(failure: failure)),
            online: true,
            scrollController: scroll,
            photoOf: (_) => null,
            onBack: noop,
            onFavorite: noop,
            onMore: noop,
            onPlayIntro: noop,
            onReadMore: noop,
            onMessage: noop,
            onCall: (_) {},
            onRetry: noop,
          ),
          _ => VideoView(
            camera: const ColoredBox(color: Colors.black),
            ring: 0,
            remaining: null,
            recording: false,
            playButton: false,
            banner: switch (page) {
              'paused' => VideoBanner.uploadPaused,
              'prepare' => VideoBanner.preparationFailed,
              _ => VideoBanner.uploadFailed,
            },
            prompt: null,
            checks: null,
            actions: page == 'setup' ? const VideoActionsRetrySetup(enabled: true) : const VideoActionsTryAgain(),
            showBack: true,
            onBack: noop,
            onStart: noop,
            onCancel: noop,
            onSubmit: noop,
            onRetake: noop,
            onTryAgain: noop,
            failure: failure,
            online: true,
          ),
        };
        await pumpFrame(t, Scaffold(body: view), size: size);
        final region = t.getRect(find.byType(FailureStateRegion));
        final panel = t.getRect(find.byType(FailureStateCard));
        if (panel.height + 48 <= region.height) {
          expectCentered(t);
        } else {
          final retry = find.byWidgetPredicate((w) => w is DilkiButton && w.kind == DilkiButtonKind.primary);
          await t.ensureVisible(retry);
          expect(retry, findsOneWidget);
        }
        if (page != 'home' && page != 'profile') expect(find.byType(VideoCapturePreview), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  }
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('centered recovery scrolls with large ${locale.languageCode} text', (t) async {
      final l = lookupAppLocalizations(locale);
      var retries = 0, backs = 0;
      t.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpFrame(
        t,
        Scaffold(
          body: SafeArea(
            child: FailureStateRegion(
              child: FailureStateCard(
                title: l.hostsProfileLoadFailedTitle,
                failure: failure,
                onRetry: () => retries++,
                onBack: () => backs++,
              ),
            ),
          ),
        ),
        size: const Size(320, 568),
        locale: locale,
      );
      final retry = find.widgetWithText(DilkiButton, l.systemRetry);
      await t.ensureVisible(retry);
      await t.tap(retry);
      final back = find.widgetWithText(DilkiButton, l.back);
      await t.ensureVisible(back);
      await t.tap(back);
      expect(retries, 1);
      expect(backs, 1);
      expect(t.takeException(), isNull);
    });
  }
}
