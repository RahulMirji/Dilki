import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/history/data/withdrawal_history_repository.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_controller.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_history_view.dart';
import 'package:dilki_mobile/features/payouts/history/withdrawal_sheet.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 35 Withdrawal History. A row opens its detail sheet; back returns to 32 Host Wallet.
class WithdrawalHistoryScreen extends ConsumerWidget {
  const WithdrawalHistoryScreen({super.key, required this.params});

  final Map<String, String> params;

  Future<void> _open(BuildContext context, WidgetRef ref, Withdrawal previous) async {
    final account = ref.read(chatAccountProvider);
    final Withdrawal w;
    try {
      w = await ref.read(withdrawalHistoryControllerProvider.notifier).detail(previous.id);
    } on Object {
      if (context.mounted && ref.read(chatAccountProvider) == account) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).wdHistoryErrorBody)));
      }
      return;
    }
    if (!context.mounted || ref.read(chatAccountProvider) != account) return;
    final receipt = w.receiptUrl;
    unawaited(
      showDilkiSheet<void>(
        context,
        builder: (sheetContext) => Consumer(
          builder: (context, sheetRef, _) {
            sheetRef.listen<String?>(chatAccountProvider, (before, after) {
              if (after != account && sheetContext.mounted) {
                Navigator.of(sheetContext).pop();
              }
            });
            return WithdrawalSheet(
              withdrawal: w,
              onReceipt: () {
                if (receipt != null && sheetRef.read(chatAccountProvider) == account) {
                  unawaited(openExternalLink(receipt));
                }
              },
            );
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
          onBack: () => context.backOrScreen('32'),
          onRow: (w) => unawaited(_open(context, ref, w)),
          onRetry: () => unawaited(ctrl.retry()),
          onRefresh: ctrl.refresh,
          onNearEnd: () => unawaited(ctrl.loadMore()),
          onRecovery: () async {
            await context.pushScreen<void>('34');
            if (context.mounted) unawaited(ctrl.refresh());
          },
        ),
      ),
    );
  }
}
