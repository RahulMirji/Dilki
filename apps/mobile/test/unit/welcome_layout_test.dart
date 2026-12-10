import 'package:dilki_mobile/features/welcome/splash_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/brand_art.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/language_pill.dart';
import 'package:dilki_mobile/shared/widgets/navigation/page_back_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

Widget _welcome({SplashPhase phase = SplashPhase.ready, VoidCallback? onStart}) => SplashView(
  phase: phase,
  languageLabel: 'English',
  onGetStarted: onStart ?? () {},
  onLanguage: () {},
  onTerms: () {},
  onPrivacy: () {},
);

Finder _canvases() => find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is CloudPainter);
Finder _brand() => find.byWidgetPredicate(
  (widget) => widget is Image && widget.image is AssetImage && (widget.image as AssetImage).assetName == BrandArt.mark,
);

void main() {
  testWidgets('nested backgrounds paint one continuous canvas', (tester) async {
    await pumpFrame(tester, const DilkiBackground(child: DilkiBackground(child: SizedBox.expand())));
    expect(_canvases(), findsOneWidget);
  });

  testWidgets('a fallback back header shares the page background instead of restarting it', (tester) async {
    await pumpFrame(tester, const DilkiBackground(child: SizedBox.expand()));
    final expected = await captureFrame(tester);
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    await pumpFrame(
      tester,
      PageBackFrame(
        navigation: navigation,
        onBack: () => () {},
        navigateBack: (_) {},
        child: const Scaffold(body: DilkiBackground(child: SizedBox.expand())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DilkiTopBar), findsOneWidget);
    expect(_canvases(), findsOneWidget);
    final actual = await captureFrame(tester);
    for (final y in [90, 110, 150, 260]) {
      final before = expected.getPixel(370 * 3, y * 3);
      final after = actual.getPixel(370 * 3, y * 3);
      expect(
        [after.r, after.g, after.b, after.a],
        [before.r, before.g, before.b, before.a],
        reason: 'Background continuity at y=$y',
      );
    }
  });

  testWidgets('welcome keeps Back and language on the same header over one background', (tester) async {
    final navigation = ValueNotifier(0);
    addTearDown(navigation.dispose);
    await pumpFrame(
      tester,
      PageBackFrame(
        navigation: navigation,
        onBack: () => () {},
        navigateBack: (_) {},
        child: Scaffold(body: _welcome()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DilkiTopBar), findsOneWidget);
    expect(find.byType(TopBarButton), findsOneWidget);
    expect(_canvases(), findsOneWidget);
    expect(
      (tester.getCenter(find.byType(TopBarButton)).dy - tester.getCenter(find.byType(LanguagePill)).dy).abs(),
      lessThanOrEqualTo(4),
    );
  });

  for (final size in [const Size(390, 844), const Size(448, 997)]) {
    testWidgets('welcome content moves upward and Get Started follows the description at $size', (tester) async {
      await pumpFrame(tester, Scaffold(body: _welcome()), size: size);
      await tester.pumpAndSettle();
      final l = lookupAppLocalizations(const Locale('en'));
      final description = tester.getRect(find.text(l.splashDescription));
      final button = tester.getRect(find.byType(DilkiButton));
      expect(button.top - description.bottom, closeTo(16, 0.5));
      expect(tester.getRect(_brand()).top, lessThan(size.height * 0.31));
      expect(button.bottom, lessThan(size.height - 34));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Get Started remains reachable on a short phone', (tester) async {
    var starts = 0;
    await pumpFrame(
      tester,
      Scaffold(body: _welcome(onStart: () => starts++)),
      size: const Size(360, 600),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(DilkiButton));
    await tester.tap(find.byType(DilkiButton));
    expect(starts, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading transitions to the ready welcome without overlapping content', (tester) async {
    await pumpFrame(tester, Scaffold(body: _welcome(phase: SplashPhase.loading)));
    expect(find.byType(DilkiButton), findsNothing);
    await pumpFrame(tester, Scaffold(body: _welcome()));
    await tester.pumpAndSettle();
    expect(find.byType(DilkiButton), findsOneWidget);
    expect(_brand(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
