# Dilki mobile app

Flutter app for Android and iOS. The UI is built in four phases from the design set in
`design/design`, see `docs/planning/ui_implementation_phases.md`.

Two rules shape the code:

- **No data in the app.** Names, ages, prices, lists, limits, legal text: everything comes from
  the API. Missing data shows the frame's empty, error or loading state, never a default.
  Copy drawn in the frames lives in `lib/l10n/app_en.arb` and `app_hi.arb`.
  `dart run tool/content_gate.dart` enforces this.
- **Pixel parity with the frames.** Every state of every frame has a golden test that is compared
  with the frame's SVG rendered by Chrome (`test/parity/README.md`). Colors and text styles exist
  only if the frames use them (`node tool/design/audit_tokens.mjs --check`).

## Navigation and form actions

The 25 Nov 2026 product update adds a top-left Back control across routed screens. Existing back controls and their unsaved-change or call-cleanup behavior are retained. Screens without one receive a shared header. Back also follows permitted previous routes reached with `go`. The first screen has no previous route. Leaving a mandatory account gate offers sign-out and returns to phone entry; the account's gate remains enforced on the next login.

The welcome illustration and copy sit toward the top, with Get Started 16 px after the description. Back and language share one header. Headers and page content reuse one full-screen background canvas.

Primary form actions follow their fields and validation with a 16 px gap in the same scroll view. This covers phone, OTP, onboarding, profile, language selection, payout setup, withdrawal, reporting, call feedback, host guidelines, deletion and step-up verification. Privacy and resend links follow the primary action. Legal retry and acceptance actions follow their content. Call controls, camera controls and list navigation keep their dedicated layouts.

Profile Setup keeps the current picture pinned on the left and shows a horizontally scrollable row of matching-gender character avatars beside it. Selecting a character updates the picture directly. The pencil opens a compact personal-photo sheet with equal-width square Take photo and Choose photo tiles; icons sit above labels. Retry and removal remain available for an existing photo.

These requested changes supersede the original SVG frame positions for the affected controls. The SVG parity references still describe the older layout; the unit checks cover the new spacing, keyboard scrolling and back navigation.

## Requirements

| Tool | Version | For |
|---|---|---|
| Flutter | 3.44.4 (Dart 3.12.2) | the app |
| Android SDK and an emulator | tested on a Pixel 10 Pro XL AVD, Android 17 (API 37) | running on Android |
| Xcode and CocoaPods | | iOS builds (not set up on the current build machine yet) |
| Node | 18+ (tested on 22) | mock API, design renderer, token audit |
| Google Chrome | any recent | design renderer (reference PNGs, art export) |
| Python | 3.12+ with Pillow 13.0.0, fonttools 4.67.0, uharfbuzz 0.56.3 | art export and icon generation only |

The design tools read the design set from the `design/` submodule at the repository root. Fetch it once
with `git submodule update --init design` (UD-3 in the plan).

## Run on the Android emulator

For real authentication, normal-user onboarding and female host onboarding, start the [backend](../backend/README.md). Host verification also needs the backend worker and local host terms; its README describes migrations, seeding and owner review commands. Later UI slices still require their backend integrations. Both backend and mock workflows use port 8080.

1. Start the mock API for UI development:

   ```sh
   HOST=127.0.0.1 node tool/mock_api/server.mjs
   ```

   It has no authentication, so keep it on `127.0.0.1`; the emulator reaches it as `10.0.2.2`.
   Switch scenarios (rate limit, blocked number, maintenance and more) at
   http://localhost:8080/__mock. Details: `tool/mock_api/README.md`.

2. Run the app:

   ```sh
   flutter run --flavor dev --dart-define-from-file=env/dev.json
   ```

   Or build and install:

   ```sh
   flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.json
   adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
   adb shell am start -n in.dilki.mobile.dev/in.dilki.mobile.MainActivity
   ```

To see the app at the frames' size (390 x 844 logical px at 3x), set the emulator display, and
reset it afterwards:

```sh
adb shell wm size 1170x2532 && adb shell wm density 480
adb shell wm size reset && adb shell wm density reset
```

A build without `--dart-define-from-file` has no API base URL; a debug build stops at an assert.

## Flavors

| Flavor | Env file | Android application ID | App name | API |
|---|---|---|---|---|
| `dev` | `env/dev.json` | `in.dilki.mobile.dev` | Dilki Dev | `http://10.0.2.2:8080/v1` (mock API or local backend) |
| `staging` | `env/staging.json` | `in.dilki.mobile.stg` | Dilki Stg | `https://api-stg.dilki.in/v1` |
| `prod` | `env/prod.json` | `in.dilki.mobile` | Dilki | `https://api.dilki.in/v1` |

Values from `docs/engineering/env_setup.md` §1.3. Cleartext HTTP is allowed only in `dev`, and only for
`10.0.2.2`, `localhost` and `127.0.0.1` (`android/app/src/dev/res/xml/network_security_config.xml`).
iOS schemes per flavor are added once Xcode is available.

## Checks

Run from `apps/mobile`. All of them must pass before a PR.

```sh
flutter analyze
flutter test test/unit
node tool/design/render_frames.mjs && flutter test test/parity   # pixel parity
dart run tool/content_gate.dart                                  # no data or literals in lib/
node tool/design/audit_tokens.mjs --check                        # colors and text styles from the frames
node tool/mock_api/smoke.mjs                                     # mock API contract; every API call in lib/ has a route
```

### CI scope on pull requests

On pull requests, the mobile CI job does not run every test in `apps/mobile/test`. `tools/mobile-test-scope.sh` selects:

1. Tests whose feature imports are all areas listed in `tools/mobile-ci-scope.txt`. These are the areas whose real backend API exists: auth, legal, onboarding, welcome, startup, shell, home, hosts, system and wallet/offer. A test that also imports an area without a real API waits until a pull request changes that area.
2. Tests that import any feature area the pull request changes (`apps/mobile/lib/features/<area>/**`), and any test file it changes.
3. Tests that import no feature code.

A pull request that changes anything else under `apps/mobile` (core, shared, l10n, assets, pubspec, test support or fixtures), the contract Dart client, `tools/check-mobile.sh`, `tools/mobile-test-scope.sh`, `tools/mobile-ci-scope.txt` or the mobile workflow runs the full suite. Pushes to `main` and `dev` always run the full suite. Analyze, the localization check and the content gate always cover the whole app. `make mobile-check` still runs everything locally.

To add an area when its API ships, add a line to `tools/mobile-ci-scope.txt`. That change itself runs the full suite.

To preview what a pull request would run, run this from the repository root. It prints `ALL` or the list of test files:

```sh
MOBILE_TEST_SCOPE=scoped MOBILE_TEST_BASE=origin/dev tools/mobile-test-scope.sh
```

## Tools

| Path | What it does |
|---|---|
| `tool/design/render_frames.mjs` | Renders the SVG frames to PNG with headless Chrome (parity references). `tool/design/README.md` |
| `tool/design/export_art.py` | Exports the frames' illustrations to `assets/art/` (1x to 4x) and writes `lib/shared/art/art_assets.g.dart` |
| `tool/design/gen_icons.py` | Writes the frames' Lucide icon geometry to `lib/shared/widgets/icons/lucide_data.g.dart` |
| `tool/design/audit_tokens.mjs` | Lists every color, text style and radius in the frames (`tokens.json`); `--check` verifies the theme |
| `tool/design/region_offsets.py` | Debug aid: how far a region of a golden is shifted from the reference |
| `tool/content_gate.dart` | Fails on visible text literals, literal fallbacks, raw colors and imports of `test/` or `tool/` in `lib/` |
| `tool/mock_api/` | Development mock of the API contract with switchable scenarios. Never shipped |

The Python tools need Python 3.12+ (the design generator uses 3.12 f-strings), for example
`python3.12 tool/design/export_art.py`.

## Code layout

| Path | Content |
|---|---|
| `lib/core/theme` | Colors, fonts, text styles, shadows and gradients, all taken from the frames |
| `lib/core/network`, `storage`, `routing`, `env` | API client (token refresh, error model), secure token storage, routes, build environment |
| `lib/shared/widgets` | Components of the design set: text, icons, buttons, inputs, sheets, banners, top bar |
| `lib/features/<area>` | Screens: a view that only draws a state, a screen that connects it to its controller, `data/` for API calls |
| `lib/l10n` | ARB files (English, Hindi) and the generated localizations |
| `test/parity` | Golden tests against the frames |
| `test/unit` | Logic and layout tests |
