import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/hosts/widgets/host_bits.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// What the host still has to do before going online.
enum BeforeOnlineItem { permissions, languages, terms }

/// One checklist row of the sheet.
class BeforeOnlineRow {
  const BeforeOnlineRow({required this.item, required this.done, this.detail});

  final BeforeOnlineItem item;
  final bool done;

  /// The languages the host chose; null for the other rows (they show a fixed hint).
  final String? detail;
}

/// "Before you go online" (24 Before-Online-Sheet, `before_online_sheet()`): a title, a line and
/// three 64 px checklist rows; a row that is not done has a Fix action.
class BeforeOnlineSheet extends StatelessWidget {
  const BeforeOnlineSheet({super.key, required this.rows, required this.onFix});

  final List<BeforeOnlineRow> rows;
  final ValueChanged<BeforeOnlineItem> onFix;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return FrnduSheet(
      child: Padding(
        padding: EdgeInsets.only(top: 24, bottom: 24 + (bottom == 0 ? 34 : bottom)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Semantics(header: true, child: FText(l.dashBeforeTitle, style: AppText.h3)),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FText(l.dashBeforeBody, style: AppText.body),
            ),
            const SizedBox(height: 16),
            for (final (i, row) in rows.indexed) _Row(row: row, last: i == rows.length - 1, onFix: onFix),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.last, required this.onFix});

  final BeforeOnlineRow row;
  final bool last;
  final ValueChanged<BeforeOnlineItem> onFix;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (label, hint) = switch (row.item) {
      BeforeOnlineItem.permissions => (l.dashPermissionsLabel, l.dashPermissionsDetail),
      BeforeOnlineItem.languages => (l.dashLanguagesLabel, l.dashLanguagesDetailEmpty),
      BeforeOnlineItem.terms => (l.dashTermsLabel, l.dashTermsDetail),
    };
    final detail = row.detail ?? hint;
    return SizedBox(
      height: 64,
      child: Stack(
        children: [
          Positioned(
            left: 24,
            top: 20,
            child: LucideIcon(
              row.done ? LucideGlyph.checkCircle : LucideGlyph.alertCircle,
              size: 24,
              color: row.done ? AppColors.success : AppColors.warning,
            ),
          ),
          Positioned(left: 60, right: 72, top: 0, child: LineText(label, style: AppText.label, baseline: 28)),
          Positioned(left: 60, right: 72, top: 0, child: LineText(detail, style: AppText.caption, baseline: 46)),
          if (row.done)
            Positioned(
              right: 24,
              top: 0,
              child: LineText(l.dashDone, style: AppText.label, baseline: 37, color: AppColors.success),
            )
          else
            Positioned(
              right: 0,
              top: 10,
              child: Tap(
                label: l.dashFixSemantics(label),
                onTap: () => onFix(row.item),
                child: SizedBox(
                  width: 72,
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 24),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: LineText(l.dashFix, style: AppText.label, baseline: 27, color: AppColors.blue),
                    ),
                  ),
                ),
              ),
            ),
          if (!last)
            const Positioned(left: 60, right: 24, bottom: 0, height: 1, child: ColoredBox(color: AppColors.cardBorder)),
        ],
      ),
    );
  }
}
