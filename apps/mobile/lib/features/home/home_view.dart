import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/home/data/feed_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/art/decor.dart';
import 'package:frndu_mobile/shared/widgets/avatar/avatar.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/hosts/banner_carousel.dart';
import 'package:frndu_mobile/shared/widgets/hosts/diamond_pill.dart';
import 'package:frndu_mobile/shared/widgets/hosts/host_card.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/frndu_input.dart';
import 'package:frndu_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:frndu_mobile/shared/widgets/selection/chips.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The banner above the search row.
enum HomeNotice { offline, guestPending, error }

/// Resolves an API image URL (null when there is none).
typedef ImageFor = ImageProvider? Function(String? url);

/// The feed part of [HomeView]; null while 13 is loading.
class HomeFeedUi {
  const HomeFeedUi({
    required this.banners,
    required this.categories,
    required this.category,
    required this.featured,
    required this.hosts,
    this.refreshing = false,
    this.loadingMore = false,
  });

  final List<FeedBanner> banners;
  final List<FeedCategory> categories;
  final FeedCategory category;
  final List<FeedHost> featured;
  final List<FeedHost> hosts;
  final bool refreshing;
  final bool loadingMore;
}

/// 13 Home Feed: custom header (avatar, DiamondPill), the scrolling feed between y 103 and
/// 24 px above the tab bar, and the floating Quick Match button. The tab bar itself belongs to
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
    required this.onCategory,
    required this.onHost,
    required this.onQuickMatch,
    required this.onRefresh,
    required this.onNearEnd,
    this.scrollController,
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
  final ValueChanged<FeedCategory> onCategory;
  final ValueChanged<FeedHost> onHost;
  final VoidCallback onQuickMatch;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final ScrollController? scrollController;

  /// The first load failed ([notice] is [HomeNotice.error]) and a pull down is trying again.
  final bool retrying;

  /// Content top (under the header). The content runs to the bottom edge, under the floating
  /// bar; the feed ends with room to scroll its last row above the bar and Quick Match.
  static const contentTop = 103.0;
  static const contentBottomInset = 0.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final feed = this.feed;
    return FrnduBackground(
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
                  child: FrnduAvatar(size: 40, image: avatar, initial: initial),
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
              bottom: 94,
              child: _QuickMatch(label: l.homeQuickMatch, onTap: onQuickMatch),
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

  String _category(AppLocalizations l, FeedCategory c) => switch (c) {
    FeedCategory.popular => l.homeCategoryPopular,
    FeedCategory.fresh => l.homeCategoryNew,
    FeedCategory.video => l.homeCategoryVideo,
    FeedCategory.audio => l.homeCategoryAudio,
    FeedCategory.nearby => l.homeCategoryNearby,
  };

  Widget _card(FeedHost h, {double width = HostCard.designWidth}) => HostCard(
    width: width,
    name: h.name,
    photo: view.image(h.photoUrl),
    presence: h.presence,
    countryCode: h.countryCode,
    languages: h.languages,
    rating: h.rating.toStringAsFixed(1),
    mode: h.videoRate != null ? HostCardMode.video : HostCardMode.voice,
    rate: h.videoRate ?? h.voiceRate!,
    onTap: () => view.onHost(h),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final empty = feed.featured.isEmpty && feed.hosts.isEmpty;
    final notice = view.notice;
    final children = <Widget>[
      const SizedBox(height: 12),
      if (notice != null) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: PersistentBanner(
            message: switch (notice) {
              HomeNotice.offline => l.homeOfflineCached,
              HomeNotice.guestPending => l.homeGuestPending,
              HomeNotice.error => l.homeLoadError,
            },
            variant: switch (notice) {
              HomeNotice.offline => BannerVariant.offline,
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
                child: Center(child: FrnduSpinner(color: AppColors.blue, radius: 10)),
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
              BannerSlide(title: b.title, body: b.body, cta: b.cta, image: view.image(b.imageUrl)),
          ],
          onTap: (i) => view.onBanner(feed.banners[i]),
        ),
        const SizedBox(height: 8),
      ],
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          itemCount: feed.categories.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final c = feed.categories[i];
            return FrnduChip(
              label: _category(l, c),
              state: c == feed.category ? FrnduChipState.selected : FrnduChipState.unselected,
              onTap: () => view.onCategory(c),
            );
          },
        ),
      ),
      _gap,
      if (empty)
        SizedBox(
          height: 300,
          child: _EmptyHint(title: l.homeEmptyTitle, body: l.homeEmptyBody),
        )
      else ...[
        if (feed.featured.isNotEmpty)
          SizedBox(
            height: HostCard.height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: feed.featured.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _card(feed.featured[i]),
            ),
          ),
        const SizedBox(height: 72),
        if (feed.hosts.isNotEmpty) ...[
          SizedBox(
            height: 38,
            child: Padding(
              padding: const EdgeInsets.only(left: 24),
              child: BaselineBox(
                baseline: 18,
                style: AppText.h4,
                child: FText(l.homeAllHosts, style: AppText.h4, color: AppColors.navy),
              ),
            ),
          ),
          // The two columns share the width (165 each at 390, as in the frame).
          for (var r = 0; r * 2 < feed.hosts.length; r++)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = (c.maxWidth - 12) / 2;
                  return Row(
                    children: [
                      _card(feed.hosts[r * 2], width: w),
                      const SizedBox(width: 12),
                      if (r * 2 + 1 < feed.hosts.length) _card(feed.hosts[r * 2 + 1], width: w),
                    ],
                  );
                },
              ),
            ),
        ],
        if (feed.loadingMore)
          const SizedBox(
            height: 40,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 12 - 11.2,
                  child: Center(child: FrnduSpinner(color: AppColors.blue, radius: 10)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 88 + 122),
      ],
    ];
    return _PullToRefresh(
      onRefresh: view.onRefresh,
      onNearEnd: view.onNearEnd,
      child: SingleChildScrollView(
        controller: controller,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }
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
                  child: FrnduInputBox(
                    empty: true,
                    child: Stack(
                      children: [
                        const Positioned(
                          left: 16,
                          top: 18,
                          child: LucideIcon(LucideGlyph.search, size: 20, color: AppColors.slate),
                        ),
                        Positioned(
                          left: FrnduInputBox.textLeftAfterIcon,
                          right: 72,
                          top: 0,
                          child: BaselineBox(
                            baseline: FrnduInputBox.baseline,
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
                      child: Center(child: FrnduSpinner(color: AppColors.blue, radius: 10)),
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
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(left: 24, right: 24, top: 12, child: Skeleton(height: 56, radius: 16)),
        const Positioned(left: 24, right: 24, top: 84, child: Skeleton(height: 140, radius: 20)),
        for (var i = 0; i < 4; i++)
          Positioned(left: 24 + i * 92, top: 260, child: const Skeleton(width: 80, height: 40, radius: 20)),
        for (var i = 0; i < 3; i++)
          Positioned(
            left: 24 + i * 173,
            top: 312,
            child: const SizedBox(
              width: 165,
              height: 240,
              child: Glass(
                radius: 24,
                child: Stack(
                  children: [
                    Positioned(left: 6, top: 6, child: Skeleton(width: 153, height: 150, radius: 20)),
                    Positioned(left: 12, top: 168, child: Skeleton(width: 90, height: 14)),
                    Positioned(left: 12, top: 190, child: Skeleton(width: 70, height: 10)),
                    Positioned(left: 12, top: 212, child: Skeleton(width: 110, height: 12)),
                  ],
                ),
              ),
            ),
          ),
      ],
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

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 40,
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
