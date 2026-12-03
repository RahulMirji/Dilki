import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_controller.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/status_pill.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 14 Filters: a content-height sheet over the continuous page background.
class FilterSearchView extends StatelessWidget {
  const FilterSearchView({
    super.key,
    required this.state,
    required this.online,
    required this.onClose,
    required this.onMode,
    required this.onLanguage,
    required this.onShowAllLanguages,
    required this.onAgeGroup,
    required this.onApply,
    required this.onReset,
    required this.onRetry,
  });

  final FilterSearchState state;
  final bool online;
  final VoidCallback onClose;
  final ValueChanged<CallModeFilter> onMode;
  final ValueChanged<String> onLanguage;
  final VoidCallback onShowAllLanguages;
  final ValueChanged<String> onAgeGroup;
  final VoidCallback onApply;
  final VoidCallback onReset;
  final VoidCallback onRetry;

  static const _sheetTop = 84.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Short screens keep the sheet below the page header and scroll the filters.
    final sheet = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 70,
          child: Stack(
            children: [
              Positioned(left: 24, top: 24, child: FText(l.homeFilters, style: AppText.h3)),
              Positioned(
                right: 12,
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
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(onTap: onClose, behavior: HitTestBehavior.opaque, child: const SizedBox.expand()),
        Positioned(
          left: 0,
          right: 0,
          top: _sheetTop,
          bottom: 0,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: DilkiSheet(shadow: false, child: sheet),
          ),
        ),
      ],
    );
  }

  List<Widget> _body(AppLocalizations l) {
    final load = state.load;
    final failure = load is FiltersFailed ? load.failure : state.failure;
    final feedback = <Widget>[
      if (!online || failure != null || load is FiltersFailed)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: FailureStateCard(
            title: l.hostsFiltersLoadFailedTitle,
            failure: failure,
            fallbackBody: l.hostsFiltersError,
            online: online,
            busy: state.refreshing,
            compact: load is FiltersReady,
            onRetry: onRetry,
            retryLabel: l.hostsTryAgain,
            onBack: load is FiltersReady ? null : onClose,
            backLabel: l.hostsClose,
          ),
        ),
      if (!online || failure != null || load is FiltersFailed) const SizedBox(height: 24),
    ];
    if (load is FiltersFailed || (!online && load is! FiltersReady)) return feedback;
    if (load is! FiltersReady) {
      return [for (var i = 0; i < 3; i++) const _SkeletonRow()];
    }
    final f = load.filters;
    final ages = f.ageGroups;
    return [
      ...feedback,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
