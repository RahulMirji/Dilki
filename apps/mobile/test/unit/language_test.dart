import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/l10n_delegates.dart';
import 'package:frndu_mobile/features/welcome/language_sheet.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Map<String, Object?> _arb(String code) =>
    jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync()) as Map<String, Object?>;

Set<String> _placeholders(String v) => RegExp(r'\{(\w+)[,}]').allMatches(v).map((m) => m[1]!).toSet();

void main() {
  group('languages', () {
    test('the sheet lists every supported language, Hindi first', () {
      expect(kLanguageOrder.toSet(), AppLocalizations.supportedLocales.toSet());
      expect(kLanguageOrder.length, AppLocalizations.supportedLocales.length);
      expect(kLanguageOrder.first, const Locale('hi'));
    });

    test('every language has every string with the same placeholders', () {
      final en = _arb('en');
      final keys = en.keys.where((k) => !k.startsWith('@')).toSet();
      for (final l in AppLocalizations.supportedLocales.where((l) => l.languageCode != 'en')) {
        final arb = _arb(l.languageCode);
        expect(arb.keys.where((k) => !k.startsWith('@')).toSet(), keys, reason: l.languageCode);
        for (final k in keys) {
          expect(_placeholders(arb[k]! as String), _placeholders(en[k]! as String), reason: '${l.languageCode} $k');
        }
      }
    });

    test('each language names itself in its own script', () {
      const names = {'hi': 'हिन्दी', 'en': 'English', 'kn': 'ಕನ್ನಡ', 'ta': 'தமிழ்', 'te': 'తెలుగు'};
      for (final MapEntry(:key, :value) in names.entries) {
        expect(lookupAppLocalizations(Locale(key)).languageNativeName, value);
      }
    });
  });

  group('01.1 language sheet', () {
    setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

    for (final code in ['kn', 'ta', 'te', 'hi']) {
      testWidgets('choosing $code switches the whole app and saves it', (t) async {
        final container = ProviderContainer(overrides: [savedLocaleCodeProvider.overrideWithValue('en')]);
        addTearDown(container.dispose);
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (context, ref, _) => MaterialApp(
                locale: ref.watch(localeControllerProvider),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: appLocalizationsDelegates,
                home: Builder(
                  builder: (context) => Scaffold(
                    body: Column(
                      children: [
                        Text(AppLocalizations.of(context).languageSheetTitle, key: const Key('title')),
                        TextButton(onPressed: () => showLanguageSheet(context), child: const Text('open')),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final en = lookupAppLocalizations(const Locale('en'));
        final target = lookupAppLocalizations(Locale(code));
        expect(t.widget<Text>(find.byKey(const Key('title'))).data, en.languageSheetTitle);

        await t.tap(find.text('open'));
        await t.pumpAndSettle();
        await t.tap(find.bySemanticsLabel(RegExp('^${RegExp.escape(target.languageNativeName)}')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 250));
        await t.pumpAndSettle();

        expect(container.read(localeControllerProvider), Locale(code));
        expect(find.byType(LanguageSheet), findsNothing);
        expect(t.widget<Text>(find.byKey(const Key('title'))).data, target.languageSheetTitle);
        expect(target.languageSheetTitle, isNot(en.languageSheetTitle));
        expect(await LocaleController.readSaved(), code);
      });
    }

    test('a saved language is used on the next start', () {
      final container = ProviderContainer(overrides: [savedLocaleCodeProvider.overrideWithValue('te')]);
      addTearDown(container.dispose);
      expect(container.read(localeControllerProvider), const Locale('te'));
    });
  });
}
