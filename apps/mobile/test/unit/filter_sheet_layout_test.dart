import 'dart:io';

import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_controller.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_view.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

// Keep production shadows enabled so the backdrop check detects a painted shadow.
class _FilterSheetTestBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

const _filters = HostFilters(
  recentSearches: ['Priya'],
  ageGroups: null,
  languages: [
    FilterOption(code: 'hi', label: 'Hindi'),
    FilterOption(code: 'en', label: 'English'),
    FilterOption(code: 'kn', label: 'Kannada'),
    FilterOption(code: 'ta', label: 'Tamil'),
    FilterOption(code: 'te', label: 'Telugu'),
    FilterOption(code: 'mr', label: 'Marathi'),
    FilterOption(code: 'bn', label: 'Bengali'),
    FilterOption(code: 'ml', label: 'Malayalam'),
    FilterOption(code: 'gu', label: 'Gujarati'),
    FilterOption(code: 'pa', label: 'Punjabi'),
    FilterOption(code: 'ur', label: 'Urdu'),
    FilterOption(code: 'or', label: 'Odia'),
  ],
);

void main() {
  _FilterSheetTestBinding();

  for (final size in [const Size(390, 844), const Size(448, 997)]) {
    testWidgets('filters stay compact with an uninterrupted background at ${size.width}', (t) async {
      final navigation = ValueNotifier(0);
      addTearDown(navigation.dispose);
      var closes = 0;
      Widget frame({required bool sheet}) => PageBackFrame(
        navigation: navigation,
        onBack: () =>
            () => closes++,
        navigateBack: (_) => closes++,
        child: Scaffold(
          body: DilkiBackground(
            child: sheet
                ? FilterSearchView(
                    state: const FilterSearchState(load: FiltersReady(_filters)),
                    online: true,
                    onClose: () => closes++,
                    onMode: (_) {},
                    onLanguage: (_) {},
                    onShowAllLanguages: () {},
                    onAgeGroup: (_) {},
                    onApply: () {},
                    onReset: () {},
                    onRetry: () {},
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
      await pumpFrame(t, frame(sheet: true), size: size);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Filters'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Priya'), findsNothing);
      expect(find.text('Call mode'), findsOneWidget);
      expect(find.text('Apply Filters').hitTestable(), findsOneWidget);
      final sheetTop = t.getTopLeft(find.byType(DilkiSheet)).dy;
      final preview = await captureFrame(t);

      if (Platform.environment['WRITE_FILTER_PREVIEWS'] == '1') {
        final file = File('build/previews/filter-sheet-${size.width.toInt()}.png');
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(img.encodePng(preview));
      }

      await t.tap(find.bySemanticsLabel('Close'));
      await t.tapAt(const Offset(190, 120));
      expect(closes, 2);

      await pumpFrame(t, frame(sheet: false), size: size);
      await t.pumpAndSettle();
      final background = await captureFrame(t);
      // Compare exposed canvas just below the header and just above the sheet.
      // Both the old clipped navy scrim and the upward sheet shadow change these pixels.
      for (final y in [108.0, sheetTop - 3]) {
        for (final x in [12.0, size.width / 2, size.width - 12]) {
          final actual = preview.getPixel((x * frameScale).round(), (y * frameScale).round());
          final expected = background.getPixel((x * frameScale).round(), (y * frameScale).round());
          expect(actual.r, closeTo(expected.r, 1));
          expect(actual.g, closeTo(expected.g, 1));
          expect(actual.b, closeTo(expected.b, 1));
        }
      }
    });
  }
}
