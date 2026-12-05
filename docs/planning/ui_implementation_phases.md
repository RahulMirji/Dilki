# Dilki: Flutter UI implementation plan (four phases)

| Field | Value |
|---|---|
| Status | Draft v0.1, 2026-10-21. **Proposed.** Nothing in this file is approved or built. Decisions that need the owner are in §9 |
| Purpose | Split the Flutter UI into four phases. Each phase is built on its own branch and merged into `dev` by its own pull request |
| Scope | All 58 screens and 515 frames of the design set (512 at the pinned commit, plus 3 new 08 frames on 30 Oct). UI only: no backend, no admin panel, no native media integrations (§8.3) |
| Source of truth | 1. The SVG frames, pinned to one commit (§3.3). 2. `design.md` for anything the frames do not show. 3. `PRD.md` for behavior. Where the frames and `design.md` disagree, the frames win (§3.2) |
| Naming | "UI Phase 1" to "UI Phase 4" are build phases for the app. They are not the release phases Launch, Retain and Grow (ADR-0001). All four build Launch-scope screens |
| Related | `PRD.md` §5, §7, §15; `design.md`; `architecture.md` §4, §5, §7; `env_setup.md` §4.4; `launch_phase.md` §2.6; `design_tasks/00-shared-rules-and-navigation-map.md`; `infra_cost_plan.md` §11 |

Contents: 1 The four phases at a glance. 2 Rules from the brief. 3 The design set. 4 How pixel parity is measured. 5 How the app gets its content. 6 Phase details. 7 Definition of done. 8 Procedure. 9 Decisions needed. Appendix A: state checklist. Appendix B: questions for the backend.

## 1. The four phases at a glance

| UI phase | Branch (PR into `dev`) | Screens | Frames | DRAFT frames | Pairs with the backend window | On the emulator at the end |
|---|---|---|---|---|---|---|
| **1. Foundation and sign-in** | `feat/ui-phase-1-foundation-sign-in` | 15 | 126 | 25 | Auth and local setup (Oct 12 / 19) | Open the app, switch language, enter a phone number, verify the code, set gender, role and profile, take the live photo, grant permissions. Every account gate shows (restore, under 18, restricted, strike, maintenance, update, legal). Home is a stub |
| **2. Shell, discovery and host verification** | `feat/ui-phase-2-shell-discovery-host-verification` | 13 | 129 | 0 | Verification, profile, feed, presence (Oct 26 / Nov 2) | Land in the shell (the Explore tab is live; the other tabs open stubs), open the side drawer, scroll the feed, filter and search, start Quick Match, open a host profile. A new host records the verification video and sees pending, approved and rejected |
| **3. Calls, billing and host operations** | `feat/ui-phase-3-calls-billing-host-ops` | 13 | 128 | 32 | Quick Match, calls, billing, recharge (Nov 9 / 16) | Ring a host, take a voice or video call, hit low balance, recharge, see the payment result and the call summary. As a host: go online, receive a call, read history, edit profile and rates |
| **4. Chat, safety, payouts and account** | `feat/ui-phase-4-chat-safety-payouts-account` | 17 | 132 | 132 | Chat, moderation, host wallet, settings (Nov 30) | Chat and handle requests, report and block, read the Safety Center, set up a payout through KYC, edit the profile, set notifications, delete the account, read help and legal. No stubs left |
| **Total** | | **58** | **515** | **189** | | |

Frames in UI Phase 1 include the 3 component sheets and the 8 TopBar specimen frames of screen 00. Screen 00 itself counts in UI Phase 2. The backend windows are the proposed dates in `launch_phase.md` §2.6. Team size is still unknown (`tasks.md` T-02), so this file sets no delivery dates for the UI.

**Why this cut**
- It follows the order the backend is planned to land, so each phase can be pointed at real APIs as they arrive.
- Each phase ends in an app that runs on the emulator. A link to a screen from a later phase opens one clearly marked stub (§6.0).
- UI Phase 4 is the one where every screen is still DRAFT in the design. Building it last gives the designers time to finish those frames first (UD-4).
- UI Phase 1 is the heaviest in effort because it also carries the design system and the app core. UI Phase 4 has the most screens, but most are lists and forms. Chat (28) is the exception.
- 56 and 57 sit in UI Phase 1 because the session guard sends people there at launch, next to 03A, 06.1, 64 and 68.
- To move work between phases: 63 and 65 are simple and can join UI Phase 2, next to the drawer that links to them. 24, 25 and 26 (40 frames) can join UI Phase 2 if the host's home should sit next to host verification, at the cost of a lighter UI Phase 3.

## 2. Rules from the brief and how each is enforced

The brief of 2026-10-21 set five rules. This is what each means in code and how it is checked.

| # | From the brief | Rule in code | Check |
|---|---|---|---|
| 1 | Nothing hardcoded: not a name, not an age, not a placeholder when something is missing. All data comes from the backend APIs | No sample data and no fallback values in `lib/` or the app's assets. Optional fields are nullable and the element is left out when absent. A required field that is absent puts the screen in its Error state. Content classes are in §5.1 | Content gate in CI (§5.4). Test fixtures live only under `test/` and in the dev mock (UD-1) |
| 2 | Pixel-to-pixel clone of the SVG design | Every value comes from the frames, not from memory or from `design.md` (§3, §4) | Audit script, plus a golden image per frame (§4) |
| 3 | Flutter, works on iPhone and Android, seen on the Android emulator | One codebase in `apps/mobile` with no per-platform UI forks | Emulator walkthrough per phase (§8.2). iOS build check once Xcode is installed (it is not complete on this Mac today) |
| 4 | No assumed colors. Four phases, one new branch and one PR into `dev` each | Colors come from the 27-color audit (§3.1). Branches and PRs are in §8.1 | The audit fails CI on a color the frames do not contain |
| 5 | All states of each screen designed properly | Each frame is one reachable state of its screen (Appendix A) | One golden test per frame, a navigation test, and a frame checklist in every PR |

How this plan reads two of the rules:
- "Placeholder" means placeholder data: a made-up name, age, rate or count. Button and heading text, helper text, and the hint text drawn inside inputs are UI copy and ship in localization files (§5.1). Flag it if hint text must come from the API as well.
- Numbers inside copy ("Resend in 0:42", "3 to 20 letters") come from timers and server configuration, not from literals.

## 3. The design set

### 3.1 What is in it

Measured on the pinned commit (§3.3) by reading all 512 SVG files.

- **Frames.** 512 SVG files in 59 folders: 58 screens plus the shared component sheets. 509 frames are 390 × 844. The 3 component sheets are larger. The frames total about 9 MB.
- **How it is written.** The frames are generated by Python (`design/design/_gen`), so every value is explicit in the SVG: coordinates, hex colors, font size and weight, `rx`, filters and gradients. Nothing has to be guessed or measured by eye.
- **Colors.** 27 distinct hex values in total, and nothing else (no `rgb()`, no named colors except `none`). 19 are `design.md` tokens. One is the pressed Blue `#5270E1` (`design.md` says "darken 8 to 12%"). Seven are illustration or content colors: the India flag `#FF9933`, `#138808`, `#000080`; skin `#F8C4A2`, `#EDAA86`; hair `#3A2A2B`; the phone-illustration screen `#7F98FB`. Transparency is used instead of new hues.
- **Type.** 38 size and weight pairs. `design.md` names 12 styles. The frames also use 8 to 11 px (badges, tiny labels) and 19, 20, 24, 30 and 34 px (balances, timers, large numerals). Letter spacing runs from -0.8 to 1.5.
- **Corners.** 28 distinct `rx` values on rectangles. `design.md` has six steps and two documented exceptions. Many values are half the element height (28 on a 56 px button, 34 on the 68 px tab bar).
- **Effects.** Every frame defines the same 8 shadow, glow and blur filters and the same 6 gradients (`g-glass`, `g-edge`, `g-blue`, `g-coral`, `g-fade`, `g-halo`). A few frames add video scrims, a waveform gradient and face-hidden blur. There are no masks, no backdrop blur and no embedded bitmaps, so everything maps to Flutter paint operations.
- **Photos.** 6 placeholder JPEGs, loaded by URL, appear in 25 screens (219 frames). They stand for host, caller and user photos. The app never bundles them. Photos come from the API.
- **Hindi.** Plus Jakarta Sans has no Devanagari, so the frames fall back to Noto Sans Devanagari or Kohinoor Devanagari. Devanagari appears only in frames of 00, 00.1, 01.1, 06.1, 11, 28 and 68.
- **Status.** The design README still marks 24 screens DRAFT: 27, 28, 30, 31, 32, 33, 34, 34.1, 35, 39, 40, 40.1, 41, 42, 48, 51, 56, 57, 59, 60, 63, 64, 65 and 68. They hold 189 frames. They were built from the PRD before the briefs were compared, and the comparison has not been done. "Final" in this file means "not marked DRAFT".
- **Navigation.** `design/design/_gen/flow.js` is the click map the prototype uses (frame to frame, by hotspot). `design_tasks/00-shared-rules-and-navigation-map.md` §8 is the written version. Routes and transitions are built from them and cross-checked by a test.

### 3.2 Where the frames and `design.md` disagree

The 11 Oct theme redesign and the 21 Oct client update changed the look, and `design.md` still describes the earlier one. The brief says to clone the frames, so the frames win. Each case is listed in the PR that builds it.

| Part | `design.md` and the shared rules | The frames |
|---|---|---|
| Primary button | Height 56, radius 16, flat Blue | Height 56, radius 28 (full pill), `g-blue` gradient (82% to 100%), `gl-blue` glow (down 10, sigma 12, 32%), a 10% white highlight on the top half |
| Input | Radius 16, White, 1 px `#E2E7EF` border | Radius 28 (pill), `g-glass` fill (White 82% to 56%), 1.2 px `g-edge` gradient stroke, `sh-card` shadow (down 10, sigma 14, Blue 8%) |
| Bottom navigation | A quiet bar (`design.md`), with no pill behind the active tab (shared rules §5.3) | Floating frosted pill 358 × 68 at x 16, y 750, radius 34. The active tab is a 72 × 56 chip, radius 22, `#EAF0FF` |
| Background | Subtle organic Blue and Coral shapes | Blurred clouds (sigma 28). Blue 50% and 30%, Coral 35% and 17% (raised on 21 Oct from 30% / 20%) |
| Type scale | 12 named styles | 38 size and weight pairs (§3.1) |

### 3.3 Pin and access

- **Pin.** Repository `imtiyazakiwat/frndu-design`, branch `design/client-update-21-oct`, commit `35495a45d309d5c9e267b7bad39ea7cc73e45d7f` (the 21 Oct client update). The repository's own `main` (`4285798`) is older and lacks the update.
- **Where it is.** `design/` at the repository root is a Git submodule pinned to this commit (the UD-3 default, applied in ADR-0003). `git submodule update --init design` fetches it, so CI and every developer see the same frames. The frames are in `design/design/`. Before that change the set was an untracked nested clone at `docs/design_tasks/frndu-design/`.
- **Changes after the pin.** A design change arrives as a "design sync" note in the PR of the phase that owns the screen. It does not move the target while that phase is open.

## 4. How pixel parity is measured

1. **Audit.** A script reads every SVG and writes a token file (colors, text styles, radii). The theme in code is checked against it; CI fails on a color or text style the audit does not contain. Shadows and gradients are the 8 filters and 6 gradients every frame defines, copied once into the theme.
2. **Build.** Screens use real layout widgets with token spacing, not absolute positioning for primary UI (`design.md` §9). Positions at 390 × 844 are checked by the pixel diff of step 3; where a region differs, `tool/design/region_offsets.py` measures its offset against the reference. (Changed at Checkpoint A: this replaces the per-frame measure sheet first planned here, which the pixel diff makes redundant.)
3. **Render and compare.** Each SVG frame is rendered to a PNG at 1170 × 2532 (3x) with the bundled fonts and local copies of the placeholder photos. The same state is rendered by a Flutter golden test at the same size, with test-only fixtures standing in for API data. The diff image and score per frame are CI artifacts.
4. **Calibrate once.** The pass threshold is set on the pilot screens 01, 02 and 03 (the approved login direction, which sets the visual language) and then frozen for all four phases. Exceptions are listed per frame in the PR. Frozen at Checkpoint A from the 30 pilot frames: a pixel differs when its largest channel is more than 24 / 255 off, and a frame passes when at most 1.0 % of its compared pixels differ (pilot worst 0.49 %, mean 0.25 %). Masks, exceptions and the rendering rules behind these numbers: `apps/mobile/test/parity/README.md`.
5. **Responsive.** 360 × 800, 412 × 915, 430 × 932 and 1.3x text are checked by layout tests (no overflow, targets of at least 48 dp), not by pixel diff.

| Matches exactly | Can differ, and how it is handled |
|---|---|
| Colors, font size, weight, letter spacing, radii, spacing, icon paths, gradient stops | **Text line breaks.** The generator wraps with an approximate width table (`tw()` in `_gen/lib.py`); Flutter shapes real glyphs. English copy must break on the same words at 390 px. A different break is fixed with the width of the text box, or logged as an exception |
| Shadow offset and blur: the `stdDeviation` of `feDropShadow` and `feGaussianBlur` is used directly as the Gaussian sigma (`MaskFilter.blur`, `ImageFilter.blur`); `BoxShadow` is not used, its `blurRadius` is not the same sigma | **Anti-aliasing and hinting.** Covered by the threshold |
| Gradient direction and stops | **Filter regions.** The SVG filters clip a shadow at their region; Flutter does not |
| | **Status bar and home indicator.** The frames draw an iPhone-style 47 px top band and a 34 px bottom band. On Android the OS draws its own bars and the insets differ. These bands are masked out of the diff, and screens read `MediaQuery` insets (the frame's 47 and 34 are used only by the golden harness) |
| | **Photos.** The frames show placeholder JPEGs. Goldens use the same files as test assets. The app shows API photos |

Interactive and animated frames (Pressed, Focused, Keyboard-Open, Opening, Closing, Reduced-Motion) are produced from widget state or a fixed animation value in the golden. Motion durations follow `design.md` §11.

## 5. How the app gets its content

### 5.1 Content classes

| Class | Examples | Where it lives |
|---|---|---|
| Design copy | Button labels, headings, helper and error text, hint text drawn in inputs, empty-state sentences | `app_en.arb` and `app_hi.arb`, with placeholders for values |
| Closed enums | Gender, call mode, account status, report reasons, rejection reason codes | The code comes from the API and the label from the ARB |
| Reference data in packages | Dial codes, flags | `phone_numbers_parser`, `country_flags` (`architecture.md` §5.1) |
| Product data and configuration | Names, ages, states, language lists, photos, ratings, rates, balances, bundles and prices, limits and timers, FAQ and legal text, helplines, company details, banners | The API only |
| Design assets | Logo, illustrations, icons, fonts, brand shapes | `assets/`. These are artwork, not data |

### 5.2 When something is missing

| Case | Behavior |
|---|---|
| An optional value is absent (bio, languages, a rating before the first review) | The element is left out, and the layout collapses the way the frame shows where one exists (16 `No-Reviews`, `Missing-Photos`) |
| A required value is absent | A contract error: the screen shows its Error state and the error is logged. There is no default value |
| A photo is absent or fails to load | The one designed avatar fallback: the first letter of the real nickname on Blue Tint. If the nickname is absent too, the letter is left out. No invented character |
| A list is empty | The screen's designed Empty state |
| A value is zero | The real zero is shown (frame `Balance-Zero`). Absent is not zero |
| A price or currency is absent | The price is hidden and the purchase action is disabled |
| Loading | The frame's skeleton or spinner. Never fake rows |
| Offline | Data previously received from the API, kept in the local cache, where the frame shows `Offline-Cached`. Otherwise the Offline state. The cache is never pre-filled |

### 5.3 Data flow

Each screen has a repository interface in `data/`, one Riverpod `Notifier` or `AsyncNotifier`, and one immutable state class (plain Dart, no code generation) whose values map to the frame names (`architecture.md` §5). The mapper from API model to screen state is the only place that handles a missing field. Until `packages/contracts` publishes the OpenAPI spec and the generated Dart client, the API models are written by hand from `PRD.md` §14 and §15. Contract changes then stay inside `data/`.

### 5.4 Content gate

A script (`apps/mobile/tool/content_gate.dart`, run in CI) fails the build when `lib/` contains: a string literal with words passed as visible text (`Text`, `FText`, `TextSpan`, labels, hints, semantics labels, tooltips, titles); a `??` fallback or a parameter default that is such a literal; an import from `test/` or `tool/` (fixtures, mock API); a raw color outside the theme. It also fails when the app bundles an asset other than the fonts and the frame art registered in `art_assets.g.dart` (flags come from the `country_flags` package). Allowed exceptions sit in one reviewed file, `tool/content_gate_allowlist.txt`.

### 5.5 Seeing populated screens before the API exists

See UD-1. In short: the app stays data-free, and a separate mock server (or the seeded local backend, `env_setup.md` §4.3) supplies responses.

## 6. Phase details

### 6.0 How the phases connect

- All 58 screens are declared once in UI Phase 1 as routes (sheets and dialogs as modal routes). A tap that targets a screen from a later phase opens one stub, `NotBuiltYet(screenId)`. It exists only in debug and profile builds, shows the screen ID and the phase that builds it, and holds no product content. UI Phase 4 deletes it.
- Entries that the frames already hide at Launch stay hidden: the bell, the Favorites row, Schedule, gifts, Request Video, promo code, UPI and card options, attachments, My Reports, Refer and Earn (`design_tasks/00-shared-rules-and-navigation-map.md` §8.6).
- Components are built by first use and then reused. Nothing is copied.

### 6.1 UI Phase 1: Foundation and sign-in

Branch `feat/ui-phase-1-foundation-sign-in`.

**Goal.** A new or returning person opens the app, signs in with a phone number, passes every account gate, sets up a profile and reaches a stubbed home. The design system and the app core that every later phase reuses land here.

| Screen | Frames | Design | Note |
|---|---|---|---|
| 00C Component sheets | 3 | Final | Three specimen sheets: buttons, inputs and OTP; cards and selection controls; sheets, dialogs, pickers and camera |
| 00T App Shell, TopBar specimens | 8 | Final | Top bar T1 to T4 and the ruler; built with the TopBar component |
| 01 Splash & Welcome | 3 | Final | Static cloud background; the Lottie file named in the PRD is not in the design set |
| 01.1 Language Sheet | 4 | Final | One sheet, opened from 01, 40 and 00.1 |
| 02 Phone Input | 11 | Final | Blocked-Number copy is a placeholder (PRD D8, `tasks.md` T-11) |
| 03 SMS OTP | 12 | Final | Resend and lockout timers come from the server response |
| 03A Account Restore | 8 | Final | Includes Host-Account and Last-Day variants |
| 04 Gender | 9 | Final | Gender is permanent; the confirm dialogs ignore scrim taps |
| 05 Role Select | 5 | Final | Female users only |
| 06 Basic Profile | 24 | Final | 21 Oct update: age pill and a required State field; hosts fill it too (Host-* frames). 30 Oct: the avatar is a live camera photo only, so Photo-Sheet and Crop are not reached from 06 |
| 06A Live Photo | 7 | Final | New, not in the PRD; keep or cut is open (`infra_cost_plan.md` §11) |
| 06.1 Under-18 Blocked | 3 | Final | No back button, not dismissible |
| 12 Permissions Primer | 4 | Final | Camera, microphone and notification off-dialogs are reused later |
| 56 Account Restricted | 3 | DRAFT | Reason, reference ID and date come from the account status; the appeal form is Grow |
| 57 Strike Notice | 5 | DRAFT | Must be acknowledged before the user can continue |
| 64 System States | 8 | DRAFT | Full-screen states plus an offline banner and a soft-update sheet |
| 68 Legal Viewer | 9 | DRAFT | Blocking variant on a legal version bump |
| **Total** | **126** | **25 DRAFT** | |

**What lands besides screens**

| Area | Content |
|---|---|
| App scaffold | `apps/mobile` with flavors `dev`, `staging`, `prod` (`--dart-define-from-file`, application IDs from `env_setup.md` §1.3), Riverpod, go_router, dio, ARB localization (en, hi). Package versions pinned in `pubspec.yaml` and `pubspec.lock` and re-checked at scaffold time (`architecture.md` §5) |
| Tokens | `AppColors`, `AppText`, `AppShadows`, `AppGradients`, checked against the audit (§4). Spacing and radii are the frames' own numbers at the call site (the audit lists every radius the frames use). Plus Jakarta Sans 400, 500, 600, 700 and a Devanagari fallback bundled. Lucide icons generated from the path data in the frames |
| Background | The cloud layer (Blue top right, Coral bottom left, 21 Oct opacities) as one widget |
| Components, every state | The three component sheets: buttons, inputs, phone field, OTP boxes, cards, selection cards, checkbox, switch, chips, banners, toast, sheets, dialogs, date and state pickers, photo picker with crop, camera frame with ring. Also TopBar T1 to T4 (the 8 specimen frames of screen 00), Avatar and its fallback, skeleton, empty, error and offline states, the onboarding step bar |
| App core | HTTP client with the interceptors in `architecture.md` §5.3 (auth, device ID, app version, language, idempotency key), single-flight token refresh, error model (`error.code`, `retry_after`), secure storage, session and route guard, connectivity banner, WebSocket client skeleton |
| Route table | All 58 screens declared once (§6.0) |
| Quality tools | Design audit, SVG renderer, golden harness, content gate, navigation test from `flow.js` (§4, §5.4) |

**API named in `architecture.md` §7.3.** `GET /config`, `GET /auth/session`, `POST /auth/otp/send`, `POST /auth/otp/verify` (Firebase mode: `POST /auth/phone/exchange`), `POST /auth/refresh`, `POST /auth/logout`, `POST /users/gender`, `POST /users/profile`, `GET` and `PATCH /users/me`, `POST /uploads/sign`, `POST /uploads/{id}/complete`, `GET /uploads/{id}`, `POST /account/restore`, `GET /legal/{type}`, `POST /legal/accept`, `GET /strikes/pending`, `POST /strikes/{id}/ack`. Not named: Appendix B items 1 to 3 and 12.

**Links to later phases (stubs).** 12 to 13 (UI Phase 2). 05 Become a Host to 06 to 07 (UI Phase 2). Session routing to 13 (UI Phase 2) and 24 (UI Phase 3).

**Exit checks beyond §7**
- Checkpoint A, before the rest of the phase: 01, 02, 03 and the shared components run on the emulator at 390 × 844, and the parity threshold is frozen from them. The owner looks at it before the remaining screens are built.
- Every outcome of the session guard has a test with a fake session response: user, host, banned or suspended, deleting, under 18, legal version bump, maintenance or update, offline, pending strike, unfinished onboarding.
- OTP boxes accept a pasted six-digit code. The SMS autofill hook sits behind an interface (plugin wiring is UD-2).

**Risks**
- Foundation size. Checkpoint A limits the damage if the approach needs to change.
- 56, 57, 64 and 68 are DRAFT.
- Hindi has no final font pairing (PRD §16.3), and the fixed line heights may clip Devanagari.
- The State field (06, 40.1) and the Live Photo step (06A) are in neither the PRD data model nor the REST map (Appendix B).
- The 02 Blocked-Number frame conflicts with OTP enumeration protection (`tasks.md` T-11). It is built as drawn and flagged.

### 6.2 UI Phase 2: Shell, discovery and host verification

Branch `feat/ui-phase-2-shell-discovery-host-verification`.

**Goal.** After sign-in a user lands in the shell, browses and filters hosts, opens a host profile and starts Quick Match. A new host records the verification video and sees the pending and result screens.

| Screen | Frames | Design | Note |
|---|---|---|---|
| 00B App Shell, tab bars | 15 | Final | User bar (4 tabs), host bar (5 tabs), badge counts, pressed and keyboard-hidden states |
| 00.1 Side Drawer | 10 | Final | Panel is 75% wide with a dimmed scrim; user, host and approved-host variants |
| 13 Home Feed | 14 | Final | Carousel plus grid; the Without-Nearby frame exists because Nearby may be cut (T-31) |
| 13.1 Quick Match Picker | 6 | Final | Last-used mode is preselected; prices come from the API |
| 14 Filter & Search | 9 | Final | Q2-Age-Group is a later-release state: show it only when the API returns age groups |
| 15 Matching Radar | 7 | Final | Reduced-Motion variant; the orbit is decorative |
| 16 Host Profile | 16 | Final | Three bottom CTAs (PRD §16.3); the intro reel is undecided (cost plan §11) |
| 07 Verification Method | 5 | Final | Video card only at Launch |
| 08 Video Verification | 14 | Final | Script language sheet, camera preview, 15 s ring, script card; face checks are an integration task |
| 09A Host Languages | 9 | Final | Also opened as a sheet from 24 and 26 |
| 10 Verification Pending | 4 | Final | The banner variant is reused on 13 |
| 11 Verification Result | 9 | Final | Reason codes map to copy; the Hindi frame is a draft translation |
| 11A Host Tutorial & Terms | 11 | Final | Static variant, or a video that unlocks at 90% when the client supplies one |
| **Total** | **126** | **0 DRAFT** | |

**What lands besides screens**
- BottomNavigation: floating pill, user bar with 4 tabs and host bar with 5, badge counts (none, one digit, two digits, 99+), pressed tab, hidden while the keyboard is open.
- SideDrawer with MenuRow and ListRow. It opens from the avatar and from a left-edge swipe, and closes from the scrim, a swipe or system back.
- HostCard with StatusBadge (Online, Busy, Offline), flag, language tags and rate. DiamondPill, RatingStars, category chips, banner carousel (auto-scroll every 4 s), host photo gallery, rating bars.
- Quick Match and Filter sheets. Radar animation with a reduced-motion variant.
- Live updates: `presence.update` patches visible cards with a 200 ms cross-fade (frame `Busy-Status-Change`).
- Host verification: camera screen with the 15 s ring, pre-check and failure states, result screens with reason-code copy, tutorial with a 90% unlock.

**API named in `architecture.md` §7.3.** `GET /hosts` (cursor and filters), `GET /hosts/{id}`, `POST /hosts/{id}/favorite`, `POST /hosts/{id}/friend`, `POST /match/start`, `POST /match/cancel`, `GET /wallet`, `GET /users/me`, `POST /host/verification`, `GET /host/verification/status`, `POST /host/languages`, `POST /host/terms/accept`, the upload endpoints. WebSocket: `presence.update`, `feed.subscribe`, `match.found`, `verification.result`. Not named: Appendix B items 4 to 7 and 13.

**Links to later phases (stubs).** Messages tab to 27 and Profile tab to 40 (UI Phase 4). Wallet tab, the diamond pill and the plus button to 30 (UI Phase 3). 16: Message to 28 and the overflow Report to 39 (UI Phase 4), Voice and Video to 17 (UI Phase 3). Drawer rows to 31 (UI Phase 3) and to 40.1, 41, 59, 60, 63 and 65 (UI Phase 4). Host switch in the drawer and 11A to 24 (UI Phase 3).

**Exit checks beyond §7**
- A feed page of 20 with cursor pagination appends without jumping (`Load-More`). Pull-to-refresh works (`Pull-To-Refresh`).
- Presence changes cross-fade without flicker. The tab badge caps at 99+.
- Reduced motion is honoured on 15.

**Risks**
- Nearby may be cut (`tasks.md` T-31); the design has a frame for both cases.
- 16 has three bottom CTAs against the one-primary rule (PRD §16.3). Built as drawn.
- The intro reel on 16 has no upload path in 26 (`infra_cost_plan.md` §11).
- The 08 camera runs on the emulator's virtual camera. Face checks are an integration task (UD-2).
- The `Q2-Age-Group` frame on 14 is a later-release state.

### 6.3 UI Phase 3: Calls, billing and host operations

Branch `feat/ui-phase-3-calls-billing-host-ops`.

**Goal.** A user rings a host, takes a voice or video call, sees billing and low-balance prompts, recharges and gets a call summary. A host goes online, receives a call, reads history and edits profile and rates.

| Screen | Frames | Design | Note |
|---|---|---|---|
| 17 Outbound Ringing | 7 | Final | Ringing, connecting and failure states |
| 18 Incoming Call | 7 | Final | Host side; the lock-screen call UI belongs to the OS and is not drawn |
| 19 Video Call | 15 | Final | Portrait only; face-not-detected blur frames were added on 21 Oct |
| 20 Voice Call | 9 | Final | Reduced-Motion variant |
| 22 Low Balance Drawer | 7 | Final | Bundle prices come from the store (the frame's $0.49 is a placeholder) |
| 23 Call Ended | 8 | Final | Host-Summary variant; rating only for calls of 30 s or more |
| 38 Moderation Overlay | 3 | Final | Overlay on 19; who sees it is an open question |
| 30 Recharge Store | 9 | DRAFT | Tab-root and pushed variants; store billing only |
| 31 Transaction History | 11 | DRAFT | The mail icon exports receipts (needs email and PDF, cost plan §11) |
| 48 Payment Result | 12 | DRAFT | Compact variants appear over a running call |
| 24 Host Dashboard | 11 | Final | No bell and no Schedule link at Launch |
| 25 Host Call History | 10 | Final | Commission shown is data; the frame's 30% is a placeholder |
| 26 Host Profile & Rates | 19 | Final | Cover and intro audio have upload and review states (cover also has Rejected); the greeting has a length limit |
| **Total** | **128** | **32 DRAFT** | |

**What lands besides screens**
- Call controls (round buttons, End), a picture-in-picture view that never overlaps the controls at 360 × 800, ringing rings, waveform, the incoming-call controls (Accept, Decline, Message, Audio Only) with a 30 s countdown, reconnecting and weak-connection overlays, the in-call chat drawer.
- Low balance: banner, micro-bundle sheet, grace countdown. Moderation overlay. The face-not-detected blur treatment, both ways.
- Call summary: stars, compliment chips, Add Friend and Add to Favorites. Host summary.
- Wallet: bundle cards, balance variants (zero, five digits, negative), payment result templates with compact in-call variants, transaction rows with receipt, pending and call-detail sheets.
- Host: master switch and channel switches, stats, before-online checks, call history with filters and a date range, profile and rates editor (cover, audio recorder, greeting, languages, rate sliders) with upload, review and rejection states.
- Media surfaces (remote video, local preview) are slots that accept a track later (UD-2).

**API named in `architecture.md` §7.3.** `POST /calls`, `POST /calls/{id}/accept`, `/decline`, `/end`, `POST /calls/{id}/rating`, `GET /wallet`, `GET /wallet/ledger`, `GET /wallet/bundles`, `POST /wallet/purchase/verify`, `GET /wallet/orders/{id}`, `GET` and `PUT /host/profile`, `GET` and `POST /host/availability`, `GET /host/stats`, `GET /host/calls`. WebSocket: `call.incoming`, `call.accepted`, `call.ended`, `billing.tick`, `balance.update`, `moderation.warning`. Not named: Appendix B items 8 and 14.

**Links to later phases (stubs).** 19 shield and 23 low rating to 39 (UI Phase 4). 19 safety tips to 59 (UI Phase 4). Messages tab to 27 and Message on 16 to 28 (UI Phase 4). Account settings on 24 and 26 to 40 (UI Phase 4). Earnings tab on the host bar to 32 (UI Phase 4).

**Exit checks beyond §7**
- The ticker follows `billing.tick`; the client never decides what is charged (PRD §7.2, the client ticker is cosmetic).
- Every state of 17 to 23 in Appendix A can be reached on the emulator, by script in the mock or against the real API.
- Reduced motion is honoured on 20.

**Risks**
- 19 is the most complex screen: 15 frames, including four face-hidden variants.
- 30, 31 and 48 are DRAFT. The frame's $0.49 micro-bundle is a placeholder; prices come from the store.
- Who sees the moderation overlay (38) is an open question. So is which side the face-not-detected rule applies to, after how long, and whether billing continues (design README questions 32 and 64).
- 18 shows Message and Audio Only buttons that the PRD does not have (design README question 55).
- The lock-screen call UI belongs to the OS and is not drawn.

### 6.4 UI Phase 4: Chat, safety, payouts and account

Branch `feat/ui-phase-4-chat-safety-payouts-account`.

**Goal.** Messaging, trust and safety, host payouts and the account area. After this PR every screen in the design set exists and no route is a stub.

| Screen | Frames | Design | Note |
|---|---|---|---|
| 27 Chat List | 14 | DRAFT | User and host variants; the Requests tab is host-only |
| 28 Chat Conversation | 21 | DRAFT | Includes Hindi and host-view frames; the free-quota banner is data |
| 39 Report Sheet | 7 | DRAFT | Opened from 16, 19, 23, 27, 28 and 59 |
| 41 Blocked Users | 6 | DRAFT | Unblock asks for confirmation |
| 59 Safety Center | 4 | DRAFT | Helpline numbers need Legal sign-off before launch |
| 32 Host Wallet | 8 | DRAFT | Fiat estimate, minimum and commission are server values |
| 33 Withdrawal Setup | 8 | DRAFT | PayPal and Local wallet are drawn; the cost plan recommends cutting them |
| 34 Withdrawal Confirm | 6 | DRAFT | Unreachable unless KYC is Verified, even by deep link |
| 34.1 Withdrawal Re-auth | 6 | DRAFT | OTP or biometric step-up; also used by 42 |
| 35 Withdrawal History | 5 | DRAFT | Documents tab is Grow |
| 51 KYC Status | 6 | DRAFT | Manual KYC at Launch |
| 40 Profile & Settings | 8 | DRAFT | Theme sheet is drawn but no dark palette exists (D5); the shared rules hide the row |
| 40.1 Edit Profile | 8 | DRAFT | Date of birth and gender are locked; State is editable |
| 42 Account Deletion | 6 | DRAFT | Has its own OTP re-auth state |
| 60 Notification Preferences | 6 | DRAFT | OS-off banner; hosts cannot disable incoming-call alerts while Online |
| 63 About | 6 | DRAFT | Company and Grievance Officer details must come from the API |
| 65 Help Center | 7 | DRAFT | Articles come from the API; contact opens the support link |
| **Total** | **132** | **132 DRAFT** | |

**What lands besides screens**
- Chat list (tabs Chats, Requests, System Notices; swipe actions; search) and conversation (bubbles, quota banner, composer, sending, failed, read, typing, masked contact, request pending, blocked, Hindi). Report sheet, block, mute and clear dialogs.
- Safety Center and Blocked Users.
- Host money: wallet summary, payout setup (bank, UPI, PAN), KYC stepper and timeline, withdrawal confirm, the OTP or biometric step-up sheet, withdrawal history with status pills.
- Account: profile and settings, edit profile, notification preferences, account deletion, about, help center accordions.
- Shared components first used here: Accordion, Timeline, Stepper, StatusPill.

**API named in `architecture.md` §7.3.** `GET /chats`, `GET /chats/{id}/messages`, `POST /chats/{id}/messages`, `PATCH /chats/{id}`, `GET /host/chat-requests`, `POST /host/chat-requests/{id}/accept` and `/decline`, `POST /reports`, `GET`, `POST` and `DELETE /blocks`, `POST /host/payout-method`, `GET` and `POST /host/kyc`, `POST /host/withdrawals`, `GET /host/withdrawals`, `GET` and `PUT /notification-preferences`, `GET /help/articles`, `GET /legal/{type}`, `POST /account/delete`, `PATCH /users/me`. WebSocket: `message.new`, `message.delivered`, `message.read`, `chat.typing`, `account.restricted`. Not named: Appendix B items 9 to 11.

**Links to later phases.** None.

**Exit checks beyond §7**
- The navigation test finds no `NotBuiltYet` route.
- 34 refuses entry unless KYC is Verified, including by deep link (route guard test).
- The client shows contact masking as received; the server does the masking (PRD §7.8).
- `account.restricted` takes the user to 56 from any screen, and a restricted account reaches no other screen.

**Risks**
- Every screen here is DRAFT (UD-4).
- 28 is the heaviest screen: 21 frames.
- 33 draws PayPal and Local wallet, which the cost plan recommends cutting. 31 draws an export that needs email and PDF. The 40 Theme sheet has no dark palette behind it (D5).
- 59 helplines and 63 company details have no named endpoint (Appendix B).
- The free-quota number in 28 is 3 in one place and 10 in another (PRD OPEN #2). It comes from the API, so the UI is unaffected.

## 7. Definition of done, every phase

1. Each frame listed in Appendix A for the phase's screens is a reachable state, and has a golden test that passes the frozen parity threshold (§4).
2. The navigation test walks the `flow.js` edges for the phase's screens and finds every target wired or stubbed as §6.0 says.
3. The content gate is green (§5.4). `lib/` and the app's assets hold no sample data.
4. `flutter analyze` is clean and `flutter test` passes. The app builds and runs on the Android emulator.
5. Layout checks pass at 360 × 800, 412 × 915 and 430 × 932 and at 1.3x text: no overflow, touch targets of at least 48 dp. Frames with Hindi render without clipping.
6. All copy is in `app_en.arb`. `app_hi.arb` has Hindi where the design draws it (UD-6).
7. Icon-only buttons have semantic labels. Reduced motion is honoured where the design has a frame for it.
8. The PR description holds the generated frame checklist, emulator screenshots, every deviation from the SVG with its reason, and the list of stubbed links.

## 8. Procedure

### 8.1 Branches and pull requests

- One branch and one PR into `dev` per phase, named as in §1. PR title: `feat(mobile): UI phase N - <name>`.
- Branch from the latest `dev` after the previous phase has merged. If review is slow, branch from the previous phase's branch, open the PR as a draft, and rebase onto `dev` once the previous one merges.
- Commits are grouped per screen or component so a reviewer can follow a 120-frame PR. Never push to `main`. No force pushes.
- Nothing is committed, pushed or opened as a PR until the owner says so.

### 8.2 Android emulator

State of this Mac on 2026-10-21:

| Item | State |
|---|---|
| Flutter | 3.44.4 stable, Dart 3.12.2 (Homebrew). FVM, which `env_setup.md` §3.1 names, is not installed |
| Android SDK | Present at `~/Library/Android/sdk`. Some licenses are not accepted yet (`flutter doctor --android-licenses`) |
| Emulator | One virtual device, `Pixel_10_Pro_XL`: 1344 × 2992 at 480 dpi, which is 448 × 997 dp. That is wider than the 390 dp master frame |
| iOS | Xcode installation incomplete and CocoaPods missing, so iOS builds cannot run on this Mac yet |

For pixel checks, force the 390 × 844 dp master size, and reset it afterwards:

```sh
adb shell wm size 1170x2532 && adb shell wm density 480
adb shell wm size reset && adb shell wm density reset
```

Responsive checks use the same density with 1080x2400 (360 × 800), 1236x2745 (412 × 915) and 1290x2796 (430 × 932). The emulator reaches the host machine at `10.0.2.2` (`env_setup.md` §4.4).

### 8.3 Out of scope

- The 25 Retain and Grow screens (09, 18.1, 20.1, 21, 36, 43, 44, 45, 52, 11B, 24.1, 29, 37, 46, 47, 49, 50, 53, 54, 55, 58, 61, 62, 66, 67) and the admin panel.
- Backend, infrastructure and the OpenAPI spec itself.
- Native and service integrations, unless UD-2 says otherwise: LiveKit media, CallKit and full-screen intents, FCM and APNs, Play Billing and StoreKit, Firebase Auth, App Check, Analytics and Crashlytics, ML Kit face checks, on-device media compression, SMS autofill.
- A dark theme (D5), the final Hindi font pairing, the Lottie background for 01.
- iOS build verification on this Mac until Xcode is installed.

## 9. Decisions needed

| # | Decision | Proposed default | If the owner chooses otherwise |
|---|---|---|---|
| UD-1 | How populated screens appear on the emulator before the API exists | A standalone mock server outside the app that speaks the same contract and can answer empty, error, slow and offline on request. The app has no knowledge of it and ships no data. When the real API or the seeded local backend (`env_setup.md` §4.3) is up, only the base URL changes | Without it, the emulator shows loading, error and offline states only until the API exists, and populated states are verified by golden tests. Sample data inside the app is not offered; it breaks rule 1 |
| UD-2 | Where the UI ends and integrations begin | Each PR is UI plus thin wrappers for plugins a screen cannot show its states without: permissions, image picker and cropper, camera preview. Everything in §8.3 follows as separate tasks behind interfaces the UI already uses | Pulling an integration into a phase adds its own risk and time to that phase |
| UD-3 | How the repo gets the design set | Pin it as a git submodule at the commit in §3.3, so CI and every developer see the same 512 frames | Copy the frames into the repo (about 9 MB), or leave the path outside the repo and run parity checks on one machine only |
| UD-4 | Design freeze before each phase | A phase starts only when its frames are final. DRAFT frames today: UI Phase 1, 25. UI Phase 3, 32. UI Phase 4, all 132 | Building from DRAFT frames means later design changes come back as design-sync fixes |
| UD-5 | Items drawn but not confirmed: 06A Live Photo, Nearby, the intro reel on 16, PayPal and Local wallet on 33, receipt export on 31, the Theme row on 40 | Build what is drawn, each driven by the API or a flag from `GET /config`, so a cut is a backend switch and not a UI change | Cut now and the frames are skipped |
| UD-6 | Hindi | Ship `app_en.arb` and `app_hi.arb`. Hindi comes from the design where it is drawn (00.1, 01.1, 06.1, 11, 28, 68). Every other string falls back to English until the client supplies translations. No machine translation | Needs a translator and review time |
| UD-7 | The split itself | As in §1 | Name the screens to move; the frame counts show the effect |

## Appendix A. State checklist (generated)

One line per screen: the number of frames, then every frame name in the design set. Each name is one state to build and one golden test. Generated from the folder listing at the pinned commit on 2026-10-21, in the design README's order. The audit tool of UI Phase 1 regenerates it when the pin moves.

### UI Phase 1

- **00C Component sheets**, 3: Buttons-Inputs-OTP · Cards-Selection-Controls · Sheets-Dialogs-Pickers-Camera
- **00T App Shell, TopBar specimens**, 8: TopBar-T1-No-Title · TopBar-T1-Title · TopBar-T1-One-Action · TopBar-T1-Two-Actions · TopBar-T2-Tab-Root · TopBar-T3-Media · TopBar-T4-Sheet · TopBar-Ruler
- **01 Splash & Welcome**, 3: Loading · Ready · Low-Power
- **01.1 Language Sheet**, 4: English-Selected · Hindi-Selected · Pressed · Switching-Loading
- **02 Phone Input**, 11: Empty · Focused · Filled-Valid · Invalid-Number · Rate-Limited · Send-Failed · Blocked-Number · Sending · Offline · Country-Picker · Keyboard-Open. Country-Picker is not built: sign-in is India only (decision 30 Oct 2026).
- **03 SMS OTP**, 12: Empty · Partly-Filled · Complete · Verifying · Wrong-Code · Lockout · Resend-Available · Resend-Sending · Code-Sent-Toast · Code-Expired · Offline · Keyboard-Open
- **03A Account Restore**, 8: Default · Default-Scrolled · Host-Account · Last-Day · Restoring · Restore-Limit-Reached · Error · Offline
- **04 Gender**, 9: Nothing-Selected · Male-Selected · Female-Selected · Confirm-Male-Dialog · Confirm-Female-Dialog · Saving · Locked-Re-entry · Error · Offline
- **05 Role Select**, 5: Nothing-Selected · User-Selected · Host-Selected · Loading · Error
- **06 Basic Profile**, 24: Empty · Partly-Filled · Ready · Ready-Top · Photo-Sheet · Crop · Avatar-Uploading · Avatar-Rejected · Nickname-Error · Nickname-At-Limit · Date-Picker · State-Picker · Date-Under-18 · Languages-Limit · Referral-Expanded · Referral-Error · Keyboard-Nickname · Keyboard-Referral · Saving · Error · Offline · Host-Empty · Host-Ready · Host-Ready-Scrolled
- **06A Live Photo**, 7: Intro · Camera · No-Face · Review · Uploading · Upload-Failed · Permission-Denied
- **06.1 Under-18 Blocked**, 3: Default · Hindi · Long-Text
- **12 Permissions Primer**, 4: Default · Dialog-Camera-Off · Dialog-Microphone-Off · Dialog-Notifications-Off
- **56 Account Restricted** (DRAFT), 3: Suspended-Temporary · Suspended-Host · Banned-Permanent
- **57 Strike Notice** (DRAFT), 5: Warning · Strike-1 · Strike-2-Thumbnail · Final-Warning · Acknowledging
- **64 System States** (DRAFT), 8: No-Internet · Retrying · Server-Error · Maintenance · Force-Update · Soft-Update-Sheet · Region-Unavailable · Offline-Banner
- **68 Legal Viewer** (DRAFT), 9: Default · Scrolled · Large-Text · Hindi · Privacy-Policy · Loading · Offline-Cached · Blocking-Unchecked · Blocking-Checked

### UI Phase 2

- **00B App Shell, tab bars**, 15: User-Tab-Explore · User-Tab-Messages · User-Tab-Wallet · User-Tab-Profile · Host-Tab-Dashboard · Host-Tab-Messages · Host-Tab-Calls · Host-Tab-Earnings · Host-Tab-Profile · Badge-0 · Badge-1-Digit · Badge-2-Digits · Badge-99-Plus · Tab-Pressed · Keyboard-Bar-Hidden
- **00.1 Side Drawer**, 10: Opening · Open-User · Open-Scrolled · Row-Pressed · ID-Copied · Long-Nickname · Approved-Host-User-Drawer · Hindi-Labels · Open-Host · Closing
- **13 Home Feed**, 14: Loading · Default · Scrolled · Filters-Active · Load-More · Pull-To-Refresh · Empty · Offline-Cached · Guest-Verification-Pending · Balance-Zero · Balance-Five-Digit · Long-Name-Missing-Photo · Without-Nearby · Busy-Status-Change
- **13.1 Quick Match Picker**, 6: Video-Selected · Voice-Selected · Balance-Too-Low · Few-Hosts-Online · Loading-Prices · Offline
- **14 Filter & Search**, 9: Default · Filters-Changed · Nothing-Selected · Searching · Results · No-Results · Offline · Error · Q2-Age-Group
- **15 Matching Radar**, 7: Searching · Searching-Voice · Still-Looking · No-Hosts-Available · Cancelled · Reduced-Motion · Offline
- **16 Host Profile**, 16: Loading · Default · Scrolled-Pricing · Scrolled-Reviews · Long-Bio · No-Reviews · Missing-Photos · Favorite-On · Host-Busy · Host-Offline · Video-Mode-Off · Chat-Off-Toast · Low-Balance-Toast · Overflow-Sheet · Offline · Error
- **07 Verification Method**, 5: Unselected · Selected · Preselected-Variant · Loading · Offline
- **08 Video Verification**, 14: Language-Sheet · Ready · Precheck-Low-Light · Precheck-Face-Off-Centre · Countdown · Recording · Review · Face-Lost · Uploading · Upload-Failed · Permission-Denied · Permission-Denied-Mic · Daily-Limit · Offline
- **09A Host Languages**, 9: Prefilled · None-Selected · Limit-Reached · Searching · No-Result · Loading · Load-Failed · Offline · As-Sheet
- **10 Verification Pending**, 4: Waiting · Taking-Longer · Offline · Persistent-Banner-Component
- **11 Verification Result**, 9: A-Approved · B-Rejected-Poor-Lighting · B-Rejected-Script-Mismatch · B-Rejected-Liveness-Failed · B-Rejected-Face-Not-Visible · B-Rejected-Suspected-Minor · B-Rejected-Duplicate-Account · C-Permanent-Rejection · B-Rejected-Hindi
- **11A Host Tutorial & Terms**, 11: Static-Top · Static-End-Unchecked · Static-End-Checked · Video-Locked · Video-Locked-End · Video-Unlocked · Video-Checked · Terms-Updated · Saving · Error · Offline

### UI Phase 3

- **17 Outbound Ringing**, 7: Ringing-Video · Ringing-Voice · Connecting · Host-Unavailable · Host-Busy · Connection-Dropped · Offline
- **18 Incoming Call**, 7: Video-30s · Voice-30s · Countdown-10s · Countdown-3s · Accepting · Auto-Declined · Camera-Permission-Missing
- **19 Video Call**, 15: Connected · Muted · Camera-Off · Remote-Camera-Off · Low-Balance-Banner · Zero-Balance-Countdown · Weak-Connection · Reconnecting · Screen-Recording-Warning · Shield-Sheet · Chat-Drawer · Host-Face-Not-Detected · Own-Face-Not-Detected · Host-View-Caller-Face-Hidden · Host-View-Own-Face-Hidden
- **20 Voice Call**, 9: Connected · Muted · Speaker-On · Bluetooth-Connected · Low-Balance-Banner · Zero-Balance-Countdown · Reconnecting · Host-Muted · Reduced-Motion
- **22 Low Balance Drawer**, 7: Banner-Only · Sheet-Open · Purchasing · Success-Toast · Failed · Grace-Countdown · Voice-Call-Sheet
- **23 Call Ended**, 8: User-Rate · User-Rated · Low-Rating-Prompt · Short-Call · Submitting · Error · Offline-Queued · Host-Summary
- **38 Moderation Overlay**, 3: First-Warning · Own-Camera-Flagged · Call-Terminated
- **30 Recharge Store** (DRAFT), 9: Tab-Root · Pushed · Loading · Balance-Zero · Balance-Five-Digit · Negative-Balance · Prices-Failed · Purchase-Processing · Offline
- **31 Transaction History** (DRAFT), 11: All · Filtered-Recharges · Purchases · Receipt-Sheet · Pending-Sheet · Call-Detail-Sheet · Export-Toast · Load-More · Loading · Empty · Error
- **48 Payment Result** (DRAFT), 12: Success-Bonus · Success-No-Bonus · Success-Long-Order-ID · Pending · Pending-Checking · Failed-Declined · Failed-Funds · Failed-Store · Failed-Timeout · Compact-Success · Compact-Pending · Compact-Failed
- **24 Host Dashboard**, 11: Offline-Master-Off · Online-Master-On · Online-Scrolled · On-A-Call · Voice-Video-Off · Before-Online-Sheet · Before-Online-Permission-Dialog · Auto-Offline-Notice · Loading · Error · Connection-Offline
- **25 Host Call History**, 10: Default · Filter-Missed · Loading-More · Date-Range-Sheet · Call-Detail-Sheet · Loading · Empty · Empty-Filtered · Error · Offline-Cached
- **26 Host Profile & Rates**, 19: View · View-Scrolled · Edited · Saving · Saved-Toast · Cover-Empty · Cover-Uploading · Cover-Under-Review · Cover-Rejected · Audio-Empty · Audio-Recording · Audio-Recorded · Audio-Uploading · Audio-Under-Review · Greeting-At-Limit · Rate-Locked · Offline · Error · Unsaved-Changes-Dialog

### UI Phase 4

- **27 Chat List** (DRAFT), 14: Loading · Chats · Chats-Swipe-Actions · Chats-Empty · System-Notices · Notices-Empty · Search-Results · Search-No-Results · Long-Name · Offline · Host-Chats · Host-Requests · Requests-Empty · Host-Chat-Off
- **28 Chat Conversation** (DRAFT), 21: Default · Empty-Thread · Keyboard-Open · Sending · Read · Failed · Typing-Indicator · Long-Message · Contact-Masked · Quota-Used-Up · Balance-Too-Low · Request-Pending · Host-Not-Accepting · Overflow-Sheet · Mute-Sheet · Block-Dialog · Clear-Chat-Dialog · Blocked-User · Offline · Hindi · Host-View
- **39 Report Sheet** (DRAFT), 7: No-Reason · Reason-Selected · Screenshot-Uploading · Submitting · Success · Error · Offline
- **41 Blocked Users** (DRAFT), 6: Default · Unblock-Dialog · Unblocked-Toast · Empty · Loading · Error
- **59 Safety Center** (DRAFT), 4: Default · Scrolled-Protections · Scrolled-Emergency · Emergency-Dialog
- **32 Host Wallet** (DRAFT), 8: Default · Below-Minimum · KYC-Pending · KYC-Action-Needed · No-Payout-Method · Commission-Sheet · Loading · Offline
- **33 Withdrawal Setup** (DRAFT), 8: Select-Method · Method-Selected · UPI-Empty · UPI-Filled · Bank-Filled · PAN-Error · Submitting · Edit-Cooldown
- **34 Withdrawal Confirm** (DRAFT), 6: Default · Typing · Empty · Below-Minimum · Above-Available · KYC-Blocked
- **34.1 Withdrawal Re-auth** (DRAFT), 6: OTP-Empty · OTP-Filled · OTP-Wrong · Biometric · Confirming · Requested
- **35 Withdrawal History** (DRAFT), 5: Default · Detail-Completed · Detail-Failed · Empty · Loading
- **51 KYC Status** (DRAFT), 6: Not-Started · In-Review · Verified · Rejected-Name-Mismatch · Rejected-Invalid-PAN · Manual-Review
- **40 Profile & Settings** (DRAFT), 8: Default · Scrolled · ID-Copied · Theme-Sheet · Log-Out-Dialog · Logging-Out · Host-Account · Offline
- **40.1 Edit Profile** (DRAFT), 8: Default · Editing · Nickname-Error · Locked-Field-Toast · State-Sheet · Photo-Sheet · Saving · Saved-Toast
- **42 Account Deletion** (DRAFT), 6: Default · Checked · Pending-Payout · OTP-Reauth · Deleting · Deleted
- **60 Notification Preferences** (DRAFT), 6: Default · Presence-Off · OS-Notifications-Off · Quiet-Hours-Sheet · Host · Save-Failed-Toast
- **63 About** (DRAFT), 6: Default · Scrolled · Checking-Update · Update-Available · Up-To-Date · Diagnostic-ID-Copied
- **65 Help Center** (DRAFT), 7: Default · Category · Article-Open · Helpful-Thanks · Search-Results · No-Results · Offline-Cached

## Appendix B. What the UI needs that `architecture.md` §7.3 does not name

Each row is a question for the backend, not a decision. "Confirm" means an existing endpoint may already cover it.

| # | Screens | The UI needs | Named in §7.3? | Proposal |
|---|---|---|---|---|
| 1 | 06, 40.1 | A `state` (Indian state or union territory) on the profile, and the list of states. The 21 Oct client update added it; `PRD.md` §14 User has no such field | No | Accept `state` in `POST /users/profile` and `PATCH /users/me`. Serve the list from a reference-data endpoint or `GET /config` |
| 2 | 06, 09A | The list of languages, searchable and localized (PRD 09A says "server-driven") | Only `POST /host/languages` | Reference-data endpoint or `GET /config` |
| 3 | 06A | Live photo upload and its status. The PRD has a liveness check for hosts only | No | New upload purpose in `POST /uploads/sign`, plus a flag in `GET /config` so it can be cut (UD-5) |
| 4 | 13 | The banner carousel: image, deep link, order | No. `GET /banners` appears in `PRD.md` §15 under the Growth endpoints, but Launch 13 shows the carousel | A Launch `GET /banners`, or banners inside `GET /config` |
| 5 | 13 | Category tabs (Popular, New, Video, Audio, Nearby) | `GET /hosts` takes filters | A `category` parameter. Nearby behind a flag (T-31) |
| 6 | 13.1 | Lowest rate per mode, a "few hosts online" hint, how many minutes the balance covers | Only `POST /match/start` and `/cancel` | A `GET /match/options`, or fields in `GET /wallet` and `GET /config` |
| 7 | 16 | Reviews with the 5-to-1 breakdown, paginated | No. `GET /host/reviews` is the host's own list and is a Retain item | `GET /hosts/{id}/reviews`, or the first page inside `GET /hosts/{id}` |
| 8 | 26 | Rate bands for the sliders (Voice 30 to 80, Video 60 to 150 in the PRD), greeting and audio limits | No | Return them in `GET /host/profile` or `GET /config` |
| 9 | 32, 34 | Host wallet summary: available, lifetime, fiat estimate, commission, minimum, fee | `GET /wallet`, `GET /host/withdrawals` | Confirm, or add `GET /host/wallet` |
| 10 | 34.1, 42 | A step-up OTP before a payout and before deletion | `POST /account/delete` says "with OTP re-auth". The payout path is not named | Confirm. Reuse OTP send and verify with a `purpose` |
| 11 | 59, 63 | Safety Center content, company and Grievance Officer details. The PRD calls 59 and 65 "static content" at Launch, which conflicts with rule 1 | `GET /help/articles` covers 65 only | `GET /content/{key}` in the style of `GET /legal/{type}` |
| 12 | 56 | Reason category, reference ID, suspended-until date | Possibly inside `GET /auth/session` | Confirm the fields |
| 13 | 00 | Unread count for the Messages tab badge | `GET /chats` | Confirm a summary field, or a WebSocket event |
| 14 | 22, 30 | Bundle price and currency as the store reports them. The frame shows $0.49; PRD OPEN #5 says to localize it | `GET /wallet/bundles` | Show the store's price string. No currency symbol in code |
