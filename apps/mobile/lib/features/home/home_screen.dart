import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_controller.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/features/match/quick_match/quick_match_screen.dart';
import 'package:dilki_mobile/features/safety/data/blocks_repository.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:dilki_mobile/features/wallet/offer/offer_controller.dart';
import 'package:dilki_mobile/features/wallet/offer/offer_popup.dart';
import 'package:dilki_mobile/features/wallet/spin/spin_wheel_popup.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_quotes.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/shared/data/account_avatar_image.dart';
import 'package:dilki_mobile/shared/data/host_photo_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 13 Home Feed, the Explore tab root of the user shell.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  final _scroll = ScrollController();
  bool _showNewHosts = false;
  bool _wasAtTop = true;
  Timer? _walletRefresh;
  StreamSubscription<ChatEvent>? _walletEvents;

  HomeController get _ctrl => ref.read(homeControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startPresence();
    _scroll.addListener(_onScroll);
    _connectWallet(ref.read(chatEventsProvider));
  }

  void _connectWallet(ChatEvents events) {
    unawaited(_walletEvents?.cancel());
    _walletEvents = events.events.listen((event) {
      if (event is WalletUpdated) {
        _walletRefresh ??= Timer(const Duration(seconds: 1), () {
          _walletRefresh = null;
          if (mounted) unawaited(_ctrl.refreshBalance());
        });
      }
    });
  }

  void _startPresence() =>
      _ctrl.startPresenceUpdates(isVisible: () => mounted && ModalRoute.of(context)?.isCurrent != false);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPresence();
      unawaited(_restoreFeed());
    } else {
      _ctrl.stopPresenceUpdates();
    }
  }

  Future<void> _refresh() {
    ref.invalidate(hostPhotoProvider);
    return _ctrl.refresh();
  }

  Future<void> _restoreFeed() {
    final current = ref.read(homeControllerProvider);
    // Returning to a lower part of the feed must not mark unseen arrivals as read.
    if (_showNewHosts && current is HomeLoaded && !current.offline) return _ctrl.pollPresence();
    return _refresh();
  }

  void _onScroll() {
    final atTop = _scroll.hasClients && _scroll.offset <= 0.5;
    final returned = atTop && !_wasAtTop;
    _wasAtTop = atTop;
    final current = ref.read(homeControllerProvider);
    if (returned && current is HomeLoaded && current.newlyOnline.isNotEmpty) {
      unawaited(_refresh());
    }
  }

  void _onTopHostsPassed(bool passed) {
    if (_showNewHosts != passed) setState(() => _showNewHosts = passed);
    _ctrl.watchNewOnline(passed);
  }

  void _scrollToTopAndRefresh() {
    if (_scroll.hasClients) {
      unawaited(_scroll.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic));
    }
    unawaited(_refresh());
    setState(() => _showNewHosts = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.removeListener(_onScroll);
    _walletRefresh?.cancel();
    unawaited(_walletEvents?.cancel());
    _scroll.dispose();
    super.dispose();
  }

  /// Once per app launch, right after the feed first loads live: the offer popup, when the
  /// server has an offer for this user (no recharge yet, or a running promotion).
  Future<void> _maybeShowOffer(HomeLoaded s) async {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final offer = await ref.read(offerPopupProvider.notifier).take();
    if (offer == null || !mounted) return;
    // Not over another screen the user opened in the meantime.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String? orderId;
    await showOfferPopup(
      context,
      offer: offer,
      balance: diamondAmount(
        s.summary.balanceSubunits ?? s.summary.balance,
        denomination: s.summary.subunitsPerDiamond,
        locale: locale,
      ),
      onBuy: () async {
        orderId = await _buyOffer(offer);
        return orderId != null;
      },
    );
    if (orderId == null || !mounted || ModalRoute.of(context)?.isCurrent == false) return;
    await context.pushScreen<String>('48', params: {'order': orderId!, 'celebrate': '1'});
    if (mounted) {
      unawaited(_ctrl.refresh());
      unawaited(ref.read(shellControllerProvider.notifier).refresh());
    }
  }

  /// Buy Now: the store purchase of the offer's bundle, then 48 Payment Result for the order
  /// (the popup closes first). Null when the purchase failed: the popup says so.
  Future<String?> _buyOffer(WalletOffer offer) async {
    final String orderId;
    try {
      final purchases = ref.read(storePurchasesProvider);
      if (purchases is QuotedStorePurchases) {
        final quoteId =
            offer.resumeQuoteId ??
            (await ref
                    .read(rechargeQuotesProvider)
                    .create(
                      offer.bundleId,
                      rewardId: offer.rewardId,
                      campaignVersion: offer.campaignVersion,
                      pricingVersion: offer.pricingVersion,
                    ))
                .id;
        orderId = await (purchases as QuotedStorePurchases).purchaseQuote(quoteId);
      } else {
        orderId = await purchases.purchase(offer.bundleId);
      }
    } on Object catch (_) {
      return null;
    }
    return orderId;
  }

  ImageProvider? _image(String? url) => hostPhotoImage(ref, url);

  @override
  Widget build(BuildContext context) {
    ref.listen<ChatEvents>(chatEventsProvider, (_, next) => _connectWallet(next));
    ref.listen(homeControllerProvider, (_, next) {
      if (next is HomeLoaded && !next.offline && !ref.read(offerPopupProvider)) unawaited(_maybeShowOffer(next));
    });
    ref.listen(onlineProvider, (previous, next) {
      if (previous?.value == false &&
          next.value == true &&
          (WidgetsBinding.instance.lifecycleState == null ||
              WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed)) {
        unawaited(_restoreFeed());
      }
    });
    // A block or unblock changes who the server lists.
    ref.listen(blocksRevisionProvider, (_, _) => unawaited(_refresh()));
    final connected = isOnline(ref);
    final s = ref.watch(homeControllerProvider);
    final filters = ref.watch(feedFiltersProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final (summary, feed, notice) = switch (s) {
      HomeLoading() => (null, null, null),
      HomeFailed() => (null, null, HomeNotice.error),
      HomeLoaded() => (
        s.summary,
        HomeFeedUi(banners: s.summary.banners, hosts: s.listed, refreshing: s.refreshing, loadingMore: s.loadingMore),
        s.offline
            ? HomeNotice.offline
            : !connected || s.presenceUncertain
            ? HomeNotice.presenceUnconfirmed
            : s.summary.verificationPending
            ? HomeNotice.guestPending
            : null,
      ),
    };
    final nickname = summary?.nickname;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppShell(
        tab: ShellTab.explore,
        child: HomeView(
          name: nickname == null || nickname.isEmpty ? null : nickname,
          initial: nickname == null || nickname.isEmpty ? null : nickname.characters.first.toUpperCase(),
          avatar: accountAvatarImage(ref, summary?.avatarUrl),
          balance: summary == null
              ? null
              : diamondAmount(
                  summary.balanceSubunits ?? summary.balance,
                  denomination: summary.subunitsPerDiamond,
                  locale: locale,
                ),
          feed: feed,
          notice: notice,
          failure: switch (s) {
            HomeFailed(:final failure) => failure,
            HomeLoaded(:final failure, :final presenceFailure) => failure ?? presenceFailure,
            _ => null,
          },
          online: connected,
          filterCount: filters.activeCount,
          image: _image,
          scrollController: _scroll,
          showNewHostsPill: _showNewHosts && s is HomeLoaded && !s.offline && !s.presenceUncertain && !s.refreshing,
          newOnlineHosts: s is HomeLoaded ? s.newlyOnline : const [],
          onTopHostsPassed: _onTopHostsPassed,
          onNewHostsTap: _scrollToTopAndRefresh,
          retrying: s is HomeFailed && s.refreshing,
          onAvatar: () => AppShell.openDrawer(context),
          onBalance: () => context.pushScreen<void>('30'),
          onFilters: () => context.pushScreen<void>('14'),
          onBanner: (b) => b.kind == BannerKind.spin
              ? unawaited(
                  showSpinWheel(context, onRecharge: () => context.pushScreen<void>('30', params: {'from': '13'})).then(
                    (_) {
                      if (mounted) unawaited(_ctrl.refresh());
                    },
                  ),
                )
              : context.pushScreen<void>(b.target, params: {if (b.hostId != null) 'id': b.hostId!}),
          onHost: (h) => context.pushScreen<void>('16', params: {'id': h.id}),
          // As 16 does: 17 Ringing with the host and the mode. 17 sends a low balance to 30.
          onCall: (h, kind) => context.pushScreen<void>('17', params: {'host': h.id, 'mode': kind.wire}),
          // Only exposed for hosts whose feed capability enables chat.
          onMessage: (h) => context.pushScreen<void>('28', params: {'host': h.id}),
          onQuickMatch: () => unawaited(showQuickMatch(context)),
          onRefresh: _refresh,
          onNearEnd: () => unawaited(_ctrl.loadMore()),
        ),
      ),
    );
  }
}
