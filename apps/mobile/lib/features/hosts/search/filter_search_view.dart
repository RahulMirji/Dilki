import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_controller.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/status_pill.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 14 Filter & Search: the sheet over the scrim, drawn from its inputs. The sheet is as tall
/// as its content; search results open it to 84 px from the top.
class FilterSearchView extends StatelessWidget {
  const FilterSearchView({
    super.key,
    required this.state,
    required this.online,
    required this.queryController,
    required this.queryFocus,
    required this.photoOf,
    required this.onClose,
    required this.onQuery,
    required this.onRecent,
    required this.onClearRecent,
    required this.onMode,
    required this.onLanguage,
    required this.onShowAllLanguages,
    required this.onAgeGroup,
    required this.onApply,
    required this.onReset,
    required this.onRetry,
    required this.onHost,
  });

  final FilterSearchState state;
  final bool online;
  final TextEditingController queryController;
  final FocusNode queryFocus;
  final ImageProvider? Function(String? url) photoOf;
  final VoidCallback onClose;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onRecent;
  final VoidCallback onClearRecent;
  final ValueChanged<CallModeFilter> onMode;
  final ValueChanged<String> onLanguage;
  final VoidCallback onShowAllLanguages;
  final ValueChanged<String> onAgeGroup;
  final VoidCallback onApply;
  final VoidCallback onReset;
  final VoidCallback onRetry;
  final ValueChanged<HostSummary> onHost;

  static const _resultsTop = 84.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tall = state.search is! SearchIdle;
    final header = <Widget>[
      SizedBox(
        height: 70,
        child: Stack(
          children: [
            Positioned(left: 24, top: 24, child: FText(l.hostsSearchTitle, style: AppText.h3)),
            Positioned(
              right: 390 - 330 - 48,
              top: 10,
              child: Tap(
                label: l.hostsClose,
                onTap: onClose,
                child: const SizedBox.square(
                  dimension: 48,
                  child: Center(child: LucideIcon(LucideGlyph.x, color: AppColors.navy)),
                ),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: DilkiTextInput(
          controller: queryController,
          focusNode: queryFocus,
          hint: l.hostsSearchHint,
          semanticLabel: l.hostsSearchHint,
          leadingGlyph: LucideGlyph.search,
          textInputAction: TextInputAction.search,
          onChanged: onQuery,
        ),
      ),
      const SizedBox(height: 24),
    ];
    final Widget sheet;
    if (tall) {
      sheet = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...header,
          Expanded(child: _search(l)),
        ],
      );
    } else {
      // As tall as its content; on a short screen it stops 84 px from the top, as the results
      // sheet does, and the filters scroll under the header.
      sheet = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...header,
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [..._body(l), const SizedBox(height: 50)],
              ),
            ),
          ),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          onTap: onClose,
          child: ColoredBox(color: AppColors.scrim),
        ),
        if (tall)
          Positioned(
            left: 0,
            right: 0,
            top: _resultsTop,
            bottom: 0,
            child: DilkiSheet(child: sheet),
          )
        else
          Positioned(
            left: 0,
            right: 0,
            top: _resultsTop,
            bottom: 0,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: DilkiSheet(child: sheet),
            ),
          ),
      ],
    );
  }

  List<Widget> _body(AppLocalizations l) {
    final load = state.load;
    if (!online || load is FiltersFailed) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: online
              ? PersistentBanner(message: l.hostsFiltersError, variant: BannerVariant.error)
              : PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: DilkiButton(label: l.hostsTryAgain, kind: DilkiButtonKind.secondary, onPressed: onRetry),
        ),
      ];
    }
    if (load is! FiltersReady) {
      return [for (var i = 0; i < 3; i++) const _SkeletonRow()];
    }
    final f = load.filters;
    final ages = f.ageGroups;
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (f.recentSearches.isNotEmpty) ...[
              _SectionLabel(l.hostsRecentSearches, link: l.hostsClearAll, onLink: onClearRecent),
              SizedBox(
                height: 36,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (i, r) in f.recentSearches.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        _RecentChip(label: r, onTap: () => onRecent(r)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            _SectionLabel(l.hostsCallMode),
            SegmentedTabs<CallModeFilter>(
              items: [
                (CallModeFilter.all, l.hostsModeAll),
                (CallModeFilter.video, l.hostsModeVideo),
                (CallModeFilter.voice, l.hostsModeVoice),
              ],
              selected: state.mode,
              onSelect: onMode,
            ),
            const SizedBox(height: 24),
            _SectionLabel(l.hostsLanguage, link: l.hostsShowAll, onLink: onShowAllLanguages, chips: true),
            _chips(f.languages, state.languages, onLanguage),
            if (ages != null) ...[
              const SizedBox(height: 20),
              _SectionLabel(l.hostsAgeGroup, badge: l.hostsAgeGroupBadge, chips: true),
              _chips(ages, state.ageGroups, onAgeGroup),
            ],
            const SizedBox(height: 20),
            DilkiButton(label: l.hostsApplyFilters, onPressed: onApply),
            const SizedBox(height: 12),
            DilkiButton(
              label: l.hostsResetFilters,
              kind: DilkiButtonKind.ghost,
              onPressed: state.changed ? onReset : null,
            ),
          ],
        ),
      ),
    ];
  }

  Widget _chips(List<FilterOption> options, Set<String> selected, ValueChanged<String> onTap) => Wrap(
    spacing: 8,
    children: [
      for (final o in options)
        DilkiChip(
          label: o.label,
          state: selected.contains(o.code) ? DilkiChipState.selected : DilkiChipState.unselected,
          onTap: () => onTap(o.code),
        ),
    ],
  );

  Widget _search(AppLocalizations l) {
    return switch (state.search) {
      SearchIdle() || SearchRunning() => ListView(
        padding: EdgeInsets.zero,
        children: [for (var i = 0; i < 5; i++) const _SkeletonRow()],
      ),
      SearchResults(:final hosts) => ListView(
        padding: EdgeInsets.zero,
        children: [for (final h in hosts) _ResultRow(host: h, photo: photoOf(h.photoUrl), onTap: () => onHost(h))],
      ),
      SearchNoResults() => Align(
        alignment: Alignment.topCenter,
        child: HostsEmptyState(
          glyph: LucideGlyph.search,
          title: l.hostsNoResultsTitle,
          body: l.hostsNoResultsBody,
          center: 140,
        ),
      ),
      SearchFailed() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            online
                ? PersistentBanner(message: l.genericError, variant: BannerVariant.error)
                : PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
            const SizedBox(height: 24),
            DilkiButton(
              label: l.hostsTryAgain,
              kind: DilkiButtonKind.secondary,
              onPressed: () => onRecent(queryController.text),
            ),
          ],
        ),
      ),
    };
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label, {this.link, this.onLink, this.badge, this.chips = false});

  final String label;
  final String? link;
  final VoidCallback? onLink;
  final String? badge;

  /// Chips follow: they carry 4 px of touch padding, so the row is 4 px shorter.
  final bool chips;

  @override
  Widget build(BuildContext context) {
    final link = this.link;
    final badge = this.badge;
    return SizedBox(
      height: chips ? 24 : 28,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LineText(label, style: AppText.label, baseline: 15),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: StatusPill(label: badge),
                ),
              ],
            ],
          ),
          if (link != null)
            Positioned(
              right: 0,
              top: -12,
              child: Tap(
                label: link,
                onTap: onLink,
                child: SizedBox(
                  height: 44,
                  child: LineText(link, style: AppText.label, baseline: 27, color: AppColors.blue),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecentChip extends StatelessWidget {
  const _RecentChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
    label: label,
    onTap: onTap,
    child: Glass(
      radius: 18,
      shadow: false,
      child: SizedBox(
        height: 36,
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: LucideIcon(LucideGlyph.clock, size: 16, color: AppColors.slate),
              ),
              const SizedBox(width: 8),
              LineText(label, style: AppText.label, baseline: 23),
            ],
          ),
        ),
      ),
    ),
  );
}

/// `skeleton_rows()`: one 72 high placeholder row.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 72,
    child: Stack(
      children: [
        Positioned(
          left: 24,
          top: 12,
          child: Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: AppColors.skeleton, shape: BoxShape.circle),
          ),
        ),
        const Positioned(left: 84, top: 22, child: Skeleton(width: 150, height: 12)),
        const Positioned(left: 84, top: 40, child: Skeleton(width: 100, height: 10)),
        const Positioned(right: 390 - 306 - 60, top: 28, child: Skeleton(width: 60, height: 14)),
      ],
    ),
  );
}

/// A search result (`list_row()`): frosted tile, 48 px photo, name and Host ID, status badge.
class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.host, required this.photo, required this.onTap});

  final HostSummary host;
  final ImageProvider? photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
    label: host.name,
    onTap: onTap,
    child: SizedBox(
      height: 72,
      child: Stack(
        children: [
          const Positioned(left: 12, top: 4, right: 12, bottom: 4, child: Glass(radius: 20, shadow: false)),
          Positioned(
            left: 24,
            top: 12,
            child: ClipOval(
              child: SizedBox.square(dimension: 48, child: HostPhoto(image: photo, iconSize: 20)),
            ),
          ),
          Positioned(
            left: 84,
            right: 120,
            top: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LineText(host.name, style: AppText.bodyMedium, baseline: 32),
                LineText(
                  host.publicId,
                  style: AppText.caption,
                  baseline: 51 - 32 - (22 - AppText.bodyMedium.baselineInLine),
                ),
              ],
            ),
          ),
          Positioned(right: 24, top: 24, child: StatusBadge(presence: presenceOf(host.status))),
        ],
      ),
    ),
  );
}
