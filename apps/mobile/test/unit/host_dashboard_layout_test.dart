import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/before_online_sheet.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_view.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/onboarding/permissions/device_permissions.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/power_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// Reference previews include the soft shadows used in the production screen.
class _DashboardTestBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

void main() {
  _DashboardTestBinding();
  final captureKey = GlobalKey();
  const availability = HostAvailability(
    online: false,
    onCall: false,
    voice: true,
    video: true,
    chat: false,
    requirements: HostRequirements(languages: ['English', 'Hindi'], termsAccepted: true),
    autoOffline: null,
  );
  const stats = HostStats(diamonds: 0, callsCompleted: 0, talkSeconds: 0, missedCalls: 0, available: false);

  Future<void> pump(
    WidgetTester t,
    Widget child,
    Locale locale, {
    double scale = 1.6,
    Size size = const Size(320, 568),
    bool insets = false,
    bool reduceMotion = false,
  }) async {
    t.view
      ..physicalSize = size
      ..padding = (insets ? const FakeViewPadding(top: 47, bottom: 34) : FakeViewPadding.zero)
      ..viewPadding = (insets ? const FakeViewPadding(top: 47, bottom: 34) : FakeViewPadding.zero)
      ..devicePixelRatio = 1;
    await loadAppFonts();
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
          child: child!,
        ),
        home: RepaintBoundary(
          key: captureKey,
          child: Scaffold(body: child),
        ),
      ),
    );
    await settleAssets(t);
    await t.pumpAndSettle();
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('dashboard and readiness fit small screens with large ${locale.languageCode} text', (t) async {
      addTearDown(t.view.reset);
      await pump(
        t,
        DashboardView(
          state: const DashboardLoaded(
            availability: availability,
            stats: stats,
            granted: {AppPermission.camera, AppPermission.microphone, AppPermission.notifications},
          ),
          name: 'Test host',
          avatar: null,
          initial: 'T',
          deviceOnline: true,
          onAvatar: () {},
          onMaster: (_) {},
          onChannel: (_, _) {},
          onRetry: () {},
        ),
        locale,
      );
      final l = lookupAppLocalizations(locale);
      await t.scrollUntilVisible(find.text(l.dashMissedCalls), 180, scrollable: find.byType(Scrollable).first);
      expect(find.text(l.dashMissedCalls), findsOneWidget);
      expect(find.text(l.dashMetricsUnavailableBody), findsNothing);
      expect(t.takeException(), isNull);
      await pump(
        t,
        BeforeOnlineSheet(
          rows: const [
            BeforeOnlineRow(item: BeforeOnlineItem.permissions, done: false),
            BeforeOnlineRow(item: BeforeOnlineItem.languages, done: false),
            BeforeOnlineRow(item: BeforeOnlineItem.terms, done: false),
          ],
          onFix: (_) {},
        ),
        locale,
      );
      expect(t.takeException(), isNull);
    });
    testWidgets('live, reconnecting and other-device states fit large ${locale.languageCode} text', (t) async {
      addTearDown(t.view.reset);
      for (final variant in [
        (owned: true, uncertain: false, pending: false),
        (owned: false, uncertain: false, pending: false),
        (owned: true, uncertain: true, pending: false),
        (owned: true, uncertain: false, pending: true),
      ]) {
        final live = HostAvailability(
          online: true,
          onCall: false,
          voice: true,
          video: true,
          chat: false,
          requirements: availability.requirements,
          autoOffline: null,
          ownedByThisDevice: variant.owned,
        );
        await pump(
          t,
          DashboardView(
            state: DashboardLoaded(
              availability: live,
              stats: stats,
              granted: AppPermission.values.toSet(),
              connectionUncertain: variant.uncertain,
              saving: variant.pending,
              pendingOnline: variant.pending ? true : null,
            ),
            name: 'Test host',
            avatar: null,
            initial: 'T',
            deviceOnline: true,
            onAvatar: () {},
            onMaster: (_) {},
            onChannel: (_, _) {},
            onRetry: () {},
          ),
          locale,
        );
        final l = lookupAppLocalizations(locale);
        expect(
          find.text(
            variant.pending
                ? l.dashConnectingTitle
                : variant.uncertain
                ? l.dashReconnectingTitle
                : variant.owned
                ? l.dashOnlineTitle
                : l.dashElsewhereTitle,
          ),
          findsAtLeastNWidgets(1),
        );
        expect(t.takeException(), isNull);
      }
    });
  }

  for (final measured in [false, true]) {
    testWidgets('reference layout uses real identity and ${measured ? "measured" : "unavailable"} metrics', (t) async {
      addTearDown(t.view.reset);
      final calls = <(HostChannel, bool)>[];
      bool? requestedOnline;
      await pump(
        t,
        AppShellView(
          tab: ShellTab.hostDashboard,
          unreadChats: 0,
          dashboardStyle: true,
          onTab: (_) {},
          child: DashboardView(
            state: DashboardLoaded(
              availability: availability,
              stats: measured
                  ? const HostStats(diamonds: 480, callsCompleted: 12, talkSeconds: 4800, missedCalls: 1)
                  : stats,
              granted: AppPermission.values.toSet(),
            ),
            name: 'Shreya M',
            avatar: MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync()),
            initial: 'S',
            date: DateTime(2026, 11, 24),
            deviceOnline: true,
            onAvatar: () {},
            onMaster: (value) => requestedOnline = value,
            onChannel: (channel, value) => calls.add((channel, value)),
            onRetry: () {},
          ),
        ),
        const Locale('en'),
        scale: 1,
        size: const Size(390, 824),
        insets: true,
      );
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l.dashGreeting('Shreya M')), findsOneWidget);
      expect(find.text('Nov 24'), findsOneWidget);
      expect(find.text(l.dashVoiceCalls), findsOneWidget);
      expect(find.text(l.dashVideoCalls), findsOneWidget);
      expect(find.text(l.dashChatMode), findsNothing);
      expect(find.text(l.dashHostAvailability), findsNothing);
      expect(find.text(l.dashCallPreferencesBody), findsNothing);
      expect(find.text(l.dashVoiceCallsBody), findsOneWidget);
      expect(find.text(l.dashVideoCallsBody), findsOneWidget);
      final hero = find.byKey(DashboardView.availabilityCardKey);
      final button = find.byKey(DashboardView.availabilityButtonKey);
      expect(t.getSize(hero).height, closeTo(210.38 * 0.9, 0.01));
      expect(t.getSize(button).height, closeTo(54 * 0.97 * 0.9, 0.01));
      expect(t.getRect(find.byKey(DashboardView.headphonesMotionKey)).bottom, lessThan(t.getRect(button).top));
      expect(find.byKey(DashboardView.powerIconKey), findsOneWidget);
      final voice = t.getRect(find.byKey(DashboardView.voiceCardKey));
      final video = t.getRect(find.byKey(DashboardView.videoCardKey));
      expect(voice.right, lessThan(video.left));
      expect(voice.top, video.top);
      expect(voice.height, video.height);
      final heading = find.byKey(DashboardView.preferencesHeadingKey);
      final panel = find.byKey(DashboardView.preferencesPanelKey);
      expect(t.getBottomLeft(heading).dy, lessThan(t.getTopLeft(panel).dy));
      expect(find.descendant(of: panel, matching: find.text(l.dashCallPreferences)), findsNothing);
      final titleCenter = t.getCenter(find.text(l.dashCallPreferences)).dy;
      expect(titleCenter, closeTo(t.getCenter(heading).dy, 1));
      expect(find.text('English, Hindi'), findsNothing);
      expect(find.text('0'), findsNothing);
      expect(find.text(l.dashMetricUnavailable), measured ? findsNothing : findsNWidgets(4));
      expect(find.text('480'), measured ? findsOneWidget : findsNothing);
      expect(find.text(l.dashMetricsUnavailableBody), findsNothing);
      await t.tap(find.bySemanticsLabel(l.dashMasterSwitch));
      await t.tap(
        find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == l.dashVoiceCalls),
      );
      await t.tap(
        find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == l.dashVideoCalls),
      );
      expect(requestedOnline, isTrue);
      expect(calls, [(HostChannel.voice, false), (HostChannel.video, false)]);
      final path = Platform.environment[measured ? 'DILKI_DASHBOARD_REFERENCE_PREVIEW' : 'DILKI_DASHBOARD_PREVIEW'];
      if (path != null) {
        final boundary = captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final frame = (await t.runAsync(() => boundary.toImage(pixelRatio: 2)))!;
        final data = (await t.runAsync(() => frame.toByteData(format: ui.ImageByteFormat.png)))!;
        File(path).writeAsBytesSync(data.buffer.asUint8List());
        frame.dispose();
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('each preference card toggles once from its border, icon, caption and switch', (t) async {
    addTearDown(t.view.reset);
    var state = DashboardLoaded(availability: availability, stats: stats, granted: AppPermission.values.toSet());
    late StateSetter update;
    final changes = <(HostChannel, bool)>[];
    await pump(
      t,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return DashboardView(
            state: state,
            name: 'Test host',
            avatar: null,
            initial: 'T',
            deviceOnline: true,
            onAvatar: () {},
            onMaster: (_) {},
            onRetry: () {},
            onChannel: (channel, value) {
              changes.add((channel, value));
              update(() => state = state.copyWith(availability: state.availability.withChannel(channel, value)));
            },
          );
        },
      ),
      const Locale('en'),
      scale: 1,
      size: const Size(390, 844),
    );
    final l = lookupAppLocalizations(const Locale('en'));
    for (final (channel, cardKey, switchKey, caption) in [
      (HostChannel.voice, DashboardView.voiceCardKey, DashboardView.voiceSwitchKey, l.dashVoiceCallsBody),
      (HostChannel.video, DashboardView.videoCardKey, DashboardView.videoSwitchKey, l.dashVideoCallsBody),
    ]) {
      final card = find.byKey(cardKey);
      for (var area = 0; area < 4; area++) {
        await t.ensureVisible(card);
        await t.pump();
        final rect = t.getRect(card);
        final before = changes.length;
        final wasOn = state.availability.channel(channel);
        final position = switch (area) {
          0 => rect.topLeft + const Offset(4, 4),
          1 => rect.topLeft + const Offset(30, 30),
          2 => t.getCenter(find.text(caption)),
          _ => t.getCenter(find.byKey(switchKey)),
        };
        await t.tapAt(position);
        await t.pump(const Duration(milliseconds: 200));
        expect(changes.length, before + 1);
        expect(changes.last, (channel, !wasOn));
      }
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('availability toggles once from its background, headphones, title and button', (t) async {
    addTearDown(t.view.reset);
    var state = DashboardLoaded(availability: availability, stats: stats, granted: AppPermission.values.toSet());
    late StateSetter update;
    final changes = <bool>[];
    await pump(
      t,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return DashboardView(
            state: state,
            name: 'Test host',
            avatar: null,
            initial: 'T',
            deviceOnline: true,
            onAvatar: () {},
            onChannel: (_, _) {},
            onRetry: () {},
            onMaster: (value) {
              changes.add(value);
              update(() => state = state.copyWith(availability: state.availability.withOnline(value)));
            },
          );
        },
      ),
      const Locale('en'),
      scale: 1,
      size: const Size(390, 844),
    );
    final l = lookupAppLocalizations(const Locale('en'));
    for (var area = 0; area < 4; area++) {
      final rect = t.getRect(find.byKey(DashboardView.availabilityCardKey));
      final wasOn = state.availability.online;
      final position = switch (area) {
        0 => rect.topLeft + const Offset(5, 5),
        1 => t.getCenter(find.byKey(DashboardView.headphonesMotionKey)),
        2 => t.getCenter(find.text(wasOn ? l.dashOnlineTitle : l.dashOfflineTitle)),
        _ => t.getCenter(find.byKey(DashboardView.availabilityButtonKey)),
      };
      await t.tapAt(position);
      await t.pump(const Duration(milliseconds: 200));
      expect(changes.length, area + 1);
      expect(changes.last, !wasOn);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('full-card taps respect pending, offline, reconnecting and other-device restrictions', (t) async {
    addTearDown(t.view.reset);
    for (final cause in ['saving', 'offline', 'uncertain', 'elsewhere']) {
      var requests = 0;
      var retries = 0;
      final hostAvailability = cause == 'elsewhere'
          ? HostAvailability(
              online: true,
              onCall: false,
              voice: true,
              video: true,
              chat: false,
              requirements: availability.requirements,
              autoOffline: null,
              ownedByThisDevice: false,
            )
          : availability;
      await pump(
        t,
        DashboardView(
          state: DashboardLoaded(
            availability: hostAvailability,
            stats: stats,
            granted: AppPermission.values.toSet(),
            saving: cause == 'saving',
            connectionUncertain: cause == 'uncertain',
          ),
          name: 'Test host',
          avatar: null,
          initial: 'T',
          deviceOnline: cause != 'offline',
          onAvatar: () {},
          onMaster: (_) => requests++,
          onChannel: (_, _) => requests++,
          onRetry: () => retries++,
        ),
        const Locale('en'),
        scale: 1,
        size: const Size(390, 844),
      );
      await t.tap(find.byKey(DashboardView.availabilityCardKey));
      for (final key in [DashboardView.voiceCardKey, DashboardView.videoCardKey]) {
        final card = find.byKey(key);
        await t.ensureVisible(card);
        await t.pump();
        await t.tap(card);
      }
      expect(requests, 0, reason: cause);
      expect(retries, cause == 'uncertain' ? 1 : 0, reason: cause);
      expect(t.takeException(), isNull);
    }
  });

  DashboardView motionView(DashboardLoaded state) => DashboardView(
    state: state,
    name: 'Test host',
    avatar: null,
    initial: 'T',
    deviceOnline: true,
    onAvatar: () {},
    onMaster: (_) {},
    onChannel: (_, _) {},
    onRetry: () {},
  );

  testWidgets('saving either call preference keeps the availability button visually steady', (t) async {
    addTearDown(t.view.reset);
    for (final online in [false, true]) {
      for (final channel in [HostChannel.voice, HostChannel.video]) {
        var state = DashboardLoaded(
          availability: availability.withOnline(online),
          stats: stats,
          granted: AppPermission.values.toSet(),
        );
        late StateSetter update;
        await pump(
          t,
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return motionView(state);
            },
          ),
          const Locale('en'),
          scale: 1,
          size: const Size(390, 844),
        );
        final button = find.byKey(DashboardView.availabilityButtonKey);
        final power = find.byKey(DashboardView.powerIconKey);
        double opacity() => t.widget<Opacity>(find.ancestor(of: power, matching: find.byType(Opacity)).first).opacity;
        double fill() => t.widget<FractionallySizedBox>(find.byKey(DashboardView.onlineFillKey)).widthFactor!;
        Matrix4 motion() => t.widget<Transform>(find.byKey(DashboardView.headphonesMotionKey)).transform;
        final buttonBounds = t.getRect(button);
        final iconBounds = t.getRect(power);
        final idleOpacity = opacity();
        final idleFill = fill();
        final idleMotion = motion().clone();
        final l = lookupAppLocalizations(const Locale('en'));
        update(
          () => state = state.copyWith(availability: state.availability.withChannel(channel, false), saving: true),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 200));
        expect(t.getRect(button), buttonBounds);
        expect(t.getRect(power), iconBounds);
        expect(find.text(online ? l.dashGoOffline : l.dashGoOnline), findsOneWidget);
        expect(fill(), idleFill);
        expect(motion(), idleMotion);
        expect(t.widget<Semantics>(find.byKey(DashboardView.availabilityCardKey)).properties.enabled, isFalse);
        expect(opacity(), idleOpacity);
        update(() => state = state.copyWith(saving: false));
        await t.pump();
        await t.pump(const Duration(milliseconds: 200));
        expect(t.getRect(button), buttonBounds);
        expect(t.getRect(power), iconBounds);
        expect(opacity(), idleOpacity);
        expect(fill(), idleFill);
        expect(motion(), idleMotion);
        expect(t.takeException(), isNull);
      }
    }
  });

  testWidgets('confirmed Online fills green and rings once; offline and uncertainty clear feedback', (t) async {
    addTearDown(t.view.reset);
    var state = DashboardLoaded(availability: availability, stats: stats, granted: AppPermission.values.toSet());
    late StateSetter update;
    await pump(
      t,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return motionView(state);
        },
      ),
      const Locale('en'),
      scale: 1,
    );
    double fill() => t.widget<FractionallySizedBox>(find.byKey(DashboardView.onlineFillKey)).widthFactor!;
    Matrix4 motion() => t.widget<Transform>(find.byKey(DashboardView.headphonesMotionKey)).transform;
    double indicator() => t.widget<Opacity>(find.byKey(DashboardView.onlineIndicatorKey)).opacity;
    final icon = t.widget<PowerIcon>(find.byKey(DashboardView.powerIconKey));
    expect(icon.color, HostDashboardColors.blue);
    expect(indicator(), 0);
    expect(fill(), 0);
    expect(motion(), Matrix4.identity());

    update(() => state = state.copyWith(saving: true, pendingOnline: true));
    await t.pump(const Duration(milliseconds: 200));
    expect(fill(), 0, reason: 'pending requests must not look online');
    expect(motion(), Matrix4.identity());

    update(
      () => state = state.copyWith(availability: availability.withOnline(true), saving: false, clearPending: true),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(fill(), allOf(greaterThan(0), lessThan(1)));
    expect(indicator(), fill());
    expect(motion(), isNot(Matrix4.identity()));
    await t.pump(const Duration(milliseconds: 1000));
    expect(fill(), 1);
    expect(indicator(), 1);
    expect(motion(), Matrix4.identity());

    update(() => state = state.copyWith(saving: true));
    await t.pump(const Duration(milliseconds: 100));
    expect(fill(), 1, reason: 'heartbeats retain the confirmed green state');
    expect(motion(), Matrix4.identity());
    update(() => state = state.copyWith(saving: false, connectionUncertain: true));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(fill(), 0);
    expect(motion(), Matrix4.identity());
    update(() => state = state.copyWith(connectionUncertain: false));
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(motion(), Matrix4.identity(), reason: 'reconnects must not ring again');
    await t.pump(const Duration(milliseconds: 500));
    expect(fill(), 1);

    update(() => state = state.copyWith(availability: availability));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(fill(), 0);
    expect(motion(), Matrix4.identity());
    expect(t.takeException(), isNull);
  });

  testWidgets('reduce motion uses instant Online color with stationary headphones', (t) async {
    addTearDown(t.view.reset);
    var state = DashboardLoaded(availability: availability, stats: stats, granted: AppPermission.values.toSet());
    late StateSetter update;
    await pump(
      t,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return motionView(state);
        },
      ),
      const Locale('en'),
      scale: 1,
      reduceMotion: true,
    );
    update(() => state = state.copyWith(availability: availability.withOnline(true)));
    await t.pump();
    expect(t.widget<FractionallySizedBox>(find.byKey(DashboardView.onlineFillKey)).widthFactor, 1);
    expect(t.widget<Transform>(find.byKey(DashboardView.headphonesMotionKey)).transform, Matrix4.identity());
    await t.pump(const Duration(milliseconds: 100));
    expect(t.widget<Transform>(find.byKey(DashboardView.headphonesMotionKey)).transform, Matrix4.identity());
    expect(t.takeException(), isNull);
  });

  testWidgets('redesigned loading and error states fit; retry remains usable', (t) async {
    addTearDown(t.view.reset);
    var retries = 0;
    for (final state in [const DashboardLoading(), const DashboardFailed()]) {
      await pump(
        t,
        DashboardView(
          state: state,
          name: null,
          avatar: null,
          initial: null,
          deviceOnline: true,
          onAvatar: () {},
          onMaster: (_) {},
          onChannel: (_, _) {},
          onRetry: () => retries++,
        ),
        const Locale('en'),
      );
      if (state is DashboardFailed) {
        await t.tap(find.text(lookupAppLocalizations(const Locale('en')).dashRetry));
        expect(retries, 1);
      }
      expect(t.takeException(), isNull);
    }
  });
}
