import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:frndu_mobile/features/wallet/payment_result/payment_result_compact.dart';
import 'package:frndu_mobile/features/wallet/payment_result/payment_result_view.dart';

import '../support/frame_harness.dart';

void _noop() {}

Future<void> _frame(
  WidgetTester t,
  String frame,
  Widget view, {
  Locale locale = const Locale('en'),
  List<Rect> masks = const [],
}) async {
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: view), locale: locale);
  await expectParity(t, frame, masks: masks);
}

void main() {
  group('48 Payment Result Full Page', () {
    testWidgets('Success-Bonus', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.succeeded,
        diamonds: 550,
        bonusDiamonds: 50,
        newBalance: 1800,
      );
      await _frame(
        t,
        '48_Payment-Result_Success-Bonus',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Success-No-Bonus', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88416',
        status: PaymentOrderStatus.succeeded,
        diamonds: 100,
        newBalance: 1350,
      );
      await _frame(
        t,
        '48_Payment-Result_Success-No-Bonus',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Success-Long-Order-ID', (t) async {
      const order = PaymentOrder(
        id: 'ORD-2026-10-09-8841-5512…',
        status: PaymentOrderStatus.succeeded,
        diamonds: 500,
        newBalance: 1750,
      );
      await _frame(
        t,
        '48_Payment-Result_Success-Long-Order-ID',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Pending', (t) async {
      const order = PaymentOrder(id: 'ORD-88415', status: PaymentOrderStatus.pending, diamonds: 550);
      await _frame(
        t,
        '48_Payment-Result_Pending',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Pending-Checking', (t) async {
      const order = PaymentOrder(id: 'ORD-88415', status: PaymentOrderStatus.pending, diamonds: 550);
      await _frame(
        t,
        '48_Payment-Result_Pending-Checking',
        PaymentResultView(
          order: order,
          isChecking: true,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Failed-Declined', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.failed,
        diamonds: 550,
        failureReason: PaymentFailureReason.declined,
      );
      await _frame(
        t,
        '48_Payment-Result_Failed-Declined',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Failed-Funds', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.failed,
        diamonds: 550,
        failureReason: PaymentFailureReason.insufficientFunds,
      );
      await _frame(
        t,
        '48_Payment-Result_Failed-Funds',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Failed-Store', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.failed,
        diamonds: 550,
        failureReason: PaymentFailureReason.storeError,
      );
      await _frame(
        t,
        '48_Payment-Result_Failed-Store',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });

    testWidgets('Failed-Timeout', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.failed,
        diamonds: 550,
        failureReason: PaymentFailureReason.timeout,
      );
      await _frame(
        t,
        '48_Payment-Result_Failed-Timeout',
        PaymentResultView(
          order: order,
          onContinue: _noop,
          onViewReceipt: _noop,
          onCheckStatus: _noop,
          onBackToApp: _noop,
          onTryAgain: _noop,
          onChooseAnotherBundle: _noop,
          onContactSupport: _noop,
        ),
      );
    });
  });

  group('48 Payment Result Compact Sheets', () {
    Widget compactHost(Widget compactWidget) {
      return Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: AppColors.navy)),
          Positioned.fill(child: ColoredBox(color: AppColors.scrim)),
          Positioned(left: 0, top: 544, width: 390, height: 300, child: compactWidget),
        ],
      );
    }

    testWidgets('Compact-Success', (t) async {
      const order = PaymentOrder(id: 'ORD-88415', status: PaymentOrderStatus.succeeded, diamonds: 50, newBalance: 62);
      await _frame(
        t,
        '48_Payment-Result_Compact-Success',
        compactHost(PaymentResultCompact(order: order, onPrimaryAction: _noop)),
        masks: const [
          // 19 Video Call is drawn behind the sheet; 19 is not built yet (masked)
          Rect.fromLTWH(0, 0, 390, 544),
        ],
      );
    });

    testWidgets('Compact-Pending', (t) async {
      const order = PaymentOrder(id: 'ORD-88415', status: PaymentOrderStatus.pending, diamonds: 50);
      await _frame(
        t,
        '48_Payment-Result_Compact-Pending',
        compactHost(PaymentResultCompact(order: order, onPrimaryAction: _noop)),
        masks: const [
          // 19 Video Call is drawn behind the sheet; 19 is not built yet (masked)
          Rect.fromLTWH(0, 0, 390, 544),
        ],
      );
    });

    testWidgets('Compact-Failed', (t) async {
      const order = PaymentOrder(
        id: 'ORD-88415',
        status: PaymentOrderStatus.failed,
        diamonds: 50,
        failureReason: PaymentFailureReason.declined,
      );
      await _frame(
        t,
        '48_Payment-Result_Compact-Failed',
        compactHost(PaymentResultCompact(order: order, onTryAgain: _noop, onBackToCall: _noop)),
        masks: const [
          // 19 Video Call is drawn behind the sheet; 19 is not built yet (masked)
          Rect.fromLTWH(0, 0, 390, 544),
        ],
      );
    });
  });
}
