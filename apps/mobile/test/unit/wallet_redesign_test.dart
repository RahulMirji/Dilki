import 'dart:io';

import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/features/wallet/payment_result/payment_result_view.dart';
import 'package:dilki_mobile/features/wallet/payment_result/widgets/payment_celebration.dart';
import 'package:dilki_mobile/features/wallet/payment_result/widgets/payment_progress.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/store_controller.dart';
import 'package:dilki_mobile/features/wallet/store/store_view.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/transactions_repository.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_controller.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_sheets.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

void _noop() {}
StoreCatalog _walletCatalog() => StoreCatalog(
  balance: 4955,
  subunitsPerDiamond: 300,
  bundles: [
    for (final price in [62, 149, 251, 405, 550, 1049, 1999, 2651, 7999, 9999, 17999, 28499])
      StoreBundle(
        id: 'bundle-$price',
        diamonds: price == 7999 ? 800000 : price * 100,
        subunitsPerDiamond: 300,
        bonusPercent: 0,
        vip: false,
        price: Money(amountMinor: price * 100, currency: 'INR'),
      ),
  ],
);

StoreView _wallet({ValueChanged<StoreBundle>? onBundle, VoidCallback? onHistory}) => StoreView(
  state: StoreLoaded(catalog: _walletCatalog()),
  pushed: true,
  deviceOnline: true,
  onBack: _noop,
  onHistory: onHistory ?? _noop,
  onBundle: onBundle ?? (_) {},
  onRetry: _noop,
);
const _order = PaymentOrder(
  id: 'private-order-id',
  status: PaymentOrderStatus.succeeded,
  diamonds: 14900,
  newBalance: 21100,
  subunitsPerDiamond: 300,
);
PaymentResultView _result(PaymentOrder order) => PaymentResultView(
  order: order,
  onContinue: _noop,
  onViewReceipt: _noop,
  onCheckStatus: _noop,
  onBackToApp: _noop,
  onTryAgain: _noop,
  onChooseAnotherBundle: _noop,
  onContactSupport: null,
);

Future<void> _preview(WidgetTester t, String name) async {
  final directory = Platform.environment['WALLET_UI_PREVIEWS'];
  if (directory == null) return;
  final frame = await captureFrame(t);
  await t.runAsync(() async {
    final file = File('$directory/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(image.encodePng(frame));
  });
}

void main() {
  testWidgets('MVP wallet shows one decimal balance and hides funding details and the resume shortcut', (t) async {
    final catalog = StoreCatalog.fromJson(Json.of({
      'balance': 6800,
      'subunits_per_diamond': 300,
      'billing_policy': 'WHOLE_DIAMOND_SECONDS',
      'legacy_balance_subunits': 6200,
      'new_balance_subunits': 600,
      'bundles': [
        {
          'id': 'basic',
          'name': 'Basic',
          'diamonds': 60000,
          'subunits_per_diamond': 300,
          'bonus_percent': 0,
          'vip': false,
          'price': {'amount_minor': 4900, 'currency': 'INR'},
        },
      ],
    }));
    expect(catalog.wholeDiamondBilling, isTrue);
    expect(catalog.legacyBalance, 6200);
    expect(catalog.newBalance, 600);
    await pumpFrame(
      t,
      Scaffold(
        body: StoreView(
          state: StoreLoaded(catalog: catalog),
          pushed: true,
          deviceOnline: true,
          onBack: _noop,
          onHistory: _noop,
          onBundle: (_) {},
          onRetry: _noop,
          onResume: _noop,
        ),
      ),
      size: const Size(390, 835),
    );
    await t.pumpAndSettle();
    expect(find.text('22.67'), findsOneWidget);
    expect(find.text('≈22.67'), findsNothing);
    expect(find.textContaining('Legacy balance:'), findsNothing);
    expect(find.textContaining('New balance:'), findsNothing);
    expect(find.text('Resume discounted recharge'), findsNothing);
    expect(catalog.balance, 6800);
    expect(catalog.legacyBalance, 6200);
    expect(catalog.newBalance, 600);
    expect(find.text('₹49'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('wallet-learn-more')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('wallet-learn-more')));
    await t.pumpAndSettle();
    expect(
      find.text('New packages and charges use whole diamonds. Legacy funds keep their original service rates and exact fractions.'),
      findsOneWidget,
    );
    expect(find.textContaining('nearest whole diamond'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('pending payment shows the confirmation timeline and hides identifiers', (t) async {
    await pumpFrame(
      t,
      Scaffold(
        body: _result(
          const PaymentOrder(
            id: 'private-order-id',
            status: PaymentOrderStatus.pending,
            diamonds: 14900,
            subunitsPerDiamond: 300,
          ),
        ),
      ),
    );
    expect(find.text('Payment initiated'), findsOneWidget);
    expect(find.text('Bank confirmation'), findsOneWidget);
    expect(find.text('Diamonds credited'), findsOneWidget);
    expect(find.byType(PaymentProgressHero), findsOneWidget);
    expect(
      t.getRect(find.byType(PaymentProgressSteps)).bottom,
      lessThan(t.getRect(find.text('Check status')).top - 12),
    );
    expect(find.text('Order ID'), findsNothing);
    expect(find.text('private-order-id'), findsNothing);
    expect(find.textContaining('added'), findsNothing);
    expect(t.takeException(), isNull);
    await _preview(t, 'payment-pending');
  });

  testWidgets('verified payment uses the onboarding completion mark and no order ID', (t) async {
    await pumpFrame(t, Scaffold(body: _result(_order)));
    expect(find.byType(SuccessMark), findsOneWidget);
    expect(find.text('+≈49.67 added'), findsOneWidget);
    expect(find.text('private-order-id'), findsNothing);
    expect(find.text('Order ID'), findsNothing);
    expect(t.takeException(), isNull);
    await _preview(t, 'payment-success');
  });

  testWidgets('failed payment matches the reference hierarchy and preserves both recovery actions', (t) async {
    await pumpFrame(
      t,
      Scaffold(
        body: _result(
          const PaymentOrder(
            id: 'private-order-id',
            status: PaymentOrderStatus.failed,
            diamonds: 14900,
            failureReason: PaymentFailureReason.timeout,
          ),
        ),
      ),
      size: const Size(390, 822),
    );
    final art = t.getRect(find.byKey(const ValueKey('payment-failure-art')));
    final title = t.getRect(find.byKey(const ValueKey('payment-failure-title')));
    final recovery = t.getRect(find.text('Payment recovery'));
    final safety = t.getRect(find.text('Your wallet is safe'));
    final retry = t.getRect(find.byKey(const ValueKey('payment-failure-retry')));
    expect(art.center.dy, lessThan(title.top));
    expect(title.bottom, lessThan(recovery.top));
    expect(recovery.bottom, lessThan(safety.top));
    expect(safety.bottom, lessThan(retry.top));
    expect(retry.bottom, lessThan(t.getRect(find.text('Choose another bundle')).top));
    expect(find.text('Payment not\ncompleted'), findsOneWidget);
    expect(find.text('private-order-id'), findsNothing);
    expect(find.textContaining('5 to 7'), findsNothing);
    expect(t.takeException(), isNull);
    await _preview(t, 'payment-failure-reference');
  });

  testWidgets('transaction filters share a single row and purchase cards and sheets hide IDs', (t) async {
    final tx = Transaction(
      id: 'private-order-id',
      kind: TxKind.recharge,
      createdAt: DateTime(2026, 12, 4, 12),
      diamonds: 14900,
      status: TxStatus.succeeded,
      receiptId: 'private-receipt-id',
      subunitsPerDiamond: 300,
    );
    await pumpFrame(
      t,
      Scaffold(
        body: TransactionsView(
          state: TxState(
            query: const TxQuery(),
            body: TxLoaded(items: [tx], nextCursor: null),
          ),
          onBack: _noop,
          onExport: _noop,
          onTab: (_) {},
          onType: (_) {},
          onStatus: (_) {},
          onRow: (_) {},
          onRetry: _noop,
          onRefresh: () async {},
          onNearEnd: _noop,
          exportEnabled: false,
        ),
      ),
    );
    final y = t.getCenter(find.text('All types')).dy;
    for (final label in ['Recharges', 'Calls', 'Chat']) {
      expect(t.getCenter(find.text(label)).dy, closeTo(y, 1));
    }
    expect(t.getRect(find.text('Chat')).right, lessThan(390 - 24));
    expect(find.text('private-order-id'), findsNothing);
    expect(find.text('private-receipt-id'), findsNothing);
    expect(t.takeException(), isNull);
    await _preview(t, 'transactions');
    await pumpFrame(
      t,
      Scaffold(
        body: TransactionSheet(
          detail: TransactionDetail(
            transaction: tx,
            orderId: 'private-order-id',
            bundleDiamonds: 14900,
            amountPaid: const Money(amountMinor: 14900, currency: 'INR'),
          ),
          onClose: _noop,
          onCheckStatus: _noop,
        ),
      ),
    );
    expect(find.text('Order ID'), findsNothing);
    expect(find.text('private-order-id'), findsNothing);
  });

  testWidgets('preparing Checkout keeps feedback inside the chosen bundle without a processing toast', (t) async {
    await pumpFrame(
      t,
      Scaffold(
        body: StoreView(
          state: const StoreLoaded(
            catalog: StoreCatalog(
              balance: 0,
              bundles: [
                StoreBundle(
                  id: 'starter',
                  diamonds: 14900,
                  price: Money(amountMinor: 14900, currency: 'INR'),
                  bonusPercent: 0,
                  vip: false,
                  subunitsPerDiamond: 300,
                ),
              ],
            ),
            purchasing: 'starter',
          ),
          pushed: true,
          deviceOnline: true,
          onBack: _noop,
          onHistory: _noop,
          onBundle: (_) {},
          onRetry: _noop,
        ),
      ),
    );
    expect(find.text('Processing…'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('wallet matches reference labels and preserves exact purchase subunits', (t) async {
    StoreBundle? selected;
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    await pumpFrame(
      t,
      PageBackFrame(
        onBack: () => _noop,
        navigateBack: (_) {},
        navigation: navigation,
        child: Scaffold(body: _wallet(onBundle: (bundle) => selected = bundle)),
      ),
      size: const Size(390, 835),
    );
    await t.pumpAndSettle();
    expect(find.byType(TopBarButton), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
    expect(find.text('17'), findsOneWidget);
    expect(find.text('≈16.52'), findsNothing);
    expect(find.text('21'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
    expect(find.text('84'), findsOneWidget);
    expect(find.text('≈20.67'), findsNothing);
    expect(find.text('₹7,999'), findsOneWidget);
    expect(find.text('= ₹3'), findsOneWidget);
    expect(find.text('Learn more about Diamonds'), findsOneWidget);
    expect(t.getSize(find.byKey(const ValueKey('wallet-balance-diamond'))), const Size(40, 40));
    final firstCard = t.getRect(find.byKey(const ValueKey('wallet-bundle-bundle-62')));
    expect(firstCard.left, closeTo(12.5, 0.5));
    expect(firstCard.top, closeTo(259, 1.5));
    expect(t.getRect(find.byKey(const ValueKey('wallet-bundle-bundle-405'))).top, closeTo(405, 1.5));
    expect(t.getRect(find.byKey(const ValueKey('wallet-bundle-bundle-1999'))).top, closeTo(553, 1.5));
    final exchange = t.getRect(find.byKey(const ValueKey('wallet-exchange')));
    final lastBundle = t.getRect(find.byKey(const ValueKey('wallet-bundle-bundle-28499')));
    final moreHeading = t.getRect(find.text('More bundles'));
    final learn = t.getRect(find.byKey(const ValueKey('wallet-learn-more')));
    expect(moreHeading.top, greaterThan(t.getRect(find.byKey(const ValueKey('wallet-bundle-bundle-1999'))).bottom));
    expect(exchange.top, greaterThan(lastBundle.bottom));
    expect(learn.top, greaterThan(exchange.bottom));
    expect(exchange.width, closeTo(132, 0.01));
    expect(exchange.height, closeTo(38, 0.01));
    final firstY = t.getCenter(find.text('₹62')).dy;
    for (final price in ['₹149', '₹251']) {
      expect(t.getCenter(find.text(price)).dy, closeTo(firstY, 1));
    }
    await t.tap(find.text('₹149'));
    expect(selected?.id, 'bundle-149');
    expect(t.takeException(), isNull);
    await _preview(t, 'wallet-crystals');
  });

  testWidgets('wallet header opens history and learn-more sheet', (t) async {
    var openedHistory = false;
    await pumpFrame(
      t,
      Scaffold(body: _wallet(onHistory: () => openedHistory = true)),
      size: const Size(390, 835),
    );
    final title = t.getRect(find.text('Wallet'));
    final history = t.getRect(find.byKey(const ValueKey('wallet-history')));
    expect(history.center.dy, closeTo(title.center.dy, 1));
    await t.tap(find.byKey(const ValueKey('wallet-history')));
    expect(openedHistory, isTrue);
    await t.ensureVisible(find.byKey(const ValueKey('wallet-learn-more')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('wallet-learn-more')));
    await t.pumpAndSettle();
    expect(find.text('About Diamonds'), findsOneWidget);
    expect(find.textContaining('voice calls'), findsOneWidget);
    expect(find.textContaining('nearest whole diamond'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Close'));
    await t.pumpAndSettle();
    expect(find.text('About Diamonds'), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('wallet cards fit small ${locale.languageCode} screens with enlarged text', (t) async {
      await pumpFrame(
        t,
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: Scaffold(body: _wallet()),
        ),
        size: const Size(320, 568),
        locale: locale,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });

    testWidgets('payment states and celebration fit small ${locale.languageCode} screens with large text', (t) async {
      for (final status in PaymentOrderStatus.values) {
        final order = PaymentOrder(
          id: 'private-order-id',
          status: status,
          diamonds: 14900,
          newBalance: 21100,
          subunitsPerDiamond: 300,
          checkoutIncomplete: status == PaymentOrderStatus.failed,
        );
        await pumpFrame(
          t,
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.6), disableAnimations: true),
            child: Scaffold(body: _result(order)),
          ),
          size: const Size(320, 568),
          locale: locale,
        );
        expect(t.takeException(), isNull);
      }
      await pumpFrame(
        t,
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.6), disableAnimations: true),
          child: PaymentCelebration(order: _order, onContinue: _noop),
        ),
        size: const Size(320, 568),
        locale: locale,
      );
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('credit celebration animates once and settles', (t) async {
    await pumpFrame(
      t,
      DilkiBackground(
        child: PaymentCelebration(order: _order, onContinue: _noop),
      ),
      reduceMotion: false,
    );
    await t.pump(const Duration(milliseconds: 400));
    await _preview(t, 'payment-celebration');
    await t.pumpAndSettle();
    expect(find.text('Congratulations!'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
