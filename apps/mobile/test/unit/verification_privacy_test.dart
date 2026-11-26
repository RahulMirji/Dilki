import 'package:dilki_mobile/features/verification/method/method_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/art_assets.g.dart';
import 'package:dilki_mobile/shared/art/art_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void main() {
  test('privacy notice promises seven days after review in every supported language', () {
    for (final locale in AppLocalizations.supportedLocales) {
      expect(lookupAppLocalizations(locale).verifyMethodPrivacyBody, contains('7'), reason: locale.languageCode);
    }
    expect(
      lookupAppLocalizations(const Locale('en')).verifyMethodPrivacyBody,
      'Only our review team sees your video. It is never public and is automatically deleted 7 days after your review is completed.',
    );
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('full privacy copy and action remain usable at 320px in ${locale.languageCode}, scale $scale', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        var continued = 0;
        final strings = lookupAppLocalizations(locale);
        await pumpFrame(
          tester,
          Scaffold(
            body: MethodView(
              loading: false,
              selected: true,
              notice: null,
              canProceed: true,
              onBack: () {},
              onSelect: () {},
              onProceed: () => continued++,
            ),
          ),
          locale: locale,
          size: const Size(320, 844),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(strings.verifyMethodPrivacyBody), findsOneWidget);
        expect(tester.widget<HeroArt>(find.byType(HeroArt)).spec, same(ArtAssets.heroVerify));
        final action = find.text(strings.verifyMethodProceed);
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        await tester.tap(action);
        await tester.pump();
        expect(continued, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
