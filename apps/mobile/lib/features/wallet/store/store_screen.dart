import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/shell/app_shell.dart';
import 'package:frndu_mobile/features/shell/shell_controller.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:frndu_mobile/features/wallet/store/data/store_repository.dart';
import 'package:frndu_mobile/features/wallet/store/store_controller.dart';
import 'package:frndu_mobile/features/wallet/store/store_view.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:go_router/go_router.dart';

/// 30 Recharge Store. The Wallet tab root inside the app shell; with param `from` (any value,
/// set by the screens that push it: 16, 22, 13.1, the diamond pill) it is a pushed page with a
/// back button. A completed purchase opens 48 Payment Result for its order.
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen> {
  late final bool _pushed = widget.params.containsKey('from');

  StoreController get _ctrl => ref.read(storeControllerProvider.notifier);

  Future<void> _buy(StoreBundle bundle) async {
    final outcome = await _ctrl.buy(bundle.id);
    if (!mounted) return;
    switch (outcome) {
      case PurchaseCompleted(:final orderId):
        await context.pushScreen<String>('48', params: {'order': orderId});
        // Back from 48 (done or "Try again"): reload the prices and the balance, here and in the
        // shell (the side drawer and the bar read it), so neither shows the old one.
        if (mounted) {
          unawaited(_ctrl.load());
          unawaited(ref.read(shellControllerProvider.notifier).refresh());
        }
      case PurchaseFailed():
        _toast(AppLocalizations.of(context).storePurchaseFailed);
      case null:
        break;
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: FrnduToast(message: message, glyph: LucideGlyph.alertCircle),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final view = StoreView(
      state: ref.watch(storeControllerProvider),
      pushed: _pushed,
      deviceOnline: isOnline(ref),
      knownBalance: switch (ref.watch(shellControllerProvider)) {
        ShellLoaded(:final summary) => summary.diamondBalance,
        _ => null,
      },
      onBack: () => context.canPop() ? context.pop() : context.goScreen('13'),
      onHistory: () => context.pushScreen('31'),
      onBundle: (b) => unawaited(_buy(b)),
      onRetry: () => unawaited(_ctrl.load()),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: _pushed ? Scaffold(body: view) : AppShell(tab: ShellTab.wallet, child: view),
    );
  }
}
