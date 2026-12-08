import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_quotes.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_usage.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/recharge_quote_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/diamond_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

const _rates = RechargeUsageRates(
  voiceSubunitsPerMinute: 3000,
  videoSubunitsPerMinute: 18000,
  chatSubunitsPerBlock: 300,
  chatMessagesPerBlock: 4,
);
const _basic = StoreBundle(
  id: 'basic',
  name: 'Basic',
  diamonds: 60000,
  subunitsPerDiamond: 300,
  price: Money(amountMinor: 4900, currency: 'INR'),
  bonusPercent: 0,
  vip: false,
);
const _diamond = StoreBundle(
  id: 'diamond',
  name: 'Diamond',
  diamonds: 1500000,
  subunitsPerDiamond: 300,
  price: Money(amountMinor: 89900, currency: 'INR'),
  bonusPercent: 0,
  vip: false,
  popular: true,
);

Future<void> _open(
  WidgetTester t, {
  StoreBundle bundle = _basic,
  RechargeQuote? quote,
  int? bundleIndex,
  bool popular = false,
  Size size = const Size(390, 844),
  Locale locale = const Locale('en'),
  double textScale = 1,
  ValueChanged<bool?>? result,
}) async {
  await loadAppFonts();
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await pumpFrame(
    t,
    Builder(
      builder: (context) => GestureDetector(
        key: const ValueKey('open-package'),
        onTap: () async {
          final confirmed = await showPackagePurchase(
            context,
            bundle,
            quote: quote,
            usageRates: _rates,
            bundleIndex: bundleIndex,
            popular: popular,
          );
          result?.call(confirmed);
        },
        child: const Text('open'),
      ),
    ),
    size: size,
    locale: locale,
  );
  await t.tap(find.byKey(const ValueKey('open-package')));
  await t.pumpAndSettle();
  final sheetContext = t.element(find.byKey(const ValueKey('package-purchase-sheet')));
  await t.runAsync(() async {
    for (final asset in DiamondArt.bundles) {
      await precacheImage(AssetImage(asset), sheetContext);
    }
  });
  await t.pumpAndSettle();
}

Future<void> _savePreview(WidgetTester t, String name) async {
  if (Platform.environment['PURCHASE_SHEET_PREVIEW_DIR'] case final directory?) {
    await t.runAsync(() async {
      final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('package-purchase-sheet')));
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$directory/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }
}

void main() {
  test('usage equivalents use exact integer rates and complete paid blocks', () {
    expect(_rates.voiceSeconds(60000), 1200);
    expect(_rates.videoSeconds(60000), 200);
    expect(_rates.chatMessages(60000), 800);
    expect(_rates.chatMessages(59999), 796);
    final changed = RechargeUsageRates.fromJson(
      Json.of({
        'voice_subunits_per_minute': 6000,
        'video_subunits_per_minute': 36000,
        'chat_subunits_per_block': 600,
        'chat_messages_per_block': 3,
      }),
    );
    expect(changed.voiceSeconds(60000), 600);
    expect(changed.videoSeconds(60000), 100);
    expect(changed.chatMessages(60000), 300);
    expect(
      () => RechargeUsageRates.fromJson(
        Json.of({
          'voice_subunits_per_minute': 0,
          'video_subunits_per_minute': 36000,
          'chat_subunits_per_block': 600,
          'chat_messages_per_block': 3,
        }),
      ),
      throwsA(isA<ContractFailure>()),
    );
  });

  testWidgets('Basic shows dynamic package content, no popular badge, and only CTA confirms payment', (t) async {
    var completed = false;
    bool? confirmed;
    await _open(
      t,
      bundleIndex: 0,
      result: (value) {
        completed = true;
        confirmed = value;
      },
    );
    expect(completed, isFalse);
    final bounds = t.getRect(find.byKey(const ValueKey('package-purchase-sheet')));
    expect(bounds.left, 0);
    expect(bounds.right, 390);
    expect(bounds.bottom, 844);
    expect(find.byKey(const ValueKey('package-popular-badge')), findsNothing);
    final icon = t.widget<Image>(find.byKey(const ValueKey('package-icon')));
    expect((icon.image as AssetImage).assetName, DiamondArt.gem);
    for (final value in [
      'Basic Package',
      '200 Diamonds',
      'One-time purchase',
      'What you get',
      'Equivalent usage',
      '20 min Voice Calls',
      '3 min 20 sec Video Calls',
      '800 Chat Messages',
      '10 diamonds/min',
      '60 diamonds/min',
      '1 diamond / 4 messages',
      'Pay ₹49',
    ]) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
    await _savePreview(t, 'basic');
    await t.tap(find.byKey(const ValueKey('package-pay')));
    await t.pumpAndSettle();
    expect(completed, isTrue);
    expect(confirmed, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('Diamond package renders dynamic card icon, popular badge, and reference values', (t) async {
    await _open(t, bundle: _diamond, bundleIndex: 7, popular: true);
    expect(find.byKey(const ValueKey('package-popular-badge')), findsOneWidget);
    expect(find.text('POPULAR'), findsOneWidget);
    final icon = t.widget<Image>(find.byKey(const ValueKey('package-icon')));
    expect((icon.image as AssetImage).assetName, DiamondArt.mediumChest);
    expect(icon.width, 74);
    expect(icon.height, 73);
    for (final value in [
      'Diamond Package',
      '5,000 Diamonds',
      'One-time purchase',
      'What you get',
      'Equivalent usage',
      '500 min Voice Calls',
      '83 min 20 sec Video Calls',
      '20,000 Chat Messages',
      '10 diamonds/min',
      '60 diamonds/min',
      '1 diamond / 4 messages',
      'Pay ₹899',
    ]) {
      expect(find.text(value), findsOneWidget, reason: value);
    }
    await _savePreview(t, 'diamond');
    expect(t.takeException(), isNull);
  });

  for (final width in [360.0, 390.0, 448.0]) {
    testWidgets('reference spacing scales with parent width $width', (t) async {
      await _open(t, bundle: _diamond, bundleIndex: 7, popular: true, size: Size(width, 844));
      final scale = width / 390;
      final sheet = t.getRect(find.byKey(const ValueKey('package-purchase-sheet')));
      Rect rect(String key) => t.getRect(find.byKey(ValueKey(key)));
      double y(String key) => rect(key).top - sheet.top;
      expect(sheet.width, width);
      expect(sheet.bottom, 844);
      expect(sheet.height, closeTo(434.5 * scale + 34, 1));
      expect(rect('package-purchase-card').left, closeTo(9.5 * scale, .1));
      expect(y('package-summary'), closeTo(98 * scale, .1));
      expect(y('package-benefits-heading'), closeTo(176 * scale, .1));
      expect(y('package-benefit-video') - y('package-benefit-voice'), closeTo(35.5 * scale, .1));
      expect(y('package-benefit-chat') - y('package-benefit-video'), closeTo(35.5 * scale, .1));
      expect(y('package-pay'), closeTo(340 * scale, .34));
      expect(rect('package-pay').height, closeTo(45 * scale, .34));
      expect(y('package-secure-footer'), closeTo(395 * scale, .6));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('close and swipe dismiss without confirmation', (t) async {
    bool? confirmed;
    await _open(t, result: (value) => confirmed = value);
    await t.tap(find.byKey(const ValueKey('package-close')));
    await t.pumpAndSettle();
    expect(confirmed, isFalse);
    expect(find.byKey(const ValueKey('package-purchase-sheet')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await _open(t, result: (value) => confirmed = value);
    confirmed = false;
    await t.fling(find.byKey(const ValueKey('package-drag-handle')), const Offset(0, 500), 1600);
    await t.pumpAndSettle();
    expect(confirmed, isNot(isTrue));
    expect(find.byKey(const ValueKey('package-purchase-sheet')), findsNothing);
  });

  testWidgets('quoted amount and quantity override the catalog preview', (t) async {
    const quote = RechargeQuote(
      id: 'q',
      bundleName: 'Starter',
      price: Money(amountMinor: 11305, currency: 'INR'),
      originalPrice: Money(amountMinor: 11900, currency: 'INR'),
      discountPaise: 595,
      diamonds: 150000,
      denomination: 300,
      usageRates: _rates,
    );
    await _open(t, quote: quote);
    final icon = t.widget<Image>(find.byKey(const ValueKey('package-icon')));
    expect((icon.image as AssetImage).assetName, DiamondArt.pair);
    expect(find.text('Starter Package'), findsOneWidget);
    expect(find.text('500 Diamonds'), findsOneWidget);
    expect(find.text('Pay ₹113.05'), findsOneWidget);
    expect(find.text('Pay ₹49'), findsNothing);
    expect(find.text('50 min Voice Calls'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('small ${locale.languageCode} sheet supports enlarged text and a pinned CTA', (t) async {
      await _open(
        t,
        size: const Size(320, 568),
        locale: locale,
        textScale: 1.6,
        bundleIndex: 11,
        popular: true,
        bundle: const StoreBundle(
          id: 'mega',
          name: 'Mega',
          diamonds: 10500000,
          subunitsPerDiamond: 300,
          price: Money(amountMinor: 594900, currency: 'INR'),
          bonusPercent: 0,
          vip: false,
        ),
      );
      expect(find.byKey(const ValueKey('package-pay')), findsOneWidget);
      expect(t.getBottomRight(find.byKey(const ValueKey('package-pay'))).dy, lessThanOrEqualTo(568));
      expect(t.takeException(), isNull);
    });
  }
}
