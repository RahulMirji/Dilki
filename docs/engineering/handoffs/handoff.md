# Handoff: Frndu Flutter app, UI Phases 1 to 4

Written 29 Oct 2026 for Rahul, who takes the project over from here, and updated 1 Nov 2026 after the app
languages work. It covers what the UI build delivered, what is open, and how to work on it. Read sections 1
and 2 first, then review PR #13. The language work has its own detailed handoff in `docs/engineering/handoffs/handoff_languages.md`.

| | |
|---|---|
| Repo | `https://github.com/RahulMirji/Frndu.git`. Work goes into `dev`; `main` is untouched |
| App | `apps/mobile` (Flutter 3.44.4, Dart 3.12.2, pinned in `apps/mobile/.fvmrc`). Run every command below from there |
| Plan | `docs/planning/ui_implementation_phases.md`: the four phases, the parity method, the content rules and the decisions UD-1 to UD-7 |
| Design set | `design/design` (512 SVG frames, generator in `_gen/`, click-through map `_gen/flow.js`). `design/` is a Git submodule: run `git submodule update --init design`. When this handoff was written it was an untracked nested clone at `docs/design_tasks/frndu-design` |
| Architecture | `docs/architecture/architecture.md` (backend, API, WebSocket protocol §7.4) |

Never commit `docs/design_tasks/` or `.DS_Store`. No force pushes.

The app logo is `apps/mobile/assets/logo/LOGO3.png` (source art, not bundled). The design generator's `illus.logo_mark` draws it from `img/logo3.png`, and `tool/design/export_art.py logo_mark hero_permissions hero_calendar` exports it into `assets/art/`.

## 1. Where things stand

- **All 58 screens and 511 of the 512 frames of the design set are built.** 02 Country-Picker is not: sign-in
  is India only (section 5). Phases 1 to 3 are merged into `dev`.
  Phase 4 is [PR #13](https://github.com/RahulMirji/Frndu/pull/13), open. Its review (29 Oct, changes
  requested) is answered by fix commits on the PR branch, one per area.
- **There is no real backend yet.** The app talks to the local mock API (`tool/mock_api`), which answers every
  API call in `lib/`, including a WebSocket for live chat. `node tool/mock_api/coverage.mjs` lists a call with
  no route and `smoke.mjs` fails on one (109 routes, 94 calls, none missing). Every request and response shape
  is a draft written by the UI side (section 5); the backend team has to confirm them.
- Checks after the review fixes, the India-only 02, the camera-only 06 avatar and the Explore fix (section 8):
  `flutter analyze` clean, 1,270 tests pass with `PARITY_REQUIRED=1` (all 511 built frames compared, none
  skipped; the worst Phase 4 frame is still 34.1 Requested at 0.90 %), mock smoke 429 of 429, content gate and
  token audit clean.
- **Since the review fixes (30 Oct to 1 Nov)** the PR branch `feat/ui-phase-4-chat-safety-payouts-account`
  gained six commits: 08 reads a script, layouts that follow the real screen size, the Explore offer popup and
  spin & win, the host leaderboard tab, and the app languages (section 9). The language commits and this
  handoff update are **local only**; push them with `git push origin feat/ui-phase-4-chat-safety-payouts-account`.
- Checks on 1 Nov: `flutter analyze` clean, 1,349 tests pass, mock smoke 463 of 463, content gate clean.
- Android runs on the emulator against the mock. **iOS has never been built** (no Xcode on the build Mac).

## 2. Your next steps, in order

1. **Re-review and merge PR #13.** The review's must-fix items (B1 to B8) and most other findings are fixed;
   what the fixes leave for a decision is in section 5. The ownrabbit[bot] reviews every PR too; fix its
   findings in a new commit on the PR branch, then merge.
2. After the merge, clean up the Phase 4 worktrees on the build Mac if you use it:
   `git worktree list`, then `git worktree remove ../frndu-p4-<name>` for each of the seven, and delete the
   `p4/*` branches.
3. Take the open questions of section 5 to backend, product and Legal. When a contract changes, change the
   repository in `lib/features/<area>/**/data/`, its mock in `tool/mock_api/modules/<area>.mjs` and `.md`,
   and run `test/unit/mock_contract_test.dart`.
4. Then the work after the UI phases (section 6): the real backend URL, push, iOS, CI. When the backend is
   built, it must honor `Accept-Language` for the fields the mock now localizes (section 9).
5. Before release, have native speakers review the Kannada, Tamil and Telugu strings (section 9).

## 3. What each phase delivered

| Phase | PRs (merged into `dev`) | Screens |
|---|---|---|
| 1. Foundation and sign-in | #8 (25 Oct) | 01 Splash, 01.1 Language, 02 Phone, 03 OTP, 03A Account Restore, 04 Gender, 05 Role, 06 Basic Profile, 06A Live Photo, 06.1 Under-18, 12 Permissions, 56 Restricted, 57 Strike, 64 System States, 68 Legal Viewer |
| 2. Shell, discovery, host verification | #9 (26 Oct) | 00 App Shell, 00.1 Side Drawer, 13 Home, 13.1 Quick Match, 14 Filter, 15 Matching Radar, 16 Host Profile, 07 to 11 host verification |
| 3. Calls, billing, host operations | #10 (26 Oct), #11 (27 Oct), #12 (29 Oct) | 11A Host Tutorial, 17 Ringing, 18 Incoming, 19 Video, 20 Voice, 22 Low Balance, 23 Call Ended, 38 Moderation, 24 Host Dashboard, 25 Call History, 26 Host Rates, 30 Store, 31 Transactions, 48 Payment Result, plus the 00T and 00C specimen galleries |
| 4. Chat, safety, payouts, account | **#13 (open)** | 27 Chat List, 28 Chat, 39 Report, 41 Blocked Users, 59 Safety Center, 32 Host Wallet, 33 Payout Setup, 34 Withdraw, 34.1 Re-auth, 35 Withdrawal History, 51 KYC, 40 Profile & Settings, 40.1 Edit Profile, 42 Account Deletion, 60 Notifications, 63 About, 65 Help Center |

Phase 4 also deleted the `NotBuiltYet` debug stub: every design ID now has a screen, and
`test/unit/navigation_test.dart` fails if a screen loses its route or a link points at an unbuilt one.

## 4. How the code is organised (read before changing anything)

- **One folder per feature** under `lib/features/<area>/`: `data/` (repository and models), a Riverpod 3
  `Notifier` controller with sealed state classes, a pure view that only draws a state, and the screen that
  wires the controller and navigates. No codegen, no freezed.
- **Navigation by design ID.** `context.goScreen('13')`, `context.pushScreen('68', params: {...})`. Each area
  registers its IDs in `<area>_routes.dart`, merged in `lib/app/screen_registry.dart`. An unknown ID goes to
  the splash.
- **No data in `lib/`.** Every name, number, list, URL and photo comes from the API. A required JSON field
  that is missing is a `ContractFailure` and the screen shows its error state; never a default, never `??`
  with a literal. Copy lives in `lib/l10n/app_en.arb`, translated in `app_hi.arb`, `app_kn.arb`, `app_ta.arb` and
  `app_te.arb`. A new key must go into all five files (`test/unit/language_test.dart` fails otherwise).
  `dart run tool/content_gate.dart` enforces the no-literals rule.
- **Pixel parity with the SVG frames.** Each frame has a golden test: at most 1.0 % of pixels may differ by
  more than 24/255. Masks are only for the OS bars, a drawn keyboard, API content, or a screen drawn behind a
  sheet, each with a comment. Details in `test/parity/README.md`.
- **Only `AppColors` and `AppText`** (sizes and weights the frames use), text through `FText`, shadows as
  `MaskFilter.blur`, no Material widgets with their own look. `node tool/design/audit_tokens.mjs --check` enforces the tokens.
- **Mock API**: one module per area in `tool/mock_api/modules/` (`<area>.mjs` plus `<area>.md` with the draft
  contract and which frame each scenario shows). Switch scenarios at `http://localhost:8080/__mock`.
  `tool/mock_api/ws.mjs` is the WebSocket (`ws://<host>/ws`). See `tool/mock_api/README.md`. Every API call
  in `lib/` needs a route there: add the endpoint to its module in the same change, or `smoke.mjs` fails.
- **Dio** base URL already ends in `/v1`, so app paths never repeat it (`/hosts`, not `/v1/hosts`).

## 5. Open questions for backend, product and Legal

Every contract below is a draft in `tool/mock_api/modules/<area>.md`. The ones that matter most:

- **Endpoints the app calls that `architecture.md` §7.3 does not list** (proposed by the UI):
  - Step-up: `POST /auth/step-up/send` and `POST /auth/step-up/verify` (`step_up.md`). 34.1 (purpose
    `WITHDRAWAL`) and 42 (`ACCOUNT_DELETION`) share them, and the token goes in `X-Step-Up-Token`. 42 no
    longer has its own `POST /account/delete/otp`.
  - Payouts: `GET /host/wallet` (32), `GET /host/payout-method` (33; §7.3 has only `POST`),
    `GET /host/withdrawals/options` and `GET /host/withdrawals/quote` (34), `POST /host/kyc/documents` (51).
  - Chat: `DELETE /chats/{id}`, `PATCH /chats/{id}` with `{"clear": true}` (§7.3 has `PATCH` for mute only),
    and `GET /notices` (27).
  - Safety and system: `GET /safety` (59 helplines), `GET /reports/target` (39 needs the person's name),
    `GET /app-info` (63, could live in `GET /config`), `POST /help/articles/{id}/feedback` (65).
  - Discovery, matching and host verification (Phase 2). The app called these before the mock served them;
    the contracts were drafted on 30 Oct in `hosts.md`, `shell.md`, `match.md` and `verification.md`. Not in
    §7.3: `GET /home` (13), `GET /hosts/presence`, `GET /hosts/filters`, `GET /hosts/search`,
    `DELETE /hosts/recent-searches` (14), `GET /shell/summary` (00, 00.1), `GET /match/quote` (13.1).
    Different from §7.3: favorite is `PUT` and `DELETE /hosts/{id}/favorite` (§7.3 has `POST`); a match is
    `POST /match`, polled with `GET /match/{id}` and ended with `DELETE /match/{id}` (§7.3 has
    `POST /match/start`, `POST /match/cancel` and the WebSocket event `match.found`); host verification is
    `GET /verification/application`, `GET` and `PUT /verification/languages`, `GET /verification/video/challenge`,
    `POST /verification/video/upload-url` and `POST /verification/video` (§7.3 has `POST /host/verification`
    after `POST /uploads/sign`, and `POST /host/languages`).
- **Contracts the review fixes changed:** 60 saves with `PATCH /notification-preferences`, a merge of the
  fields that changed, instead of the `PUT` of §7.3 (a full object from an older build would drop categories
  it doesn't know). 41 pages through `GET /blocks` with `next_cursor` (§7.1). 39's screenshots are
  re-encoded to JPEG and use the upload purpose `REPORT_EVIDENCE` (§11.2 `report_evidence`, was
  `REPORT_SCREENSHOT`); the mock now checks magic bytes.
- **Contract choices made while merging Phase 4** (commit `a6dc595`): blocks are lifted by user id
  (`DELETE /blocks/{user_id}`), KYC status is the `status` field of `GET /host/kyc`, and chat mute is
  `{"mute": "1h" | "8h" | "1w" | "always" | "off"}`.
- **Left open by the PR #13 review fixes.** Each needs a decision before the backend builds it:
  - P-1: changing the payout method needs only the bearer token (no step-up, no Idempotency-Key), so a
    stolen session can redirect the next payout. §9.12 asks for re-auth only on withdrawal.
  - P-2: the 7-day hold after a payout-method change shows nowhere on 32 or 34, and the withdrawal errors
    don't name it.
  - P-3: the bank form has no "re-enter account number" field. The frames don't have one, and Launch has no
    penny-drop.
  - P-7: every fiat amount in the mocks is USD; the PRD says INR first (OPEN #4 and #6). Amounts also group
    by the UI language, so English shows 150,000, not the `en_IN` 1,50,000.
  - The masked payout method has two shapes (`{type, last4}` and `{method_type, masked_account}`), and
    `kyc_status` has two vocabularies (`VERIFIED/PENDING/ACTION_NEEDED` on `GET /host/wallet`, `IN_REVIEW`
    on `POST /host/payout-method`).
  - 16's Block opens 39, and every report blocks, so blocking from 16 always files a report. The PRD lists
    Block and Report as separate actions.
  - Chat: `BLOCKED` doesn't say who blocked whom (28 always says "You blocked this person" and offers
    Unblock), and mute answers `muted: bool`, so 28 can't show when a 1h, 8h or 1w mute ends
    (`muted_until` would).
  - `POST /host/kyc/documents {upload_id}` doesn't say which document the photo is.
  - 60's quiet hours are sent without a time zone.
  - The router has no allow-list of host-only screen IDs (24 to 26, 32 to 35, 51); the API's role guard is
    the only check.
- **Legal:** the 59 helpline numbers (112, 1930) are mock data; confirm them before launch. 59 now keeps the
  last good answer and skips rows it can't read, but with no answer ever the Emergency dialog still has no
  number. Decide whether a vetted 112 may be built in.
- **Product (decided 30 Oct):** 06's avatar is a live camera photo only. Tapping it opens the app's own
  camera (`AvatarCameraScreen`, 06A's camera step): the sensor is the only source, so an old photo can't be
  chosen. There is no gallery, no system camera app, no Remove, no crop screen and no review or confirm
  button; the shutter closes the camera with the photo. The shot is cut to its centered square and kept in
  memory (`AvatarTaken`), never uploaded, so it is lost when 06 is left or the app closes. When the backend
  takes avatar uploads, call `uploadAvatar` instead of `takeAvatar` in `basic_profile_screen.dart` (both are
  in the controller; the Uploading and Rejected frames exist). 40.1 Edit Profile still offers the gallery.
  06A asks for a selfie right after, with the same camera screen.
- **Product (decided 30 Oct):** sign-in is India only. 02 shows +91 with no chevron and no country list, and
  `GET /config` no longer has a `phone` object. The mock still accepts any E.164 number; decide whether the API
  refuses numbers that aren't +91.
- **Product:** 33 shows PayPal and Local wallet as drawn, but the API takes only UPI and bank (they show
  "not available yet"); three 51 rejection reasons have no frame and their copy needs sign-off. The review
  fixes added copy without a frame too: 28 "Chat not available" (`chatConvMissing*`), the 27 toast
  `chatListNoConversation`, 28 Unmute (`chatConvUnmuted`), and the 51 toasts `kycDocumentRetake` and
  `kycDocumentUnavailable`.
- Earlier phases: `GET /config` optional fields, the `restriction` object of `GET /auth/session`, strike
  levels, onboarding role field, uploads purposes, call summary and rating, store and orders. Each is in its module's `.md`.

## 6. Not built yet, on purpose

- **The real backend and its URL.** When it exists only `env/<flavor>.json` (`FRNDU_API_BASE_URL`) changes.
- **Push (FCM/APNs), LiveKit media, store billing, Firebase, analytics, ML Kit face detection.** The screens
  have the states and interfaces (`CallMedia`, payment result, `FacePresence`); the SDKs are not wired.
- **iOS**: bundle ID is still the scaffold default `app.frndu.frnduMobile` (should be `app.frndu.mobile`);
  flavors and Podfile permission flags are needed once Xcode is available.
- **CI**: the repo has no workflow. The checks of section 7 are run by hand.
- **Chat socket**: it stays open while the app is in the background (`architecture.md` §5.3 says to close it
  about 30 s after), and the app never sends `chat.typing`. 28's queue of messages sent offline lives in
  memory, so leaving 28 before the network is back loses them.
- Log Out signs the device out first, then sends `POST /auth/logout` with the old access token without
  waiting for it (`signOutProvider`); a failed revoke leaves a session the server expires on its own.

## 7. How to run and test

```sh
cd apps/mobile

# checks (all must pass before a commit)
flutter analyze
flutter test                         # unit, widget and parity; mock_contract_test needs node (or FRNDU_NODE)
PARITY_REQUIRED=1 flutter test       # the same, but a frame without its reference PNG fails instead of skipping
dart run tool/content_gate.dart
node tool/design/audit_tokens.mjs --check
node tool/mock_api/smoke.mjs         # includes coverage.mjs: every API call in lib/ has a mock route
node tool/mock_api/coverage.mjs      # the same check alone; lists the calls without a route
dart format --line-length 120 lib test

# parity references are rendered from the SVGs into build/ (git-ignored); render them first on a new machine
node tool/design/render_frames.mjs

# mock API (restart it after pulling: an old instance does not know new modules)
HOST=127.0.0.1 node tool/mock_api/server.mjs     # scenario switcher: http://localhost:8080/__mock

# emulator
flutter build apk --debug --flavor dev --dart-define-from-file=env/dev.json
adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
adb shell am start -n app.frndu.mobile.dev/app.frndu.mobile.MainActivity
```

Sign-in OTP codes on the mock: `111111` wrong, `222222` expired, `333333` locked; any other six digits sign in.
The step-up code (34.1, 42) is `482915`; the `step_up` scenario switches to wrong, expired, locked or a failed send.
On a clean checkout `flutter test` skips all 512 parity tests (`~512` in the counter) and still ends
"All tests passed!"; render the references and use `PARITY_REQUIRED=1` before a merge.
Set a scenario: `curl -X PUT http://127.0.0.1:8080/__mock/state -d '{"payout_kyc":"rejected_document"}'`;
reset: `curl -X POST http://127.0.0.1:8080/__mock/reset`. Each module's `.md` says which scenario shows which frame.
To skip onboarding set `{"user_kind":"returning_user"}` (or `returning_host` with `"session":"host"`) before signing in.
To see another language, switch it in Settings (40, Language) or from the splash pill; the mock answers in the
same language through `Accept-Language`.
Explore's hosts are `HST-1` to `HST-12` (photos from `test/fixtures/home`); Quick Match and the host's Call button
ring 17 and reach the call screens, but the calls mock always names the other person "Priya".

## 8. Lessons from the build

- Parallel agents worked when each owned its own folders, tests, mock module and string keys, in its own
  git worktree. What breaks is the seams: two branches drafted different contracts for one endpoint
  (blocks, KYC, mute), and the mock served whichever route loaded first. `mock_contract_test.dart` now
  catches that; run it whenever a contract changes.
- A passing pixel test is not enough. Review for flow layout (no absolute text positions), shared widgets,
  loading and error states with a way out, and mocks extended rather than replaced.
- `dart format` on the whole tree rewrites `lib/features/verification/video/video_view.dart`; format only the
  files you touched.
- A mock module imports `../server.mjs` lazily inside its handlers; a static import deadlocks the server.
- An earlier version of this handoff said the mock served every endpoint. It did not: Phase 2 had no mock
  modules, so Explore (13) never loaded, and Home drew only its skeleton on a failed load, so a failure looked
  like endless loading. Now `coverage.mjs` checks the claim on every smoke run, and a failed 13 shows the
  error banner, spins while it retries, and reloads on pull-down. The audit also found `hosts_repository.dart`
  calling `/v1/hosts` on a base URL that already ends in `/v1`. Run the emulator against the mock before
  calling a phase done; the golden tests never touch the network.

## 9. App languages (31 Oct to 1 Nov)

The user can switch the app between Hindi, English, Kannada, Tamil and Telugu. The details, file by file, are
in `docs/engineering/handoffs/handoff_languages.md`. In short:

- **One source of truth.** `LocaleController` (`localeControllerProvider` in `lib/core/app_providers.dart`)
  drives `MaterialApp.router(locale:)`, the `Accept-Language` header, the legal and help language, and the
  default verification script. The choice is saved under `frndu.locale` and read in `main()`. The 01.1 sheet
  (from 01, 40 and 00.1) lists `kLanguageOrder = [hi, en, kn, ta, te]`.
- **Strings.** All 1,458 keys are translated in every language; Hindi went from 95 keys to the full set. The
  translations were written by AI and then reviewed by AI per language; a human review is still needed.
- **Fonts.** Noto Sans Kannada, Tamil and Telugu (400 to 700) are bundled; `AppFonts.fontFamilyFor(text)`
  picks the font by script.
- **Server text.** The mock localizes what the app shows verbatim: host languages and states, banners, help,
  legal, notices, safety helplines, the host tutorial and some error messages
  (`appLanguage(req)` and `localized(req, {...})` in `tool/mock_api/server.mjs`). The home feed, host
  dashboard, host profile and chat notices reload when the language changes.
- **Design frames.** Only 11 B-Rejected-Hindi exists as a non-English frame, so its Hindi title keeps the
  frame's wording. No Kannada, Tamil or Telugu frames exist.
