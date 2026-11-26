# Frndu UI design tasks: shared rules, shell and navigation map

| Field | Value |
|---|---|
| Status | Draft v0.1, 2026-10-09. Layout constants marked **PROPOSED** are not approved yet (see §4) |
| Scope | The 51 Launch screens from `PRD.md` §5 plus 6 screens that this document proposes to add (57 in total) |
| Split | 19 screens per designer: Imtiyaz (`01-imtiyaz.md`), Girish (`02-girish.md`), Abid (`03-abid.md`) |
| Source of truth | `docs/design.md` (tokens and components), `docs/PRD.md` (behaviour). If this file disagrees with `design.md`, `design.md` wins |
| Not covered | Retain and Grow screens. Nothing here asks you to design them. Where a Launch screen has a link to one of them, the link is hidden at Launch (stated per screen) |
| Dates | None set. The Project owner sets delivery dates when the tasks are assigned |

Every designer reads this file first, then their own file.

## 1. How to use these documents

- Each screen in your file lists: where the user comes from, where each tap goes (by screen number), the layout from top to bottom, every state to design, and the copy.
- Screen numbers are the PRD numbers. New screens proposed here have numbers like `00.1` and are marked **NEW**.
- "→ 27" means "tapping this opens screen 27". The full wiring is in §8. If your file and §8 disagree, tell the Project owner; do not pick one.
- Work to the layout constants in §3. They exist so that three designers produce one app.

## 2. Allocation of screens (57)

The 51 Launch screens are split 17 / 17 / 17 by user journey, so each designer owns a connected flow. The six new screens are shared out so each designer has 19.

| Designer | Journey | Screens | Count |
|---|---|---|---|
| **Imtiyaz** | Onboarding and host side | 01, **01.1 NEW**, 02, 03, 03A, 04, 05, 06, **06.1 NEW**, 12, 07, 08, 09A, 10, 11, 11A, 24, 25, 26 | 19 |
| **Girish** | App shell, discovery, calls, chat, recharge | **00 NEW**, **00.1 NEW**, 13, 13.1, 14, 15, 16, 17, 18, 19, 20, 22, 23, 27, 28, 30, 48, 38, 39 | 19 |
| **Abid** | Host wallet and payouts, safety, settings, system | 31, 32, 33, 34, **34.1 NEW**, 35, 51, 41, 42, 56, 57, 59, 40, **40.1 NEW**, 60, 63, 64, 65, 68 | 19 |

Notes
- Equal in number, not equal in effort. Girish's set has the heaviest screens (home feed, calls, chat). If that is a problem, swap screens between designers before work starts; keep each designer's screens in one journey where possible.
- Names are assigned to sets in the order you listed them. Swapping two names changes nothing else.

## 3. Layout constants (PROPOSED)

`design.md` has tokens for colour, type, spacing and radius but no coordinates for the top bar, back button, bottom bar or sheets. The values below are built only from `design.md` tokens (24, 48, 56, 16, 12 and so on) so that every screen puts these elements in the same place. They stay **PROPOSED** until the Project owner approves them (§4).

### 3.1 Frame
- Master frame 390 × 844. Also check 360 × 800, 412 × 915, 430 × 932.
- `inset.top` and `inset.bottom` are the device safe areas (status bar / notch / Dynamic Island, home indicator). Use variables, not numbers.
- Left and right margin: **24**.
- Canvas colour: Cream `#FFF4D6` for tab roots, forms and onboarding. White `#FFFFFF` for sheets and dialogs. Full-bleed media (calls, camera) use the media as canvas.
- Decoration (the blue top-right and coral bottom-left organic shapes of the login direction) only on onboarding and auth screens, behind content, never under text.

### 3.2 Top bar and back button
One component, `TopBar`, used on every screen that is not a tab root, a sheet or a full-screen media screen.

| Element | Spec |
|---|---|
| Bar | Starts at `inset.top`. Height **56**. Width 390. Background = screen canvas. No border. When content scrolls under it, add the Small shadow `0 2px 8px rgba(16,35,63,0.05)` |
| Back button hit area | **48 × 48**. Left edge at **x = 12**. Vertically centred in the bar (4 from the bar top) |
| Back icon | Lucide `arrow-left`, **24**, stroke 2, Navy `#10233F`. Centred in the hit area, so the icon's left edge lands on x = **24**, the screen margin |
| Title (optional) | H4 18/700 Navy, centred in the bar, one line, ellipsis. Max width 270 (both side slots reserved) |
| Right action slot | 48 × 48 hit area, right edge at x = **378** (12 from the right), icon 24 so its right edge lands on x = 366. Same icons, same rules. Empty if not needed |
| Second right action | Only when needed: a second 48 × 48 slot to the left of the first (hit area right edge at x = 330, icon right edge at x = 318). A third slot is allowed only on the chat header (screen 28), hit area right edge at x = 282. Otherwise use an overflow menu |
| Pressed state | Hit area shows a circle in Blue Tint `#EAF0FF` |

Variants (same positions, nothing moves):
- **T1 Standard**: back + centred title + optional right action.
- **T2 Tab root**: no back button. Left-aligned H2 title at x = 24, optional actions in the right slot(s). Bottom navigation visible.
- **T3 Media**: back or close at the same position with a 48 × 48 circle behind it in Navy `#10233F` at 40% opacity, icon `#FFFFFF`. Used over camera or video.
- **T4 Sheet**: no bar. Grab handle 40 × 4, radius 999, `#E2E7EF`, centred, 12 from the sheet top. A close (X) goes in the right slot position of the sheet title row when the sheet needs one.

Rules
- Back (left) always means "go back one screen". Close (X, right) always means "dismiss a modal or sheet". Never mix them.
- A screen has either a back button or a close button, not both.
- Hide the back button on screens where going back is not allowed (06.1, 56 restricted, blocking 68, 64 maintenance). Do not leave an empty circle.

### 3.3 Title block
Under the top bar: 8 → heading (H1 32 for onboarding statements, H2 26 for other screen titles that are not in the bar) → 8 → description (Body Large 17 for onboarding, Body 15 otherwise, Slate) → 32 → content. Heading left edge at x = 24.

### 3.4 Bottom action area
- One primary button: full width (342), height 56, radius 16, label Button 16/700 White on Blue `#5B7CFA` (Coral `#E94B4B` only for emotional or high-attention actions).
- Container: 24 side padding, 16 above the button, **24 above `inset.bottom`**. Background = canvas. When content scrolls under it, show a 1 px `#EEF1F5` top border.
- Two actions: primary on top, ghost button (text `#5B7CFA`, height 56) below, 12 between.
- With the keyboard open the button sits 16 above the keyboard.
- Tab roots do not have a bottom action area; the bottom navigation sits there.

### 3.5 Sheets, dialogs, scrim
- Scrim: Navy `#10233F` at 40% opacity.
- Bottom sheet: White, top radius 24, grab handle (3.2 T4), 24 side padding, title H3 22/700 left aligned, 24 below the handle row. Max height 90% of the screen. Swipe down and tap on the scrim dismiss it.
- Dialog: width 342, radius 24, padding 24, White. Title H3, 8, body Body slate, 24, primary button 56, 12, ghost 56. Not dismissible by scrim when the action is destructive or permanent.

### 3.6 Lists, cards, banners, toasts
- Card: padding 16, radius 16, 1 px `#EEF1F5` border, shadow `0 4px 20px rgba(16,35,63,0.06)`. Between cards: 12 (related) or 24 (sections).
- List row: height min 64 (menu rows 56), 24 side padding, leading icon 24 or avatar 48, title Body Medium 15/500 Navy, subtitle Caption 12/500 Slate, trailing `chevron-right` 20 in `#8794A5`. Divider 1 px `#E2E7EF`, inset 24.
- Persistent banner (host verification pending, offline, low balance): directly under the top bar, 24 side margin, radius 12, padding 12 × 16, icon 20 + text Notice 13. Info: Blue Tint bg `#EAF0FF`, text Navy. Low balance and offline: White bg, 1 px Warning `#E6A21A` border, Warning icon, Navy text. **Colour for the low-balance "yellow banner" is not mapped in `design.md`; this is the proposal.**
- Toast: min height 48, radius 12, Navy bg, White text Body Medium 15/500, 24 side margin, 16 above the bottom navigation or button. Auto-hide 4 s; with Undo 5 s.
- Status pills (Pending, Processing, Completed, Failed): height 28, radius 999, padding 0 × 12, Caption 12/600. Pending and Processing Blue Tint bg with Blue text. Completed: Success text `#21A366` on White with 1 px Success border (no new tint). Failed: Error `#D9363E` text on White with 1 px Error border.

## 4. Approvals needed from the Project owner

Designers should start with the constants above. If any are changed, the change is made in this file first and every designer is told.

| # | Item | Why it is open |
|---|---|---|
| D-LAYOUT | Approve §3 (top bar, back button position, bottom action area, sheets, banners, toasts, pills) | `design.md` has no coordinates |
| D-DRAWER | Side drawer width. The brief said "25% of the screen". At 390 px that is about 97 px, too narrow for a 15 px label plus icon, and long Hindi/Tamil/Telugu labels would break. This pack specifies the **panel at 75% (292 px, max 320)** with the remaining **25% as the dimmed scrim** showing the home screen. Confirm, or say that a 97 px icon-only rail is what you want | Width is a single variable `drawer.width` in the design so it can change in one place |
| D-HOSTNAV | Host bottom bar has 5 tabs in `PRD.md` §7.1 (`design.md` allows 4 to 5). The user bar has 4. Keep 5 or reduce host to 4 | Product decision |
| D-NEWSCREENS | Approve the 6 new screens (00, 00.1, 01.1, 06.1, 34.1, 40.1). If approved, `PRD.md` §5 and the counts in `launch_phase.md` need updating (51 becomes 57). Nothing in those documents has been changed yet | Tracked as `tasks.md` T-38 |
| D-COLOUR | Colours that `design.md` does not map: Busy status, Online status, low-balance banner, scrim. Proposals are in §3 and §9 | PRD §16.3 lists these as open |
| D-AVATAR | Avatar sizes are 40, 48, 56, 72. Screens 06 and 40.1 may want a larger hero avatar. Use 72 until an XL variant is approved | Component gap |
| D-THEME | `design.md` defines only a light palette. The PRD asks for a dark/light toggle. The toggle is hidden at Launch until a dark palette exists | PRD §16 D5 |
| D-INDIC | Plus Jakarta Sans has no Devanagari. Hindi needs a paired font, and the fixed line heights in `design.md` may clip Indic scripts | PRD §16.3. Design Hindi frames with the fallback and flag clipping |

## 5. App shell and bottom navigation (screen 00)

Owner: **Girish** (screen `00`). Everyone else uses the finished component and does not redraw it.

### 5.1 User bottom bar (4 tabs)

| Tab | Label | Icon (Lucide outline) | Opens | Notes |
|---|---|---|---|---|
| 1 | Explore | `compass` | **13** Home Feed | Default tab on launch |
| 2 | Messages | `message-circle` | **27** Chat List & Inbox | Unread badge |
| 3 | Wallet | `wallet` | **30** Recharge Store (tab-root variant) | Shows balance header and bundles; "Purchase History" link → 31 |
| 4 | Profile | `user` | **40** Profile & Settings | |

### 5.2 Host bottom bar (5 tabs, per PRD §7.1; see D-HOSTNAV)

| Tab | Label | Icon | Opens |
|---|---|---|---|
| 1 | Dashboard | `layout-dashboard` | **24** Host Dashboard |
| 2 | Messages | `message-circle` | **27** Chat List & Inbox |
| 3 | Calls | `phone` | **25** Host Call History |
| 4 | Earnings | `wallet` | **32** Host Earnings Wallet |
| 5 | Profile | `user` | **26** Host Profile & Rates |

### 5.3 Bar spec (PROPOSED)
- Height 64 plus `inset.bottom`. White `#FFFFFF`, 1 px `#EEF1F5` top border, no heavy shadow.
- Items share the width equally (4 → 97.5 px each; 5 → 78 px each). The whole column is the touch target (full height).
- Icon 24 above label 12/600, 4 apart, both centred. Active: icon and label Blue `#5B7CFA`. Inactive: `#8794A5`. No pill behind the active item, no filled icons.
- Messages badge: Coral `#E94B4B` circle, min 16 high, White Caption 12/600 text, capped "99+", placed with its left edge 6 px inside the icon's right edge and its top 4 px above the icon.
- The bar shows on 13, 27, 30 (tab root), 40, 24, 25, 32, 26. It is **hidden** on every pushed screen, every sheet and every call or media screen. A tab root screen opened from elsewhere (for example 30 from a low-balance prompt) uses the pushed variant: T1 top bar with back button, no bottom bar.
- Switching tabs keeps each tab's own scroll position and state.

## 6. Side drawer (screen 00.1)

Owner: **Girish**. Full spec in `02-girish.md`. Summary:
- Opens from the **avatar at the top-left of the Home Feed header (13)**, or by swiping from the left edge on 13. The host version opens from the avatar on 24. The drawer exists only on those two roots.
- Panel width = `drawer.width` (default 75%, see D-DRAWER). 25% scrim on the right showing the dimmed screen. Tap the scrim, swipe left, or press back to close.
- Content top to bottom: profile block (avatar 72, nickname, ID, balance pill, Edit profile) → menu → Log Out → app version.
- Every menu row goes to a Launch screen that exists. Rows for Retain/Grow screens are not shown.

## 7. Where the profile photo appears

| Where | Size | What a tap does |
|---|---|---|
| 13 Home Feed header, **top left** | 40 | Opens the side drawer (00.1) |
| 24 Host Dashboard header, top left | 40 | Opens the host side drawer (00.1 host variant) |
| 00.1 Drawer, profile block | 72 | → 40.1 Edit profile |
| 40 Profile & Settings, info card | 72 | → 40.1 Edit profile |
| 40.1 Edit profile | 72 with a 24 camera badge at its bottom-right | Opens the photo picker and 1:1 crop (component from 06) |
| 06 Basic Profile | 72 (see D-AVATAR) | Opens the photo picker and 1:1 crop |
| 27 chat list rows | 48 | Opens the thread (28) |
| 28 chat header | 40 | → 16 (host) |
| 13 host cards, 16 gallery, 17, 18 | Cover photo or blurred photo, not an avatar | See each screen |

Missing-photo fallback: a round avatar with the first letter of the nickname, Blue Tint bg `#EAF0FF`, Blue text. One fallback for the whole app.

## 8. Navigation map (the wiring)

Reading guide: `From → [trigger] → To`. "Back" always returns to the screen the user came from. "Link" means the app opens a support contact (email or form) because the real screen is not built at Launch.

### 8.1 Start-up and onboarding (Imtiyaz)
- **01** → [auto: valid session, user] → **13**; [auto: valid session, host] → **24**; [auto: status banned or suspended] → **56**; [auto: status deleting] → **03A**; [auto: new legal version] → **68** (blocking variant); [auto: offline, maintenance, force update, error] → **64**
- **01** → [Get Started] → **02**; [language icon] → **01.1**; [Terms / Privacy links] → **68**
- **01.1** → [choose language] → back to the caller (01 or 40)
- **02** → [Send Verification Code, only after the server accepts] → **03**; [back] → **01**; [Terms / Privacy text links] → **68**
- **03** → [Verify, new user] → **04**; [Verify, returning user] → **13** or **24**; [banned or suspended] → **56**; [deleting] → **03A**; [under-18 blocked] → **06.1**; [Change Number] → **02**; [back] → **02**
- **03A** → [Restore My Account] → **13** (or **24** for a host); [Continue with Deletion] → **01** (logged out); [Contact Support] → Link
- **04** → [Select, Confirm dialog] Male → **06**; Female → **05**; [back] → **03** is not allowed once a number is verified, so no back button
- **05** → [Explore as User] → **06**; [Become a Host & Earn] → **07**
- **06** → [Complete Setup] → **12**; [age under 18] → **06.1**
- **06.1** → [Read our policy] → **68**; [Contact Support] → Link; [Log Out] → **01**. No back
- **12** → [Grant Permissions] → system prompts, then **13**; [Not now] → **13**
- **07** → [Proceed with Selected Method] → **08**; [back] → **05**
- **08** → [Submit] → **09A**; [back] → **07**
- **09A** → [Continue] → **10**
- **10** → [Explore App as Guest User] → **13**; [push or live update: decision made] → **11**
- **11** (approved) → [Launch Host Dashboard] → **11A** first time, else **24**; (rejected) → [Re-apply Now] → **07**; (permanent reject) → Link
- **11A** → [Proceed to Dashboard] → **24**; [Terms link] → **68**

### 8.2 Shell and discovery (Girish)
- **00** → tab 1 → **13**; tab 2 → **27**; tab 3 → **30**; tab 4 → **40** (user). Host: **24**, **27**, **25**, **32**, **26**
- **13** → [avatar] → **00.1**; [diamond pill] → **30**; [search bar or filter icon] → **14**; [host card] → **16**; [banner] → **16** or **30** (direct link, no detail screen at Launch); [Quick Match button] → **13.1**
- **00.1** → see §8.3 and the drawer spec in `02-girish.md`
- **13.1** → [Start Matching] → **15**; [Recharge to continue] → **30**; [close] → **13**
- **14** → [Apply Filters] → **13** (filtered); [Reset]; [search result row] → **16**; [close] → **13**
- **15** → [match found] → **17**; [Cancel Match] → **13**; [30 s timeout] → "No hosts available" state of **15**, then **13**
- **16** → [Send Message] → **28**; [Voice Call] → **17** (or **30** if the balance is short); [Video Call] → **17** (or **30**); [overflow: Report or Block] → **39**; [back] → previous screen
- **17** → [host accepts, video] → **19**; [host accepts, voice] → **20**; [Cancel / Hang Up] → **16**; [30 s timeout] → "Host unavailable" state, then **16**
- **18** (host) → [Accept] → **19** or **20**; [Decline] → **24**
- **19** → [End Call] → **23**; [shield] → **39**; [chat drawer button] → text-chat drawer inside **19**; [flagged frame] → **38**; [low balance] → **22**; [Safety tips] → **59**
- **20** → [End Call] → **23**; [low balance] → **22**
- **22** → [Buy] → store payment, then **48** (compact in-call variant, the call keeps running); [dismiss] → call
- **23** → [Submit, Skip or close] → **13** (user) or **24** (host); [Add Friend / Add to Favorites] → toggles in place
- **38** → [I understand] → back to **19** (remote video stays blurred); [call ended by the system] → **23**; [confirmed violation] → **57** afterwards
- **39** → [Submit Report & Block] → confirmation state of **39**, then the previous screen. Blocked person appears in **41**
- **27** → [thread row] → **28**; [Requests tab, Accept] → **28**; [System Notices row] → target named in the notice; [tab bar] → **00**
- **28** → [back] → **27**; [header name or avatar] → **16**; [call buttons] → **17**; [overflow: View profile] → **16**; [overflow: Report] → **39**; [Recharge CTA in the quota banner] → **30**
- **30** → [bundle] → store payment sheet, then **48**; [Purchase History] → **31**; [back, when pushed] → previous
- **48** → [Continue] → where the user came from (call, **16**, **13** or **30**); [View receipt] → **31**; [Try again] → **30**; [Contact support] → Link

### 8.3 Side drawer destinations (user)
**00.1** → [avatar block or Edit profile] → **40.1**; [balance pill] → **30**; [Recharge Diamonds] → **30**; [Transaction History] → **31**; [Blocked Users] → **41**; [Notifications] → **60**; [Safety Center] → **59**; [Help Center] → **65**; [Language] → **01.1**; [About Frndu] → **63**; [Profile & Settings] → **40**; [Switch to Host mode, approved hosts only] → **24**; [Log Out] → logout dialog (state of **40**), then **01**

### 8.4 Host side and wallet (Imtiyaz and Abid)
- **24** → [avatar] → **00.1** (host variant); [quick link: Call history] → **25**; [quick link: Earnings] → **32**; [quick link: Profile & rates] → **26**; [Go online blocked by a missing item] → "Before you go online" sheet (state of **24**) → **12** (permissions) / **09A** (languages) / **11A** (terms)
- **25** → [row] → call detail (sheet, state of **25**)
- **26** → [Save] → stays on **26** with a toast
- **32** → [Request Cash Out] → **33** if no payout method; **51** if KYC is not verified; else **34**; [KYC chip] → **51**; [withdrawal history link] → **35**
- **33** → [Submit] → **51**
- **51** → [Complete KYC or Re-upload] → inline upload (state of **51**); [edit payout details] → **33**; [back to wallet] → **32**; [Contact support] → Link
- **34** → [Confirm Withdrawal] → **34.1**; success → **35**; [KYC not verified] → **51** (screen 34 is unreachable unless verified)
- **34.1** → [verified] → continues the caller's action; [cancel] → caller
- **35** → [row] → payout detail (sheet, state of **35**)

### 8.5 Safety, settings, system (Abid)
- **40** → [avatar or Edit profile] → **40.1**; [Language] → **01.1**; [Notification Preferences] → **60**; [Purchase History] → **31**; [Blocked Users] → **41**; [Safety Center] → **59**; [Help & Support] → **65**; [About & App Info] → **63**; [Terms, Privacy, Guidelines, Refund Policy] → **68**; [Log Out] → confirm dialog, then **01**; [Delete Account] → **42**; [Switch to Host mode, approved hosts only] → **24**
- **40.1** → [Save] → **40**; [photo] → photo picker and crop; [back with unsaved changes] → discard dialog
- **41** → [Unblock] → confirm dialog, row removed
- **42** → [Permanently Delete Account] → **34.1**; success → logged out → **01**
- **56** → [Contact Support] → Link; [Community Guidelines] → **68**; [Log Out] → **01**. No other screen is reachable
- **57** → [I Understand] → previous flow (**13** or **24**); [Community guidelines] → **59**; [Disagree? Appeal] → Link
- **59** → [Block list link] → **41**; [Community Guidelines] → **68**; [Report an emergency] → Link (safety category); the "how to report" text points to the profile, call and chat menus (the report sheet **39** needs a person, so there is no direct link from here)
- **60** → [Notifications are off banner, Open Settings] → system settings
- **63** → [Check for update] → store or "You're up to date"; [legal links] → **68**
- **64** → [Retry] → previous screen; [Update Now] → store
- **65** → [Contact Support] → Link
- **68** → [Accept & Continue, blocking variant] → the flow that opened it; [back, normal variant] → previous

### 8.6 Not built at Launch (hide the entry)
Gift button and Request Video (19, 20), notification bell (13, 24), Favorites row and list (13, 43), banner detail (46), report-a-charge link (23, 31), Purchases-tab extras, Schedule link (24), Reviews, Levels, Followers, Analytics, Leaderboard quick links (24), first-recharge ribbon and promo field (30), UPI and card payment options (30), voice verification card (07), appeal form (56), attachment menu (28), Documents tab (35), ticket screens (66, 67), My Reports (58), Refer & Earn (47), Privacy & Security (61), Change Phone (62), Earn with Us and Switch to Normal User (36, 37, 55), dark/light toggle (D-THEME).

## 9. Shared components and who designs them

Each is designed **once** by its owner, published to the shared library, and reused. The owner delivers the component before the screens that depend on it are finished. Use only tokens from `design.md`.

| Component | Owner | Used on |
|---|---|---|
| TopBar (T1 to T4), back button, close button | **Girish** (with screen 00) | Everything |
| BottomNavigation (user, host) | **Girish** | 13, 27, 30, 40, 24, 25, 32, 26 |
| SideDrawer | **Girish** | 13, 24 |
| Host card, StatusBadge (Online/Busy/Offline), DiamondPill and diamond glyph, RatingStars, SegmentedTabs | **Girish** | 13, 14, 16, 23, 27, 28, 30 and more |
| Call controls, in-call overlays, waveform, incoming-call overlay | **Girish** | 17 to 20, 22, 23, 38 |
| PrimaryButton, Secondary, Destructive, Ghost, Input, OTP field, Card, Avatar, BottomSheet, Dialog (as in `design.md`) | **Imtiyaz** builds the master set with the auth screens; all others reuse | Everything |
| Selectable card (Male/Female, verification method), checkbox, date picker, chip multi-select (languages) | **Imtiyaz** | 04, 05, 06, 07, 09A, 11A, 14, 40.1 |
| Photo picker and 1:1 crop | **Imtiyaz** | 06, 40.1, 26 |
| Camera viewfinder and progress ring, countdown | **Imtiyaz** | 08, 15, 18, 22 |
| Switch and Slider | **Imtiyaz** (first used on 24 and 26) | 14, 24, 26, 60 |
| PersistentBanner, Toast | **Imtiyaz** | Everywhere |
| ListRow and MenuRow, Accordion (FAQ), Timeline, Stepper, StatusPill | **Abid** | 31, 32, 35, 40, 41, 51, 60, 65 |

Rules for shared components: one name, variants not copies, all states drawn, spacing and sizes exactly as in §3. Nobody re-draws a component they do not own. If you need a change, ask the owner and the Project owner.

## 10. Hand-off and review

- Deliver per screen: all states listed in your file at 390 × 844, spot checks at 360 × 800 and 430 × 932, a long-text version, a Hindi version, and the keyboard-open version on any form.
- Name frames `{ID}_{Screen name}_{State}`. Add an annotation on each frame with the navigation target of every tappable element (use the screen numbers from §8).
- Before you hand over, run the checklist: (1) only tokens from `design.md`; (2) top bar and back button come from `TopBar`, untouched; (3) margins 24; (4) one primary button; (5) every state drawn; (6) touch targets at least 44; (7) navigation annotated; (8) no feature that is listed in §8.6.
- Review: the Project owner (or the person they name) checks each delivery against the checklist and against neighbouring screens. A delivery that breaks the rules is returned with the rule number.
- Questions you cannot answer from these documents go in a "Questions for the Project owner" list in your hand-off. Do not guess.

## 11. Differences from `PRD.md` (for approval)

1. Six new screens: **00** App Shell, **00.1** Side Drawer, **01.1** Language Sheet, **06.1** Under-18 Blocked (the PRD treats it as a state of 06), **34.1** Re-authentication Sheet (needed by 34 and 42), **40.1** Edit Profile (PRD 40 lists "edit profile" without a screen).
2. The side drawer is new. `PRD.md` has a Profile tab with the menu in 40. The drawer gives shortcuts to the same destinations; menus in 00.1 and 40 must use the same MenuRow component and labels.
3. The Wallet tab for users opens 30 (Recharge Store). The PRD describes the tab as "balance, history, store" but has no separate wallet overview screen.
4. A search bar row is added under the Home header (13) as the entry to 14. The PRD does not say where the entry is.
5. On 13 the diamond pill and the "+" are one control (a pill with a plus inside) that opens 30.
6. Host bottom bar has 5 tabs (PRD §7.1). See D-HOSTNAV.
7. At Launch the Recharge Store (30) shows store billing only, as in the PRD phase notes.
8. 16 has three bottom actions (Message, Voice, Video) against the rule of one primary CTA. It is flagged in `PRD.md` §16.3. Treat Voice and Video as the two primary actions of equal weight and Message as secondary until the Project owner decides.
