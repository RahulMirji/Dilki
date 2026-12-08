import 'package:dilki_mobile/app/router.dart';
import 'package:dilki_mobile/app/screen_registry.dart';
import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_info.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_view.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_reference_style.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_view.dart';
import 'package:dilki_mobile/features/startup/startup.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void main() {
  for (final (home, profile, role) in [
    ('24', '26', UserRole.host),
    ('13', '40', UserRole.user),
    ('69', '26', UserRole.host),
  ]) {
    testWidgets('$home owns its header and canvas while other pages keep Back in place', (tester) async {
      final originals = {
        for (final id in [home, profile, if (home == '69') '24']) id: screenBuilders[id]!,
      };
      addTearDown(() => screenBuilders.addAll(originals));
      if (home == '69') screenBuilders['24'] = (_) => const SizedBox.expand();
      screenBuilders[home] = (_) => home == '24'
          ? DashboardView(
              state: const DashboardFailed(),
              name: 'Test host',
              avatar: null,
              initial: 'T',
              deviceOnline: true,
              onAvatar: () {},
              onMaster: (_) {},
              onChannel: (_, _) {},
              onRetry: () {},
            )
          : home == '69'
          ? LeaderboardView(
              state: const LeaderboardLoading(),
              image: (_) => null,
              onRetry: () {},
              onRefresh: () async {},
            )
          : const DilkiBackground(child: Center(child: Text('User home')));
      screenBuilders[profile] = (_) => const DilkiBackground(child: Center(child: Text('Profile')));
      final container = ProviderContainer(overrides: [startupProvider.overrideWith((ref) async => OpenScreen(home))]);
      addTearDown(container.dispose);
      container
          .read(sessionProvider.notifier)
          .set(
            SessionInfo(
              status: AccountStatus.active,
              role: role,
              onboardingStep: OnboardingStep.done,
              legalAcceptanceRequired: false,
              strikePending: false,
            ),
          );
      await container.read(startupProvider.future);
      final router = container.read(routerProvider);
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1
        ..padding = const FakeViewPadding(top: 47, bottom: 34)
        ..viewPadding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      await loadAppFonts();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: const [Locale('en')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      router.go('/screen/$profile');
      await tester.pumpAndSettle();
      final backRect = tester.getRect(find.byType(TopBarButton));
      expect(backRect.topLeft, const Offset(12, 51));
      expect(backRect.size, const Size(48, 48));

      final popped = router.push<void>('/screen/$home?from=profile');
      await tester.pumpAndSettle();
      expect(router.canPop(), isTrue);
      expect(find.byType(TopBarButton), findsNothing);
      if (home == '24') {
        // No fallback cloud or second canvas above the dashboard's own painter.
        expect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CloudPainter), findsNothing);
        expect(tester.getRect(find.byType(DashboardView)), const Rect.fromLTWH(0, 0, 390, 844));
        expect(tester.getTopLeft(find.byType(DilkiAvatar)).dy, 50);
      }
      if (home == '69') {
        expect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is CloudPainter), findsNothing);
        final canvas = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is LeaderboardReferenceBackdrop);
        expect(tester.getRect(canvas), const Rect.fromLTWH(0, 0, 390, 844));
      }
      router.pop();
      await popped;
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(TopBarButton)), backRect);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
