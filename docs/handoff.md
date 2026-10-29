# Handoff: Frndu Flutter app, UI Phases 1 to 4

Written 29 Oct 2026 for Rahul, who takes the project over from here. It covers what the UI build delivered,
what is open, and how to work on it. Read sections 1 and 2 first, then review PR #13.

| | |
|---|---|
| Repo | `https://github.com/RahulMirji/Frndu.git`. Work goes into `dev`; `main` is untouched |
| App | `apps/mobile` (Flutter 3.44.4, Dart 3.12.2, pinned in `apps/mobile/.fvmrc`). Run every command below from there |
| Plan | `docs/ui_implementation_phases.md`: the four phases, the parity method, the content rules and the decisions UD-1 to UD-7 |
| Design set | `docs/design_tasks/frndu-design/design` (512 SVG frames, generator in `_gen/`, click-through map `_gen/flow.js`). A nested clone, never committed |
| Architecture | `docs/architecture.md` (backend, API, WebSocket protocol §7.4) |

Never commit `docs/design_tasks/` or `.DS_Store`. No force pushes.

## 1. Where things stand

- **All 58 screens and 512 frames of the design set are built.** Phases 1 to 3 are merged into `dev`.
  Phase 4 is [PR #13](https://github.com/RahulMirji/Frndu/pull/13), open, waiting for your review.
- **There is no real backend yet.** The app talks to the local mock API (`tool/mock_api`), which serves sample
  data for every endpoint the screens call, including a WebSocket for live chat. Every request and response
  shape is a draft written by the UI side (section 5); the backend team has to confirm them.
- Checks on the PR #13 head (`5687ffd`): `flutter analyze` clean, 1,191 tests pass (every frame's pixel check
  included), mock smoke 386 of 386, content gate and token audit clean.
- Android runs on the emulator against the mock. **iOS has never been built** (no Xcode on the build Mac).

## 2. Your next steps, in order

1. **Review and merge PR #13.** Its description lists the five areas to read closely and the open questions.
   The ownrabbit[bot] reviews every PR too; fix its findings in a new commit on the PR branch, then merge.
2. After the merge, clean up the Phase 4 worktrees on the build Mac if you use it:
   `git worktree list`, then `git worktree remove ../frndu-p4-<name>` for each of the seven, and delete the
   `p4/*` branches.
3. Take the open questions of section 5 to backend, product and Legal. When a contract changes, change the
   repository in `lib/features/<area>/**/data/`, its mock in `tool/mock_api/modules/<area>.mjs` and `.md`,
   and run `test/unit/mock_contract_test.dart`.
4. Then the work after the UI phases (section 6): the real backend URL, push, iOS, Hindi, CI.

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
  with a literal. Copy lives in `lib/l10n/app_en.arb` (Hindi in `app_hi.arb`). `dart run tool/content_gate.dart` enforces this.
- **Pixel parity with the SVG frames.** Each frame has a golden test: at most 1.0 % of pixels may differ by
  more than 24/255. Masks are only for the OS bars, a drawn keyboard, API content, or a screen drawn behind a
  sheet, each with a comment. Details in `test/parity/README.md`.
- **Only `AppColors` and `AppText`** (sizes and weights the frames use), text through `FText`, shadows as
  `MaskFilter.blur`, no Material widgets with their own look. `node tool/design/audit_tokens.mjs --check` enforces the tokens.
- **Mock API**: one module per area in `tool/mock_api/modules/` (`<area>.mjs` plus `<area>.md` with the draft
  contract and which frame each scenario shows). Switch scenarios at `http://localhost:8080/__mock`.
  `tool/mock_api/ws.mjs` is the WebSocket (`ws://<host>/ws`). See `tool/mock_api/README.md`.
- **Dio** base URL already ends in `/v1`, so app paths never repeat it.

## 5. Open questions for backend, product and Legal

Every contract below is a draft in `tool/mock_api/modules/<area>.md`. The ones that matter most:

- **Endpoints `architecture.md` does not name** (proposed by the UI): `GET /safety` (59 helplines),
  `GET /reports/target` (39 needs the person's name), `GET /app-info` (63, could live in `GET /config`),
  `POST /host/kyc`, `POST /host/kyc/documents`, `POST /account/delete/otp`, and where
  `/host/withdrawals/options` and `/quote` belong.
- **Contract choices made while merging Phase 4** (commit `a6dc595`): blocks are lifted by user id
  (`DELETE /blocks/{user_id}`), KYC status is the `status` field of `GET /host/kyc`, and chat mute is
  `{"mute": "1h" | "8h" | "1w" | "always" | "off"}`.
- **Legal:** the 59 helpline numbers (112, 1930) are mock data; confirm them before launch.
- **Product:** 33 shows PayPal and Local wallet as drawn, but the API takes only UPI and bank (they show
  "not available yet"); three 51 rejection reasons have no frame and their copy needs sign-off.
- Earlier phases: `GET /config` optional fields, the `restriction` object of `GET /auth/session`, strike
  levels, onboarding role field, uploads purposes, call summary and rating, store and orders. Each is in its module's `.md`.

## 6. Not built yet, on purpose

- **The real backend and its URL.** When it exists only `env/<flavor>.json` (`FRNDU_API_BASE_URL`) changes.
- **Push (FCM/APNs), LiveKit media, store billing, Firebase, analytics, ML Kit face detection.** The screens
  have the states and interfaces (`CallMedia`, payment result, `FacePresence`); the SDKs are not wired.
- **iOS**: bundle ID is still the scaffold default `app.frndu.frnduMobile` (should be `app.frndu.mobile`);
  flavors and Podfile permission flags are needed once Xcode is available.
- **Hindi**: most strings fall back to English; Phase 4 added none because its designs are English only.
- **CI**: the repo has no workflow. The checks of section 7 are run by hand.
- Log Out only clears local tokens; `POST /auth/logout` is not called yet.

## 7. How to run and test

```sh
cd apps/mobile

# checks (all must pass before a commit)
flutter analyze
flutter test                         # unit, widget and parity; mock_contract_test needs node (or FRNDU_NODE)
dart run tool/content_gate.dart
node tool/design/audit_tokens.mjs --check
node tool/mock_api/smoke.mjs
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
Set a scenario: `curl -X PUT http://127.0.0.1:8080/__mock/state -d '{"payout_kyc":"rejected_document"}'`;
reset: `curl -X POST http://127.0.0.1:8080/__mock/reset`. Each module's `.md` says which scenario shows which frame.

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
