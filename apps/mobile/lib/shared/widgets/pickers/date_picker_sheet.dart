import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';
import 'package:intl/intl.dart';

/// Opens the date picker (06 Date-Picker). Resolves to the chosen date, or null when dismissed.
Future<DateTime?> showDatePickerSheet(
  BuildContext context, {
  required String title,
  required String doneLabel,
  required String dayLabel,
  required String monthLabel,
  required String yearLabel,
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  return showFrnduSheet<DateTime>(
    context,
    builder: (context) => DatePickerSheet(
      title: title,
      doneLabel: doneLabel,
      dayLabel: dayLabel,
      monthLabel: monthLabel,
      yearLabel: yearLabel,
      initial: initial,
      first: first,
      last: last,
      onDone: (date) => Navigator.of(context).pop(date),
    ),
  );
}

/// The date sheet (`date_sheet()`): the H3 title 24 px from the top, three wheels (day, month,
/// year, centered at x 80, 195 and 310 of the 390 frame, 114 wide) in a 220 px window from 70 px
/// with the selected row on a 44 px Blue Tint band, then Done. On other widths the middle wheel
/// stays centered and the wheels' spacing and width scale with the band (24 px from each side).
/// Rows are 44 apart; the selected value is 17/600 Navy, its neighbours 15/400 Tertiary, the
/// outer rows 15/400 Disabled Text, all on the row baseline 40.
///
/// Dates outside [first]..[last] cannot be chosen (the wheels snap back to the nearest one).
class DatePickerSheet extends StatefulWidget {
  const DatePickerSheet({
    super.key,
    required this.title,
    required this.doneLabel,
    required this.dayLabel,
    required this.monthLabel,
    required this.yearLabel,
    required this.initial,
    required this.first,
    required this.last,
    required this.onDone,
  });

  final String title;
  final String doneLabel;
  final String dayLabel;
  final String monthLabel;
  final String yearLabel;
  final DateTime initial;
  final DateTime first;
  final DateTime last;
  final ValueChanged<DateTime> onDone;

  static const double rowHeight = 44;
  static const double windowHeight = 220;

  @override
  State<DatePickerSheet> createState() => _DatePickerSheetState();
}

class _DatePickerSheetState extends State<DatePickerSheet> {
  late DateTime _date = _clamp(_day(widget.initial));
  late final _dayWheel = _WheelController(_date.day - 1);
  late final _monthWheel = _WheelController(_date.month - 1);
  late final _yearWheel = _WheelController(_date.year - widget.first.year);

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static int _daysIn(int year, int month) => DateTime(year, month + 1, 0).day;

  DateTime _clamp(DateTime d) {
    final first = _day(widget.first);
    final last = _day(widget.last);
    if (d.isBefore(first)) return first;
    if (d.isAfter(last)) return last;
    return d;
  }

  @override
  void dispose() {
    _dayWheel.dispose();
    _monthWheel.dispose();
    _yearWheel.dispose();
    super.dispose();
  }

  /// A wheel settled on a row: compose the date, keep it in range and move the wheels there.
  void _settled() {
    final year = widget.first.year + _yearWheel.index;
    final month = _monthWheel.index + 1;
    final day = (_dayWheel.index + 1).clamp(1, _daysIn(year, month));
    final date = _clamp(DateTime(year, month, day));
    setState(() => _date = date);
    _dayWheel.moveTo(date.day - 1);
    _monthWheel.moveTo(date.month - 1);
    _yearWheel.moveTo(date.year - widget.first.year);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dayFormat = DateFormat.d(locale);
    final monthFormat = DateFormat.MMM(locale);
    final yearFormat = DateFormat.y(locale);
    final bottom = MediaQuery.paddingOf(context).bottom;
    const wheelTop = 70.0;

    // The band is 342 wide on the 390 frame; the wheels sit -1, 0 and +1 wheel spacings from its center.
    final width = MediaQuery.sizeOf(context).width;
    final scale = (width - 48) / 342;
    Widget wheel(int slot, _WheelController c, int count, String Function(int) label, String semantics) => Positioned(
      left: width / 2 + (slot * 115 - 57) * scale,
      width: 114 * scale,
      top: wheelTop,
      height: DatePickerSheet.windowHeight,
      child: _Wheel(controller: c, count: count, label: label, semanticLabel: semantics, onSettled: _settled),
    );

    return SizedBox(
      height: wheelTop + DatePickerSheet.windowHeight + 24 + 56 + 24 + bottom,
      child: FrnduSheet(
        child: Stack(
          children: [
            Positioned(
              left: 24,
              right: 24,
              top: 24,
              child: FText(widget.title, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: wheelTop + 2 * DatePickerSheet.rowHeight,
              height: DatePickerSheet.rowHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(12)),
              ),
            ),
            wheel(
              -1,
              _dayWheel,
              _daysIn(_date.year, _date.month),
              (i) => dayFormat.format(DateTime(2000, 1, i + 1)),
              widget.dayLabel,
            ),
            wheel(0, _monthWheel, 12, (i) => monthFormat.format(DateTime(2000, i + 1)), widget.monthLabel),
            wheel(
              1,
              _yearWheel,
              widget.last.year - widget.first.year + 1,
              (i) => yearFormat.format(DateTime(widget.first.year + i)),
              widget.yearLabel,
            ),
            Positioned(
              left: 24,
              right: 24,
              top: wheelTop + DatePickerSheet.windowHeight + 24,
              child: FrnduButton(label: widget.doneLabel, onPressed: () => widget.onDone(_date)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scroll state of one wheel: the row at the center of the window.
class _WheelController {
  _WheelController(int index) : scroll = ScrollController(initialScrollOffset: index * DatePickerSheet.rowHeight);

  final ScrollController scroll;

  int get index => scroll.hasClients ? (scroll.offset / DatePickerSheet.rowHeight).round() : _initial;
  late final int _initial = (scroll.initialScrollOffset / DatePickerSheet.rowHeight).round();

  void moveTo(int i) {
    if (!scroll.hasClients) return;
    final to = i * DatePickerSheet.rowHeight;
    if ((scroll.offset - to).abs() < 0.5) return;
    unawaited(scroll.animateTo(to, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic));
  }

  void dispose() => scroll.dispose();
}

/// One wheel: a list of 44 px rows with two rows of padding above and below, snapping to rows.
class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.controller,
    required this.count,
    required this.label,
    required this.semanticLabel,
    required this.onSettled,
  });

  final _WheelController controller;
  final int count;
  final String Function(int) label;
  final String semanticLabel;
  final VoidCallback onSettled;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late int _center = widget.controller.index;

  bool _onScroll(ScrollNotification n) {
    final center = widget.controller.index.clamp(0, widget.count - 1);
    if (center != _center) setState(() => _center = center);
    // The settle of a drag or fling (the snap physics ends on a row).
    if (n is ScrollEndNotification) widget.onSettled();
    return false;
  }

  void _step(int delta) {
    final to = (_center + delta).clamp(0, widget.count - 1);
    widget.controller.moveTo(to);
  }

  @override
  Widget build(BuildContext context) {
    const row = DatePickerSheet.rowHeight;
    final center = _center.clamp(0, widget.count - 1);
    return Semantics(
      label: widget.semanticLabel,
      value: widget.label(center),
      increasedValue: center + 1 < widget.count ? widget.label(center + 1) : null,
      decreasedValue: center > 0 ? widget.label(center - 1) : null,
      onIncrease: center + 1 < widget.count ? () => _step(1) : null,
      onDecrease: center > 0 ? () => _step(-1) : null,
      excludeSemantics: true,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ScrollConfiguration(
          behavior: const _NoGlow(),
          child: ListView.builder(
            controller: widget.controller.scroll,
            physics: const _SnapToRows(parent: ClampingScrollPhysics()),
            padding: const EdgeInsets.symmetric(vertical: 2 * row),
            itemExtent: row,
            itemCount: widget.count,
            itemBuilder: (context, i) => _WheelRow(label: widget.label(i), distance: (i - center).abs()),
          ),
        ),
      ),
    );
  }
}

class _WheelRow extends StatelessWidget {
  const _WheelRow({required this.label, required this.distance});

  final String label;
  final int distance;

  @override
  Widget build(BuildContext context) {
    final style = distance == 0
        ? AppText.bodyLarge.copyWith(weight: FontWeight.w600, color: AppColors.navy)
        : AppText.body;
    final color = switch (distance) {
      0 => AppColors.navy,
      1 => AppColors.tertiary,
      _ => AppColors.disabledText,
    };
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 40 - style.baselineInLine,
          child: FText(label, style: style, color: color, align: TextAlign.center, maxLines: 1),
        ),
      ],
    );
  }
}

/// Lets a fling run out, then settles on the nearest row.
class _SnapToRows extends ScrollPhysics {
  const _SnapToRows({super.parent});

  @override
  _SnapToRows applyTo(ScrollPhysics? ancestor) => _SnapToRows(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final tolerance = toleranceFor(position);
    final free = super.createBallisticSimulation(position, velocity);
    final end = free == null ? position.pixels : free.x(double.infinity);
    final target = ((end / DatePickerSheet.rowHeight).round() * DatePickerSheet.rowHeight).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance && velocity.abs() < tolerance.velocity) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }
}

class _NoGlow extends ScrollBehavior {
  const _NoGlow();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;
}
