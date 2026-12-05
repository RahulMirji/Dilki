import 'dart:async';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/payouts/data/host_wallet_repository.dart';
import 'package:dilki_mobile/features/payouts/data/payout_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class HostWalletState {
  const HostWalletState();
}

class HostWalletLoading extends HostWalletState {
  const HostWalletLoading();
}

class HostWalletFailed extends HostWalletState {
  const HostWalletFailed(this.failure);

  final AppFailure failure;
}

class HostWalletLoaded extends HostWalletState {
  const HostWalletLoaded(this.wallet);

  final HostWallet wallet;
}

/// What the bottom action of 32 offers, in the order the rules apply.
enum WalletAction {
  /// No payout method yet: the button opens 33.
  addMethod,

  /// KYC is not verified: Cash Out is disabled with the KYC note.
  kycLocked,

  /// Less than the minimum is available: Cash Out is disabled with the minimum note.
  belowMinimum,

  /// Cash Out opens 34.
  cashOut,
}

WalletAction walletActionOf(HostWallet w) {
  if (w.payoutMethod == null) return WalletAction.addMethod;
  if (w.kycStatus != WalletKycStatus.verified) return WalletAction.kycLocked;
  if (w.available < w.minWithdrawal) return WalletAction.belowMinimum;
  return WalletAction.cashOut;
}

class HostWalletController extends Notifier<HostWalletState> {
  /// The running load; a second call while it runs waits for it instead of reading twice.
  Future<void>? _loading;
  int _accountEpoch = 0;

  @override
  HostWalletState build() {
    ref.watch(chatAccountProvider);
    _accountEpoch++;
    _loading = null;
    Timer? refresh;
    final sub = ref.watch(chatEventsProvider).events.listen((event) {
      if (event is WalletUpdated) {
        refresh ??= Timer(const Duration(seconds: 1), () {
          refresh = null;
          if (ref.mounted) unawaited(load());
        });
      }
    });
    ref.onDispose(() {
      _accountEpoch++;
      refresh?.cancel();
      unawaited(sub.cancel());
    });
    unawaited(Future.microtask(load));
    return const HostWalletLoading();
  }

  Future<void> load() {
    final epoch = _accountEpoch;
    return _loading ??= _load(epoch).whenComplete(() {
      if (epoch == _accountEpoch) _loading = null;
    });
  }

  /// Reads the wallet again without showing the skeleton (back from 33, 34 or 51).
  Future<void> refresh() => load();

  Future<void> _load(int epoch) async {
    if (state is! HostWalletLoaded) state = const HostWalletLoading();
    try {
      final wallet = await ref.read(hostWalletRepositoryProvider).wallet();
      if (ref.mounted && epoch == _accountEpoch) state = HostWalletLoaded(wallet);
    } on Object catch (e) {
      if (!ref.mounted || epoch != _accountEpoch) return;
      // A failed refresh keeps the figures already on screen.
      if (state is! HostWalletLoaded) state = HostWalletFailed(AppFailure.from(e));
    }
  }
}

final hostWalletControllerProvider = NotifierProvider.autoDispose<HostWalletController, HostWalletState>(
  HostWalletController.new,
);
