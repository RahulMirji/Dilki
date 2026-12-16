import 'dart:async';
import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_quotes.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/features/wallet/store/recharge_quote_sheet.dart';
import 'package:dilki_mobile/features/wallet/store/store_controller.dart';
import 'package:dilki_mobile/features/wallet/store/store_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final walletResumeOfferProvider = FutureProvider.autoDispose<WalletOffer?>((ref) async {
  ref.watch(chatAccountProvider);
  final offer = await ref.watch(offerRepositoryProvider).current();
  return offer?.resumeQuoteId == null ? null : offer;
});

/// 30 Wallet keeps the user tab bar and a Back action from every recharge entry point.
/// A completed purchase opens 48 Payment Result for its order.
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen> {
  StoreController get _ctrl => ref.read(storeControllerProvider.notifier);

  bool _quoting = false;
  Future<void> _buy(StoreBundle bundle) async {
    if (_quoting) return;
    _quoting = true;
    try {
      final account = ref.read(chatAccountProvider);
      final purchases = ref.read(storePurchasesProvider);
      RechargeQuote? quote;
      if (purchases is QuotedStorePurchases) {
        try {
          quote = await ref.read(rechargeQuotesProvider).create(bundle.id);
        } on Object catch (error) {
          final failure = AppFailure.from(error);
          if (failure is! ApiFailure || (failure.code != 'PROMOTIONS_UNAVAILABLE' && failure.status != 404)) rethrow;
        }
      }
      if (!mounted || ref.read(chatAccountProvider) != account) return;
      final current = ref.read(storeControllerProvider);
      final bundles = current is StoreLoaded ? current.catalog.bundles : const <StoreBundle>[];
      final bundleIndex = bundles.indexWhere((b) => b.id == bundle.id);
      final rates = current is StoreLoaded ? current.catalog.usageRates : null;
      final confirmed = await showPackagePurchase(
        context,
        bundle,
        quote: quote,
        usageRates: rates,
        bundleIndex: bundleIndex >= 0 ? bundleIndex : null,
        popular: bundle.popular || bundleIndex == 4,
      );
      if (confirmed != true || !mounted || ref.read(chatAccountProvider) != account) return;
      final outcome = quote != null && purchases is QuotedStorePurchases
          ? await _ctrl.buyQuote(bundle.id, quote.id)
          : await _ctrl.buy(bundle.id);
      await _handlePurchase(outcome);
    } on Object catch (error) {
      await _handlePurchase(PurchaseFailed(AppFailure.from(error)));
    } finally {
      _quoting = false;
    }
  }

  Future<void> _resume(WalletOffer offer) async {
    if (_quoting) return;
    _quoting = true;
    try {
      await _handlePurchase(await _ctrl.buyQuote(offer.bundleId, offer.resumeQuoteId!));
    } finally {
      _quoting = false;
    }
  }

  Future<void> _handlePurchase(PurchaseOutcome? outcome) async {
    if (!mounted) return;
    ref.invalidate(walletResumeOfferProvider);
    switch (outcome) {
      case PurchaseCompleted(:final orderId):
        await context.pushScreen<String>('48', params: {'order': orderId, 'celebrate': '1'});
        // Back from 48 (done or "Try again"): reload the prices and the balance, here and in the
        // shell (the side drawer and the bar read it), so neither shows the old one.
        if (mounted) {
          unawaited(_ctrl.load());
          unawaited(ref.read(shellControllerProvider.notifier).refresh());
        }
      case PurchaseFailed(:final failure):
        final l = AppLocalizations.of(context);
        final message = switch (failure) {
          NetworkFailure() => l.storePurchaseOffline,
          ApiFailure(code: 'WALLET_CHECKOUT_LIMIT') => l.storeCheckoutBusy,
          ApiFailure(code: 'WALLET_RECHARGE_LIMIT') => l.storeRechargeLimit,
          ApiFailure(
            code: 'WALLET_BUNDLE_CHANGED' ||
                'QUOTE_EXPIRED' ||
                'PROMOTION_CHANGED' ||
                'PROMOTION_UNAVAILABLE' ||
                'PROMOTION_EXPIRED' ||
                'PROMOTION_BOUND',
          ) =>
            l.storePlanChanged,
          ApiFailure(code: 'PAYMENT_TEST_CONFIGURATION_REQUIRED' || 'WALLET_PURCHASES_PAUSED') =>
            l.storePaymentUnavailable,
          ApiFailure(code: 'RATE_LIMITED') => l.storeCheckoutBusy,
          ApiFailure(code: 'PAYMENT_PROVIDER_RATE_LIMITED') => l.storeCheckoutRateLimited,
          _ => l.storePurchaseFailed,
        };
        if (failure is ApiFailure && failure.code == 'WALLET_BUNDLE_CHANGED') unawaited(_ctrl.load());
        _toast(message);
      case null:
        break;
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DilkiToast(message: message, glyph: LucideGlyph.alertCircle),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final resume = ref.watch(storePurchasesProvider) is QuotedStorePurchases
        ? ref.watch(walletResumeOfferProvider).value
        : null;
    final view = StoreView(
      key: ValueKey(ref.watch(chatAccountProvider)),
      onResume: resume == null ? null : () => unawaited(_resume(resume)),
      state: ref.watch(storeControllerProvider),
      pushed: true,
      deviceOnline: isOnline(ref),
      knownBalance: switch (ref.watch(shellControllerProvider)) {
        ShellLoaded(:final summary) => summary.balanceSubunits ?? summary.diamondBalance,
        _ => null,
      },
      knownDenomination: switch (ref.watch(shellControllerProvider)) {
        ShellLoaded(:final summary) => summary.subunitsPerDiamond,
        _ => 1,
      },
      onBack: () {
        final host = widget.params['host'];
        if (host != null) {
          context.goScreen('16', params: {'id': host});
        } else {
          context.backOrScreen('13');
        }
      },
      onHistory: () => context.pushScreen('31'),
      onBundle: (b) => unawaited(_buy(b)),
      onRetry: () => unawaited(_ctrl.load()),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: widget.params['from'] == '22' ? view : AppShell(tab: ShellTab.wallet, child: view),
      ),
    );
  }
}
