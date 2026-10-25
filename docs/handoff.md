# Handoff: Frndu Flutter UI, rest of Phase 1

Written 24 Oct 2026, 18:11 IST, at the end of an AI session that hit its usage limit in the middle of the
Phase 1 sprint. It says what is done, what was in flight when the session stopped, and what to do next.
Read sections 1 and 4 first.

| | |
|---|---|
| Repo | `/Users/apple/Clinet Projects/Frndu`, remote `https://github.com/RahulMirji/Frndu.git` |
| Branch | `feat/ui-phase-1-foundation-sign-in` |
| PR | [#8](https://github.com/RahulMirji/Frndu/pull/8), draft, into `dev`. Its description still describes Checkpoint A only |
| App | `apps/mobile` (Flutter 3.44.4, Dart 3.12.2). Run every command in this file from there |
| Plan | `docs/ui_implementation_phases.md`: phases, parity method, content rules, decisions UD-1 to UD-7, state checklist per screen |
| Design set | `docs/design_tasks/frndu-design/design` (512 SVG frames). A nested clone that is never committed: branch `design/client-update-21-oct`, commit `35495a45d309d5c9e267b7bad39ea7cc73e45d7f` |

Never commit `docs/design_tasks/` or `.DS_Store`. Never push to `main`. No force pushes.

## 1. Where things stand

- Phase 1 has 126 frames. **115 are built, committed and pass the golden threshold.** 11 are not started:
  `00C` (3 component sheets) and `00T` (8 TopBar specimens).
- Checks at code commit `937c629`, run on this Mac:
  - `flutter analyze`: no issues.
  - Unit tests: 131 pass (one failing test was a test bug, fixed in `de41b92`).
  - Parity: 115 frames compared, none over the limit. Worst frame 0.99 % (68 Legal Viewer, limit 1.0 %).
  - Content gate: clean (140 files). Token audit: clean. Mock API smoke: 207 of 207.
- **Nothing from the sprint has run on the emulator or a device.** The owner said they would test it. The
  emulator and the mock server are not running any more (see section 9 to start them).
- iOS has never been built (no Xcode or CocoaPods on this Mac).
- Three of the five parallel workers were cut off by the usage limit before they reported. Their code is
  committed and passes the suites, but nobody has reviewed it line by line (section 4).

## 2. What was done

| Commit | Content |
|---|---|
| `ef4d4db` | The four-phase plan, `docs/ui_implementation_phases.md` |
| `e50deaa` | **Checkpoint A** (already in PR #8): Flutter scaffold with Android flavors, theme tokens, shared components, screens 01, 01.1, 02, 03 (30 frames), parity harness, tools (frame renderer, art and icon export, token audit, content gate), the mock API |
| `9e299c1` | Groundwork for the rest: `/screen/<id>` registry (`lib/core/routing/screen_registry.dart`), `sessionProvider`, `goScreen` and `goToSession`, `ActionArea`, `IconBox`, `FrnduPill`, `Sparks`, `SoftBlob`, TopBar title and dark buttons, art for 03A/04/05/06.1/12, mock API module loader |
| `b4f672e` | Plugins (camera, image_picker, permission_handler, url_launcher, all pinned), Android and iOS permission entries, `GET /config` `links` |
| `f65e48e`, `c0333f2` | `IconHero`; the `ghostWhite` button kind |
| `b0db799` | 244 English strings and the 06.1 Hindi strings; mock harness fixes |
| `31cc39e` | **56 Account Restricted, 57 Strike Notice** (8 frames) |
| `bfec9a8` | **04 Gender, 05 Role Select, 12 Permissions Primer** (18 frames) |
| `b9ed47b` | **06 Basic Profile** (24 frames) and the signed-upload client |
| `de41b92` | **03A Account Restore, 06A Live Photo, 06.1 Under-18 Blocked** (18 frames) |
| `937c629` | **64 System States, 68 Legal Viewer** (17 frames), startup wiring for 64 |

Decisions already made. Do not reopen without a reason; the details are in `apps/mobile/test/parity/README.md`
and the plan.

- **Parity.** Chrome renders the SVG frames to PNG (`tool/design/render_frames.mjs`); Flutter goldens at 390 x 844, 3x, are compared per
  pixel. A pixel differs above 24/255; a frame passes at 1.0 % or less. Masks only for the OS status bar and
  home indicator (automatic), a drawn keyboard, API content, or a later-phase screen drawn behind a sheet, each with a comment.
- **Text** always goes through `FText` with an `AppText` style (forced strut, `paintShift`). Text at an explicit baseline uses `BaselineBox`.
  Text fields use `showCursor: false` plus `FieldCaret`.
- **Shadows** are `MaskFilter.blur(sigma)` from the SVG `stdDeviation`, never `BoxShadow`. Gradients use `SvgGradient`.
- **Art** is exported from the design generator as PNG (`tool/design/export_art.py`); icons are generated Lucide geometry.
- **State** is Riverpod 3 `Notifier` with plain immutable state classes. No codegen, no freezed. No automatic retries.
- **No data in `lib/`.** A required field missing from a response is a `ContractFailure` and the screen shows its Error state; an optional
  one hides its element; never a default value, never `??` with a literal. `dart run tool/content_gate.dart` enforces it.
- **Navigation** is by design ID: `context.goScreen('04')`, `context.pushScreen('68', params: {...})`, `goToSession(context, ref, session)`.
  An ID that is not in `screenBuilders` opens the `NotBuiltYetScreen` stub (Phase 2 to 4 targets such as 13 and 24).
- **Mock API** is one module per area in `tool/mock_api/modules/` (`<area>.mjs` plus `<area>.md` with the draft contract and which frame each scenario triggers).

## 3. Phase 1 status by screen

| Screen | Frames | State | Worst parity | Notes |
|---|---|---|---|---|
| 00C Component sheets | 3 | **not started** | | Canvases are 1240 x 1274, 1240 x 1400 and 1000 x 1480, not 390 x 844 |
| 00T TopBar specimens | 8 | **not started** | | Generator: `_gen/screens_e.py` `gen_00`; needs T1 with two actions, T2, T3, T4, Ruler |
| 01 Splash | 3 | done (Checkpoint A) | 0.40 % | Low-Power looks like Ready (no animation asset) |
| 01.1 Language Sheet | 4 | done | 0.37 % | |
| 02 Phone Input | 11 | done | 0.49 % | Blocked-Number copy is a placeholder (PRD D8) |
| 03 SMS OTP | 12 | done | 0.38 % | |
| 03A Account Restore | 8 | built, committed | 0.02 % | Last-Day masks the calendar number |
| 04 Gender | 9 | built, committed | 0.25 % | |
| 05 Role Select | 5 | built, committed | 0.12 % | |
| 06 Basic Profile | 24 | built, committed | 0.59 % | Chip rows masked from the second chip of each row |
| 06A Live Photo | 7 | built, committed | 0.16 % | The face detector is not built (section 6) |
| 06.1 Under-18 Blocked | 3 | built, committed | 0.78 % | Hindi copy is in `app_hi.arb` |
| 12 Permissions Primer | 4 | built, committed | 0.62 % | |
| 56 Account Restricted | 3 | built, committed | 0.32 % | DRAFT design |
| 57 Strike Notice | 5 | built, committed | 0.32 % | DRAFT design |
| 64 System States | 8 | built, committed | 0.41 % | DRAFT design; two frames mask the Phase 2 home behind them |
| 68 Legal Viewer | 9 | built, committed | **0.99 %** | DRAFT design; almost no headroom |

## 4. Where I stopped, and what was in flight

**What I was doing.** The owner asked for a sprint: build the rest of Phase 1 fast, keep to the core
principles (pixel parity, no hardcoded data), do not spend tokens testing, make a local commit after each
finished feature. I did the shared groundwork myself (`9e299c1` to `c0333f2`), then split the remaining
screens into five parallel workers with strict file ownership (each owned its feature folders, its tests,
its mock module and its string keys):

| Worker | Scope | Outcome |
|---|---|---|
| D | 56, 57 | Finished and reported |
| C | 04, 05, 12 | Finished and reported |
| A | 03A, 06A, 06.1 | **Cut off by "Usage limit reached" before reporting** |
| B | 06 Basic Profile, uploads client, shared inputs/pickers/crop | **Cut off before reporting** |
| E | 64, 68, config and startup wiring | **Cut off before reporting** |

**Where it stopped.** When the limit hit, I had the two finished reports in hand and was about to (1) apply the shared-file fixes they
asked for (section 5, items 1 to 3) and (2) re-launch A, B and E. The owner then asked for this handoff instead.

**What I found afterwards.** I assumed A, B and E had written little. They had written nearly everything:
screens, controllers, views, API clients, shared widgets, goldens, unit tests and mock modules. I ran the
suites, which showed:

- one failing unit test (06A "Open Settings keeps the dialog"). A test bug: it jumped `paused` to `resumed`, which Flutter's lifecycle listener rejects. Fixed with the real lifecycle sequence.
- one failing mock check (the smoke test demanded README rows for module-owned scenario keys, and the "Modules" example in the mock README used a static import that deadlocks `node server.mjs`). Fixed.
- then I committed everything in six commits (`b0db799` to `937c629`).

**What is still unknown because A, B and E never reported.**

- Their lists of deviations beyond the masks in their tests (the masks are in section 7).
- Their contract questions for the backend beyond what is written in `tool/mock_api/modules/*.md` ("Open questions" sections of `profile.md`, `uploads.md`).
- Whether they reviewed their own accessibility (semantics labels, 48 dp targets, reduced motion).
- **E never wrote `test/unit/system_legal_test.dart`.** 64 and 68 have goldens but no unit tests (startup decisions with params, region, soft update; system check retry; legal load, cache, offline-cached, accept).
- **E's comments in `test/parity/system_legal_frames_test.dart` point to a "Phase 2 home" section of `test/parity/README.md` that does not exist yet.**

**Code nobody has read line by line** (it compiles, analyzes and passes tests, nothing more): `lib/shared/data/uploads_api.dart`,
`lib/features/onboarding/live_photo/camera/*`, `lib/features/onboarding/profile/photo_picker.dart`,
`lib/shared/widgets/media/crop_view.dart`, `lib/features/legal/data/legal_cache.dart` (it must cache only real responses),
`lib/features/system/soft_update.dart`. Give them a review pass before the PR leaves draft.

## 5. Next steps, in order

**A. Small fixes the finished workers asked for (about an hour).**

1. **Text baseline rounding (shared).** h3 titles (sheet and dialog titles, 57's title) paint 1 device px (0.33 px) high in Flutter. Fix in
   `lib/core/theme/app_text.dart`: add `double get frameBaselineInLine => (baselineInLine * 10).round() / 10;`, make
   `paintShift => frameBaselineInLine - (baselineInLine + 0.5).floorToDouble()`, and use `style.frameBaselineInLine` in `BaselineBox`
   (`lib/shared/widgets/text/ftext.dart`). Then re-run **all** parity tests: pilot frames 01.1 and 02 are affected too.
2. **`test/parity/README.md`.** Add a "Phase 2 home" section (64 Soft-Update-Sheet and Offline-Banner mask the home feed behind them), the exception rows in section 7, and the rule that
   blurring multicolour content runs in linear RGB (57's thumbnail).
3. **Write `test/unit/system_legal_test.dart`** (see section 4).
4. **Update the PR #8 description**: frame checklist (115 of 126), deviations (section 7), new mock modules, stubs, how to test.

**B. The 11 missing frames.**

5. **00T TopBar specimens (8):** `TopBar-T1-No-Title`, `-T1-Title`, `-T1-One-Action`, `-T1-Two-Actions`, `-T2-Tab-Root`, `-T3-Media`, `-T4-Sheet`, `-Ruler`.
   `FrnduTopBar` (`lib/shared/widgets/navigation/top_bar.dart`) has leading, centre, trailing, title and `TopBarButton(onDark)`. Missing: the
   second right action (icon at x 294, hit edge x 330), the T2 large tab title (26/700 at x 24, baseline 86), T3 and T4 variants. The Ruler is a measurement drawing.
6. **00C component sheets (3):** `Buttons-Inputs-OTP`, `Cards-Selection-Controls`, `Sheets-Dialogs-Pickers-Camera`. Generator: `_gen/components.py`.
   `test/support/frame_harness.dart` is fixed at 390 x 844 (`frameSize`), so it needs a variant that takes a size.
   **Decision for the owner:** these are specimen sheets, not screens. Recommended: build them as test-only galleries that compose the real widgets in every state (no product code). The alternative is a debug-only gallery route.

**C. Phase 1 exit checks (plan section 7) not done yet.**

7. Navigation test that walks the design `flow.js` edges of the Phase 1 screens and finds every target wired or stubbed.
8. Layout tests at 360 x 800, 412 x 915, 430 x 932 and 1.3x text: no overflow, touch targets of at least 48 dp. `LinkRow` is 44 px high because the design draws it so;
   enlarge its tap area without moving pixels. Hindi frames must not clip.
9. Audit semantics labels on icon-only controls and reduced motion.
10. Run every new screen on the emulator against the mock, take screenshots for the PR.
11. Hindi: `app_hi.arb` has only the language names and the 06.1 copy. Other strings fall back to English until translations arrive (UD-6).

**D. Open items that need a person.**

- **iOS:** the bundle ID is still the scaffold default `app.frndu.frnduMobile` (should be `app.frndu.mobile` per `docs/env_setup.md`). Once Xcode exists, add flavors/schemes and in the Podfile
  `PERMISSION_CAMERA=1`, `PERMISSION_MICROPHONE=1`, `PERMISSION_NOTIFICATIONS=1`.
- **Log Out** (56, 06.1, 03A) only clears tokens and the session locally (`signOutToWelcome` in `lib/features/account/restore/account_actions.dart`, `signOut` in the 56 controller). `docs/architecture.md` says `POST /auth/logout` revokes the session; calling it needs an awaited request and a loading state.
- **06A face detection.** Camera shows no "Face found" hint and No-Face is never reached on a device: on-device detection (ML Kit) is out of scope (plan section 8.3). The states exist in the view (`FacePresence`) and have goldens.
- **Decisions UD-1 to UD-7** of the plan are built with their proposed defaults and still need the owner's confirmation. UD-3 (design set as a git submodule) unblocks parity in CI.
- App launcher icon (the design set has none), CI (the repo has no workflow), the PR #8 peer review.
- After Phase 1 merges: branch Phase 2 from the latest `dev` (plan section 8.1).

## 6. Things that were not built on purpose

Low-Power animation of 01 (no Lottie file in the design set), SMS autofill, FCM/APNs, LiveKit, billing, Firebase, analytics, ML Kit (plan section 8.3).
06A is built as drawn and sits behind `features.live_photo` of `GET /config` (UD-5): when the flag is off, the screen skips the step at once. Its Intro example photo comes from `live_photo.example_photo_url` of the config.

## 7. Deviations from the frames, and parity masks

Pilot (01 to 03) deviations are in the PR #8 description. New ones:

| Frame | Deviation | Why |
|---|---|---|
| 06, all frames with chips | Chips masked from the second chip of each row | The generator places chips with estimated text widths (`tw()`); the app uses real glyphs, so chips sit 1 to 4 px off |
| 03A Last-Day | Calendar number masked | The frame keeps the generator's fixed "12"; the app draws the API's day count |
| 06A Permission-Denied | Camera feed region behind the dialog masked | With the permission off the app has no feed |
| 64 Soft-Update-Sheet, Offline-Banner | Phase 2 home feed masked (header, feed, third host card corner) | Home is built in Phase 2 |
| 68 Loading | Title block and progress bar masked | The frame draws the loaded document's title while the body loads; the app only has it once the API answers |
| 12 | Description box 296 wide and row text 246 instead of 300 and 244; Notifications-Off dialog wraps after "miss" | Real glyph widths: lines then break where the frame breaks them |
| 56 | Countdown pill label about 3.6 px right | `tw()` centring |
| 57 | Consequence text box 310 wide, not 320; status pill borders 1 to 3 px off | `tw()` estimates 2 to 4 % wide |
| 57 title, 04 and 12 dialog titles, 01.1 and 02 sheet titles | h3 titles 0.33 px low | Shared rounding, fix is step A1 |
| Centered groups (pilot and new) | 1 to 4 px sideways | `tw()` centring |

## 8. Backend and contract questions

Everything the UI invented is a draft; the contracts live in `tool/mock_api/README.md` (sign-in) and `tool/mock_api/modules/*.md` (one per area, each with its own open questions).
The mock API stands in for the backend. When the real API arrives only the base URL changes, but these shapes must be confirmed:

- `GET /config`: new optional fields `links` (support, age_verification, store_android, store_ios), `soft_update` (`recommended_version`, `remind_after`), `region_available`, `live_photo.example_photo_url`, and `maintenance.retry_after` (required while maintenance is active).
- `GET /auth/session`: `restriction` object for SUSPENDED/BANNED (reason code, reference ID, `restricted_at`, `suspended_until`).
- Strikes: `level` (WARNING, STRIKE, FINAL_WARNING), `consequence.code` (NONE, SEARCH_REDUCED, VISIBILITY_REDUCED, SUSPENSION_NEXT), violation codes, optional thumbnail URL.
- Onboarding: second different gender (proposal `409 USER_GENDER_LOCKED`); where the 05 role choice lives (`role` or `intended_role`); a call that closes the `PERMISSIONS` step (`POST /users/permissions`).
- Profile: state list, language list and limits (nickname length, max languages, minimum age), nickname check, referral code rules (`modules/profile.md`).
- Uploads: signed upload with purposes AVATAR and LIVE_PHOTO, completion and polling (`modules/uploads.md`); `POST /users/live-photo`.
- Account deletion and restore (`modules/account.md`), legal documents (`modules/legal.md`).
- The plan's Appendix B lists the rest.

## 9. How to run and test

```sh
cd apps/mobile

# checks
flutter analyze
flutter test test/unit
node tool/design/render_frames.mjs && flutter test test/parity   # build/ is git-ignored: render the reference PNGs first
dart run tool/content_gate.dart
node tool/design/audit_tokens.mjs --check
node tool/mock_api/smoke.mjs

# mock API (restart it: an old instance does not know the new modules)
HOST=127.0.0.1 node tool/mock_api/server.mjs     # switcher page: http://localhost:8080/__mock

# emulator (Pixel_10_Pro_XL), frame-sized display, install, launch
~/Library/Android/sdk/emulator/emulator -avd Pixel_10_Pro_XL -no-snapshot-save -no-boot-anim -gpu host
adb shell wm size 1170x2532 && adb shell wm density 480          # reset: wm size reset / wm density reset
flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.json
adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
adb shell am start -n app.frndu.mobile.dev/app.frndu.mobile.MainActivity
```

`adb` is at `~/Library/Android/sdk/platform-tools/adb`. Magic OTP codes: `111111` wrong, `222222` expired, `333333` locked; any other six digits sign in.
Set a scenario with `curl -X PUT http://127.0.0.1:8080/__mock/state -d '{"session":"banned"}'`, reset with `curl -X POST http://127.0.0.1:8080/__mock/reset`.
Launch checks (config, session) run when the app starts, so relaunch the app after changing `config` or `session`.

How to reach each new screen (exact mapping per scenario value is in `tool/mock_api/README.md` and `modules/*.md`):

| Screen | Scenario |
|---|---|
| 04, 05, 06, 06A, 12 | Default `user_kind=new`: sign in, then follow the flow. Resume points: `session=onboarding_gender`, `session=onboarding_profile`. Walkthrough: `modules/onboarding.md` |
| 03A | `user_kind=deleting` or `session=deleting`; variants `account_deletion=host`, `last_day`, `limit_reached`, `contract_error`; `account_restore=limit_reached` |
| 06.1 | `user_kind=underage` or `session=underage` |
| 56 | `session=banned`, `suspended`, `suspended_host`, or `user_kind=banned`, `suspended` |
| 57 | `session=strike` with `strikes_pending=warning`, `strike_1`, `strike_2_thumbnail`, `final_warning` |
| 64 | `config=maintenance`, `force_update`, `soft_update`, `region_unavailable`, `server_error`, `drop` (No-Internet); airplane mode for the offline banner |
| 68 | `session=legal_update` (blocking); Terms and Privacy links on 01 and 02 (non-blocking); `legal_doc=broken`, `drop`, `slow` |

Toolchain that lives outside the repo (`/private/tmp` is wiped on reboot):

- Python 3.12 venv for `export_art.py`, `gen_icons.py`, `region_offsets.py`:
  `python3.12 -m venv /private/tmp/frndu_py && /private/tmp/frndu_py/bin/pip install uharfbuzz==0.56.3 fonttools==4.67.0 Pillow==13.0.0`. Use `PYTHONDONTWRITEBYTECODE=1`.
- `/private/tmp/frndu_tools/arb_add.mjs`: helper that appends strings to the ARB files under a lock, refuses conflicting values and runs `flutter gen-l10n`. It exists only for parallel work.
  Working alone, edit `lib/l10n/app_en.arb` and run `flutter gen-l10n`.
- Chrome is needed by the frame renderer (`CHROME_BIN` overrides the macOS path). Reference PNGs depend on the Chrome version; re-render with `--force` after an update.

## 10. Working agreement for every screen (the core principles)

1. **Pixel parity with the SVG frames.** Read the generator function of every frame (`design/_gen/*.py`) and use its exact coordinates, sizes, fonts, colors, radii, shadows and gradients.
2. **No hardcoded or placeholder data in `lib/`.** Every name, date, count, amount, list, limit, URL and photo comes from the API. Copy drawn in the frames goes in the ARB files; values inside sentences are ARB placeholders. Sample values live only under `test/` and `tool/mock_api`.
3. **Only colors in `AppColors` and text styles in `AppText`** (a size and weight pair the frames use). No Material widgets with their own look.
4. **Every frame is a reachable state with a golden test** at or under the frozen threshold. Look at `build/parity/diff/<frame>.png`, not only the number.
5. **View / controller / screen / data** like the pilot: a pure view that draws a state, a Riverpod `Notifier`, the screen that wires and navigates, API and mappers in `data/`.
6. Blocking gates (56, 57, 06.1) have no back (`PopScope`). Icon-only controls have semantics labels. Messages are live regions.
7. One commit per finished screen group. Nothing is pushed or opened as a PR without the owner's say.

## 11. Lessons from the sprint

- Five workers writing into one tree worked because every worker owned distinct paths and shared files were touched by `str_replace` only. Three still hit the usage limit. Give each worker at most about ten frames, and have it keep a running report file (for example `/private/tmp/frndu_report_<worker>.md`) so a cut-off loses nothing.
- A mock module must import `../server.mjs` lazily inside its handlers.
- Run only the tests of your own files while building; run the full suite once at the end (a few minutes).
- Image files in the screenshot reader are cached by path; copy a new screenshot to a new file name.
