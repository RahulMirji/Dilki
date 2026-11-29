import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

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
    return DilkiSheet(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: SingleChildScrollView(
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                LucideIcon(
                  row.done ? LucideGlyph.checkCircle : LucideGlyph.alertCircle,
                  size: 24,
                  color: row.done ? AppColors.success : AppColors.warning,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FText(label, style: AppText.label),
                      const SizedBox(height: 4),
                      FText(detail, style: AppText.caption),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (row.done)
                  FText(l.dashDone, style: AppText.label, color: AppColors.success)
                else
                  Tap(
                    label: l.dashFixSemantics(label),
                    onTap: () => onFix(row.item),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      child: Center(
                        child: FText(l.dashFix, style: AppText.label, color: AppColors.blue),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!last)
            const SizedBox(
              height: 1,
              width: double.infinity,
              child: ColoredBox(color: AppColors.cardBorder),
            ),
        ],
      ),
    );
  }
}
