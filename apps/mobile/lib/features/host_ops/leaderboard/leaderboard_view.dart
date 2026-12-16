import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/leaderboard_colors.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_reference_style.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/motion/sort_motion.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

/// Resolves an API image URL (null when there is none).
typedef LeaderboardImage = ImageProvider? Function(String? url);

/// Host earnings board with period filters, top-three podium, top-100 list, and signed-in host row.
/// The app shell draws the bottom navigation over this view.
class LeaderboardView extends StatelessWidget {
  const LeaderboardView({
    super.key,
    required this.state,
    required this.image,
    required this.onRetry,
    required this.onRefresh,
    this.period = LeaderboardPeriod.daily,
    this.onPeriod,
    this.onVisibility,
    this.visibleCount = 20,
    this.onMore,
  });

  final LeaderboardState state;
  final LeaderboardImage image;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final LeaderboardPeriod period;
  final ValueChanged<LeaderboardPeriod>? onPeriod;
  final ValueChanged<bool>? onVisibility;
  final int visibleCount;
  final VoidCallback? onMore;

  /// Height of the pinned You row.
  static const youHeight = 64.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final barTop = DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom);
    final s = state;
    final loaded = s is LeaderboardLoaded ? s : null;
    final me = loaded?.board.available == true ? loaded?.board.me : null;
    final endRoom = barTop + 72 + youHeight + 16;
    return Material(
      type: MaterialType.transparency,
      child: CustomPaint(
        painter: const LeaderboardReferenceBackdrop(),
        child: NavigationScrollFrame(
          headerTop: math.max(38, MediaQuery.paddingOf(context).top - 9),
          header: LeaderboardReferenceHeader(
            period: period,
            updatedAt: loaded?.board.asOf ?? DateTime.now(),
            onPeriod: onPeriod,
            disabled: loaded?.changingVisibility == true,
          ),
          body: Padding(
            padding: EdgeInsets.only(bottom: me == null ? 0 : barTop + 72 + youHeight),
            child: ClipRect(
              child: switch (s) {
                LeaderboardLoading() => Semantics(
                  label: l.leaderboardLoading,
                  child: _LoadingBoard(endRoom: endRoom),
                ),
                LeaderboardFailed(:final failure) => PullToRefreshListener(
                  onRefresh: onRefresh,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: endRoom),
                    child: FailureStateRegion(
                      child: FailureStateCard(
                        title: l.leaderboardErrorTitle,
                        failure: failure,
                        onRetry: onRetry,
                        retryLabel: l.leaderboardRetry,
                      ),
                    ),
                  ),
                ),
                LeaderboardLoaded(:final board) when !board.available => _Scroll(
                  onRefresh: onRefresh,
                  endRoom: endRoom,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 62, 22, 0),
                    child: EmptyState(
                      glyph: LucideGlyph.crown,
                      title: l.leaderboardUnavailableTitle,
                      body: l.leaderboardUnavailableBody,
                    ),
                  ),
                ),
                LeaderboardLoaded(:final board) when board.entries.isEmpty => _Scroll(
                  onRefresh: onRefresh,
                  endRoom: endRoom,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 62, 22, 0),
                    child: EmptyState(
                      glyph: LucideGlyph.crown,
                      title: l.leaderboardEmptyTitle,
                      body: l.leaderboardEmptyBody,
                    ),
                  ),
                ),
                LeaderboardLoaded(:final board, :final failure) => _Scroll(
                  onRefresh: onRefresh,
                  endRoom: endRoom,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (failure != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
                          child: Semantics(
                            liveRegion: true,
                            child: FText(l.leaderboardActionFailed, style: AppText.caption, color: AppColors.coral),
                          ),
                        ),
                      Podium(entries: board.podium, image: image),
                      const SizedBox(height: 28),
                      SortMotion(
                        children: [
                          for (final e in board.rest.take((visibleCount - 3).clamp(0, 97)))
                            Padding(
                              key: ValueKey(e.hostId),
                              padding: const EdgeInsets.fromLTRB(15, 0, 15, 12),
                              child: _RankRow(entry: e, image: image(e.photoUrl)),
                            ),
                        ],
                      ),
                      if (board.entries.length > visibleCount)
                        TextButton(
                          onPressed: onMore,
                          child: FText(
                            l.leaderboardShowMore,
                            style: const FStyle(
                              size: 14,
                              weight: FontWeight.w700,
                              lineHeight: 20,
                              color: LeaderboardColors.blue,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              },
            ),
          ),
          overlays: [
            if (me != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: barTop + 72,
                child: YouRow(
                  me: me,
                  onVisibility: onVisibility,
                  changingVisibility: loaded?.changingVisibility == true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The scrolling content with pull to refresh; its end scrolls clear of the You row and the bar.
class _Scroll extends StatelessWidget {
  const _Scroll({required this.onRefresh, required this.endRoom, required this.child});

  final Future<void> Function() onRefresh;
  final double endRoom;
  final Widget child;

  @override
  Widget build(BuildContext context) => PullToRefreshListener(
    onRefresh: onRefresh,
    child: NavigationScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: EdgeInsets.only(bottom: endRoom),
      child: child,
    ),
  );
}

/// The top 3 as a bar chart: 2nd on the left, 1st in the center with the tallest bar and a crown,
/// 3rd on the right with the shortest bar. The bars grow up from the baseline when the board
/// first shows (at once with reduce motion).
class Podium extends StatefulWidget {
  const Podium({super.key, required this.entries, required this.image});

  /// Ranks 1 to 3 in order (fewer when fewer hosts earned today).
  final List<LeaderboardEntry> entries;
  final LeaderboardImage image;

  static const barHeights = [130.0, 95.0, 85.0];
  static const sceneHeight = 308.0;

  static Key barKey(int rank) => ValueKey('podium-bar-$rank');
  static const crownKey = ValueKey('podium-crown');

  @override
  State<Podium> createState() => _PodiumState();
}

class _PodiumState extends State<Podium> with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  late final Animation<double> _curve = CurvedAnimation(parent: _grow, curve: Curves.easeOutCubic);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_grow.isAnimating || _grow.value == 1) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _grow.value = 1;
    } else {
      unawaited(_grow.forward());
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final byRank = {for (final (i, e) in widget.entries.indexed) i + 1: e};
    // Left to right: 2nd, 1st, 3rd.
    final order = [2, 1, 3];
    return SizedBox(
      height: Podium.sceneHeight + (MediaQuery.textScalerOf(context).scale(36) - 36).clamp(0, 70),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(child: CustomPaint(painter: LeaderboardPodiumOrbitPainter())),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final rank in order) ...[
                    Expanded(
                      flex: rank == 1 ? 104 : 100,
                      child: byRank[rank] == null
                          ? const SizedBox.shrink()
                          : _PodiumColumn(
                              entry: byRank[rank]!,
                              slot: rank,
                              image: widget.image(byRank[rank]!.photoUrl),
                              grow: _curve,
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 1.2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: LeaderboardColors.white.withValues(alpha: 0.9),
                boxShadow: [
                  BoxShadow(color: LeaderboardColors.white.withValues(alpha: 0.9), blurRadius: 11, spreadRadius: 1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({required this.entry, required this.image, required this.grow, required this.slot});

  final LeaderboardEntry entry;
  final ImageProvider? image;
  final Animation<double> grow;
  final int slot;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final first = slot == 1;
    final avatarSize = first ? 62.0 : 50.0;
    final crownIndex = slot == 1
        ? 1
        : slot == 2
        ? 0
        : 2;
    final barHeight = Podium.barHeights[(entry.rank - 1).clamp(0, 2)];
    final wreathColor = slot == 2
        ? LeaderboardColors.white
        : slot == 1
        ? LeaderboardColors.gold
        : LeaderboardColors.bronze;
    final numberColor = slot == 1
        ? LeaderboardColors.gold
        : slot == 3
        ? LeaderboardColors.bronzeInk
        : LeaderboardColors.white;
    final earnings = rupeeAmount(entry.earningsPaise, locale: Localizations.localeOf(context).toLanguageTag());
    return Semantics(
      label: l.leaderboardPodiumEarnings(
        switch (entry.rank) {
          1 => l.leaderboardPlace1,
          2 => l.leaderboardPlace2,
          _ => l.leaderboardPlace3,
        },
        entry.name,
        earnings,
      ),
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              LeaderboardRankAvatar(size: avatarSize, image: image),
              Positioned(
                top: first
                    ? -36
                    : slot == 2
                    ? -28
                    : -25,
                child: LeaderboardCrownSprite(
                  key: first ? Podium.crownKey : null,
                  index: crownIndex,
                  size: first
                      ? 50
                      : slot == 2
                      ? 44
                      : 31,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FText(
            entry.name,
            style: const FStyle(size: 14.5, weight: FontWeight.w700, lineHeight: 22, color: LeaderboardColors.ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            align: TextAlign.center,
          ),
          const SizedBox(height: 1),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LucideIcon(LucideGlyph.wallet, size: 15, color: LeaderboardColors.blue, strokeWidth: 1.9),
              const SizedBox(width: 5),
              Flexible(
                child: FText(
                  earnings,
                  style: const FStyle(
                    size: 13,
                    weight: FontWeight.w600,
                    lineHeight: 20,
                    color: LeaderboardColors.slate,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(
            height: slot == 1
                ? 8
                : slot == 2
                ? 6
                : 2,
          ),
          AnimatedBuilder(
            animation: grow,
            builder: (context, _) => SizedBox(
              key: Podium.barKey(slot),
              height: barHeight * grow.value,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LeaderboardStageArtwork(slot: slot),
                  Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: LeaderboardLaurelNumber(number: entry.rank, color: wreathColor, textColor: numberColor),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ranked host rows show settled INR earnings and authenticated profile photos.
class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry, required this.image});

  final LeaderboardEntry entry;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final earnings = rupeeAmount(entry.earningsPaise, locale: Localizations.localeOf(context).toLanguageTag());
    return Semantics(
      label: l.leaderboardRowEarnings(entry.rank, entry.name, earnings),
      excludeSemantics: true,
      child: LeaderboardGlassSurface(
        radius: 21,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: LeaderboardColors.lavender.withValues(alpha: 0.88),
                    shape: BoxShape.circle,
                  ),
                  child: FText(
                    '${entry.rank}',
                    style: const FStyle(
                      size: 15,
                      weight: FontWeight.w700,
                      lineHeight: 20,
                      color: LeaderboardColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                LeaderboardRankAvatar(size: 36, image: image),
                const SizedBox(width: 12),
                Expanded(
                  child: FText(
                    entry.name,
                    style: const FStyle(
                      size: 15,
                      weight: FontWeight.w600,
                      lineHeight: 22,
                      color: LeaderboardColors.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                const LucideIcon(LucideGlyph.wallet, size: 18, color: LeaderboardColors.blue),
                const SizedBox(width: 5),
                FText(
                  earnings,
                  style: const FStyle(size: 15, weight: FontWeight.w700, lineHeight: 22, color: LeaderboardColors.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The signed-in host's place today, pinned above the bar. Outside the top 10 it says how many
/// settled earnings are needed to pass the next higher total.
class YouRow extends StatelessWidget {
  const YouRow({super.key, required this.me, this.onVisibility, this.changingVisibility = false});

  final LeaderboardMe me;
  final ValueChanged<bool>? onVisibility;
  final bool changingVisibility;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rank = me.rank;
    final toNext = me.toNext;
    final earnings = rupeeAmount(me.earningsPaise, locale: Localizations.localeOf(context).toLanguageTag());
    final String? note;
    if (!me.visible) {
      note = l.leaderboardHidden;
    } else if (rank == null) {
      note = l.leaderboardUnranked;
    } else if (toNext != null && toNext > 0) {
      note = l.leaderboardNext(rupeeAmount(toNext, locale: Localizations.localeOf(context).toLanguageTag()));
    } else {
      note = null;
    }
    final label = rank == null ? l.leaderboardOwnUnranked(earnings) : l.leaderboardOwnEarnings(rank, earnings);
    return Semantics(
      label: note == null ? label : '$label, $note',
      button: onVisibility != null && !changingVisibility,
      hint: onVisibility == null ? null : l.leaderboardVisibility,
      onTap: onVisibility == null || changingVisibility ? null : () => onVisibility!(!me.visible),
      excludeSemantics: true,
      child: SizedBox(
        height: LeaderboardView.youHeight,
        child: Tooltip(
          message: l.leaderboardVisibility,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onVisibility == null || changingVisibility ? null : () => onVisibility!(!me.visible),
            child: LeaderboardGlassSurface(
              radius: 20,
              outlined: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: LeaderboardColors.rank.withValues(alpha: .90),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: rank == null
                          ? const LucideIcon(LucideGlyph.user, size: 20, color: LeaderboardColors.blue)
                          : FText(
                              l.leaderboardRank(rank),
                              style: const FStyle(
                                size: 16,
                                weight: FontWeight.w700,
                                lineHeight: 22,
                                color: LeaderboardColors.blue,
                              ),
                              maxLines: 1,
                            ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FText(
                            l.leaderboardYou,
                            style: const FStyle(
                              size: 15,
                              weight: FontWeight.w700,
                              lineHeight: 22,
                              color: LeaderboardColors.ink,
                            ),
                            maxLines: 1,
                          ),
                          if (note != null)
                            FText(
                              note,
                              style: const FStyle(
                                size: 11.1,
                                weight: FontWeight.w500,
                                lineHeight: 18,
                                color: LeaderboardColors.slate,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    const LucideIcon(LucideGlyph.wallet, size: 18, color: LeaderboardColors.blue),
                    const SizedBox(width: 5),
                    FText(
                      earnings,
                      style: const FStyle(
                        size: 15,
                        weight: FontWeight.w700,
                        lineHeight: 22,
                        color: LeaderboardColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingBoard extends StatelessWidget {
  const _LoadingBoard({required this.endRoom});

  final double endRoom;

  @override
  Widget build(BuildContext context) {
    return NavigationScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(24, 8, 24, endRoom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 320,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, (avatar, bar)) in [(56.0, 112.0), (72.0, 148.0), (56.0, 84.0)].indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Skeleton(width: avatar, height: avatar, radius: avatar / 2),
                        const SizedBox(height: 10),
                        const Skeleton(width: 64, height: 14),
                        const SizedBox(height: 6),
                        const Skeleton(width: 44, height: 12),
                        const SizedBox(height: 10),
                        Skeleton(height: bar, radius: 16),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < 4; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Glass(
                radius: 20,
                child: SizedBox(
                  height: 64,
                  child: Stack(
                    children: [
                      Positioned(left: 16, top: 24, child: Skeleton(width: 16, height: 16)),
                      Positioned(left: 44, top: 12, child: Skeleton(width: 40, height: 40, radius: 20)),
                      Positioned(left: 96, top: 25, child: Skeleton(width: 110, height: 14)),
                      Positioned(right: 16, top: 24, child: Skeleton(width: 50, height: 16)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
