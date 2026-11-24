import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/store_controller.dart';
import 'package:dilki_mobile/features/wallet/store/store_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

// The generator's BUNDLES: 100 / 550 / 1,200 / 3,000 diamonds for 299 / 499 / 699 / 999 INR.
const _bundles = [
  StoreBundle(
    id: 'B100',
    diamonds: 100,
    bonusPercent: 0,
    price: Money(amountMinor: 29900, currency: 'INR'),
    vip: false,
  ),
  StoreBundle(
    id: 'B550',
    diamonds: 550,
    bonusPercent: 10,
    price: Money(amountMinor: 49900, currency: 'INR'),
    vip: false,
  ),
  StoreBundle(
    id: 'B1200',
    diamonds: 1200,
    bonusPercent: 20,
    price: Money(amountMinor: 69900, currency: 'INR'),
    vip: false,
  ),
  StoreBundle(
    id: 'B3000',
    diamonds: 3000,
    bonusPercent: 30,
    price: Money(amountMinor: 99900, currency: 'INR'),
    vip: true,
  ),
];

StoreState _loaded(int balance, {String? purchasing}) => StoreLoaded(
  catalog: StoreCatalog(balance: balance, bundles: _bundles),
  purchasing: purchasing,
);

Future<void> _frame(WidgetTester t, String frame, StoreState s, {bool pushed = false, bool online = true}) async {
  // The shell summary's balance, shown above the prices error.
  const knownBalance = 1250;
  final view = StoreView(
    state: s,
    pushed: pushed,
    deviceOnline: online,
    knownBalance: knownBalance,
    onBack: () {},
    onHistory: () {},
    onBundle: (_) {},
    onRetry: () {},
  );
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: pushed ? view : AppShellView(tab: ShellTab.wallet, unreadChats: 0, onTab: (_) {}, child: view),
    ),
  );
  await expectParity(t, frame);
}

void main() {
  group('30 Recharge Store parity', () {
    testWidgets('Tab-Root', (t) => _frame(t, '30_Recharge-Store_Tab-Root', _loaded(1250)));
    testWidgets('Pushed', (t) => _frame(t, '30_Recharge-Store_Pushed', _loaded(1250), pushed: true));
    testWidgets('Loading', (t) => _frame(t, '30_Recharge-Store_Loading', const StoreLoading()));
    testWidgets('Balance-Zero', (t) => _frame(t, '30_Recharge-Store_Balance-Zero', _loaded(0)));
    testWidgets('Balance-Five-Digit', (t) => _frame(t, '30_Recharge-Store_Balance-Five-Digit', _loaded(12480)));
    testWidgets('Negative-Balance', (t) => _frame(t, '30_Recharge-Store_Negative-Balance', _loaded(-120)));
    testWidgets(
      'Prices-Failed',
      (t) => _frame(t, '30_Recharge-Store_Prices-Failed', const StoreFailed(NetworkFailure())),
    );
    testWidgets(
      'Purchase-Processing',
      (t) => _frame(t, '30_Recharge-Store_Purchase-Processing', _loaded(1250, purchasing: 'B550')),
    );
    testWidgets('Offline', (t) => _frame(t, '30_Recharge-Store_Offline', _loaded(1250), online: false));
  });
}
