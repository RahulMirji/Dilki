import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/host_ops/history/history_controller.dart';
import 'package:dilki_mobile/features/host_ops/host_ops_format.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

/// Resolves an API image URL (null when there is none).
typedef CallerImage = ImageProvider? Function(String? url);

/// 25 Host Call History (`s25_body` in `_gen/screens_d.py`): the T2 title with the calendar
/// button, the status chips, and the list between y 167 and 24 px above the host bar. The bar
/// belongs to the app shell (00), which draws it over this view.
class HistoryView extends StatelessWidget {
  const HistoryView({
    super.key,
    required this.state,
    required this.now,
    required this.image,
    required this.onStatus,
    required this.onDates,
    required this.onCall,
    required this.onRetry,
    required this.onRetryPage,
    required this.onResetFilters,
    required this.onDashboard,
    required this.onRefresh,
    required this.onNearEnd,
    this.scrollController,
  });

  final HistoryState state;

  /// The wall clock, for the Today and Yesterday headers.
  final DateTime now;
  final CallerImage image;
  final ValueChanged<HostCallStatus?> onStatus;
  final VoidCallback onDates;
  final ValueChanged<HostCall> onCall;
  final VoidCallback onRetry;
  final VoidCallback onRetryPage;
  final VoidCallback onResetFilters;
  final VoidCallback onDashboard;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final ScrollController? scrollController;

  static const contentTop = 103.0;

  /// The list runs under the floating host bar to the bottom edge.
  static const contentBottomInset = 0.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final body = state.body;
    final cached = body is HistoryLoaded && body.cached;
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: contentTop,
            bottom: contentBottomInset,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (cached) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: PersistentBanner(message: l.callHistoryOfflineCached, variant: BannerVariant.offline),
                  ),
                  const SizedBox(height: 8),
                ] else
                  const SizedBox(height: 8),
                _Filters(selected: state.filters.status, onSelect: onStatus),
                const SizedBox(height: 8),
                Expanded(
                  child: ClipRect(
                    child: switch (body) {
                      HistoryLoading() => const _LoadingList(),
                      HistoryFailed() => _ErrorBlock(onRetry: onRetry),
                      final HistoryLoaded b when b.items.isEmpty => _EmptyBlock(
                        filtered: state.filtered,
                        onReset: onResetFilters,
                        onDashboard: onDashboard,
                      ),
                      final HistoryLoaded b => _CallList(view: this, body: b),
                    },
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 47,
            child: DilkiTopBar(
              largeTitle: l.callHistoryTitle,
              trailing: TopBarButton(glyph: LucideGlyph.calendar, semanticLabel: l.callHistoryDates, onTap: onDates),
            ),
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.selected, required this.onSelect});

  final HostCallStatus? selected;
  final ValueChanged<HostCallStatus?> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = [
      (null, l.callHistoryFilterAll),
      (HostCallStatus.answered, l.callHistoryCompleted),
      (HostCallStatus.missed, l.callHistoryUnanswered),
      (HostCallStatus.rejected, l.callHistoryDeclined),
      (HostCallStatus.cancelled, l.callHistoryCancelled),
      (HostCallStatus.failed, l.callHistoryFailed),
      (HostCallStatus.interrupted, l.callHistoryInterrupted),
      (HostCallStatus.unavailable, l.callHistoryUnavailable),
    ];
    return SizedBox(
      height: 48,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: [
            for (final (i, (status, label)) in items.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              DilkiChip(
                label: label,
                state: status == selected ? DilkiChipState.selected : DilkiChipState.unselected,
                onTap: () => onSelect(status),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CallList extends StatelessWidget {
  const _CallList({required this.view, required this.body});

  final HistoryView view;
  final HistoryLoaded body;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = _day(hostReportingTime(view.now));
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final dateFormat = DateFormat('d MMM y', locale);
    final timeFormat = DateFormat('h:mm a', locale);
    final number = NumberFormat.decimalPattern(locale);

    String header(DateTime day) {
      if (day == today) return l.callHistoryToday;
      if (day == yesterday) return l.callHistoryYesterday;
      return dateFormat.format(day);
    }

    final children = <Widget>[const SizedBox(height: 4)];
    DateTime? current;
    for (final call in body.items) {
      final day = _day(hostReportingTime(call.endedAt ?? call.startedAt));
      if (day != current) {
        if (current != null) children.add(const SizedBox(height: 4));
        current = day;
        children.add(_DateHeader(header(day)));
        children.add(const SizedBox(height: 8));
      }
      children.add(
        Padding(
          padding: const EdgeInsets.only(left: 24, right: 24, bottom: 12),
          child: _CallRow(
            call: call,
            time: timeFormat.format(hostReportingTime(call.endedAt ?? call.startedAt)),
            image: view.image(call.callerPhotoUrl),
            number: number,
            onTap: () => view.onCall(call),
          ),
        ),
      );
    }
    children.add(const SizedBox(height: 4));
    if (body.loadingMore) {
      children.add(const _LoadingMore());
    } else if (body.pageFailed) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: LinkRow(label: l.callHistoryRetry, onTap: view.onRetryPage),
        ),
      );
    }
    // Room under the last row, as the frames scroll the list (Loading-More at 360).
    children.add(const SizedBox(height: 140 + 122));
    return _PullToRefresh(
      onRefresh: view.onRefresh,
      onNearEnd: view.onNearEnd,
      child: SingleChildScrollView(
        controller: view.scrollController,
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

class _DateHeader extends StatelessWidget {
  const _DateHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: 20,
        child: Semantics(
          header: true,
          child: LineText(label, style: AppText.label, baseline: 15, color: AppColors.slate),
        ),
      ),
    );
  }
}

class _CallRow extends StatelessWidget {
  const _CallRow({
    required this.call,
    required this.time,
    required this.image,
    required this.number,
    required this.onTap,
  });

  final HostCall call;
  final String time;
  final ImageProvider? image;
  final NumberFormat number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final earnings = call.earnings;
    final duration = call.durationSeconds;
    final sub = duration == null ? time : l.callHistoryTimeDuration(time, hostDuration(l, duration));
    final result = call.status == HostCallStatus.answered && earnings != null
        ? l.callHistoryEarned(number.format(earnings.earned))
        : hostCallStatusLabel(l, call.status);
    final name = call.callerName;
    return Tap(
      label: '${l.callHistoryRowSemantics(name, time)}, $result',
      onTap: onTap,
      child: Glass(
        radius: 20,
        child: SizedBox(
          height: 80,
          child: Stack(
            children: [
              Positioned(
                left: 16,
                top: 16,
                child: DilkiAvatar(
                  size: 48,
                  image: image,
                  initial: name.isEmpty ? null : name.characters.first.toUpperCase(),
                ),
              ),
              Positioned(left: 76, right: 108, top: 0, child: LineText(name, style: AppText.bodyMedium, baseline: 32)),
              Positioned(
                left: 76,
                top: 44,
                child: LucideIcon(
                  call.kind == HostCallKind.video ? LucideGlyph.video : LucideGlyph.phone,
                  size: 16,
                  color: AppColors.slate,
                ),
              ),
              Positioned(left: 98, right: 108, top: 0, child: LineText(sub, style: AppText.caption, baseline: 57)),
              if (earnings != null)
                Positioned(
                  right: 16,
                  top: 0,
                  height: 80,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(right: 4, bottom: 0),
                        child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                      ),
                      SizedBox(
                        height: 80,
                        child: LineText(
                          l.callHistoryEarned(number.format(earnings.earned)),
                          style: AppText.label,
                          baseline: 45,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Positioned(
                  right: 16,
                  top: 0,
                  width: 92,
                  height: 80,
                  child: Center(
                    child: FText(
                      result,
                      style: AppText.label,
                      color: AppColors.tertiary,
                      align: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingMore extends StatelessWidget {
  const _LoadingMore();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      label: l.callHistoryLoadingMore,
      excludeSemantics: true,
      child: SizedBox(
        height: 64,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 20 - 11.2,
              child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 0,
              child: LineText(l.callHistoryLoadingMore, style: AppText.caption, baseline: 52, align: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Skeleton(width: 60, height: 16),
          const SizedBox(height: 12),
          for (var i = 0; i < 6; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Glass(
                radius: 20,
                child: SizedBox(
                  height: 80,
                  child: Stack(
                    children: [
                      Positioned(left: 16, top: 16, child: Skeleton(width: 48, height: 48, radius: 24)),
                      Positioned(left: 76, top: 20, child: Skeleton(width: 120, height: 14)),
                      Positioned(left: 76, top: 46, child: Skeleton(width: 90, height: 12)),
                      Positioned(right: 16, top: 32, child: Skeleton(width: 50, height: 16)),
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

/// A 88 px circle with a 24 px glyph (empty and error states).
class _StateCircle extends StatelessWidget {
  const _StateCircle({required this.glyph, required this.size, required this.color, required this.background});

  final LucideGlyph glyph;
  final double size;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 88,
    child: DecoratedBox(
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Center(
        child: LucideIcon(glyph, size: size, color: color),
      ),
    ),
  );
}

class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({required this.filtered, required this.onReset, required this.onDashboard});

  final bool filtered;
  final VoidCallback onReset;
  final VoidCallback onDashboard;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Mid-screen: a taller or shorter screen than the 844 frame moves it by half the difference.
          SizedBox(height: math.max(0, 89 + (MediaQuery.sizeOf(context).height - 844) / 2)),
          const Center(
            child: _StateCircle(
              glyph: LucideGlyph.phone,
              size: 48,
              color: AppColors.blue,
              background: AppColors.blueTint,
            ),
          ),
          const SizedBox(height: 24),
          Semantics(
            liveRegion: true,
            child: FText(
              filtered ? l.callHistoryEmptyFilteredTitle : l.callHistoryEmptyTitle,
              style: AppText.h4,
              align: TextAlign.center,
            ),
          ),
          if (!filtered) ...[
            const SizedBox(height: 4),
            FText(l.callHistoryEmptyBody, style: AppText.body, align: TextAlign.center),
          ],
          SizedBox(height: filtered ? 12 : 12),
          LinkRow(
            label: filtered ? l.callHistoryResetFilters : l.callHistoryEmptyLink,
            onTap: filtered ? onReset : onDashboard,
          ),
        ],
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Mid-screen: a taller or shorter screen than the 844 frame moves it by half the difference.
          SizedBox(height: math.max(0, 69 + (MediaQuery.sizeOf(context).height - 844) / 2)),
          const Center(
            child: _StateCircle(
              glyph: LucideGlyph.refreshCw,
              size: 40,
              color: AppColors.coral,
              background: AppColors.coralTint,
            ),
          ),
          const SizedBox(height: 24),
          Semantics(
            liveRegion: true,
            child: FText(l.callHistoryErrorTitle, style: AppText.h4, align: TextAlign.center),
          ),
          const SizedBox(height: 4),
          FText(l.callHistoryErrorBody, style: AppText.body, align: TextAlign.center),
          const SizedBox(height: 20),
          Center(
            child: SizedBox(
              width: 160,
              child: DilkiButton(label: l.callHistoryRetry, kind: DilkiButtonKind.secondary, onPressed: onRetry),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calendar reporting uses India time regardless of the device's timezone.
DateTime hostReportingTime(DateTime value) => value.toUtc().add(const Duration(hours: 5, minutes: 30));

String hostCallStatusLabel(AppLocalizations l, HostCallStatus status) => switch (status) {
  HostCallStatus.answered => l.callHistoryCompleted,
  HostCallStatus.missed => l.callHistoryUnanswered,
  HostCallStatus.rejected => l.callHistoryDeclined,
  HostCallStatus.cancelled => l.callHistoryCancelled,
  HostCallStatus.failed => l.callHistoryFailed,
  HostCallStatus.interrupted => l.callHistoryInterrupted,
  HostCallStatus.unavailable => l.callHistoryUnavailable,
};
