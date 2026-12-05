import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/host_ops/history/history_view.dart';
import 'package:dilki_mobile/features/host_ops/host_ops_format.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/pickers/date_picker_sheet.dart';
import 'package:dilki_mobile/shared/widgets/selection/chips.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

/// The dates chosen in the date range sheet; both null clears the range.
class HistoryDateRange {
  const HistoryDateRange({this.from, this.to});

  final DateTime? from;
  final DateTime? to;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// "Choose dates" (25 Date-Range-Sheet, `date_range_sheet()`): the 7 and 30 days quick options,
/// the From and To fields (each opens the date picker sheet) and Apply / Reset. Apply closes the
/// sheet with a [HistoryDateRange], Reset with an empty one.
class DateRangeSheet extends StatefulWidget {
  const DateRangeSheet({super.key, required this.now, required this.from, required this.to});

  final DateTime now;
  final DateTime? from;
  final DateTime? to;

  @override
  State<DateRangeSheet> createState() => _DateRangeSheetState();
}

class _DateRangeSheetState extends State<DateRangeSheet> {
  late DateTime? _from = widget.from;
  late DateTime? _to = widget.to;

  DateTime get _today => _day(widget.now);

  DateTime _daysBack(int days) => DateTime(_today.year, _today.month, _today.day - days);

  bool _isQuick(int days) => _from != null && _to != null && _day(_from!) == _daysBack(days) && _day(_to!) == _today;

  void _quick(int days) => setState(() {
    _from = _daysBack(days);
    _to = _today;
  });

  Future<void> _pick({required bool from}) async {
    final l = AppLocalizations.of(context);
    final current = from ? _from : _to;
    final picked = await showDatePickerSheet(
      context,
      title: from ? l.callHistoryFrom : l.callHistoryTo,
      doneLabel: l.callHistoryPickerDone,
      dayLabel: l.callHistoryDay,
      monthLabel: l.callHistoryMonth,
      yearLabel: l.callHistoryYear,
      initial: current ?? _today,
      first: DateTime(_today.year - 5, _today.month, _today.day),
      last: _today,
    );
    if (picked == null || !mounted) return;
    setState(() => from ? _from = _day(picked) : _to = _day(picked));
  }

  bool get _valid => _from == null || _to == null || !_from!.isAfter(_to!);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final format = DateFormat('dd / MM / yyyy', locale);
    final bottom = MediaQuery.paddingOf(context).bottom;
    Widget field(String label, DateTime? value, bool from) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 20, child: LineText(label, style: AppText.label, baseline: 15)),
        const SizedBox(height: 8),
        DilkiPickerField(
          value: value == null ? null : format.format(value),
          hint: l.callHistoryDateHint,
          glyph: LucideGlyph.calendar,
          semanticLabel: label,
          onTap: () => _pick(from: from),
        ),
      ],
    );
    return DilkiSheet(
      child: Padding(
        // The frame ends Reset 18 px above the sheet bottom, inside the 34 px home indicator inset.
        padding: EdgeInsets.fromLTRB(24, 24, 24, bottom > 34 ? bottom - 16 : 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: FText(l.callHistoryDates, style: AppText.h3)),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: DilkiChipWrap(
                children: [
                  DilkiChip(
                    label: l.callHistoryQuick7,
                    state: _isQuick(7) ? DilkiChipState.selected : DilkiChipState.unselected,
                    onTap: () => _quick(7),
                  ),
                  DilkiChip(
                    label: l.callHistoryQuick30,
                    state: _isQuick(30) ? DilkiChipState.selected : DilkiChipState.unselected,
                    onTap: () => _quick(30),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            field(l.callHistoryFrom, _from, true),
            const SizedBox(height: 16),
            field(l.callHistoryTo, _to, false),
            const SizedBox(height: 40),
            DilkiButton(
              label: l.callHistoryApply,
              onPressed: _valid ? () => Navigator.of(context).pop(HistoryDateRange(from: _from, to: _to)) : null,
            ),
            const SizedBox(height: 12),
            DilkiButton(
              label: l.callHistoryReset,
              kind: DilkiButtonKind.ghost,
              onPressed: () => Navigator.of(context).pop(const HistoryDateRange()),
            ),
          ],
        ),
      ),
    );
  }
}

/// A call's details (25 Call-Detail-Sheet, `call_detail_sheet()`): the caller, then one 44 px
/// row per fact. An answered call shows the money the server computed: gross, the commission
/// at the call's own rate, and net.
class CallDetailSheet extends StatelessWidget {
  const CallDetailSheet({super.key, required this.call, required this.image});

  final HostCall call;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final number = NumberFormat.decimalPattern(locale);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final earnings = call.earnings;
    final duration = call.durationSeconds;
    final name = call.callerName;
    final type = call.kind == HostCallKind.video ? l.callHistoryTypeVideo : l.callHistoryTypeVoice;
    final rows = <_Fact>[
      _Fact(
        l.callHistoryDetailDate,
        l.callHistoryDateTime(
          DateFormat('d MMM y', locale).format(hostReportingTime(call.endedAt ?? call.startedAt)),
          DateFormat('h:mm a', locale).format(hostReportingTime(call.endedAt ?? call.startedAt)),
        ),
      ),
      if (duration != null) _Fact(l.callHistoryDetailDuration, hostDuration(l, duration)),
      _Fact(l.callHistoryDetailType, type),
      if (earnings == null && call.status == HostCallStatus.answered)
        _Fact(l.callHistoryNet, l.dashMetricUnavailable, diamond: true),
      if (earnings?.currency == 'INR')
        _Fact(
          l.callHistoryNet,
          NumberFormat.currency(locale: locale, symbol: '₹', decimalDigits: 2).format(earnings!.net / 100),
          strong: true,
        )
      else if (earnings != null) ...[
        _Fact(l.callHistoryGross, number.format(earnings.gross), diamond: true),
        _Fact(
          l.callHistoryCommission(earnings.commissionPercent),
          l.callHistoryCommissionValue(number.format(earnings.commission)),
          diamond: true,
          divider: true,
        ),
        _Fact(l.callHistoryNet, number.format(earnings.net), diamond: true, strong: true),
      ] else
        _Fact(l.callHistoryDetailStatus, hostCallStatusLabel(l, call.status)),
    ];
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(top: 24, bottom: 24 + (bottom == 0 ? 34 : bottom)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 56,
              child: Stack(
                children: [
                  Positioned(
                    left: 24,
                    top: 0,
                    child: DilkiAvatar(
                      size: 56,
                      image: image,
                      initial: name.isEmpty ? null : name.characters.first.toUpperCase(),
                    ),
                  ),
                  Positioned(
                    left: 96,
                    right: 24,
                    top: 0,
                    child: Semantics(header: true, child: LineText(name, style: AppText.h4, baseline: 23)),
                  ),
                  Positioned(
                    left: 96,
                    right: 24,
                    top: 0,
                    child: LineText(
                      call.kind == HostCallKind.video ? l.callHistoryVideoCall : l.callHistoryVoiceCall,
                      style: AppText.caption,
                      baseline: 44,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            for (final fact in rows) _FactRow(fact: fact),
          ],
        ),
      ),
    );
  }
}

class _Fact {
  const _Fact(this.label, this.value, {this.diamond = false, this.divider = false, this.strong = false});

  final String label;
  final String value;
  final bool diamond;
  final bool divider;

  /// The Net row: 14/600 Navy label and 16/700 value.
  final bool strong;
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.fact});

  final _Fact fact;

  @override
  Widget build(BuildContext context) {
    final strong = fact.strong;
    final labelStyle = strong ? AppText.label : AppText.body;
    final valueStyle = strong ? AppText.bodyMedium.copyWith(size: 16, weight: FontWeight.w700) : AppText.bodyMedium;
    return MergeSemantics(
      child: SizedBox(
        height: 44,
        child: Stack(
          children: [
            Positioned(
              left: 24,
              right: 150,
              top: 0,
              child: LineText(
                fact.label,
                style: labelStyle,
                baseline: 27,
                color: strong ? AppColors.navy : AppColors.slate,
              ),
            ),
            Positioned(
              right: 24,
              top: 0,
              height: 44,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (fact.diamond)
                    const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue),
                    ),
                  SizedBox(height: 44, child: LineText(fact.value, style: valueStyle, baseline: 27)),
                ],
              ),
            ),
            if (fact.divider)
              const Positioned(left: 24, right: 24, bottom: 0, height: 1, child: ColoredBox(color: AppColors.border)),
          ],
        ),
      ),
    );
  }
}
