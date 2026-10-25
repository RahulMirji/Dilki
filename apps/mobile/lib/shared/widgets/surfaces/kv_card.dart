import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// One label/value row of a [KvCard].
class KvRow {
  const KvRow(this.label, this.value);

  final String label;
  final String value;
}

/// `kv_card()` of the design generator: a frosted card (radius 20, card shadow) of
/// label/value rows. Inside [padding], each row is [rowHeight] tall (taller when a value
/// wraps): the label (Body, Slate) starts at the left padding, the value (15/500 Navy) ends at
/// the right padding, both on the baseline 21 px below the row top.
class KvCard extends StatelessWidget {
  const KvCard({super.key, required this.rows, this.rowHeight = 32, this.padding = 16});

  final List<KvRow> rows;
  final double rowHeight;
  final double padding;

  static const double _baseline = 21;
  static const _gap = 16.0;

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

  Widget _row(KvRow row) => MergeSemantics(
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: rowHeight),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BaselineBox(
            baseline: _baseline,
            style: AppText.body,
            child: FText(row.label, style: AppText.body),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: BaselineBox(
              baseline: _baseline,
              style: AppText.bodyMedium,
              child: FText(row.value, style: AppText.bodyMedium, align: TextAlign.end),
            ),
          ),
        ],
      ),
    ),
  );
}
