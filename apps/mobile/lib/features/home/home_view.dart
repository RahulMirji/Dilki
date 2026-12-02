import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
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
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The banner above the search row.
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

/// 13 Home Feed: custom header (avatar, DiamondPill), the scrolling feed (search row, banners,
/// then every host in one column of [HostListCard]s), and the floating Quick Match button. The tab bar itself belongs to
/// the app shell (00), which draws it over this view.
class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.initial,
    required this.avatar,
    required this.balance,
    required this.feed,
    required this.notice,
    required this.filterCount,
    required this.image,
    required this.onAvatar,
    required this.onBalance,
    required this.onSearch,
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
    this.retrying = false,
  });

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
  final VoidCallback onSearch;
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

  /// The first load failed ([notice] is [HomeNotice.error]) and a pull down is trying again.
  final bool retrying;

  /// Content top (under the header). The content runs to the bottom edge, under the floating
  /// bar; the feed ends with room to scroll its last row above the bar and Quick Match.
  static const contentTop = 103.0;
  static const contentBottomInset = 0.0;
  static double quickMatchBottom(double inset) => DilkiBottomNav.occupiedHeight(inset) - 8;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final feed = this.feed;
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: contentTop,
            bottom: contentBottomInset,
            child: ClipRect(
              child: feed != null
                  ? _FeedBody(view: this, feed: feed, controller: scrollController)
                  : notice == HomeNotice.error
                  ? _FailedBody(retrying: retrying, onRefresh: onRefresh, controller: scrollController)
                  : const _LoadingBody(),
            ),
          ),
          Positioned(
            left: 20,
            top: 51,
            child: Semantics(
              button: true,
              label: l.homeMenu,
              onTap: onAvatar,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAvatar,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: DilkiAvatar(size: 40, image: avatar, initial: initial),
                ),
              ),
            ),
          ),
          if (balance != null)
            Positioned(
              right: 24,
              top: 55,
              child: DiamondPill(value: balance!, semanticLabel: l.diamondPillSemantics(balance!), onTap: onBalance),
            ),
          if (feed != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: quickMatchBottom(MediaQuery.paddingOf(context).bottom),
              child: _QuickMatch(label: l.homeQuickMatch, onTap: onQuickMatch),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: contentTop + 8,
            child: IgnorePointer(
              ignoring: !showNewHostsPill,
              child: AnimatedOpacity(
                opacity: showNewHostsPill ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 250),
                child: AnimatedSlide(
                  offset: showNewHostsPill ? Offset.zero : const Offset(0, -0.3),
                  duration: const Duration(milliseconds: 250),
                  child: Center(
                    child: _NewHostsPill(
                      hosts: (feed?.hosts ?? const []).take(3).toList(),
                      image: image,
                      onTap: onNewHostsTap,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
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
      // Reserve the search row, a small card gap and the visible floating controls.
      // Short displays keep a usable minimum card height and continue scrolling.
      const firstCardOffset = 12 + 56 + 16;
      const cardGap = 8.0;
      final bottomControls =
          HomeView.quickMatchBottom(MediaQuery.paddingOf(context).bottom) +
          _QuickMatch.height -
          _QuickMatch.buttonTop +
          12;
      final roomForTwo = (constraints.maxHeight - firstCardOffset - bottomControls - cardGap) / 2;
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
        const SizedBox(height: 12),
        if (notice != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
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
        _SearchRow(filterCount: view.filterCount, onSearch: view.onSearch, onFilters: view.onFilters),
        const SizedBox(height: 16),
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
            SliverList.builder(
              itemCount: feed.hosts.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, cardGap),
                child: _card(feed.hosts[index], cardHeight),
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

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.filterCount, required this.onSearch, required this.onFilters});

  final int filterCount;
  final VoidCallback onSearch;
  final VoidCallback onFilters;

  static const _badge = FStyle(size: 10, weight: FontWeight.w700, lineHeight: 14);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: 56,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: l.homeSearchHint,
                onTap: onSearch,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSearch,
                  child: DilkiInputBox(
                    empty: true,
                    child: Stack(
                      children: [
                        const Positioned(
                          left: 16,
                          top: 18,
                          child: LucideIcon(LucideGlyph.search, size: 20, color: AppColors.slate),
                        ),
                        Positioned(
                          left: DilkiInputBox.textLeftAfterIcon,
                          right: 72,
                          top: 0,
                          child: BaselineBox(
                            baseline: DilkiInputBox.baseline,
                            style: AppText.inputHint,
                            child: FText(
                              l.homeSearchHint,
                              style: AppText.inputHint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 4,
              top: 4,
              width: 48,
              height: 48,
              child: Semantics(
                button: true,
                label: filterCount > 0 ? l.homeFiltersActive(filterCount) : l.homeFilters,
                onTap: onFilters,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onFilters,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Positioned(
                        left: 4,
                        top: 4,
                        child: SizedBox.square(
                          dimension: 40,
                          child: CustomPaint(
                            painter: _WhiteCirclePainter(),
                            child: Center(
                              child: LucideIcon(LucideGlyph.slidersHorizontal, size: 20, color: AppColors.navy),
                            ),
                          ),
                        ),
                      ),
                      if (filterCount > 0)
                        Positioned(
                          left: 30.25,
                          top: -0.75,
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
          ],
        ),
      ),
    );
  }
}

class _WhiteCirclePainter extends CustomPainter {
  const _WhiteCirclePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width / 2));
    paintSvgShadow(canvas, rr, AppShadows.small);
    canvas.drawRRect(rr, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_WhiteCirclePainter old) => false;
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
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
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
            const Positioned(left: 24, right: 24, top: 12, child: Skeleton(height: 56, radius: 28)),
            for (var card = 0; card < 2; card++)
              Positioned(
                left: 24,
                right: 24,
                top: 84 + card * (height + 8),
                height: height,
                child: Glass(
                  radius: 24,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        left: 8,
                        right: 8,
                        top: 8,
                        bottom: 8,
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

/// Quick Match (`quick_match_btn()`): the floating coral pill centered, with the three-dash
/// marks on both sides, straight on the app background. Laid out from y - 40.
class _QuickMatch extends StatelessWidget {
  const _QuickMatch({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const _style = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22);
  static const height = 112.0;
  static const buttonTop = 40.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: buttonTop,
            child: Center(
              child: Semantics(
                button: true,
                label: label,
                onTap: onTap,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: CustomPaint(
                    painter: const _QuickMatchPainter(),
                    child: SizedBox(
                      height: 56,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.fromLTRB(24, 16, 12, 0),
                            child: LucideIcon(LucideGlyph.radar, color: AppColors.white),
                          ),
                          BaselineBox(
                            baseline: 34,
                            style: _style,
                            child: FText(label, style: _style, color: AppColors.white, maxLines: 1),
                          ),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(12, 18, 24, 0),
                            child: LucideIcon(LucideGlyph.arrowRight, size: 20, color: AppColors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMatchPainter extends CustomPainter {
  const _QuickMatchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Offset.zero & size, 28);
    paintSvgShadow(canvas, rr, AppShadows.glowCoral, alphaFrom: AppGradients.coral);
    canvas.drawRRect(rr, Paint()..shader = AppGradients.coral.shader(rr.outerRect));
    canvas.drawRRect(
      svgRRect(Rect.fromLTWH(1, 1, size.width - 2, 28), 27),
      Paint()..color = AppColors.white.withValues(alpha: 0.10),
    );
    final dash = Paint()
      ..color = AppColors.coral
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    void dashes(Offset o, double d) {
      const s = 0.75;
      canvas.drawLine(o, o + Offset(d * 3 * s, -10 * s), dash);
      final b = o + Offset(d * 10 * s, 4 * s);
      canvas.drawLine(b, b + Offset(d * 9 * s, -6 * s), dash);
      final c = o + Offset(d * 13 * s, 15 * s);
      canvas.drawLine(c, c + Offset(d * 10 * s, -1 * s), dash);
    }

    dashes(const Offset(-30, 34), -1);
    dashes(Offset(size.width + 30, 34), 1);
  }

  @override
  bool shouldRepaint(_QuickMatchPainter old) => false;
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
                  FText(
                    l.homeNewHosts,
                    style: AppText.label.copyWith(color: AppColors.navy, weight: FontWeight.w700, letterSpacing: -0.2),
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
    return SizedBox(
      height: 26,
      width: 26 + (hosts.length - 1) * 16.0,
      child: Stack(
        children: [
          for (var i = 0; i < hosts.length; i++)
            Positioned(
              left: i * 16.0,
              top: 0,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 1.5),
                  color: AppColors.creamSurface,
                  boxShadow: [
                    BoxShadow(color: AppColors.navy.withValues(alpha: 0.10), blurRadius: 4, offset: const Offset(0, 1)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: switch (image(hosts[i].photoUrl)) {
                  final photo? => Image(
                    image: photo,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => _InitialAvatar(hosts[i].name),
                  ),
                  null => _InitialAvatar(hosts[i].name),
                },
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
