import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/leaderboard_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// Resolves an API image URL (null when there is none).
typedef LeaderboardImage = ImageProvider? Function(String? url);

String? _initial(String name) => name.isEmpty ? null : name.characters.first.toUpperCase();

/// 69 Host Leaderboard: the T2 title and a subtitle, the podium of the top 3, ranks 4 to 10, and
/// the signed-in host's row pinned above the host bar. The bar belongs to the app shell (00),
/// which draws it over this view.
class LeaderboardView extends StatelessWidget {
  const LeaderboardView({
    super.key,
    required this.state,
    required this.image,
    required this.onRetry,
    required this.onRefresh,
  });

  final LeaderboardState state;
  final LeaderboardImage image;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;

  /// Height of the pinned You row.
  static const youHeight = 72.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final barTop = DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom);
    final s = state;
    final me = s is LeaderboardLoaded ? s.board.me : null;
    final endRoom = barTop + 12 + (me == null ? 0 : youHeight + 12);
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: top + DilkiTopBar.height,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: FText(l.leaderboardSubtitle, style: AppText.body),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ClipRect(
                    child: switch (s) {
                      LeaderboardLoading() => Semantics(
                        label: l.leaderboardLoading,
                        child: _LoadingBoard(endRoom: endRoom),
                      ),
                      LeaderboardFailed() => _Scroll(
                        onRefresh: onRefresh,
                        endRoom: endRoom,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 96),
                          child: EmptyState(
                            glyph: LucideGlyph.cloudOff,
                            title: l.leaderboardErrorTitle,
                            body: l.leaderboardErrorBody,
                            color: AppColors.coral,
                            background: AppColors.coralTint,
                            actions: [
                              Center(
                                child: SizedBox(
                                  width: 196,
                                  child: DilkiButton(
                                    label: l.leaderboardRetry,
                                    kind: DilkiButtonKind.secondary,
                                    onPressed: onRetry,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      LeaderboardLoaded(:final board) when board.entries.isEmpty => _Scroll(
                        onRefresh: onRefresh,
                        endRoom: endRoom,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 96),
                          child: EmptyState(
                            glyph: LucideGlyph.crown,
                            title: l.leaderboardEmptyTitle,
                            body: l.leaderboardEmptyBody,
                          ),
                        ),
                      ),
                      LeaderboardLoaded(:final board) => _Scroll(
                        onRefresh: onRefresh,
                        endRoom: endRoom,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Podium(entries: board.podium, image: image),
                            const SizedBox(height: 16),
                            for (final e in board.rest)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _RankRow(entry: e, image: image(e.photoUrl)),
                              ),
                          ],
                        ),
                      ),
                    },
                  ),
                ),
              ],
            ),
          ),
          if (me != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: barTop + 12,
              child: YouRow(me: me),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: top,
            child: DilkiTopBar(largeTitle: l.leaderboardTitle),
          ),
        ],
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
    child: SingleChildScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: EdgeInsets.fromLTRB(24, 8, 24, endRoom),
      child: child,
    ),
  );
}

/// One place of the podium: its bar height and fill.
class _Place {
  const _Place(this.height, this.fill, this.numberColor);

  final double height;

  /// Null: the Cream bar.
  final SvgGradient? fill;
  final Color numberColor;
}

/// The top 3 as a bar chart: 2nd on the left, 1st in the center with the tallest bar and a crown,
/// 3rd on the right with the shortest bar. The bars grow up from the baseline when the board
/// first shows (at once with reduce motion).
class Podium extends StatefulWidget {
  const Podium({super.key, required this.entries, required this.image});

  /// Ranks 1 to 3 in order (fewer when fewer hosts earned today).
  final List<LeaderboardEntry> entries;
  final LeaderboardImage image;

  static const barHeights = [148.0, 112.0, 84.0];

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

  static final _places = [
    _Place(Podium.barHeights[0], AppGradients.blue, AppColors.white),
    _Place(Podium.barHeights[1], AppGradients.coral, AppColors.white),
    _Place(Podium.barHeights[2], null, AppColors.navy),
  ];

  @override
  Widget build(BuildContext context) {
    final byRank = {for (final e in widget.entries) e.rank: e};
    // Left to right: 2nd, 1st, 3rd.
    final order = [2, 1, 3];
    return SizedBox(
      height: 320,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, rank) in order.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: byRank[rank] == null
                  ? const SizedBox.shrink()
                  : _PodiumColumn(
                      entry: byRank[rank]!,
                      place: _places[rank - 1],
                      image: widget.image(byRank[rank]!.photoUrl),
                      grow: _curve,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({required this.entry, required this.place, required this.image, required this.grow});

  final LeaderboardEntry entry;
  final _Place place;
  final ImageProvider? image;
  final Animation<double> grow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final first = entry.rank == 1;
    final diamonds = number.format(entry.diamonds);
    return Semantics(
      label: l.leaderboardPodiumSemantics(
        switch (entry.rank) {
          1 => l.leaderboardPlace1,
          2 => l.leaderboardPlace2,
          _ => l.leaderboardPlace3,
        },
        entry.name,
        diamonds,
      ),
      excludeSemantics: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (first)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: LucideIcon(LucideGlyph.crown, key: Podium.crownKey, size: 28, color: AppColors.warning),
            ),
          DilkiAvatar(size: first ? 72 : 56, image: image, initial: _initial(entry.name)),
          const SizedBox(height: 8),
          FText(
            entry.name,
            style: AppText.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            align: TextAlign.center,
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LucideIcon(LucideGlyph.gem, size: 14, color: AppColors.blue),
              const SizedBox(width: 4),
              Flexible(
                child: FText(diamonds, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: grow,
            builder: (context, _) => SizedBox(
              key: Podium.barKey(entry.rank),
              height: place.height * grow.value,
              width: double.infinity,
              child: CustomPaint(
                painter: _BarPainter(place),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: place.height,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: FText('${entry.rank}', style: AppText.h2, color: place.numberColor),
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

/// A podium bar: rounded top corners, its fill (Blue or Coral gradient, or Cream) with the card
/// shadow and a 10% White highlight over the top.
class _BarPainter extends CustomPainter {
  const _BarPainter(this.place);

  final _Place place;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= 0) return;
    final rect = Offset.zero & size;
    final r = 16.0.clamp(0.0, size.height / 2);
    final rrect = RRect.fromRectAndCorners(rect, topLeft: Radius.circular(r), topRight: Radius.circular(r));
    final fill = place.fill;
    paintSvgShadow(canvas, rrect, AppShadows.card, alphaFrom: fill);
    if (fill != null) {
      canvas.drawRRect(rrect, Paint()..shader = fill.shader(rect));
    } else {
      canvas.drawRRect(rrect, Paint()..color = AppColors.cream);
      canvas.drawRRect(
        rrect.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = AppColors.warning.withValues(alpha: 0.35),
      );
    }
    final hl = RRect.fromRectAndCorners(
      Rect.fromLTWH(1, 1, size.width - 2, size.height / 2),
      topLeft: Radius.circular(r - 1 < 0 ? 0 : r - 1),
      topRight: Radius.circular(r - 1 < 0 ? 0 : r - 1),
    );
    canvas.drawRRect(hl, Paint()..color = AppColors.white.withValues(alpha: 0.10));
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.place != place;
}

/// A row of ranks 4 to 10: rank, photo, name and diamonds.
class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry, required this.image});

  final LeaderboardEntry entry;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final diamonds = number.format(entry.diamonds);
    return Semantics(
      label: l.leaderboardRowSemantics(entry.rank, entry.name, diamonds),
      excludeSemantics: true,
      child: Glass(
        radius: 20,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: FText('${entry.rank}', style: AppText.label, color: AppColors.slate),
                ),
                DilkiAvatar(size: 40, image: image, initial: _initial(entry.name)),
                const SizedBox(width: 12),
                Expanded(
                  child: FText(entry.name, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 8),
                const LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                const SizedBox(width: 4),
                FText(diamonds, style: AppText.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The signed-in host's place today, pinned above the bar. Outside the top 10 it says how many
/// diamonds reach #10.
class YouRow extends StatelessWidget {
  const YouRow({super.key, required this.me});

  final LeaderboardMe me;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final rank = me.rank;
    final toNext = me.toNext;
    final diamonds = number.format(me.diamonds);
    final String? note;
    if (rank == null) {
      note = l.leaderboardUnranked;
    } else if (rank > Leaderboard.size && toNext != null && toNext > 0) {
      note = l.leaderboardNudge(number.format(toNext), Leaderboard.size);
    } else {
      note = null;
    }
    final label = rank == null
        ? l.leaderboardYouUnrankedSemantics(diamonds)
        : l.leaderboardYouSemantics(rank, diamonds);
    return Semantics(
      label: note == null ? label : '$label, $note',
      excludeSemantics: true,
      child: SizedBox(
        height: LeaderboardView.youHeight,
        // Solid, so the list scrolling under it does not show through; the Blue rim marks it as yours.
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.creamSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.blue, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 40,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                    child: Center(
                      child: rank == null
                          ? const LucideIcon(LucideGlyph.user, size: 20, color: AppColors.blue)
                          : FText(l.leaderboardRank(rank), style: AppText.label, color: AppColors.blue, maxLines: 1),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FText(l.leaderboardYou, style: AppText.bodyMedium, maxLines: 1),
                      if (note != null)
                        FText(note, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                const SizedBox(width: 4),
                FText(diamonds, style: AppText.label),
              ],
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
    return SingleChildScrollView(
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
