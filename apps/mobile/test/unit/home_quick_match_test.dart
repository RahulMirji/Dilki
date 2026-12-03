import 'dart:io';

import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_quick_match_button.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

Finder _icon(LucideGlyph glyph) => find.byWidgetPredicate((w) => w is LucideIcon && w.glyph == glyph);

Future<void> _button(WidgetTester tester, {bool active = true, bool reduceMotion = false}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(
        body: Center(
          child: HomeQuickMatchButton(label: 'Quick Match', active: active, onTap: () {}),
        ),
      ),
    ),
  ),
);

HomeView _home({
  ScrollController? controller,
  VoidCallback? onTap,
  bool empty = false,
  bool loading = false,
  HomeNotice? notice,
  ValueChanged<bool>? onTopHostsPassed,
  List<FeedHost> arrivals = const [],
  bool showArrivals = false,
  int hostCount = 4,
}) => HomeView(
  name: 'Aarav',
  initial: 'A',
  avatar: null,
  balance: '0',
  feed: loading
      ? null
      : HomeFeedUi(
          banners: const [],
          hosts: empty
              ? const []
              : [
                  for (var i = 0; i < hostCount; i++)
                    FeedHost(
                      id: 'host-$i',
                      name: 'Host $i',
                      photoUrl: null,
                      presence: HostPresence.offline,
                      countryCode: 'IN',
                      state: 'Karnataka',
                      languages: const ['English'],
                      voiceRate: null,
                      videoRate: null,
                    ),
                ],
        ),
  notice: notice,
  filterCount: 0,
  image: (_) => null,
  onAvatar: () {},
  onBalance: () {},
  onFilters: () {},
  onBanner: (_) {},
  onHost: (_) {},
  onCall: (_, _) {},
  onMessage: (_) {},
  onQuickMatch: onTap ?? () {},
  onRefresh: () async {},
  onNearEnd: () {},
  scrollController: controller,
  onTopHostsPassed: onTopHostsPassed,
  newOnlineHosts: arrivals,
  showNewHostsPill: showArrivals,
);

bool _active(WidgetTester tester) => tester.widget<HomeQuickMatchButton>(find.byType(HomeQuickMatchButton)).active;

int _topBlurs() => find.byType(BackdropFilter).evaluate().where((element) {
  final box = element.renderObject! as RenderBox;
  return (box.localToGlobal(Offset.zero).dy - HomeView.contentTop * 0.4).abs() < 0.01 &&
      (box.size.height - HomeView.contentTop * 0.6).abs() < 0.01;
}).length;

void main() {
  testWidgets('loading cards align with loaded cards without a search placeholder', (tester) async {
    await pumpFrame(tester, Scaffold(body: _home(loading: true)));
    final photos = find.byWidgetPredicate((w) => w is Skeleton && w.height == 0);
    final skeletonTop = tester.getRect(photos.first).top - 6;
    expect(find.byWidgetPredicate((w) => w is Skeleton && w.height == 56), findsNothing);
    await pumpFrame(tester, Scaffold(body: _home()));
    expect(tester.getRect(find.byType(HostListCard).first).top, closeTo(skeletonTop, 0.01));
    await pumpFrame(tester, Scaffold(body: _home(loading: true, notice: HomeNotice.error)));
    expect(find.byWidgetPredicate((w) => w is Skeleton && w.height == 56), findsNothing);
  });

  testWidgets('metrics-only changes clear the top fade when the feed returns to its start', (tester) async {
    final controller = ScrollController(initialScrollOffset: 80);
    addTearDown(controller.dispose);
    await pumpFrame(tester, Scaffold(body: _home(controller: controller)));
    expect(_topBlurs(), 1);
    final context = tester.element(find.byType(CustomScrollView));
    ScrollMetricsNotification(
      metrics: FixedScrollMetrics(
        minScrollExtent: 0,
        maxScrollExtent: 0,
        pixels: 0,
        viewportDimension: 800,
        axisDirection: AxisDirection.down,
        devicePixelRatio: 3,
      ),
      context: context,
    ).dispatch(context);
    await tester.pump();
    expect(_topBlurs(), 0);
  });

  testWidgets('shrinking results and replacing controllers resync the fade to the actual offset', (tester) async {
    final original = ScrollController(initialScrollOffset: 80);
    final replacement = ScrollController(initialScrollOffset: 80);
    addTearDown(original.dispose);
    addTearDown(replacement.dispose);
    await pumpFrame(tester, Scaffold(body: _home(controller: original)));
    expect(_topBlurs(), 1);
    await pumpFrame(tester, Scaffold(body: _home(controller: original, empty: true)));
    await tester.pumpAndSettle();
    expect(original.offset, 0);
    expect(_topBlurs(), 0);
    await pumpFrame(tester, Scaffold(body: _home(controller: replacement)));
    await tester.pumpAndSettle();
    expect(_topBlurs(), replacement.offset > 0.5 ? 1 : 0);
    replacement.jumpTo(80);
    await tester.pumpAndSettle();
    expect(_topBlurs(), 1);
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 448.0]) {
    testWidgets('the new-host gate follows the third card boundary at width $width', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      var passed = false;
      await pumpFrame(
        tester,
        Scaffold(
          body: _home(controller: controller, hostCount: 8, onTopHostsPassed: (value) => passed = value),
        ),
        size: Size(width, 997),
      );
      expect(passed, isFalse);
      final third = find.byWidgetPredicate((w) => w is HostListCard && w.name == 'Host 2');
      await tester.ensureVisible(third);
      await tester.pumpAndSettle();
      final boundary = controller.offset + tester.getRect(third).bottom - HomeView.contentTop;
      controller.jumpTo(boundary - 1);
      await tester.pumpAndSettle();
      expect(passed, isFalse);
      controller.jumpTo(boundary + 1);
      await tester.pumpAndSettle();
      expect(passed, isTrue);
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(passed, isFalse);
    });
  }

  testWidgets('new host portraits use local preset IDs, stay circular and show no more than five', (tester) async {
    final arrivals = [
      for (var n = 1; n <= 6; n++)
        FeedHost(
          id: 'new-$n',
          name: 'New $n',
          photoUrl: 'https://unused.test/$n',
          avatarPresetId: 'v1-female-0$n',
          presence: HostPresence.online,
          countryCode: 'IN',
          languages: const ['English'],
          voiceRate: null,
          videoRate: null,
        ),
    ];
    await pumpFrame(tester, Scaffold(body: _home(empty: true, arrivals: arrivals, showArrivals: true)));
    final label = AppLocalizations.of(tester.element(find.byType(HomeView))).homeNewHostsSemantics;
    final pill = find.bySemanticsLabel(label);
    expect(pill, findsOneWidget);
    final images = find.descendant(of: pill, matching: find.byType(Image));
    expect(images, findsNWidgets(5));
    expect(find.descendant(of: pill, matching: find.byType(ClipOval)), findsNWidgets(5));
    final providers = tester.widgetList<Image>(images).map((w) => w.image).toList();
    expect(providers.every((p) => p is AssetImage), isTrue);
    expect((providers.first as AssetImage).assetName, 'assets/avatars/v1-female-01.webp');
    expect((providers.last as AssetImage).assetName, 'assets/avatars/v1-female-05.webp');
    if (const bool.fromEnvironment('WRITE_NEW_HOST_PREVIEW')) {
      final screenshot = await captureFrame(tester);
      final output = File('build/previews/new-hosts-pill.png');
      output.parent.createSync(recursive: true);
      output.writeAsBytesSync(image.encodePng(screenshot));
    }
    await pumpFrame(tester, Scaffold(body: _home(empty: true, showArrivals: true)));
    expect(find.bySemanticsLabel(label), findsNothing);
  });

  testWidgets('call icons alternate every two seconds and shake without moving the label', (tester) async {
    await _button(tester);
    final label = tester.getRect(find.text('Quick Match'));
    expect(_icon(LucideGlyph.phone), findsOneWidget);
    expect(_icon(LucideGlyph.video), findsNothing);
    await tester.pump(const Duration(milliseconds: 1999));
    expect(_icon(LucideGlyph.video), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    expect(_icon(LucideGlyph.video), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 75));
    final motion = tester.widget<Transform>(find.byKey(const ValueKey('quick-match-icon-motion')));
    expect(motion.transform.storage[1].abs(), greaterThan(0.01));
    expect(tester.getRect(find.text('Quick Match')), label);
    await tester.pump(const Duration(milliseconds: 425));
    expect(_icon(LucideGlyph.phone), findsNothing);
    expect(_icon(LucideGlyph.video), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 310));
    expect(_icon(LucideGlyph.phone), findsOneWidget);
    expect(_icon(LucideGlyph.video), findsNothing);
    expect(tester.getRect(find.text('Quick Match')), label);
  });

  testWidgets('hidden and reduced-motion buttons stop the attention loop', (tester) async {
    await _button(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_icon(LucideGlyph.video), findsOneWidget);
    await _button(tester, active: false);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    expect(_icon(LucideGlyph.phone), findsOneWidget);
    expect(_icon(LucideGlyph.video), findsNothing);
    await _button(tester, reduceMotion: true);
    await tester.pump(const Duration(seconds: 6));
    expect(_icon(LucideGlyph.phone), findsOneWidget);
    expect(_icon(LucideGlyph.video), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('backgrounding and covering the page pause the attention loop', (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _button(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 310));
    expect(_icon(LucideGlyph.video), findsNothing);
    await tester.pump(const Duration(milliseconds: 1689));
    expect(_icon(LucideGlyph.video), findsNothing);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 310));
    expect(_icon(LucideGlyph.video), findsOneWidget);
    final context = tester.element(find.byType(HomeQuickMatchButton));
    final dialog = showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(content: Text('Covered')),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    expect(_icon(LucideGlyph.video).evaluate().isEmpty, isTrue);
    Navigator.of(context).pop();
    await dialog;
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 310));
    expect(_icon(LucideGlyph.video), findsOneWidget);
  });

  testWidgets('scrolling hides and disables the shortcut until the feed returns to the top', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var taps = 0;
    await pumpFrame(
      tester,
      Scaffold(
        body: _home(controller: controller, onTap: () => taps++),
      ),
    );
    expect(_active(tester), isTrue);
    final gesture = await tester.startGesture(tester.getCenter(find.byType(CustomScrollView)));
    await gesture.moveBy(const Offset(0, -30));
    await tester.pump();
    expect(_active(tester), isFalse);
    await gesture.moveBy(const Offset(0, -150));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
    expect(_active(tester), isFalse);
    await tester.tap(find.byType(HomeQuickMatchButton), warnIfMissed: false);
    expect(taps, 0);
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    expect(_active(tester), isTrue);
    await tester.tap(find.bySemanticsLabel('Quick Match'));
    expect(taps, 1);
    controller.jumpTo(100);
    await tester.pumpAndSettle();
    expect(_active(tester), isFalse);
  });

  testWidgets('restored scroll positions start hidden and feeds without a controller also recover', (tester) async {
    final controller = ScrollController(initialScrollOffset: 180);
    addTearDown(controller.dispose);
    await pumpFrame(tester, Scaffold(body: _home(controller: controller)));
    expect(_active(tester), isFalse);
    await pumpFrame(tester, Scaffold(body: _home()));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(_active(tester), isFalse);
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable).first);
    scrollable.position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(_active(tester), isTrue);
  });

  testWidgets('restored offsets beyond a shorter feed clamp without rebuilding during layout', (tester) async {
    final controller = ScrollController(initialScrollOffset: 2000);
    addTearDown(controller.dispose);
    await pumpFrame(tester, Scaffold(body: _home(controller: controller)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(controller.offset, lessThanOrEqualTo(controller.position.maxScrollExtent));
    expect(_active(tester), isFalse);
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    expect(_active(tester), isTrue);
  });

  testWidgets('an empty host feed has no floating shortcut', (tester) async {
    await pumpFrame(tester, Scaffold(body: _home(empty: true)));
    expect(find.byType(HomeQuickMatchButton), findsNothing);
  });

  testWidgets('the compact button fits small screens and translated large text', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      await pumpFrame(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.8)),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: HomeQuickMatchButton(label: AppLocalizations.of(context).homeQuickMatch, onTap: () {}),
                ),
              ),
            ),
          ),
        ),
        locale: locale,
        size: const Size(320, 568),
      );
      final bounds = tester.getRect(find.byType(HomeQuickMatchButton));
      expect(bounds.height, greaterThanOrEqualTo(48));
      expect(bounds.width, lessThanOrEqualTo(272));
      expect(tester.takeException(), isNull);
    }
  });
}
