import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/system/external_links.dart';
import 'package:dilki_mobile/features/wallet/transactions/data/transactions_repository.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_controller.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_sheets.dart';
import 'package:dilki_mobile/features/wallet/transactions/transactions_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 31 Transaction History. Param `tab=purchases` opens the Purchases tab (48 View receipt).
/// A row opens its sheet; a pending purchase's "Check status" opens 48 for its order.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late final TxTab _initialTab = widget.params['tab'] == 'purchases' ? TxTab.purchases : TxTab.all;
  bool _exporting = false;
  bool _opening = false;

  TransactionsController get _ctrl => ref.read(transactionsControllerProvider(_initialTab).notifier);

  void _toast(String message, LucideGlyph glyph) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DilkiToast(message: message, glyph: glyph),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  Future<void> _export() async {
    if (_exporting) return;
    _exporting = true;
    final l = AppLocalizations.of(context);
    try {
      await ref.read(transactionsRepositoryProvider).exportReceipts();
      if (mounted) _toast(l.txExported, LucideGlyph.mail);
    } on Object catch (_) {
      if (mounted) _toast(l.txExportFailed, LucideGlyph.alertCircle);
    } finally {
      _exporting = false;
    }
  }

  Future<void> _open(Transaction tx) async {
    if (_opening) return;
    _opening = true;
    final l = AppLocalizations.of(context);
    try {
      final detail = await ref.read(transactionsRepositoryProvider).detail(tx.id);
      if (!mounted) return;
      final links = ref.read(remoteConfigProvider).value?.links;
      final receipts = links?['receipts'];
      final support = links?['support'];
      final invoice = detail.invoiceId;
      await showDilkiSheet<void>(
        context,
        builder: (sheetContext) => TransactionSheet(
          detail: detail,
          onClose: () => Navigator.of(sheetContext).pop(),
          onDownload: receipts == null || invoice == null
              ? null
              : () => unawaited(openExternalLink('$receipts/${Uri.encodeComponent(invoice)}')),
          onPaymentIssue: support == null ? null : () => unawaited(openExternalLink(support)),
          onCheckStatus: () {
            Navigator.of(sheetContext).pop();
            unawaited(context.pushScreen('48', params: {'order': detail.orderId!}));
          },
        ),
      );
    } on Object catch (_) {
      if (mounted) _toast(l.txErrorTitle, LucideGlyph.alertCircle);
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: TransactionsView(
          state: ref.watch(transactionsControllerProvider(_initialTab)),
          onBack: () => context.canPop() ? context.pop() : context.goScreen('30'),
          onExport: () => unawaited(_export()),
          onTab: (t) => unawaited(_ctrl.setTab(t)),
          onType: (k) => unawaited(_ctrl.setType(k)),
          onStatus: (s) => unawaited(_ctrl.setStatus(s)),
          onRow: (tx) => unawaited(_open(tx)),
          onRetry: () => unawaited(_ctrl.retry()),
          onRefresh: _ctrl.refresh,
          onNearEnd: () => unawaited(_ctrl.loadMore()),
        ),
      ),
    );
  }
}
