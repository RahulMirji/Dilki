import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_controller.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_view.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_sheet.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 35 Withdrawal History. A row opens its detail sheet; back returns to 32 Host Wallet.
class WithdrawalHistoryScreen extends ConsumerWidget {
  const WithdrawalHistoryScreen({super.key, required this.params});

  final Map<String, String> params;

  void _open(BuildContext context, Withdrawal w) {
    final receipt = w.receiptUrl;
    unawaited(
      showDilkiSheet<void>(
        context,
        builder: (_) => WithdrawalSheet(
          withdrawal: w,
          onReceipt: () {
            if (receipt != null) unawaited(openExternalLink(receipt));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(withdrawalHistoryControllerProvider.notifier);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: WithdrawalHistoryView(
          state: ref.watch(withdrawalHistoryControllerProvider),
          deviceOnline: isOnline(ref),
          onBack: () => context.canPop() ? context.pop() : context.goScreen('32'),
          onRow: (w) => _open(context, w),
          onRetry: () => unawaited(ctrl.retry()),
          onRefresh: ctrl.refresh,
          onNearEnd: () => unawaited(ctrl.loadMore()),
        ),
      ),
    );
  }
}
