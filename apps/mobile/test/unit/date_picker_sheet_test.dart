import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/pickers/date_picker_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  DateTime? initial,
  ValueChanged<DateTime>? onDone,
}) async {
  final l = lookupAppLocalizations(locale);
  await pumpFrame(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: DatePickerSheet(
            title: l.profileDobLabel,
            doneLabel: l.profileDatePickerDone,
            dayLabel: l.profileDatePickerDay,
            monthLabel: l.profileDatePickerMonth,
            yearLabel: l.profileDatePickerYear,
            initial: initial ?? DateTime(2008, 11, 26),
            first: DateTime(1926, 11, 26),
            last: DateTime(2026, 11, 26),
            onDone: onDone ?? (_) {},
          ),
        ),
      ),
    ),
    locale: locale,
  );
  await tester.pumpAndSettle();
}

void _expectCenteredSelection(WidgetTester tester) {
  final band = find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == AppColors.blueTint,
  );
  expect(band, findsOneWidget);
  final rect = tester.getRect(band);
  final selected = find.byWidgetPredicate(
    (widget) =>
        widget is FText && widget.style.size == AppText.bodyLarge.size && widget.style.weight == FontWeight.w600,
  );
  expect(selected, findsNWidgets(3));
  for (final element in selected.evaluate()) {
    final text = tester.getRect(find.byWidget(element.widget));
    expect(text.center.dy, closeTo(rect.center.dy, 0.5));
    expect(text.top, greaterThanOrEqualTo(rect.top));
    expect(text.bottom, lessThanOrEqualTo(rect.bottom));
  }
  expect(tester.takeException(), isNull);
}

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('${locale.languageCode} selected date values align with the highlight', (tester) async {
      await _pump(tester, locale: locale, textScale: 1.5);
      _expectCenteredSelection(tester);
    });
  }

  testWidgets('highlight stays centered after scrolling and Done returns the selected date', (tester) async {
    DateTime? result;
    await _pump(tester, onDone: (date) => result = date);
    _expectCenteredSelection(tester);
    final l = lookupAppLocalizations(const Locale('en'));
    await tester.timedDrag(
      find.bySemanticsLabel(l.profileDatePickerDay),
      const Offset(0, -44),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    _expectCenteredSelection(tester);
    await tester.tap(find.text(l.profileDatePickerDone));
    expect(result, DateTime(2008, 11, 27));
  });

  for (final date in [DateTime(1926, 11, 26), DateTime(2026, 11, 26)]) {
    testWidgets('selection aligns at date boundary $date', (tester) async {
      await _pump(tester, initial: date);
      _expectCenteredSelection(tester);
    });
  }
}
