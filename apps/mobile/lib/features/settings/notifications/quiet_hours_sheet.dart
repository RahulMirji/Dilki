import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// 60 Quiet-Hours-Sheet (`quiet_sheet()`): the H3 title 24 px from the sheet top, the Body line
/// on 62, the From and To labels (14/600) and their 165 px time fields side by side, then Save
/// 34 px above the bottom. [onSave] saves and answers whether it worked; the sheet closes on
/// success and shows an error line otherwise.
class QuietHoursSheet extends StatefulWidget {
  const QuietHoursSheet({super.key, required this.initial, required this.onSave, this.onPick});

  final QuietHours? initial;

  /// Saves the window, or turns quiet hours off with null.
  final Future<bool> Function(QuietHours? hours) onSave;

  /// Opens the time wheel for a field; defaults to [showTimeWheelSheet]. Answers HH:MM or null.
  final Future<String?> Function(BuildContext context, String? current, String title)? onPick;

  @override
  State<QuietHoursSheet> createState() => _QuietHoursSheetState();
}

class _QuietHoursSheetState extends State<QuietHoursSheet> {
  late String? _from = widget.initial?.from;
  late String? _to = widget.initial?.to;
  var _saving = false;
  var _failed = false;

  Future<void> _pick({required bool from}) async {
    final l = AppLocalizations.of(context);
    final pick = widget.onPick ?? showTimeWheelSheet;
    final value = await pick(context, from ? _from : _to, from ? l.notifPrefsQuietFrom : l.notifPrefsQuietTo);
    if (!mounted || value == null) return;
    setState(() {
      _failed = false;
      if (from) {
        _from = value;
      } else {
        _to = value;
      }
    });
  }

  Future<void> _save({bool off = false}) async {
    final from = _from;
    final to = _to;
    if ((!off && (from == null || to == null)) || _saving) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    var ok = false;
    try {
      ok = await widget.onSave(off ? null : QuietHours(from: from!, to: to!));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = !ok;
        });
      }
    }
    if (ok && mounted) unawaited(Navigator.of(context).maybePop());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final time = DateFormat.Hm(Localizations.localeOf(context).toLanguageTag());
    String? show(String? hhmm) {
      if (hhmm == null) return null;
      final [h, m] = hhmm.split(':');
      return time.format(DateTime(2000, 1, 1, int.parse(h), int.parse(m)));
    }

    // The server refuses a window that starts and ends at the same minute.
    final same = _from != null && _from == _to;
    const h3End = 24 + 30.0;
    const bodyTop = 62.0;
    Widget field(String label, String? value, {required bool from}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The label's line box starts 2 px inside the Body block above it (baseline 12 under it).
        SizedBox(
          height: 22,
          child: BaselineBox(
            baseline: 12,
            style: AppText.label,
            child: FText(label, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        DilkiPickerField(
          value: show(value),
          hint: l.notifPrefsQuietPick,
          glyph: LucideGlyph.clock,
          semanticLabel: label,
          onTap: _saving ? null : () => unawaited(_pick(from: from)),
        ),
      ],
    );

    return DilkiSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: FText(l.notifPrefsQuietTitle, style: AppText.h3)),
            const SizedBox(height: bodyTop - h3End),
            FText(l.notifPrefsQuietBody, style: AppText.body),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: field(l.notifPrefsQuietFrom, _from, from: true)),
                const SizedBox(width: 12),
                Expanded(child: field(l.notifPrefsQuietTo, _to, from: false)),
              ],
            ),
            if (same) ...[
              const SizedBox(height: 12),
              InlineMessage(message: l.notifPrefsQuietSameTime),
            ] else if (_failed) ...[
              const SizedBox(height: 12),
              InlineMessage(message: l.notifPrefsSaveFailed),
            ],
            SizedBox(height: _failed || same ? 86 - 12 - 19 : 86),
            DilkiButton(
              label: l.notifPrefsQuietSave,
              loading: _saving,
              onPressed: _from == null || _to == null || same ? null : () => unawaited(_save()),
            ),
            if (widget.initial != null) ...[
              const SizedBox(height: 12),
              DilkiButton(
                label: l.notifPrefsQuietTurnOff,
                kind: DilkiButtonKind.ghost,
                onPressed: _saving ? null : () => unawaited(_save(off: true)),
              ),
            ],
            // Save ends 34 px above the screen bottom: the home indicator inset, at least 24.
            SizedBox(height: math.max(24, MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      ),
    );
  }
}

/// Opens the hour and minute wheels; answers "HH:MM", or null when dismissed.
Future<String?> showTimeWheelSheet(BuildContext context, String? current, String title) => showDilkiSheet<String>(
  context,
  builder: (context) => _TimeWheelSheet(title: title, current: current),
);

class _TimeWheelSheet extends StatefulWidget {
  const _TimeWheelSheet({required this.title, required this.current});

  final String title;
  final String? current;

  @override
  State<_TimeWheelSheet> createState() => _TimeWheelSheetState();
}

class _TimeWheelSheetState extends State<_TimeWheelSheet> {
  static const _row = 44.0;
  late final List<int> _start = _parse(widget.current);
  late final _hours = FixedExtentScrollController(initialItem: _start[0]);
  late final _minutes = FixedExtentScrollController(initialItem: _start[1]);

  static List<int> _parse(String? hhmm) {
    if (hhmm == null || !QuietHours.isValidTime(hhmm)) return [0, 0];
    final [h, m] = hhmm.split(':');
    return [int.parse(h), int.parse(m)];
  }

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  Widget _wheel(FixedExtentScrollController c, int count, String semantics) => SizedBox(
    width: 96,
    height: _row * 5,
    child: Semantics(
      label: semantics,
      child: ListWheelScrollView.useDelegate(
        controller: c,
        itemExtent: _row,
        physics: const FixedExtentScrollPhysics(),
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: count,
          builder: (context, i) => Center(
            child: FText(_two(i), style: AppText.bodyLarge, color: AppColors.navy),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: FText(widget.title, style: AppText.h3)),
            const SizedBox(height: 16),
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: _row,
                  decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(12)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _wheel(_hours, 24, l.notifPrefsQuietHour),
                    FText(':', style: AppText.bodyLarge, color: AppColors.navy),
                    _wheel(_minutes, 60, l.notifPrefsQuietMinute),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            DilkiButton(
              label: l.notifPrefsQuietDone,
              onPressed: () => Navigator.of(context).pop('${_two(_hours.selectedItem)}:${_two(_minutes.selectedItem)}'),
            ),
          ],
        ),
      ),
    );
  }
}
