import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/features/wallet/transactions/data/transactions_repository.dart';
import 'package:frndu_mobile/features/wallet/transactions/transactions_controller.dart';
import 'package:frndu_mobile/features/wallet/transactions/transactions_sheets.dart';
import 'package:frndu_mobile/features/wallet/transactions/transactions_view.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';

import '../support/frame_harness.dart';

// The generator's TX list (local times, so the test does not depend on the machine's zone).
final _recharge550 = Transaction(
  id: 'TX-1',
  kind: TxKind.recharge,
  createdAt: DateTime(2026, 10, 9, 9),
  diamonds: 550,
  status: TxStatus.succeeded,
  receiptId: 'RCPT-88415',
);
final _callPriya = Transaction(
  id: 'TX-2',
  kind: TxKind.call,
  createdAt: DateTime(2026, 10, 8, 21, 41),
  diamonds: -480,
  counterpartName: 'Priya',
  videoCall: true,
  durationSeconds: 760,
);
final _chat = Transaction(
  id: 'TX-3',
  kind: TxKind.chat,
  createdAt: DateTime(2026, 10, 8, 18, 2),
  diamonds: -9,
  counterpartName: 'Ananya',
  messageCount: 3,
);
final _recharge100 = Transaction(
  id: 'TX-4',
  kind: TxKind.recharge,
  createdAt: DateTime(2026, 10, 5, 13, 15),
  diamonds: 100,
  status: TxStatus.pending,
  receiptId: 'RCPT-88102',
);
final _callMeera = Transaction(
  id: 'TX-5',
  kind: TxKind.call,
  createdAt: DateTime(2026, 10, 4, 22, 20),
  diamonds: -200,
  counterpartName: 'Meera',
  videoCall: false,
  durationSeconds: 302,
);
final _recharge1200 = Transaction(
  id: 'TX-6',
  kind: TxKind.recharge,
  createdAt: DateTime(2026, 10, 1, 20),
  diamonds: 1200,
  status: TxStatus.failed,
  receiptId: 'RCPT-87730',
);
final _all = [_recharge550, _callPriya, _chat, _recharge100, _callMeera, _recharge1200];
final _recharges = [_recharge550, _recharge100, _recharge1200];

TxState _state(TxBody body, {TxTab tab = TxTab.all, TxKind? type}) => TxState(
  query: TxQuery(tab: tab, type: type),
  body: body,
);

Widget _view(TxState s, {ScrollController? scroll}) => TransactionsView(
  state: s,
  scrollController: scroll,
  onBack: () {},
  onExport: () {},
  onTab: (_) {},
  onType: (_) {},
  onStatus: (_) {},
  onRow: (_) {},
  onRetry: () {},
  onRefresh: () async {},
  onNearEnd: () {},
);

Future<void> _frame(WidgetTester t, String frame, TxState s, {double scroll = 0}) async {
  final controller = ScrollController(initialScrollOffset: scroll);
  addTearDown(controller.dispose);
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: _view(s, scroll: controller)));
  await expectParity(t, frame);
}

Future<void> _sheet(WidgetTester t, String frame, TxState behind, TransactionDetail detail) async {
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _view(behind),
          ColoredBox(color: AppColors.scrim),
          Align(
            alignment: Alignment.bottomCenter,
            child: TransactionSheet(
              detail: detail,
              onClose: () {},
              onDownload: () {},
              onPaymentIssue: () {},
              onCheckStatus: () {},
            ),
          ),
        ],
      ),
    ),
  );
  await expectParity(t, frame);
}

void main() {
  final allLoaded = _state(TxLoaded(items: _all, nextCursor: 'c2'));
  final purchases = _state(TxLoaded(items: _recharges, nextCursor: null), tab: TxTab.purchases);

  group('31 Transaction History parity', () {
    testWidgets('All', (t) => _frame(t, '31_Transaction-History_All', allLoaded));
    testWidgets(
      'Filtered-Recharges',
      (t) => _frame(
        t,
        '31_Transaction-History_Filtered-Recharges',
        _state(TxLoaded(items: _recharges, nextCursor: null), type: TxKind.recharge),
      ),
    );
    testWidgets('Purchases', (t) => _frame(t, '31_Transaction-History_Purchases', purchases));
    testWidgets(
      'Receipt-Sheet',
      (t) => _sheet(
        t,
        '31_Transaction-History_Receipt-Sheet',
        purchases,
        TransactionDetail(
          transaction: _recharge550,
          bundleDiamonds: 550,
          bonusDiamonds: 50,
          amountPaid: const Money(amountMinor: 49900, currency: 'INR'),
          paymentMethod: 'Google Play',
          orderId: 'ORD-88415',
          invoiceId: 'INV-2026-1009-15',
        ),
      ),
    );
    testWidgets(
      'Pending-Sheet',
      (t) => _sheet(
        t,
        '31_Transaction-History_Pending-Sheet',
        purchases,
        TransactionDetail(
          transaction: _recharge100,
          bundleDiamonds: 100,
          amountPaid: const Money(amountMinor: 29900, currency: 'INR'),
          paymentMethod: 'UPI',
          orderId: 'ORD-88102',
        ),
      ),
    );
    testWidgets(
      'Call-Detail-Sheet',
      (t) => _sheet(
        t,
        '31_Transaction-History_Call-Detail-Sheet',
        allLoaded,
        TransactionDetail(transaction: _callPriya, ratePerMinute: 80),
      ),
    );
    testWidgets('Export-Toast', (t) async {
      await pumpFrame(
        t,
        Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            fit: StackFit.expand,
            children: [
              _view(allLoaded),
              const Positioned(
                left: 24,
                right: 24,
                top: 738,
                child: FrnduToast(message: 'Receipts sent to your email', glyph: LucideGlyph.mail),
              ),
            ],
          ),
        ),
      );
      await expectParity(t, '31_Transaction-History_Export-Toast');
    });
    testWidgets(
      'Load-More',
      (t) => _frame(
        t,
        '31_Transaction-History_Load-More',
        _state(TxLoaded(items: _all, nextCursor: 'c2', loadingMore: true)),
        scroll: 140,
      ),
    );
    testWidgets('Loading', (t) => _frame(t, '31_Transaction-History_Loading', _state(const TxLoading())));
    testWidgets(
      'Empty',
      (t) => _frame(t, '31_Transaction-History_Empty', _state(const TxLoaded(items: [], nextCursor: null))),
    );
    testWidgets('Error', (t) => _frame(t, '31_Transaction-History_Error', _state(const TxFailed())));
  });
}
