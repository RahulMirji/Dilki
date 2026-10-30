import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:frndu_mobile/features/payouts/wallet/host_wallet_view.dart';
import 'package:frndu_mobile/features/shell/app_shell.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';

/// 32 Host Earnings Wallet, the Earnings tab root of the host shell.
class HostWalletScreen extends ConsumerStatefulWidget {
  const HostWalletScreen({super.key});

  @override
  ConsumerState<HostWalletScreen> createState() => _HostWalletScreenState();
}

class _HostWalletScreenState extends ConsumerState<HostWalletScreen> {
  HostWalletController get _ctrl => ref.read(hostWalletControllerProvider.notifier);

  /// Opens [id] above the tab; the figures are read again when it comes back (a withdrawal,
  /// a new payout method or a KYC step changes them).
  Future<void> _open(String id) async {
    await context.pushScreen<void>(id);
    if (mounted) unawaited(_ctrl.refresh());
  }

  /// 33 comes back with `true` once a method is saved; the KYC step (51) is next.
  Future<void> _openMethod() async {
    final saved = await context.pushScreen<bool>('33');
    if (!mounted) return;
    if (saved == true) {
      await _open('51');
    } else {
      unawaited(_ctrl.refresh());
    }
  }

  void _commission() {
    final s = ref.read(hostWalletControllerProvider);
    if (s is! HostWalletLoaded) return;
    unawaited(
      showFrnduSheet<void>(context, builder: (_) => CommissionSheet(commissionPercent: s.wallet.commissionPercent)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final online = isOnline(ref);
    // Back online after a failed first load: try again by itself.
    ref.listen<bool>(onlineProvider.select((v) => v.value ?? true), (was, now) {
      if (was == false && now && ref.read(hostWalletControllerProvider) is HostWalletFailed) {
        unawaited(_ctrl.load());
      }
    });
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.hostEarnings,
        child: HostWalletView(
          state: ref.watch(hostWalletControllerProvider),
          deviceOnline: online,
          onCommission: _commission,
          onHistory: () => unawaited(_open('35')),
          onMethod: () => unawaited(_openMethod()),
          onKyc: () => unawaited(_open('51')),
          onCashOut: () => unawaited(_open('34')),
          onRetry: () => unawaited(_ctrl.load()),
        ),
      ),
    );
  }
}
