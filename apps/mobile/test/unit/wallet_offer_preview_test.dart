import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:dilki_mobile/features/wallet/offer/offer_popup.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_usage.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/recharge_quote_sheet.dart';
import 'package:dilki_mobile/features/wallet/store/store_controller.dart';
import 'package:dilki_mobile/features/wallet/store/store_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// Preview fixtures use approved package quantities. No API, checkout or APK build runs.
const _basic = StoreBundle(
  id: 'basic',
  name: 'Basic',
  diamonds: 60000,
  subunitsPerDiamond: 300,
  price: Money(amountMinor: 4900, currency: 'INR'),
  bonusPercent: 0,
  vip: false,
);
const _rates = RechargeUsageRates(
  voiceSubunitsPerMinute: 3000,
  videoSubunitsPerMinute: 18000,
  chatSubunitsPerBlock: 300,
  chatMessagesPerBlock: 4,
);
const _root = ValueKey('flutter-wallet-preview');

Future<void> _pump(WidgetTester t, Widget child) async {
  await loadAppFonts();
  t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await t.runAsync(() async {
    final font = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await font.load();
  });
  t.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3
    ..padding = const FakeViewPadding(top: 141, bottom: 102)
    ..viewPadding = const FakeViewPadding(top: 141, bottom: 102);
  addTearDown(t.view.reset);
  final previousShadows = debugDisableShadows;
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = previousShadows);
  await t.pumpWidget(
    RepaintBoundary(
      key: _root,
      child: ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(body: child),
        ),
      ),
    ),
  );
  await settleAssets(t);
}

Future<void> _save(WidgetTester t, String name, {Key? detailKey}) async {
  try {
    final directory = Platform.environment['DILKI_WALLET_PREVIEW_DIR'];
    if (directory == null) return;
    await settleAssets(t);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.runAsync(() async {
      final targets = <String, Key>{name: _root, '$name-card': ?detailKey};
      for (final target in targets.entries) {
        final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(target.value));
        final image = await boundary.toImage(pixelRatio: 3);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('$directory/${target.key}.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      }
    });
  } finally {
    // Flutter checks painting flags before addTearDown callbacks run.
    debugDisableShadows = true;
  }
}

void main() {
  testWidgets('Flutter preview: Home offer over the unchanged feed', (t) async {
    final photos = {
      'preview-priya': MemoryImage(File('test/fixtures/home/priya.jpg').readAsBytesSync()),
      'preview-ananya': MemoryImage(File('test/fixtures/home/ananya.jpg').readAsBytesSync()),
    };
    final home = HomeView(
      name: 'Aarav',
      initial: 'A',
      avatar: null,
      balance: '49.67',
      feed: const HomeFeedUi(
        banners: [
          FeedBanner(
            id: 'spin',
            kind: BannerKind.spin,
            title: 'Spin & win',
            body: 'Try your daily spin',
            cta: 'Spin now',
            imageUrl: null,
            target: '13',
            hostId: null,
          ),
        ],
        hosts: [
          FeedHost(
            id: 'preview-priya',
            name: 'Priya',
            photoUrl: 'preview-priya',
            presence: HostPresence.online,
            countryCode: 'IN',
            state: 'Karnataka',
            languages: ['Kannada', 'English'],
            voiceRate: 10,
            videoRate: 60,
            rating: 4.8,
          ),
          FeedHost(
            id: 'preview-ananya',
            name: 'Ananya',
            photoUrl: 'preview-ananya',
            presence: HostPresence.online,
            countryCode: 'IN',
            state: 'Maharashtra',
            languages: ['Hindi', 'English'],
            voiceRate: 10,
            videoRate: 60,
            rating: 4.6,
          ),
        ],
      ),
      notice: null,
      filterCount: 0,
      image: (url) => photos[url],
      onAvatar: () {},
      onBalance: () {},
      onFilters: () {},
      onBanner: (_) {},
      onHost: (_) {},
      onCall: (_, _) {},
      onMessage: (_) {},
      onQuickMatch: () {},
      onRefresh: () async {},
      onNearEnd: () {},
    );
    await _pump(t, AppShellView(tab: ShellTab.explore, unreadChats: 0, onTab: (_) {}, child: home));
    unawaited(
      showOfferPopup(
        t.element(find.byType(HomeView)),
        offer: WalletOffer(
          id: 'preview',
          kind: OfferKind.firstRecharge,
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 2)),
          bundleId: 'basic',
          diamonds: 60000,
          subunitsPerDiamond: 300,
          price: const Money(amountMinor: 13857, currency: 'INR'),
          originalPrice: const Money(amountMinor: 14900, currency: 'INR'),
        ),
        balance: '49.67',
        onBuy: () async => false,
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('A Little More.'), findsNothing);
    expect(find.text('A Lot More Fun.'), findsNothing);
    expect(find.byKey(const ValueKey('home-offer-art')), findsOneWidget);
    expect(find.text('Pay ₹138.57'), findsOneWidget);
    expect(find.text('Save ₹10.43 · 7% off'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-offer-original-price')), findsOneWidget);
    await _save(t, 'home-offer-treasure-v1', detailKey: const ValueKey('home-offer-card'));
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Flutter preview: purchase sheet fills its parent and reaches the bottom', (t) async {
    final wallet = StoreView(
      state: const StoreLoaded(
        catalog: StoreCatalog(
          balance: 14900,
          subunitsPerDiamond: 300,
          bundles: [
            _basic,
            StoreBundle(
              id: 'starter',
              name: 'Starter',
              diamonds: 150000,
              subunitsPerDiamond: 300,
              price: Money(amountMinor: 11900, currency: 'INR'),
              bonusPercent: 0,
              vip: false,
            ),
            StoreBundle(
              id: 'mini',
              name: 'Mini',
              diamonds: 240000,
              subunitsPerDiamond: 300,
              price: Money(amountMinor: 18300, currency: 'INR'),
              bonusPercent: 0,
              vip: false,
            ),
          ],
        ),
      ),
      pushed: false,
      deviceOnline: true,
      onBack: () {},
      onHistory: () {},
      onBundle: (_) {},
      onRetry: () {},
    );
    await _pump(t, AppShellView(tab: ShellTab.wallet, unreadChats: 0, onTab: (_) {}, child: wallet));
    unawaited(showPackagePurchase(t.element(find.byType(StoreView)), _basic, usageRates: _rates));
    await t.pumpAndSettle();
    final bounds = t.getRect(find.byKey(const ValueKey('package-purchase-sheet')));
    expect(bounds.left, 0);
    expect(bounds.right, 390);
    expect(bounds.bottom, 844);
    await _save(t, 'purchase-sheet');
  });
}
