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

Host video verification shows the rectangular capture layout immediately beneath language selection. Start recording uses the existing Play vector icon and follows the API script with a 12 px gap, matching preview-to-script spacing. After language and script setup, two approved positioning examples alternate every two seconds for eight seconds. Skip reveals the live camera; Replay repeats the examples. The guide pauses while the app or language sheet hides it and never starts recording. Starting from a scrolled position reveals the camera before the countdown. The two local guide portraits and their generation prompts are documented in [the positioning asset notes](../../docs/engineering/verification-positioning-assets.md).

The API script appears as soon as the challenge loads, while camera initialization proceeds separately. The positioning guide runs after language/script setup even when the native camera is still opening or fails. A camera failure keeps that script, shows a camera-specific message, and offers Retry camera without requesting another challenge. Camera initialization has a 15-second deadline; timed-out native work is invalidated before retry so late completion cannot replace the new camera. Recording remains disabled until the camera is ready and the guide is completed or skipped. API setup failures have their own retry action.

Capture, recording, review and submission share one owned header. Symmetric control slots center the heading horizontally on the screen and vertically with Back/Cancel and the language pill. Helper taglines and positioning captions are hidden, with guide announcements retained for screen readers. Fixed control slots and reserved title height keep this row stable across phases. Compact screens and enlarged text place the centered title below the controls to preserve readable text and usable navigation. The route wrapper therefore never inserts a second header when capture hides Back. Capture and recording retain the original API script with controls 12 px below it. Review, upload and retry hide the script and use a full-width 9:16 portrait preview. The preview has the same 24-pixel side margins as Submit, with its height derived from that width. The preview and review actions share one centered column with exactly matching widths. Controls sit 12 px below the video. When the full portrait and actions exceed the viewport, the header and content scroll together without shrinking or cropping the video. Retake returns to the existing recording setup with the same challenge. Timer and guide controls share matching capsules. Review plays the recorded clip locally with explicit Play/Pause, using the [Flutter video player](https://docs.flutter.dev/cookbook/plugins/play-video). Playback pauses while hidden or submitting and never resumes automatically. Its temporary review copy stays in app-private cache and is removed after player disposal; upload continues to use the original in-memory bytes. Native playback changes require a full app rebuild rather than hot reload.

Verification recordings are prepared once before review. The native Android Media3 and iOS AVFoundation encoders create a private H.264/AAC MP4, preserve orientation and speech, strip identifying metadata, and enforce a 2,000,000-byte cap. Simple clips can be smaller than 1 MB; they are not padded. Preparation has a 90-second native deadline, supports cancellation, and deletes partial files. The camera deletes the original recording after preparation; the Dart bridge reads the prepared bytes and removes its temporary copy. Review and upload retries reuse those same bytes. Native preparation requires a full app rebuild.

Android avoids MP4 streaming padding in its local review copy. If the first encode exceeds the cap, it retries at a lower bitrate and 15 fps, retaining the complete audio and duration. Native bridges preserve the validated caller path across platform cache aliases. Sample validation allows negative audio priming timestamps and checks actual sample timing, track durations, codecs and orientation before returning bytes.

Camera recordings and local review copies may have variable frame rates when the device drops frames. Android accepts 5–60 fps capture timing rather than requiring 15 fps before preparation. The server accepts that bounded input and normalizes published video to 30 fps; the published-file validator still rejects files below 15 fps.

Android targets 15 fps for HD capture to reduce encoder pressure. CameraX 0.7.6+2 includes the fix that waits for recording data before resolving Start, so the app's 15-second timer follows native startup. Stopping a take releases the native camera, then Android checks the finalized MP4 tracks and sample timing without encoding. Incomplete captures return to Retake instead of entering Review. Compression still starts only after Submit; Retake and cancellation during preparation reopen it with the same challenge. Timing checks exclude negative AAC priming from the presented span and compare prepared audio against the captured track, allowing bounded encoder padding without silently dropping speech. JVM regressions cover the actual emulator timestamp edge and reject incomplete recordings. Run them from `android` with `./gradlew :app:testDevDebugUnitTest --tests in.dilki.mobile.VerificationVideoTimingTest`.

Review, upload progress and retry share the exact same portrait frame and primary button bounds. A fixed feedback slot reserves room for Retry, Retake and a failure banner across every review/upload state, keeping the portrait and primary button bounds identical. Network failures retain the connection message; server/validation failures use a submission message. The API transport infers JSON only for requests with payloads, so bodyless upload-completion POSTs are accepted by the server.

Gender selection uses two generated adult character portraits matched to the role/verification artwork, shared between its hero and option thumbnails. See [the assets, generation prompts and review capture](../../docs/engineering/gender-selection-illustrations.md).

Every production route uses the shared `AppViewport` around the Navigator. Phone controls, artwork, text, navigation, drawers, sheets, and dialogs resize together within a bounded scale; smaller windows retain native touch sizes and use natural wrapping/scrolling. Tablet windows center a readable content pane. Safe areas, keyboard insets, pixel density, and touch coordinates stay in the same coordinate space. Short section-based screens distribute spare height above the navigation. See [responsive layout and verification](../../docs/engineering/responsive-layout.md).

Host Dashboard follows the [approved dashboard reference](../../docs/engineering/host-dashboard-design.md), with a blue availability card, Voice/Video preferences, four Today metric cards, and scoped floating navigation. It shows real account identity; confirmed host languages remain in the readiness checklist. The Connection health panel and Call history, Earnings, and Preview shortcut cards have been removed. Availability and channel switches save confirmed server state, reconcile uncertain failures, and explain missing requirements. Voice and Video use separate illustrated cards with a shared Call Preferences heading. Their entire surfaces toggle the channel, and the entire availability card triggers its existing Online, Offline or Retry action. Each surface exposes one accessible action and respects pending requests, connectivity and another-device restrictions. Foreground heartbeats use device-owned leases; reconnect/resume refreshes before renewal, and expired leases require an explicit Online action. Voice/Video preferences are saved, while calling remains unavailable. Existing stored chat preferences are preserved without a dashboard control. Activity and earnings display an unavailable state until measured data exists. These requested dashboard and checklist changes supersede the original screen 24 SVG positions. See [the dashboard lifecycle and deployment notes](../../docs/engineering/host-onboarding-completion.md#host-dashboard-and-discovery).

Both bottom-navigation Profile tabs open account settings with Log Out at the bottom. Host settings retain the host navigation bar. Both share confirmation, clear local credentials before best-effort server revocation, and return through the session guard to welcome. Logout remains available during profile loading or failure.

## Requirements

| Tool | Version | For |
|---|---|---|
| Flutter | 3.44.4 (Dart 3.12.2) | the app |
| Android SDK and an emulator | tested on a Pixel 10 Pro XL AVD, Android 17 (API 37) | running on Android |
| Xcode and CocoaPods | | iOS builds (not set up on the current build machine yet) |
| Node | 24.17.0 (repository pin) | backend, design renderer, token audit |
| Google Chrome | any recent | design renderer (reference PNGs, art export) |
| Python | 3.12+ with Pillow 13.0.0, fonttools 4.67.0, uharfbuzz 0.56.3 | art export and icon generation only |

The design tools read the design set from the `design/` submodule at the repository root. Fetch it once
with `git submodule update --init design` (UD-3 in the plan).

## Run on the Android emulator

Use the real [backend](../backend/README.md) for authentication, onboarding, discovery, calls, chat and financial integration testing. Host verification and durable jobs also need the backend worker. Its README describes local setup, migrations, seeding and owner review commands. Current calls and financial features retain explicit local/test admission; see the [Android production readiness plan](../../docs/planning/android-production-readiness.md) before preparing a public release.

1. Start the API and worker using the backend's local setup instructions. Point `env/dev.json` at that API using `DILKI_API_BASE_URL`. The Android emulator reaches services on its development machine through `10.0.2.2`; physical devices need the configured reachable API address.

2. Run the app:

   ```sh
   flutter run --flavor dev --dart-define-from-file=env/dev.json
   ```

   Or build and update-install an interactive development APK:

   ```sh
   flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.json
   adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
   adb shell am start -n in.dilki.mobile.dev/in.dilki.mobile.MainActivity
   ```

For a shared QA APK, use `infra/scripts/voice-local.sh build-apk` from the repository root and follow [the build and delivery rules](../../rules.md). A production release requires the existing upload-key workflow and a signed release app bundle. Development mock-server files are retired; automated tests retain isolated test doubles for repeatable verification.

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
```

### CI scope on pull requests

On pull requests, the mobile CI job does not run every test in `apps/mobile/test`. `tools/mobile-test-scope.sh` selects:

1. Tests whose feature imports are all areas listed in `tools/mobile-ci-scope.txt`. These are the areas whose real backend API exists: auth, legal, onboarding, welcome, startup, shell, home, hosts, system and wallet/offer. A test that also imports an area without a real API waits until a pull request changes that area.
2. Tests that import any feature area the pull request changes (`apps/mobile/lib/features/<area>/**`), and any test file it changes.
3. Tests that import no feature code.

Markdown-only changes do not start the mobile workflow and do not widen a mixed feature change to the full suite. A pull request that changes anything else under `apps/mobile` (core, shared, l10n, assets, pubspec, test support or fixtures), the contract Dart client, `tools/check-mobile.sh`, `tools/test-check-mobile.sh`, `tools/mobile-test-scope.sh`, `tools/mobile-ci-scope.txt` or the mobile workflow runs the full suite. Pushes to `main` and `dev` that touch mobile build/test inputs run the full suite. Analyze, the localization check and the content gate always cover the whole app. `make mobile-check` still runs everything locally.

CI first runs `tools/check-mobile.sh --checks-only`: locked dependencies, generated localization, fast language/privacy tests, analysis and the content gate. Only after those pass does it run the selected suite across four parallel shards with `--tests-only`. Each shard stops on its first failure; failed suites are never automatically rerun. The existing `mobile` required check passes only when validation and every shard succeed. Validation has an eight-minute job limit, and each test shard has a ten-minute limit; queue time and cache misses still affect elapsed time.

To reproduce one shard locally, run `MOBILE_TEST_SHARDS=4 MOBILE_TEST_SHARD_INDEX=0 tools/check-mobile.sh --tests-only` from the repository root. Indices range from 0 to 3. Run `make mobile-check` for all checks and the complete suite without sharding.

To add an area when its API ships, add a line to `tools/mobile-ci-scope.txt`. That change itself runs the full suite.

To preview what a pull request would run, run this from the repository root. It prints `ALL` or the list of test files:

```sh
MOBILE_TEST_SCOPE=scoped MOBILE_TEST_BASE=origin/dev tools/mobile-test-scope.sh
```

## Profile tabs

The user and host Profile tabs share account settings, with real identity, personal details, preferences, help, legal links, deletion and logout. The user’s first section below identity is Your wallet, with Wallet and Purchase history. Blocked users lives in Account, Activity is removed, and account values and lock icons align at the trailing edge. Identity loads with a skeleton. The host Profile tab opens these settings directly and retains host navigation. Both identity cards use a glass pencil beside the name to open editing. The editor has a pale, disabled Save check until a field changes; pending edits fill it blue with a white checkmark. Saving shows a spinner and failures keep the draft. Editing and back navigation stay locked through the brief success message before returning to the correct Profile tab. Account IDs, Copy ID and Switch to User are no longer shown. The retired host owner-profile screen, cover, greeting, intro audio and call rates have been removed.

Both roles use the same compact side drawer, reusing the profile identity card, icon tiles and existing cream/blue/coral dashboard canvas. Wallet and Purchase history appear for users; Earnings and Call History appear for hosts. Language shows the current locale at the trailing edge. Profile & Settings contains the remaining account options. The footer uses the app’s coral logout styling; compact screens and enlarged text scroll the whole drawer so every action remains reachable. The panel uses 86% of phone width with a 360-pixel cap on larger screens.

Unknown values and unsupported wallet totals display `—`; placeholder backend zeroes are not treated as measured balances. The account editor persists name, state, languages and approved owned avatar changes through `PATCH /users/me`. The server rejects DOB, gender and identity changes. Users select 1–5 languages; hosts retain the existing 1–8 host limit, and updates synchronize account and discovery languages. Saved responses refresh profile and dashboard identity immediately; stale reads cannot replace a newer save, and failures keep the draft. Onboarding and editing share the same gender-matched character carousel and personal-photo menu. The carousel preserves a personal-photo choice when previewing characters, and an empty photo shows the account initial. Removing a saved personal photo sends an explicit null; removing a newly picked photo restores a previously saved character when present. Character choices save a reviewed preset ID; personal photos use the existing signed upload, processing and moderation pipeline before assignment. Edit Profile offers Hindi, English, Kannada, Tamil, Telugu and Bengali; saved legacy languages are preserved and count toward the selection limit, including when visible languages are edited. The top check is the only save action. DOB and gender have external labels and separate locked fields, with age aligned right. Input fields are 50.4 logical pixels tall and labels are 15.4 pixels, with natural height for enlarged locked values. Logout uses the existing shared confirmation and sign-out flow.

`test/unit/profile_design_test.dart` covers absent fields, real account response mapping, compact localized layouts, hidden IDs and the edit pencil. To render fixture previews, run `DILKI_PROFILE_PREVIEW=/tmp/dilki-profiles flutter test --no-pub test/unit/profile_design_test.dart`. These previews use test identities. Drawer fixture previews are generated with `DILKI_DRAWER_PREVIEW=/tmp/dilki-drawers flutter test --no-pub test/unit/side_drawer_design_test.dart`. Review the fixture screenshots: [user profile](../../docs/engineering/images/profile-settings-user.png) and [host settings](../../docs/engineering/images/profile-settings-host.png).

## Tools

| Path | What it does |
|---|---|
| `tool/design/render_frames.mjs` | Renders the SVG frames to PNG with headless Chrome (parity references). `tool/design/README.md` |
| `tool/design/export_art.py` | Exports the frames' illustrations to `assets/art/` (1x to 4x) and writes `lib/shared/art/art_assets.g.dart` |
| `tool/design/gen_icons.py` | Writes the frames' Lucide icon geometry to `lib/shared/widgets/icons/lucide_data.g.dart` |
| `tool/design/audit_tokens.mjs` | Lists every color, text style and radius in the frames (`tokens.json`); `--check` verifies the theme |
| `tool/design/region_offsets.py` | Debug aid: how far a region of a golden is shifted from the reference |
| `tool/content_gate.dart` | Fails on visible text literals, literal fallbacks, raw colors and imports of `test/` or `tool/` in `lib/` |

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
