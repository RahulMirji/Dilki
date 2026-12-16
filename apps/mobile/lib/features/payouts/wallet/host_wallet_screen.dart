import 'dart:async';
import 'package:dilki_mobile/core/app_providers.dart';

import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/calls/data/call_peer_photo.dart';
import 'package:dilki_mobile/features/chat/data/chat_peer_photo.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/host_earnings_repository.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_earnings_view.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_controller.dart';
import 'package:dilki_mobile/features/payouts/wallet/host_wallet_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/welcome/language_sheet.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      showDilkiSheet<void>(context, builder: (_) => CommissionSheet(commissionPercent: s.wallet.commissionPercent)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final online = isOnline(ref);
    final walletState = ref.watch(hostWalletControllerProvider);
    final modern = walletState is HostWalletLoaded && walletState.wallet.earningsCurrency == 'INR';
    // Back online after a failed first load: try again by itself.
    ref.listen<bool>(onlineProvider.select((v) => v.value ?? true), (was, now) {
      if (was == false && now && ref.read(hostWalletControllerProvider) is HostWalletFailed) {
        unawaited(_ctrl.load());
      }
    });
    final shell = ref.watch(shellControllerProvider);
    final identity = shell is ShellLoaded ? shell.summary : null;
    final earnings = modern
        ? HostEarningsView(
            key: ValueKey(ref.watch(chatAccountProvider)),
            state: ref.watch(hostEarningsControllerProvider),
            wallet: walletState.wallet,
            onKyc: () => unawaited(_open('51')),
            onMethod: () => unawaited(_openMethod()),
            onWithdraw: () => unawaited(_open('34')),
            onHistory: () => unawaited(_open('35')),
            onLanguage: () => unawaited(showLanguageSheet(context)),
            avatar: accountAvatarImage(ref, identity?.avatarUrl),
            name: identity?.nickname,
            imageForEntry: (entry) => entry.kind == EarningKind.message
                ? chatPeerPhotoImage(ref, entry.photoUrl)
                : callPeerPhotoImage(ref, entry.photoUrl),
            deviceOnline: online,
            onBack: () => context.backOrScreen('24'),
            onPeriod: (period) => unawaited(ref.read(hostEarningsControllerProvider.notifier).load(period)),
            onRefresh: () async {
              await Future.wait([_ctrl.refresh(), ref.read(hostEarningsControllerProvider.notifier).load()]);
            },
            onMore: () => unawaited(ref.read(hostEarningsControllerProvider.notifier).loadMore()),
          )
        : null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.hostEarnings,
        child: modern
            ? earnings!
            : HostWalletView(
                state: walletState,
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
