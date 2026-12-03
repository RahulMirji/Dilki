import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/avatar_palette.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_quick_match_button.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/decor.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/hosts/banner_carousel.dart';
import 'package:dilki_mobile/shared/widgets/hosts/diamond_pill.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The banner above the feed.
enum HomeNotice { offline, guestPending, error, presenceUnconfirmed }

/// Resolves an API image URL (null when there is none).
typedef ImageFor = ImageProvider? Function(String? url);

/// The feed part of [HomeView]; null while 13 is loading.
class HomeFeedUi {
  const HomeFeedUi({required this.banners, required this.hosts, this.refreshing = false, this.loadingMore = false});

  final List<FeedBanner> banners;

  /// The one host list, top to bottom (the API's `featured` first, then its pages).
  final List<FeedHost> hosts;
  final bool refreshing;
  final bool loadingMore;
}

/// 13 Home Feed: custom header (avatar, greeting, filters, DiamondPill), the scrolling feed (banners,
/// then every host in one column of [HostListCard]s), and the floating Quick Match button. The tab bar itself belongs to
/// the app shell (00), which draws it over this view.
class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.name,
    required this.initial,
    required this.avatar,
    required this.balance,
    required this.feed,
    required this.notice,
    required this.filterCount,
    required this.image,
    required this.onAvatar,
    required this.onBalance,
    required this.onFilters,
    required this.onBanner,
    required this.onHost,
    required this.onCall,
    required this.onMessage,
    required this.onQuickMatch,
    required this.onRefresh,
    required this.onNearEnd,
    this.scrollController,
    this.showNewHostsPill = false,
    this.onNewHostsTap,
    this.newOnlineHosts = const [],
    this.onTopHostsPassed,
    this.retrying = false,
  });

  final String? name;
  final String? initial;
  final ImageProvider? avatar;

  /// Formatted, null while loading.
  final String? balance;
  final HomeFeedUi? feed;
  final HomeNotice? notice;
  final int filterCount;
  final ImageFor image;
  final VoidCallback onAvatar;
  final VoidCallback onBalance;
  final VoidCallback onFilters;
  final ValueChanged<FeedBanner> onBanner;
  final ValueChanged<FeedHost> onHost;

  /// A call button of a card; only offered when the host has that mode and is online.
  final void Function(FeedHost host, CallKind kind) onCall;
  final ValueChanged<FeedHost> onMessage;
  final VoidCallback onQuickMatch;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final ScrollController? scrollController;
  final bool showNewHostsPill;
  final VoidCallback? onNewHostsTap;
  final List<FeedHost> newOnlineHosts;
  final ValueChanged<bool>? onTopHostsPassed;

  /// The first load failed ([notice] is [HomeNotice.error]) and a pull down is trying again.
  final bool retrying;

  /// Content top (under the header). The content runs to the bottom edge, under the floating
  /// bar; the feed ends with room to scroll its last row above the bar and Quick Match.
  static const contentTop = 103.0;
  static const contentBottomInset = 0.0;
  static const _sidePadding = 16.0;
  static const _cardFrameInset = 6.0;
  static const _headerTop = 55.0;
  static const _headerControlSize = 40.0;
  // Use the entire header, including the space above its controls, for the 40% fade start.
  static const _feedViewportTop = contentTop * 0.4;
  static const _topFadeHeight = contentTop - _feedViewportTop;
  static double quickMatchBottom(double inset) => DilkiBottomNav.occupiedHeight(inset) + 12;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final feed = this.feed;
    final showNewHosts = showNewHostsPill && newOnlineHosts.isNotEmpty;
    return _QuickMatchLayer(
      controller: scrollController,
      enabled: feed != null && feed.hosts.isNotEmpty,
      label: l.homeQuickMatch,
      onTap: onQuickMatch,
      child: DilkiBackground(
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: _feedViewportTop,
              bottom: contentBottomInset,
              child: _FeedEdgeFade(
                controller: scrollController,
                child: feed != null
                    ? _FeedBody(view: this, feed: feed, controller: scrollController)
                    : notice == HomeNotice.error
                    ? _FailedBody(retrying: retrying, onRefresh: onRefresh, controller: scrollController)
                    : const Padding(
                        padding: EdgeInsets.only(top: _topFadeHeight),
                        child: _LoadingBody(),
                      ),
              ),
            ),
            Positioned(
              left: _sidePadding,
              right: _sidePadding,
              top: _headerTop,
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: l.homeMenu,
                    onTap: onAvatar,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onAvatar,
                      child: DilkiAvatar(size: _headerControlSize, image: avatar, initial: initial),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: name == null
                        ? const Skeleton(width: 120, height: 24)
                        : FText(
                            l.dashGreeting(name!),
                            style: HostDashboardText.greeting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                  if (feed != null || balance != null) const SizedBox(width: 12),
                  if (feed != null) _FilterButton(filterCount: filterCount, onTap: onFilters),
                  if (feed != null && balance != null) const SizedBox(width: 12),
                  if (balance != null)
                    DiamondPill(
                      value: balance!,
                      semanticLabel: l.diamondPillSemantics(balance!),
                      onTap: onBalance,
                      compact: true,
                    ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: contentTop + 8,
              child: IgnorePointer(
                ignoring: !showNewHosts,
                child: ExcludeSemantics(
                  excluding: !showNewHosts,
                  child: AnimatedOpacity(
                    opacity: showNewHosts ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    child: AnimatedSlide(
                      offset: showNewHosts ? Offset.zero : const Offset(0, -0.3),
                      duration: const Duration(milliseconds: 250),
                      child: Center(
                        child: newOnlineHosts.isEmpty
                            ? const SizedBox.shrink()
                            : _NewHostsPill(hosts: newOnlineHosts.take(5).toList(), image: image, onTap: onNewHostsTap),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scroll notifications also cover feeds without an externally owned controller.
/// Hide on scroll start and restore only once the feed settles back at its top.
class _QuickMatchLayer extends StatefulWidget {
  const _QuickMatchLayer({
    required this.controller,
    required this.enabled,
    required this.label,
    required this.onTap,
    required this.child,
  });

  final ScrollController? controller;
  final bool enabled;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_QuickMatchLayer> createState() => _QuickMatchLayerState();
}

class _QuickMatchLayerState extends State<_QuickMatchLayer> {
  late bool _atTop;
  bool _scrolling = false;
  bool _updateScheduled = false;

  bool _controllerAtTop() {
    final controller = widget.controller;
    if (controller == null) return true;
    return controller.hasClients
        ? (controller.offset - controller.position.minScrollExtent).abs() <= 0.5
        : controller.initialScrollOffset.abs() <= 0.5;
  }

  @override
  void initState() {
    super.initState();
    _atTop = _controllerAtTop();
  }

  @override
  void didUpdateWidget(_QuickMatchLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _atTop = _controllerAtTop();
      _scrolling = false;
    }
  }

  void _update(ScrollMetrics metrics, {bool? scrolling}) {
    final atTop = (metrics.pixels - metrics.minScrollExtent).abs() <= 0.5;
    final isScrolling = scrolling ?? _scrolling;
    if (atTop == _atTop && isScrolling == _scrolling) return;
    // Restoring an offset beyond a shorter feed can start a ballistic scroll
    // during viewport layout. Defer that rebuild, retaining the latest metrics.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      _atTop = atTop;
      _scrolling = isScrolling;
      if (!_updateScheduled) {
        _updateScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateScheduled = false;
          if (mounted) setState(() {});
        });
      }
      return;
    }
    setState(() {
      _atTop = atTop;
      _scrolling = isScrolling;
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _update(
        notification.metrics,
        scrolling: notification is ScrollStartNotification
            ? true
            : notification is ScrollEndNotification
            ? false
            : null,
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.enabled && _atTop && !_scrolling && MediaQuery.viewInsetsOf(context).bottom == 0;
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 160);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) _update(notification.metrics);
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (widget.enabled)
              Positioned(
                left: 24,
                right: 24,
                bottom: HomeView.quickMatchBottom(MediaQuery.paddingOf(context).bottom),
                child: IgnorePointer(
                  ignoring: !visible,
                  child: ExcludeSemantics(
                    excluding: !visible,
                    child: AnimatedOpacity(
                      opacity: visible ? 1 : 0,
                      duration: duration,
                      child: AnimatedSlide(
                        offset: visible ? Offset.zero : const Offset(0, 0.12),
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        child: Center(
                          child: HomeQuickMatchButton(label: widget.label, onTap: widget.onTap, active: visible),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeedEdgeFade extends StatefulWidget {
  const _FeedEdgeFade({required this.controller, required this.child});

  final ScrollController? controller;
  final Widget child;

  @override
  State<_FeedEdgeFade> createState() => _FeedEdgeFadeState();
}

class _FeedEdgeFadeState extends State<_FeedEdgeFade> {
  static const _topHeight = HomeView._topFadeHeight;
  late double _topStrength;
  bool _updateScheduled = false;

  static double _strength(double offset) => (offset / 12).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _topStrength = _controllerStrength();
  }

  double _controllerStrength() {
    final controller = widget.controller;
    return _strength(
      controller == null
          ? 0
          : controller.hasClients
          ? controller.offset - controller.position.minScrollExtent
          : controller.initialScrollOffset,
    );
  }

  @override
  void didUpdateWidget(_FeedEdgeFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _topStrength = _controllerStrength();
      // Scrollable may attach its existing position to the new controller later this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _update(_controllerStrength());
      });
    }
  }

  void _update(double strength) {
    if (strength == _topStrength) return;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      _topStrength = strength;
      if (!_updateScheduled) {
        _updateScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _updateScheduled = false;
          if (mounted) setState(() {});
        });
      }
      return;
    }
    setState(() => _topStrength = strength);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _update(_strength(notification.metrics.pixels - notification.metrics.minScrollExtent));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bottomHeight = MediaQuery.viewInsetsOf(context).bottom > 0
        ? 0.0
        : DilkiBottomNav.bottomGap(MediaQuery.paddingOf(context).bottom) + DilkiBottomNav.barHeight / 2;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
          _update(_strength(notification.metrics.pixels - notification.metrics.minScrollExtent));
        }
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.white.withValues(alpha: 1 - _topStrength),
                    AppColors.white.withValues(alpha: 1 - _topStrength * 0.8),
                    AppColors.white,
                    AppColors.white,
                    AppColors.white.withValues(alpha: bottomHeight > 0 ? 0 : 1),
                  ],
                  stops: [
                    0,
                    math.min(_topHeight * 0.5 / bounds.height, 0.25),
                    math.min(_topHeight / bounds.height, 0.5),
                    1 - math.min(bottomHeight / bounds.height, 0.5),
                    1,
                  ],
                ).createShader(bounds),
                child: widget.child,
              ),
              if (_topStrength > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _topHeight,
                  child: _BlurredEdge(top: true, strength: _topStrength * 0.45),
                ),
              if (bottomHeight > 0)
                Positioned(left: 0, right: 0, bottom: 0, height: bottomHeight, child: const _BlurredEdge(top: false)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlurredEdge extends StatelessWidget {
  const _BlurredEdge({required this.top, this.strength = 1});

  final bool top;
  final double strength;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: top ? 6 : 20, sigmaY: top ? 6 : 20),
        child: CustomPaint(
          painter: _EdgeBlurMaskPainter(top: top, strength: strength),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

class _EdgeBlurMaskPainter extends CustomPainter {
  const _EdgeBlurMaskPainter({required this.top, required this.strength});

  final bool top;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    // Mask inside the backdrop layer; an outer ShaderMask isolates its input and loses the blur.
    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = LinearGradient(
          begin: top ? Alignment.topCenter : Alignment.bottomCenter,
          end: top ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [
            AppColors.white.withValues(alpha: 0),
            AppColors.white.withValues(alpha: strength),
            if (!top) AppColors.white.withValues(alpha: strength),
            AppColors.white.withValues(alpha: 0),
          ],
          stops: top ? const [0, 0.35, 1] : const [0, 0.15, 0.65, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_EdgeBlurMaskPainter oldDelegate) => top != oldDelegate.top || strength != oldDelegate.strength;
}

class _FeedBody extends StatelessWidget {
  const _FeedBody({required this.view, required this.feed, required this.controller});

  final HomeView view;
  final HomeFeedUi feed;
  final ScrollController? controller;

  static const _gap = SizedBox(height: 12);

  /// A call mode the host offers and can take now (16 offers the same ones).
  VoidCallback? _call(FeedHost h, CallKind kind, int? rate) =>
      h.presence != HostPresence.online ||
          (rate == null && !(kind == CallKind.voice ? h.nonBillableVoice : h.nonBillableVideo))
      ? null
      : () => view.onCall(h, kind);

  Widget _card(FeedHost h, double height) => HostListCard(
    height: height,
    frameInset: HomeView._cardFrameInset,
    name: h.name,
    photo: view.image(h.photoUrl),
    presence: h.presence,
    state: h.state,
    age: h.age,
    followers: h.followers,
    languages: h.languages,
    rating: h.rating?.toStringAsFixed(1),
    voiceRate: h.voiceRate,
    videoRate: h.videoRate,
    onTap: () => view.onHost(h),
    onVoice: _call(h, CallKind.voice, h.voiceRate),
    onVideo: _call(h, CallKind.video, h.videoRate),
    onMessage: h.chatEnabled ? () => view.onMessage(h) : null,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Reserve the header overlap, a small card gap and the visible floating controls.
      // Short displays keep a usable minimum card height and continue scrolling.
      const firstCardOffset = HomeView._topFadeHeight + 12;
      const cardGap = 8.0;
      final bottomControls =
          HomeView.quickMatchBottom(MediaQuery.paddingOf(context).bottom) + HomeQuickMatchButton.height + 12;
      final roomForTwo = (constraints.maxHeight - firstCardOffset - bottomControls - cardGap) / 2;
      // Preserve the existing card height while giving its photo more horizontal room.
      final naturalHeight = HostListCard.heightFor(constraints.maxWidth - 48);
      final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final compact = feed.banners.isEmpty && view.notice == null && textScale <= 1;
      final cardHeight = compact
          ? math.min(naturalHeight, math.max(228.0, roomForTwo))
          : naturalHeight + math.max(0, textScale - 1) * 100;
      final l = AppLocalizations.of(context);
      final empty = feed.hosts.isEmpty;
      final notice = view.notice;
      final children = <Widget>[
        const SizedBox(height: firstCardOffset),
        if (notice != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: HomeView._sidePadding),
            child: PersistentBanner(
              message: switch (notice) {
                HomeNotice.offline => l.homeOfflineCached,
                HomeNotice.presenceUnconfirmed => l.dashReconnectingBody,
                HomeNotice.guestPending => l.homeGuestPending,
                HomeNotice.error => l.homeLoadError,
              },
              variant: switch (notice) {
                HomeNotice.offline => BannerVariant.offline,
                HomeNotice.presenceUnconfirmed => BannerVariant.warning,
                HomeNotice.guestPending => BannerVariant.clock,
                HomeNotice.error => BannerVariant.error,
              },
            ),
          ),
          _gap,
        ],
        if (feed.refreshing)
          const SizedBox(
            height: 32,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 8 - 11.2,
                  child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
                ),
              ],
            ),
          ),
        if (feed.banners.isNotEmpty) ...[
          BannerCarousel(
            slides: [
              for (final b in feed.banners)
                BannerSlide(
                  title: b.title,
                  body: b.body,
                  cta: b.cta,
                  image: view.image(b.imageUrl),
                  art: switch (b.kind) {
                    BannerKind.offer => BannerArt.offer,
                    BannerKind.spin => BannerArt.spin,
                    BannerKind.standard => BannerArt.picture,
                  },
                ),
            ],
            onTap: (i) => view.onBanner(feed.banners[i]),
          ),
          const SizedBox(height: 8),
        ],
        if (empty)
          SizedBox(
            height: 300,
            child: _EmptyHint(title: l.homeEmptyTitle, body: l.homeEmptyBody),
          ),
      ];
      return _PullToRefresh(
        onRefresh: view.onRefresh,
        onNearEnd: view.onNearEnd,
        child: CustomScrollView(
          controller: controller,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
            _TopHostsScrollGate(
              enabled: feed.hosts.length >= 3,
              thirdHostEnd: (cardHeight + cardGap) * 3 - cardGap,
              onChanged: view.onTopHostsPassed,
              child: SliverList.builder(
                itemCount: feed.hosts.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.fromLTRB(HomeView._sidePadding, 0, HomeView._sidePadding, cardGap),
                  child: _card(feed.hosts[index], cardHeight),
                ),
              ),
            ),
            if (feed.loadingMore)
              const SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
                  child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 88 + 122)),
          ],
        ),
      );
    },
  );
}

/// Uses the sliver's actual scroll offset, after banners and notices, rather than
/// assuming a pixel threshold. It adapts to card sizing, screen size and text scale.
class _TopHostsScrollGate extends StatefulWidget {
  const _TopHostsScrollGate({
    required this.enabled,
    required this.thirdHostEnd,
    required this.onChanged,
    required this.child,
  });
  final bool enabled;
  final double thirdHostEnd;
  final ValueChanged<bool>? onChanged;
  final Widget child;
  @override
  State<_TopHostsScrollGate> createState() => _TopHostsScrollGateState();
}

class _TopHostsScrollGateState extends State<_TopHostsScrollGate> {
  bool? _passed;
  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final passed = widget.enabled && constraints.scrollOffset + HomeView._topFadeHeight >= widget.thirdHostEnd;
      if (passed != _passed) {
        _passed = passed;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _passed == passed) widget.onChanged?.call(passed);
        });
      }
      return widget.child;
    },
  );
}

/// Pull past the top by 64 px to refresh; calls [onNearEnd] 400 px before the end.
class _PullToRefresh extends StatelessWidget {
  const _PullToRefresh({required this.onRefresh, required this.onNearEnd, required this.child});

  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PullToRefreshListener(onRefresh: onRefresh, onNearEnd: onNearEnd, child: child);
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.filterCount, required this.onTap});

  final int filterCount;
  final VoidCallback onTap;

  static const _badge = FStyle(size: 10, weight: FontWeight.w700, lineHeight: 14);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: filterCount > 0 ? l.homeFiltersActive(filterCount) : l.homeFilters,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Glass(
          radius: 20,
          child: SizedBox.square(
            dimension: HomeView._headerControlSize,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Center(child: LucideIcon(LucideGlyph.slidersHorizontal, size: 20, color: AppColors.navy)),
                if (filterCount > 0)
                  Positioned(
                    right: -3.75,
                    top: -4.75,
                    child: SizedBox.square(
                      dimension: 17.5,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.coral,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.white, width: 1.5),
                              ),
                            ),
                          ),
                          Positioned(
                            left: -10,
                            right: -10,
                            top: 0,
                            child: BaselineBox(
                              baseline: 12.75,
                              style: _badge,
                              child: FText(
                                '$filterCount',
                                style: _badge,
                                color: AppColors.white,
                                align: TextAlign.center,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `empty_state()` of the generator, its disc centered 145 px below the top of this box.
class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.title, required this.body});

  final String title;
  final String body;

  static const _cy = 145.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: _cy - 50,
          child: Center(child: SoftBlob(rx: 70, ry: 50, color: AppColors.blueTint)),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: _cy - 40,
          child: Center(
            child: SizedBox.square(
              dimension: 80,
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                child: Center(child: LucideIcon(LucideGlyph.users, size: 40, color: AppColors.blue)),
              ),
            ),
          ),
        ),
        // 43 px right of the center (x 238 in the 390 frame).
        const Positioned(
          left: 0,
          right: 0,
          top: _cy - 52,
          child: Center(
            child: Padding(
              padding: EdgeInsets.only(left: 2 * 43),
              child: Sparks(color: AppColors.coral),
            ),
          ),
        ),
        Positioned(
          left: 45,
          right: 45,
          top: _cy + 72,
          child: Column(
            children: [
              FText(title, style: AppText.h4, color: AppColors.navy, align: TextAlign.center),
              const SizedBox(height: 6),
              FText(body, style: AppText.body, align: TextAlign.center),
            ],
          ),
        ),
      ],
    );
  }
}

/// 13 when the first load failed and nothing is saved: the error banner over the placeholders,
/// and a pull down tries again, as the banner says. Without this a failed load drew only the
/// skeleton, which read as a load that never ends.
class _FailedBody extends StatelessWidget {
  const _FailedBody({required this.retrying, required this.onRefresh, required this.controller});

  final bool retrying;
  final Future<void> Function() onRefresh;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PullToRefreshListener(
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        controller: controller,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: HomeView._topFadeHeight + 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: HomeView._sidePadding),
              child: PersistentBanner(message: l.homeLoadError, variant: BannerVariant.error),
            ),
            const SizedBox(height: 12),
            if (retrying)
              const SizedBox(
                height: 32,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 8 - 11.2,
                      child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 560, child: _LoadingBody()),
          ],
        ),
      ),
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final height = HostListCard.heightFor(c.maxWidth - 48);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (var card = 0; card < 2; card++)
              Positioned(
                left: HomeView._sidePadding,
                right: HomeView._sidePadding,
                top: 12 + card * (height + 8),
                height: height,
                child: Glass(
                  radius: 24,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        left: HomeView._cardFrameInset,
                        right: HomeView._cardFrameInset,
                        top: HomeView._cardFrameInset,
                        bottom: HomeView._cardFrameInset,
                        child: Skeleton(height: 0, radius: 20),
                      ),
                      const Positioned(left: 22, bottom: 96, child: Skeleton(width: 140, height: 20)),
                      const Positioned(left: 22, bottom: 64, child: Skeleton(width: 180, height: 26, radius: 13)),
                      const Positioned(left: 22, right: 22, bottom: 14, child: Skeleton(height: 44, radius: 20)),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _NewHostsPill extends StatelessWidget {
  const _NewHostsPill({required this.hosts, required this.image, required this.onTap});

  final List<FeedHost> hosts;
  final ImageFor image;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l.homeNewHostsSemantics,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.white.withValues(alpha: 0.72), AppColors.white.withValues(alpha: 0.38)],
                ),
                border: Border.all(color: AppColors.white.withValues(alpha: 0.85), width: 1.2),
                boxShadow: [
                  BoxShadow(color: AppColors.navy.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _OverlappingAvatars(hosts: hosts, image: image),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FText(
                      l.homeNewHosts,
                      style: AppText.label.copyWith(
                        color: AppColors.navy,
                        weight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OverlappingAvatars extends StatelessWidget {
  const _OverlappingAvatars({required this.hosts, required this.image});

  final List<FeedHost> hosts;
  final ImageFor image;

  @override
  Widget build(BuildContext context) {
    if (hosts.isEmpty) return const SizedBox.shrink();
    ImageProvider? photo(FeedHost host) {
      final preset = AvatarPalette.presets.where((p) => p.id == host.avatarPresetId).firstOrNull;
      return preset == null ? image(host.photoUrl) : AssetImage(preset.assetPath);
    }

    return SizedBox(
      height: 26,
      width: 26 + (hosts.length - 1) * 16.0,
      child: Stack(
        children: [
          for (var i = 0; i < hosts.length; i++)
            Positioned(
              left: i * 16.0,
              top: 0,
              child: SizedBox(
                width: 26,
                height: 26,
                child: ClipOval(
                  child: switch (photo(hosts[i])) {
                    final image? => Transform.scale(
                      scale: 1.12,
                      child: Image(
                        image: image,
                        width: 26,
                        height: 26,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => _InitialAvatar(hosts[i].name),
                      ),
                    ),
                    null => _InitialAvatar(hosts[i].name),
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return Center(
      child: FText(
        initial,
        style: AppText.caption.copyWith(size: 11, weight: FontWeight.w600, color: AppColors.navy),
      ),
    );
  }
}
