# Handoff: app languages (Hindi, English, Kannada, Tamil, Telugu)

Written 31 Oct 2026 on branch `feat/ui-phase-4-chat-safety-payouts-account`. This work is in two local commits, not pushed. Run all commands from `apps/mobile`.

The task: in Settings, let the user switch the app between Kannada, Hindi, Tamil, Telugu and English. Every option on every page must change, driven by one source of truth that wraps the whole app. Scope is the UI and the mock API only.

## Done

- **One source of truth.** `LocaleController` (`localeControllerProvider`, `lib/core/app_providers.dart`) drives `MaterialApp.router(locale:)` in `lib/app/app.dart`. It also sets the Accept-Language header, the legal document language, the help language and the default verification script language. The choice is saved in shared_preferences under `frndu.locale` and read in `main()` before the first frame.
- **Language sheet 01.1.** `lib/features/welcome/language_sheet.dart` opens from Settings 40, the splash pill and the drawer. It lists `kLanguageOrder = [hi, en, kn, ta, te]`. Each row shows the language's own name with the English name under it.
- **Translations.** `lib/l10n/app_{hi,kn,ta,te}.arb` each hold all 1458 keys, generated with `flutter gen-l10n`. Hindi grew from 95 keys to the full set. The keys copied from English are format-only:
  - counters like `{count}/{max}`, `99+` and `#{rank}`;
  - duration units like `{hours} h` and `{minutes}m {seconds}s`.
- **Fonts.**
  - NotoSans Kannada, Tamil and Telugu, at weights 400 to 700, are in `assets/fonts` with their OFL files.
  - `AppFonts.fontFamilyFor(text)` picks the font by Unicode range.
  - `AppText.textStyle(text:)` adds the fallback list.
- **Legal viewer 68.** The tabs show English plus the app language, or English plus Hindi when the app is in English.
- **Mock API.** `tool/mock_api/server.mjs` exports `appLanguage(req)` and `localized(req, {en,hi,kn,ta,te})`. These modules now send their user-visible text in the request language:
  - legal documents, plus help articles and app-info legal titles (notif_help);
  - profile options (language and state names), hosts (banners, states, languages, country) and host_ops languages;
  - verification language names, chat notices, safety helplines;
  - error messages for calls and payouts;
  - host tutorial text and the wallet "Card" label.

  English output is unchanged.
- **Design generator.** The generator (not committed) draws the 01.1 sheet with five rows. The 01.1 and 00 Components frames were re-rendered.
- **Tests.**
  - `test/unit/language_test.dart` checks that every locale has every key with the same placeholders, that each language names itself in its own script, that choosing kn, ta, te or hi switches the app and saves the choice, and that a saved language is used on the next start.
  - The frame harness loads all the Indic fonts.
  - `shared_preferences_platform_interface` was added to dev_dependencies for the in-memory prefs.
- **Last checks.**
  - `flutter test`: 1348 passed.
  - Mock smoke: 463 passed.
  - `flutter analyze` and `dart run tool/content_gate.dart`: clean.
- **Emulator.** I switched in Settings between all five languages, and the choice survives an app restart.

## Done in the follow-up (1 Nov)

- **Review fixes merged.** The native-speaker review suggested 182 changes (hi 68, kn 43, ta 37, te 30, plus localized h/m/s units), and all of them are merged into the ARBs.
  - One Hindi change was reverted: `resultRejectedTitle` is drawn in the 11 B-Rejected-Hindi design frame, so it keeps the frame text.
  - The review covered every key: each of the 4 parts had one reviewer per language.
- **Reload on a language switch.** These screens now reload their server text when the language changes, and keep their content on screen while they do:
  - home feed (13), `home_controller.dart`;
  - host dashboard (25), `dashboard_controller.dart`;
  - host profile (26), `host_profile_controller.dart`, which keeps a greeting the host is still editing;
  - chat notices (27), `chat_list_controller.dart`.

  `test/unit/home_test.dart` covers the home reload.
- **Sweep for leftover English.** I found no visible English that bypasses AppLocalizations. Every `DateFormat` and `NumberFormat` call passes the locale. Chat messages and names stay as typed, by design.
- **Emulator walk in Kannada and Telugu.** I checked:
  - the offer popup, home feed (banner, states, host languages), wallet, messages and notices;
  - profile and settings, and the language sheet.

  All of them change language.
- **Checks.** `flutter test`: 1349 passed. Mock smoke: 463 passed. `flutter analyze` and the content gate are clean.

## Still to do

1. **Backend contract (after the UI phase).** The real backend must honor Accept-Language for the same fields the mock localizes: host languages and states, banners, help, legal, notices, safety, the tutorial and error messages.
2. **Human review before release.** The translations were written and reviewed by AI. Native speakers should still check kn, ta and te.
3. **Optional design frames.** The design set has a Hindi frame only for 11. Kannada, Tamil and Telugu frames could be generated if the design team wants parity checks per language.

## Re-run the checks

```
flutter gen-l10n && dart format lib test && flutter analyze && dart run tool/content_gate.dart
node tool/mock_api/smoke.mjs
flutter test
```

Rebuild for the emulator:

```
flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.json
```

Start the mock:

```
HOST=127.0.0.1 node tool/mock_api/server.mjs
```

## Never commit

- `docs/design_tasks/`
- `.DS_Store`
- `apps/mobile/assets/logo/LOGO3.png`

Don't force push.
