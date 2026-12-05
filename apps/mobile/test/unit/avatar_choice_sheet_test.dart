import 'dart:async';

import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/features/onboarding/profile/avatar_choice_sheet.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Completer<AvatarSheetAction?>> openSheet(
  WidgetTester tester, {
  bool hasAvatar = false,
  bool canRetry = false,
  double textScale = 1,
  Locale locale = const Locale('en'),
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final selection = Completer<AvatarSheetAction?>();
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showAvatarChoiceSheet(context, hasAvatar: hasAvatar, canRetry: canRetry).then(selection.complete),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return selection;
}

void main() {
  testWidgets('photo actions fill equal half-width columns while retaining their height', (tester) async {
    final result = await openSheet(tester);
    final l = lookupAppLocalizations(const Locale('en'));
    final camera = tester.getRect(find.bySemanticsLabel(l.profileTakePhoto));
    final gallery = tester.getRect(find.bySemanticsLabel(l.profileChoosePhoto));
    expect(camera.width, closeTo((390 - 48 - 12) / 2, 0.1));
    expect(camera.height, closeTo((390 - 48 - 12) / 2 * 0.72, 0.1));
    expect(gallery.size, camera.size);
    expect(camera.top, gallery.top);
    expect(camera.right, lessThan(gallery.left));
    for (final (glyph, label) in [
      (LucideGlyph.camera, l.profileTakePhoto),
      (LucideGlyph.image, l.profileChoosePhoto),
    ]) {
      final icon = find.byWidgetPredicate((widget) => widget is LucideIcon && widget.glyph == glyph);
      expect(tester.getRect(icon).bottom, lessThan(tester.getRect(find.text(label)).top));
    }
    expect(find.byType(Image), findsNothing);
    expect(find.text(l.profileChooseAvatar), findsNothing);
    await tester.tap(find.bySemanticsLabel(l.profileTakePhoto));
    await tester.pumpAndSettle();
    expect(await result.future, isA<TakePhotoAction>());
  });

  testWidgets('choose photo retains the gallery action', (tester) async {
    final result = await openSheet(tester);
    await tester.tap(find.bySemanticsLabel(lookupAppLocalizations(const Locale('en')).profileChoosePhoto));
    await tester.pumpAndSettle();
    expect(await result.future, isA<PickGalleryAction>());
  });

  testWidgets('retry and removal remain available for an existing photo', (tester) async {
    final result = await openSheet(tester, hasAvatar: true, canRetry: true);
    final l = lookupAppLocalizations(const Locale('en'));
    expect(find.text(l.systemRetry), findsOneWidget);
    await tester.tap(find.text(l.profileRemovePhoto));
    await tester.pumpAndSettle();
    expect(await result.future, isA<RemovePhotoAction>());
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('${locale.languageCode} photo actions remain usable with large type on a small phone', (tester) async {
      final result = await openSheet(tester, locale: locale, textScale: 2, size: const Size(320, 568));
      final l = lookupAppLocalizations(locale);
      await tester.ensureVisible(find.bySemanticsLabel(l.profileChoosePhoto));
      await tester.tap(find.bySemanticsLabel(l.profileChoosePhoto));
      await tester.pumpAndSettle();
      expect(await result.future, isA<PickGalleryAction>());
      expect(tester.takeException(), isNull);
    });
  }
}
