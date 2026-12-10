import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// One label/value row of a [KvCard].
class KvRow {
  const KvRow(
    this.label,
    this.value, {
    this.gem = false,
    this.emphasis = false,
    this.valueColor,
    this.labelTrailing,
    this.onTap,
  });

  final String label;
  final String value;

  /// An 18 px Blue gem 8 px before the value (`kv_card()` rows marked 'gem': diamond amounts).
  final bool gem;

  /// The total row (`'bold'`): label 14/600 Navy, value 16/700.
  final bool emphasis;

  /// Value color; Navy when null.
  final Color? valueColor;

  /// Drawn 6 px after the label, top-aligned to the row (e.g. an info button).
  final Widget? labelTrailing;

  /// Makes the whole row a button (e.g. a row that opens an explanation).
  final VoidCallback? onTap;
}

/// `kv_card()` of the design generator: a frosted card (radius 20, card shadow) of
/// label/value rows. Inside [padding], each row is [rowHeight] tall (taller when a value
/// wraps): the label (Body, Slate) starts at the left padding, the value (15/500 Navy) ends at
/// the right padding, both on the baseline 21 px below the row top.
class KvCard extends StatelessWidget {
  const KvCard({super.key, required this.rows, this.rowHeight = 32, this.padding = 16, this.wrapLabels = false});

  final List<KvRow> rows;
  final double rowHeight;
  final double padding;

  /// Constrain long translated labels so both columns remain readable on narrow screens.
  final bool wrapLabels;

  static const double _baseline = 21;
  static const _gap = 16.0;
  static const _emphasisLabel = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);
  static const _emphasisValue = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22);

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 20,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final row in rows) _row(row)],
        ),
      ),
    );
  }

  Widget _row(KvRow row) {
    final labelStyle = row.emphasis ? _emphasisLabel : AppText.body;
    final valueStyle = row.emphasis ? _emphasisValue : AppText.bodyMedium;
    final label = BaselineBox(
      baseline: _baseline,
      style: labelStyle,
      child: FText(row.label, style: labelStyle),
    );
    final value = BaselineBox(
      baseline: _baseline,
      style: valueStyle,
      child: FText(row.value, style: valueStyle, color: row.valueColor, align: TextAlign.end),
    );
    final content = MergeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: rowHeight),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (wrapLabels) Expanded(child: label) else label,
            if (row.labelTrailing case final trailing?) ...[const SizedBox(width: 6), trailing],
            const SizedBox(width: _gap),
            Expanded(
              child: row.gem
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 7, right: 8),
                          child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                        ),
                        Flexible(child: value),
                      ],
                    )
                  : value,
            ),
          ],
        ),
      ),
    );
    final onTap = row.onTap;
    if (onTap == null) return content;
    return Semantics(
      button: true,
      onTap: onTap,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: content),
    );
  }
}
