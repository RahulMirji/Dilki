# Design tasks: Girish (app shell, discovery, calls, chat, recharge)

| Field | Value |
|---|---|
| Designer | Girish |
| Screens | 19: 00 NEW, 00.1 NEW, 13, 13.1, 14, 15, 16, 17, 18, 19, 20, 22, 23, 27, 28, 30, 48, 38, 39 |
| Journey | The app shell (bottom navigation and side drawer), then the core loop: find a host, call, chat, recharge, report |
| Read first | `00-shared-rules-and-navigation-map.md` (layout constants §3, shell §5, drawer §6, navigation map §8, shared components §9) |
| Source | `PRD.md` §5, §7.1, §7.2, §7.5 to §7.9, §8.3, §8.4; `design.md` |
| Status | Not started. No dates set |

## Non-negotiable rules (read before you open the design tool)

These rules apply to every frame you deliver. If a frame breaks one of them it is sent back, no matter how good it looks. The single source of truth is `docs/design.md`. Where this document adds a measurement that `design.md` does not have, it is marked **PROPOSED** and is waiting for the Project owner to approve (see `00-shared-rules-and-navigation-map.md` §4). If the two ever disagree, `design.md` wins.

1. **Colors: only these.** Blue `#5B7CFA`, Coral `#E94B4B`, Cream `#FFF4D6`, Navy `#10233F`, Slate `#66758A`, White `#FFFFFF`, Blue Tint `#EAF0FF`, Coral Tint `#FDE8E8`, Cream Surface `#FFF9EA`, Tertiary `#8794A5`, Disabled text `#B8C0CB`, Placeholder `#9AA6B5`, Border `#E2E7EF`, Card border `#EEF1F5`, Skeleton `#E9EDF3`, Disabled button `#D8DDE5`, Success `#21A366`, Warning `#E6A21A`, Error `#D9363E`. No pure black. No colour picked by eye. No new tints.
2. **Font: Plus Jakarta Sans only**, weights 400, 500, 600, 700. Use the named styles (Display, H1 to H4, Body Large, Body, Body Medium, Label, Caption, Button, Notice). Do not invent a size.
3. **Spacing: the 4 px grid only**: 4, 8, 12, 16, 20, 24, 32, 40, 48, 56, 64, 80. No 13, 19, 27 or 31.
4. **Screen side margin is 24 px on both sides, on every screen.** Headings, inputs, cards and buttons share that edge.
5. **Radius: only** 8, 12, 16, 20, 24, 999 (OTP box 14 and chat bubble 18 are the two documented exceptions).
6. **The back button is the same on every screen that has one.** Use the shared TopBar component. Do not redraw it, nudge it, or "optically align" it by 1 or 2 px. Exact placement: see §"Top bar and back button" in `00-shared-rules-and-navigation-map.md` §3.2. Same for the close (X) button, the title and the right action.
7. **One primary button per screen.** Height 56, radius 16, label Button style. Pinned to the bottom action area exactly as in §3.4 of the shared file.
8. **Icons: Lucide, outline, 2 px stroke, 24 px** (20 px only for small inline icons). Do not mix in filled Material icons.
9. **Touch targets are at least 44 × 44, preferably 48 × 48**, even when the icon is smaller.
10. **Reuse before you create.** Use the components in the shared library. No `ButtonV2` or `NewCard`. A component that is new to the system must be raised with the Project owner first. Components marked with an owner in the shared file are designed once by that owner, then reused by everyone.
11. **Design every state listed for your screen** (loading, empty, error, offline, disabled, and the screen-specific ones). A happy-path frame alone is not a delivery.
12. **Frames:** 390 × 844 is the master. Also check 360 × 800, 412 × 915 and 430 × 932. Test long names, long Hindi/Tamil/Telugu text, missing photos and large numbers. Never set text in fixed-width boxes.
13. **Copy:** use the copy given here. Where it says *(proposed copy)*, it can be improved, but keep it warm, short, human, and never blame the user.
14. **Do not invent product behaviour.** If something is not specified, write it under "Questions for the Project owner" in your hand-off. Do not guess.
15. **Naming:** frames are named `{ID}_{Screen name}_{State}` (for example `13_Home_Feed_Default`). Components are named once and never copied.

## Shared components you own (deliver these first, the other designers wait for them)

1. **TopBar** (T1 Standard, T2 Tab root, T3 Media, T4 Sheet) with the back button and the close button, exactly as in the shared file §3.2. Every other screen in the app uses your component. Do not ship a different bar on any of your own screens.
2. **BottomNavigation**, user (4 tabs) and host (5 tabs).
3. **SideDrawer**.
4. **Host card**, **StatusBadge** (Online, Busy, Offline), **DiamondPill** and the **diamond glyph** (one asset, used in every screen), **RatingStars**, **SegmentedTabs**.
5. **Call controls** (round buttons, End button), in-call overlays, waveform, incoming-call overlay.

## Components you reuse from others
Buttons, Input, Card, Avatar, BottomSheet, Dialog, chips, Switch, Slider, Toast, PersistentBanner, countdown (Imtiyaz); ListRow, MenuRow, StatusPill (Abid).

## Second right-hand action
Some of your screens (16, 28) need two icons in the top bar. The first right slot is defined in the shared file (48 × 48, right edge at x = 378). The **second slot** sits 48 to its left (hit area right edge at x = 330, icon right edge at x = 318). Never use a third slot on a T1 bar; use the overflow menu instead. (Screen 28 has a documented exception, below.)

## Suggested order
00 and 00.1 first, because every other screen depends on the bar, the navigation and the TopBar. Then 13, 13.1, 14, 16, 30, 48. Then calls 15, 17, 18, 19, 20, 22, 23, 38. Then 27, 28, 39.

---

## Screen 00 (NEW): App Shell and Bottom Navigation

| | |
|---|---|
| What it is | Not a page with content. It is the frame that holds the four user tabs and the five host tabs, plus the TopBar variants |
| Opens | User: Explore → **13**, Messages → **27**, Wallet → **30**, Profile → **40**. Host: Dashboard → **24**, Messages → **27**, Calls → **25**, Earnings → **32**, Profile → **26** |
| Deliverables | The BottomNavigation component, the four TopBar variants, and one frame per tab showing the shell around a placeholder |

Bottom navigation, top to bottom inside the bar (exact spec in the shared file §5.3)
1. 1 px `#EEF1F5` top border, White background, height 64 plus the device bottom inset.
2. Each tab is a full-height column of equal width (user 97.5 each; host 78 each) and is the touch target.
3. Icon 24 (Lucide outline, 2 px), then 4 gap, then label 12/600.
4. Active: icon and label Blue `#5B7CFA`. Inactive: `#8794A5`. No pill behind the active tab. No filled icons.
5. Messages badge: Coral circle, min 16 high, White Caption 12/600, "99+" cap.

User tabs: Explore (`compass`), Messages (`message-circle`), Wallet (`wallet`), Profile (`user`).
Host tabs: Dashboard (`layout-dashboard`), Messages (`message-circle`), Calls (`phone`), Earnings (`wallet`), Profile (`user`).

When the bar is visible: on the tab root screens only (13, 27, 30 tab-root, 40, 24, 25, 32, 26). It is hidden on pushed screens, sheets, call screens and camera screens. Tab root screens opened from somewhere else (for example 30 from a call) use the pushed variant: T1 TopBar with back, no bar.

TopBar frames to deliver
- T1 Standard: back + centred H4 title + optional right action. Show with and without title and with one and two right actions.
- T2 Tab root: left-aligned H2 title at x = 24, optional right actions.
- T3 Media: back/close with the 48 circle (Navy at 40%) behind it.
- T4 Sheet: grab handle and the close position.
- A "ruler" frame that overlays the exact positions (back icon left edge x = 24, hit area 48 × 48 starting at x = 12, bar height 56, right action right edge x = 366) so the other designers can check themselves.

States to design: each tab active (user 4 frames, host 5 frames); badge with 0, 1 digit, 2 digits, "99+"; long label check (Hindi and Tamil labels at 360 width, labels wrap to no more than one line; shorten if needed); pressed state; the bar with the on-screen keyboard (hidden).

---

## Screen 00.1 (NEW): Side Drawer

| | |
|---|---|
| Entry from | **13** (avatar at top-left, or swipe from the left edge). Host variant: **24** (avatar at top-left) |
| Goes to | See the table below |
| Width | `drawer.width` = 75% of the screen (292 at 390, max 320). The remaining 25% on the right is the dimmed scrim showing the screen underneath. **The brief asked for 25%; see D-DRAWER in the shared file §4. Build the width as a single variable.** |

Layout, top to bottom (panel background White)
1. Safe area top. Background of the profile block is Cream Surface `#FFF9EA`, padding 24.
2. Avatar 72 (tap → **40.1**). 12 gap.
3. Nickname H3 22/700 Navy (one line, ellipsis). 4 gap.
4. User ID Caption 12/500 Slate "ID: 4821930" with a copy icon 20 (44 touch area; shows a toast "ID copied").
5. 12 gap, DiamondPill (diamond glyph + balance; tap → **30**). Host variant: "Available 💎 balance" pill → **32**.
6. 12 gap, ghost link "Edit profile" (Label 14/600 Blue) → **40.1**.
7. Divider 1 px `#E2E7EF`.
8. Menu (MenuRow from Abid's set: height 56, 24 side padding, Lucide icon 24 + Body Medium 15/500 Navy label; pressed state Blue Tint). User order:

| Row | Icon | Opens |
|---|---|---|
| Profile & Settings | `user` | **40** |
| Recharge Diamonds | `gem` | **30** |
| Transaction History | `receipt` | **31** |
| Blocked Users | `user-x` | **41** |
| Notifications | `bell` | **60** |
| Language | `languages` | **01.1** |
| Safety Center | `shield-check` | **59** |
| Help Center | `life-buoy` | **65** |
| About Frndu | `info` | **63** |

   Groups are separated by a 1 px divider with 8 padding: (Profile & Settings, Recharge, Transaction History) | (Blocked Users, Notifications, Language) | (Safety Center, Help Center, About).
9. Host variant order: Profile & Settings → **40**, Earnings → **32**, Call History → **25**, Notifications → **60**, Language → **01.1**, Safety Center → **59**, Help Center → **65**, About Frndu → **63**. At the top of the menu, one extra row for approved hosts: "Switch to User view" → **13** (in the user drawer of an approved host: "Switch to Host mode" → **24**).
10. Pinned to the bottom: Log Out row (`log-out` icon, label Navy; opens the confirm dialog described on **40**, then **01**), 12 gap, app version Caption 12 Slate "Frndu v1.0.0". Bottom padding = device bottom inset + 16.

Behaviour to show in frames
- Closed → opening (the panel slides in over 250 to 350 ms, scrim fades in) → open → closing.
- Open from 13 and open from 24 (host variant).
- Row pressed state, long nickname, long Hindi labels (labels wrap to two lines at most; row grows to 64).
- Short screens (360 × 640) where the menu must scroll while the Log Out row stays reachable.
- Guest user waiting for host verification (the persistent banner is under the screen, not in the drawer).
- The drawer never shows Retain/Grow destinations (Favorites, Call History for users, Refer & Earn, My Reports, My Tickets, Earn with Us).

Notes
- Same labels and icons as the Profile screen 40. Both use the same MenuRow component so the two lists cannot drift apart.
- Close: tap the scrim, swipe the panel left, or the system back gesture.

---

## Screen 13: Home Feed (user tab 1, "Explore")

| | |
|---|---|
| Entry from | **01**, **03**, **12**, **10** (guest), **23**, bottom bar tab 1 |
| Goes to | Avatar → **00.1**; diamond pill → **30**; search bar or filter icon → **14**; host card → **16**; banner → **16** or **30** (direct link only); Quick Match button → **13.1**; bottom bar → **27**, **30**, **40** |
| Top bar | T2 Tab root, custom row: Avatar 40 at x = 24 (left); DiamondPill on the right, right edge at x = 366 |
| Bottom bar | User bar, tab 1 active |
| Canvas | Cream |

Layout, top to bottom
1. Header row (56): Avatar 40 on the left. On the right the DiamondPill: height 40 (hit area expanded to 44), radius 999, Blue Tint background, diamond glyph 20 + balance (Label 14/600 Navy) + a Lucide `plus` 20 in Blue. The whole pill opens 30. **No bell at Launch.**
2. 12 gap, search row: Input-style field, read-only, height 56, `search` icon 20, placeholder "Search by name or Host ID" (`#9AA6B5`), and on the right a `sliders-horizontal` icon 24. Tap anywhere opens **14**. A small Coral count badge on the icon when filters are active.
3. 16 gap, banner carousel: 342 × 140, radius 20, images from the server, dots 8 px (active Blue, inactive `#E2E7EF`) 12 under the carousel. Auto-scrolls every 4 s; pauses while touched. Tapping a banner goes straight to its link (a host profile or the recharge store). There is no banner detail screen at Launch.
4. 16 gap, category tabs, horizontally scrollable, chip height 40: Popular, New, Video Hosts, Audio Hosts, Nearby. Selected chip Blue background and white text; others Blue Tint. **Nearby may be cut from Launch (`tasks.md` T-31).** Design the row with and without it.
5. 16 gap, two-column host grid, card width 165, gap 12 both ways. Host card (you own it): cover photo 165 × 206 on top (radius 16 top corners); StatusBadge top-left on the photo (Online green `#21A366` dot + "Online"; Busy: see D-COLOUR in the shared file) ; country flag 20 top-right on the photo; below the photo a White info area (padding 12, radius 16 bottom corners, 1 px `#EEF1F5` border): nickname Body Medium 15/500 Navy (one line), 4 gap, language tags Caption 12/500 Slate ("Hindi · English", max two then "+1"), 8 gap, rates row: `phone` 16 + diamond 16 + "40" and `video` 16 + diamond 16 + "80" in Caption 12/600 Navy. A mode the host has switched off shows its rate in Disabled text `#B8C0CB`.
6. **Quick Match button** (the one primary action of this screen): an extended button, height 56, radius 999, Coral `#E94B4B`, Lucide `radar` 24 + label "Quick Match" (Button 16/700, white). Floating, right edge at x = 366, 16 above the bottom bar's top border. Medium shadow. Opens **13.1**.
7. The feed scrolls under the Quick Match button; leave 88 px of bottom padding in the list so the last card is never hidden.

States to design
- Loading (skeleton cards `#E9EDF3`, banner skeleton, no shimmer longer than needed).
- Loaded; filters active (badge on the filter icon); load more (spinner row); pull-to-refresh.
- Empty: "No hosts available right now. Try Quick Match." with the Quick Match button as the action.
- Offline: cached cards plus an offline persistent banner.
- Guest waiting for host verification: persistent banner "Host verification in progress" (component from Imtiyaz) under the header.
- Balance 0 and balance 5-digit (pill growth, no clipping).
- Status change on a visible card (Online to Busy): no flicker; a 200 ms cross-fade only.
- Long nickname, long language tags, missing cover photo (placeholder on Blue Tint).
- Hindi version.

Not at Launch: Favorites row, notification bell, banner detail screen.

---

## Screen 13.1: Quick Match Picker (bottom sheet over 13)

| | |
|---|---|
| Entry from | **13** Quick Match button |
| Goes to | Start Matching → **15**; Recharge to continue → **30**; close or swipe down → **13** |
| Type | Bottom sheet, White, top radius 24, over the dimmed 13 (the bottom bar is covered) |

Layout, top to bottom
1. Grab handle.
2. Title H3 "How do you want to talk?"
3. 16 gap, two mode cards side by side (165 × 128, radius 16, padding 16, gap 12): icon container 48 (`phone` / `video`, Blue Tint, Blue icon), title H4 ("Voice", "Video"), Caption Slate "from 30 💎/min" / "from 60 💎/min". The last used mode is preselected (Blue Tint background, 2 px Blue border, check badge 24, same style as 04). A mode with few hosts online shows the Caption "Few hosts online" in Warning text (still selectable).
4. 16 gap, hint line Notice 13 Slate with the diamond glyph: "Your balance covers about 12 min."
5. 16 gap, toggle row: label Body Medium Navy "Match my languages first", Switch on the right (default on).
6. 24 gap, primary button "Start Matching".

States: voice selected / video selected; balance too low (hint in Warning style "You need at least 1 minute of balance." and the button label becomes "Recharge to continue" → 30); few hosts online; loading prices; offline (button disabled, offline banner); sheet dismissed.

---

## Screen 14: Filter & Search (bottom sheet over 13)

| | |
|---|---|
| Entry from | **13** (search row or filter icon) |
| Goes to | Apply Filters → **13** (filtered feed); a search result → **16**; close → **13** |
| Type | Bottom sheet, 90% height, White |

Layout, top to bottom
1. Grab handle, then a title row: H3 "Search & filters" and a close (X) in the right slot position.
2. 16 gap, search Input 56 with `search` icon, placeholder "Search by name or Host ID". Focusing it switches the sheet body to the results list (see below).
3. 24 gap, **Call mode**: label Label 14/600; segmented tabs (3 options, height 48, radius 12): All, Video Only, Voice Only.
4. 24 gap, **Language**: label; multi-select chips (same as 06), with "Show all" if long.
5. 24 gap, **Price per minute**: label and a value text "30 to 200 💎"; a two-thumb Slider (30 to 200; thumbs 24; fill Blue; track `#E2E7EF`).
6. 24 gap, **Host rating**: chips Any, 4.0+, 4.5+, 4.8+ (single select).
7. 24 gap, **Recent searches** (max 10): rows 56 high with `clock` icon 20, text Body, and a `x` 20 to remove; "Clear all" link in the title row (Label 14/600 Blue).
8. Bottom action area: primary "Apply Filters"; 12; ghost "Reset Filters".

Search results (replaces steps 3 to 7 while typing): list rows 72 high: Avatar 48, nickname Body Medium, Host ID Caption, StatusBadge on the right; tap → **16**. Results never include hosts that do not support the selected mode.

States: default, filters changed, nothing selected (Reset disabled), searching (skeleton rows), results, no results ("No hosts found. Try another name or Host ID."), offline, error.

---

## Screen 15: Matching Radar

| | |
|---|---|
| Entry from | **13.1** Start Matching |
| Goes to | A host is found → **17**; Cancel Match → **13**; 30 s timeout → "No hosts available" state, then **13** |
| Top bar | None. The Cancel button is the only exit |
| Canvas | Cream |

Layout, top to bottom
1. 16 gap under the safe area, mode badge centred (pill, Blue Tint, Blue text Label 14/600, icon `video` or `phone`): "Video match" / "Voice match".
2. Centre of the screen: sonar animation: three concentric rings (strokes 2 px in Blue at decreasing opacity) expanding from the centre, the user's Avatar 72 in the middle, and small placeholder avatars 40 orbiting (decorative, not real hosts).
3. Under the animation, 32 gap: H3 "Matching with available host…" centred; 8, Body Slate "This usually takes a few seconds."
4. Bottom action area: secondary button "Cancel Match".

States: searching; "Still looking…" after 10 s; **no hosts available** (30 s): illustration, H2 "No hosts available right now", Body Slate "Try again in a moment.", primary "Try again", ghost "Back to home"; cancelled (brief); reduced-motion (rings static, no orbit); offline.

---

## Screen 16: Host Public Profile

| | |
|---|---|
| Entry from | **13** (card, banner), **14**, **28** (header), **17** (cancel), **23** and presence links (later) |
| Goes to | Send Message → **28**; Voice Call → **17** (or **30** if the balance is short); Video Call → **17** (or **30**); overflow Report or Block → **39**; back → previous |
| Top bar | T3 Media over the photo: back at the standard position; right slot 1: overflow (`more-vertical`); right slot 2: heart (Add to Favorites, toggle, filled Coral when on) |
| Canvas | Cream; no bottom navigation |

Layout, top to bottom
1. Photo gallery carousel, full width, 390 × 440, extends behind the status bar. Page dots (8 px) bottom-centre. A pill button "Play intro" (`play` 20, White text on Navy 40%) bottom-left plays the short intro video inline.
2. White panel overlapping the photo by 24, top radius 24, padding 24: name H2 + `badge-check` 24 Blue (verified); 4 gap; Host ID Caption Slate; StatusBadge on the right.
3. 16 gap, facts row: age, country flag + country, languages count. Caption Slate with icons 20.
4. 16 gap, stats row of 3 equal columns: rating (star 20 + "4.8" H4 + "(120)" Caption), total talk time ("320 h"), followers ("1.2K"). Dividers 1 px `#E2E7EF`.
5. 24 gap, bio Body Slate (3 lines, then "Read more" Label 14/600 Blue).
6. 16 gap, language chips (read-only, Blue Tint).
7. 24 gap, pricing cards side by side (165 × 88, radius 16): Voice: `phone` icon, "Voice", diamond + "40/min"; Video: `video`, "Video", diamond + "80/min". A mode the host has switched off is greyed (Disabled text on White) with Caption "Not available right now".
8. 24 gap, **Reviews**: H4 "Reviews", rating summary (big number H1 + stars) and five distribution bars 5 to 1 (bar 8 high, radius 999, track `#E9EDF3`, fill Blue, count on the right). Then review rows: Avatar 40, nickname Body Medium, stars 16, text Body (3 lines), date Caption. "Show more" loads the next page. (No host reply, no report-review at Launch.)
9. Sticky bottom bar (White, 1 px `#EEF1F5` top border, padding 16 × 24, plus bottom inset): a 56 × 56 icon button for Message (`message-circle`, Secondary style with a 1 px `#E2E7EF` border), then two equal buttons (131 wide, 56 high) "Voice" with `phone` and "Video" with `video`. **PRD §16.3 flags three CTAs as breaking "one primary".** Draw it as above (Voice and Video primary at equal weight, Message secondary) and propose any alternative in your questions.

States to design
- Loading (skeleton), loaded, long bio, 0 reviews ("No reviews yet"), missing photos (placeholder on Blue Tint).
- Heart on and off.
- Host Online (buttons enabled), Busy and Offline (call buttons disabled, a Caption "Host is offline right now" above the bar), a mode off (that button disabled), chat off (Message disabled, tooltip toast "This host isn't accepting messages").
- Balance too low: tapping Voice or Video opens **30** (pushed). Show the small toast "Recharge to call" that appears first.
- Overflow sheet: "Report" and "Block" rows (Block opens **39**).
- Offline, error.

---

## Screen 17: Outbound Ringing

| | |
|---|---|
| Entry from | **16** (Voice or Video), **28** header call buttons, **15** (match found) |
| Goes to | Host accepts → **19** (video) or **20** (voice); Cancel / Hang Up → **16** (or **13** if started from Quick Match); 30 s timeout → "Host unavailable" state |
| Top bar | None |
| Canvas | The host photo, full screen, heavily blurred, with a Navy 40% scrim; all text White |

Layout, top to bottom
1. 16 gap under the safe area, mode badge centred (pill, White 20% on the scrim, White text, icon `video`/`phone`): "Video call" / "Voice call".
2. Centre: host Avatar 72 with two pulsing rings (White, 2 px). 24 gap, H2 White "Calling Priya…".
3. 12 gap, Body White centred: "80 💎/min, charged from pickup." (billing reminder)
4. Bottom: red round button 72 (Error `#D9363E`, `phone-off` icon White), label Caption White "Cancel" underneath. 24 above the bottom inset.

States: ringing; connecting ("Connecting…") after the host accepts; **host unavailable** (30 s): H2 "Host unavailable", Body "You weren't charged.", primary "Back to profile"; host became busy ("Priya is on another call"); your connection dropped; offline.

---

## Screen 18: Incoming Call (host side)

| | |
|---|---|
| Entry from | A caller rings the host (push or live). Also the full-screen alert on a locked phone, which is the operating system's own call screen (iOS CallKit, Android full-screen) and is not designed here |
| Goes to | Swipe to accept → **19** (video) or **20** (voice); Decline → **24** |
| Top bar | None |
| Canvas | Cream with the organic shapes |

Layout, top to bottom
1. 40 gap under the safe area, type tag pill (Blue Tint, Blue text): "Incoming Video Call" / "Incoming Voice Call".
2. 32 gap, caller card (White, radius 24, padding 24, centred): Avatar 72; 12 gap; username H2; 8 gap; level or recharge badge pill (Caption 12/600). Around the avatar a 30 s countdown ring (Blue) with the remaining seconds below the card (Label 14/600 Slate).
3. Bottom: swipe-to-accept track: 342 × 64, radius 999, Blue Tint, label "Swipe to accept" centred Label 14/600 Blue; thumb 56 circle Success `#21A366` with `phone` icon White at the left end. 24 gap, then a red round button 56 (Error, `phone-off`) with Caption "Decline" under it.

States: video and voice variants; countdown at 30, 10, 3 seconds; accept in progress; auto-declined (30 s); host auto-set to Offline after 3 unattended calls (this appears later as a banner on 24); camera permission missing for a video call (the dialog from screen 12).

Notes: no ringtone or vibration visuals are needed. No Request Video modal at Launch.

---

## Screen 19: Video Call

| | |
|---|---|
| Entry from | **17** (caller), **18** (host) |
| Goes to | End Call → **23**; shield → small sheet with "Report or block" → **39** and "Safety tips" → **59**; chat button → text chat drawer (state of 19); flagged frame → **38**; low balance → **22** |
| Top bar | None. Top-left and top-right hold the call pills and the shield |
| Canvas | The remote video, full screen |

Layout, top to bottom
1. Top row (below the safe area, 16 gap, 24 side margin): left, two pills stacked or side by side (Navy 40% background, White text, radius 999, height 32): call duration "03:25" and the ticker "-80 💎/min". Right: the shield button (48 circle, Navy 40%, `shield` icon 24 White), right edge at x = 366.
2. Local video (PiP) 96 × 128, radius 16, 2 px White border, 24 from the right edge, below the top row. It can be dragged and snaps to the four corners with 24 px margins.
3. Bottom control row, 24 above the bottom inset: five round buttons placed directly over the video (no bar behind them), 12 apart. The first four: Mute (`mic` / `mic-off`), Flip camera (`camera`), Video on or off (`video` / `video-off`), Chat (`message-circle`), each 56 with a White 20% background and White icon. The fifth is End Call: 64, Error red, `phone-off`. Total width 336, centred. **No Gift button at Launch.**

Text chat drawer (state of 19): a bottom sheet at 50% height over the video with the last messages, same bubbles as 28 and a one-line composer. Closing returns to full video.

States to design
- Connected; muted; camera off (your PiP shows your Avatar); remote camera off (centre Avatar 72 and Caption White "Priya turned off the camera").
- Low-balance banner at the top (PersistentBanner, low-balance style) and the **22** sheet; zero-balance countdown "Your call will end in 0:12 unless you add diamonds".
- Weak connection prompt: "Your connection is weak. Switch to audio only?" with two buttons.
- Reconnecting overlay up to 10 s: "Reconnecting…" over a dimmed video; then the call ends and goes to 23.
- Moderation blur (the overlay is screen 38).
- Screen-recording warning where the phone allows it (small banner).
- Shield sheet open; chat drawer open.
- Portrait only. Check the layout on 360 × 800 so the controls never overlap the PiP.

---

## Screen 20: Voice Call

| | |
|---|---|
| Entry from | **17**, **18** |
| Goes to | End Call → **23**; low balance → **22** |
| Top bar | None |
| Canvas | Cream with the organic shapes |

Layout, top to bottom
1. Top row: duration pill and ticker pill (Blue Tint background, Navy text, Label 14/600), left aligned at x = 24.
2. Centre: the two parties' Avatars 72 side by side with an animated waveform between them (Blue lines, 2 px, calm motion); names under them (H4). A small muted icon appears under whoever is muted.
3. Bottom control row, 24 above the bottom inset: Speaker (`volume-2`), Mute (`mic`/`mic-off`), each 56 circle (Blue Tint, Blue icon; active state Blue with white icon); End Call 64 (Error red). **No Gift button and no Request Video at Launch.**

States: connected; muted; speaker on; headset or Bluetooth connected (small badge); low-balance banner and countdown; reconnecting; the host muted the call; reduced motion (static waveform).

---

## Screen 22: Low Balance Drawer

| | |
|---|---|
| Entry from | During **19** or **20** when the remaining balance is under about 2 minutes |
| Goes to | Buy → store payment, then **48** (compact in-call variant); "See all bundles" → **30** (pushed, the call keeps running); dismiss → the call |
| Type | A PersistentBanner in the call plus a bottom sheet |

Layout, top to bottom
1. Banner in the call (under the top row): low-balance banner style (shared file §3.6): Warning icon + "Running low on diamonds."
2. Tapping the banner, or reaching the limit, opens the sheet: grab handle, title H3 "Add diamonds to keep talking", Body Slate "You have about 1 minute left."
3. 16 gap, two or three micro-bundle cards (full width, height 72, radius 16): diamond glyph + amount H3 ("50"), price chip on the right (Blue pill, "$0.49" in the PRD example; prices are placeholders from the Client). The whole card is tappable and starts the store purchase.
4. 16 gap, ghost link "See all bundles" → **30**.

States: banner only; sheet open; purchasing (spinner on the tapped card, others disabled); success (sheet closes, toast "+50 💎 added"); failed (inline message "That payment didn't go through. Try again."); balance 0 with the 15-second grace countdown; call ended because of balance (goes to 23).

Question: when "See all bundles" opens 30 during a call, should the call be minimised to a small bar? (Not specified in the PRD.)

---

## Screen 23: Call Ended & Summary

| | |
|---|---|
| Entry from | **19**, **20** (the call ends) |
| Goes to | Submit, Skip or close → **13** (user) or **24** (host); Add Friend and Add to Favorites toggle in place; low rating prompt → **39** |
| Top bar | T4-like: a close (X) in the right slot position. No back |
| Canvas | Cream |

User variant, top to bottom
1. 8 gap, H2 "Call ended". 
2. 16 gap, host Avatar 56 + name H4 centred.
3. 16 gap, two stat cards side by side (165 × 80): "Duration" (e.g. "12:40") and "Spent" (diamond + "480").
4. 24 gap, H4 "How was your call?" and five stars (each 40 with 48 touch area, 8 apart; empty outline in `#8794A5`, filled Warning `#E6A21A`). *(Stars use the RatingStars component.)*
5. 16 gap, compliment tags (chips): Friendly, Great Voice, Polite (multi-select).
6. 16 gap, optional comment (Input multiline, min 80 high, placeholder "Add a comment (optional)").
7. 16 gap, two buttons side by side (165 × 56, secondary style, always visible): `user-plus` "Add Friend" and `heart` "Add to Favorites". Each toggles to a selected state with `check`.
8. Bottom action area: primary "Submit"; 12; ghost "Skip".

Host variant: H2 "Call ended"; caller Avatar + name; a card with rows: Duration, Gross 💎 earned, Commission (%), Net 💎 credited; primary "Done" → 24. No rating UI.

States: rated call (30 s or more); short call under 30 s (no rating block, just the summary and "Done"); low rating (2 stars or fewer): an inline card "Want to report something?" with a "Report" link → 39; submitting; error; offline (rating queued).

Not at Launch: "Something wrong with this charge?" link.

---

## Screen 27: Chat List & Inbox (tab 2, both user and host)

| | |
|---|---|
| Entry from | Bottom bar tab 2 (user and host) |
| Goes to | A conversation → **28**; a request, Accept → **28**; a System Notice → the destination written in the notice; bottom bar |
| Top bar | T2 Tab root: H2 "Messages" at x = 24 |
| Bottom bar | User or host bar, Messages tab active |

Layout, top to bottom
1. Header row.
2. 8 gap, search Input 56 ("Search messages").
3. 16 gap, SegmentedTabs: **Chats**, **Requests** (count badge, Coral, on the tab), **System Notices**. Height 48, radius 12.
4. 16 gap, list.

Chats rows (height 72, 24 side margin): Avatar 48 (host verified badge `badge-check` 16 at the avatar's bottom-right), name Body Medium, last message Body Slate (one line; Navy and 600 weight if unread), timestamp Caption Slate on the right, unread badge (Coral circle, white count) under the timestamp. Swipe left reveals two 72-wide actions: Mute (Blue Tint, `bell-off`) and Delete (Error text on White, `trash-2`).

Requests rows (host side): user Avatar 48, a recharge-level badge pill, first-message preview with contact details masked ("XXXXXXXX"), time; two buttons on the row: "Accept" (Blue, height 40) and "Decline" (ghost, height 40); overflow for Block and Report. Caption "Requests expire after 7 days". Hosts with Chat Mode off see a banner "Chat is off. Turn it on from your dashboard to get messages."

System Notices rows: icon container 48 Blue Tint (`megaphone`, `gem` for recharge credits, `badge-check` for verification updates), title Body Medium, text Body Slate (2 lines), time.

States to design: loading skeleton; Chats empty ("No conversations yet. Find someone to talk to." with "Explore hosts" → 13); Requests empty ("No new requests."); Notices empty ("Nothing new."); search results and "No results"; offline; unread variants; long names; blocked users hidden.

---

## Screen 28: Chat Conversation

| | |
|---|---|
| Entry from | **27**, **16** (Send Message), request Accept |
| Goes to | back → **27**; header name or avatar → **16**; call buttons → **17**; overflow: View profile → **16**, Report → **39**, Block (dialog), Mute (sheet), Clear chat (dialog); Recharge → **30** |
| Top bar | Custom chat header (documented exception to the one-title rule): back button at the standard position, then Avatar 40 at x = 72, name H4 (one line) and a presence line Caption ("Online" with a 8 px Success dot). Right: overflow in slot 1; for users also Video (slot 2) and Voice (slot 3, right edge at x = 282). Hosts have only the overflow |
| Canvas | Cream; no bottom navigation |

Layout, top to bottom
1. Chat header (56).
2. Quota banner (PersistentBanner, Blue Tint): `message-circle` icon + "7 of 10 free messages left today". When used up: the banner turns into the paid-message notice: "Free messages used for today. Each message now costs {price}." (**price is an open item, PRD question #2; use the placeholder `{price}`**) .
3. Message list (scrolls, newest at the bottom): date separators (Caption Slate, centred). Sent bubble: Blue `#5B7CFA`, White text, radius 18, right aligned, max width 256. Received bubble: White, `#EEF1F5` border, Navy text, radius 18, left aligned. 4 between bubbles of the same sender, 12 between different senders. Under each sent bubble the delivery state (icon 16 + Caption): Sending (`clock`), Sent (`check`), Delivered (`check-check` Slate), Read (`check-check` Blue), Failed (`alert-circle` Error + "Tap to retry"). Typing indicator: a received-style bubble with three dots.
4. Composer (White, 1 px `#EEF1F5` top border, padding 12 × 24, above the keyboard): text Input (height 56, radius 16, placeholder "Type a message") and a Send button (48 circle, Blue, `send` icon White; disabled `#D8DDE5` when empty). **No attachment button at Launch.**

Contact masking: when the server masks a phone number or social handle the bubble shows "XXXXXXXX" in place. No special icon is needed.

States to design
- Empty thread (host viewed from 16): "Say hi to Priya" with an illustration.
- Request pending (user side): a system card "Message sent. Waiting for Priya." and the composer locked.
- Quota left; quota used up; **balance too low** (composer replaced by a banner "Add diamonds to keep chatting" and a primary "Recharge" → 30).
- Host not accepting messages (composer disabled, notice "This host isn't accepting messages").
- Message sending, failed, delivered, read.
- Blocked user (composer replaced by "You blocked this person." and "Unblock" link).
- Overflow sheet; Mute sheet (1 hour, 8 hours, 1 week, Always); Block and Clear chat dialogs.
- Keyboard open, long message, long word without spaces, Hindi.
- Offline: messages show Failed with retry.

---

## Screen 30: Recharge Store (user tab 3 "Wallet", and the pushed variant)

| | |
|---|---|
| Entry from | Bottom bar tab 3; **13** diamond pill; **16**, **22**, **28** (balance too low), **48** (Try again) |
| Goes to | A bundle → the Apple or Google payment sheet (system), then **48**; "Purchase History" → **31** |
| Top bar | Tab-root variant: T2, H2 "Wallet". Pushed variant: T1, back, title "Recharge" |
| Bottom bar | User bar tab 3 active (tab-root variant only) |

Layout, top to bottom
1. Header.
2. 16 gap, **balance card** (Cream Surface `#FFF9EA`, radius 20, padding 24): Caption Slate "Your balance"; diamond glyph 32 + balance in H1; on the right a Label 14/600 Blue link "Purchase History" (→ 31).
3. 24 gap, H4 "Choose a bundle".
4. 12 gap, bundle cards stacked (342 × 96, radius 16, padding 16, 12 apart). Left: diamond glyph + amount H3 (e.g. "550"); a bonus pill under it (Coral Tint `#FDE8E8` with Coral text, Caption 12/600 "+10% bonus"); the top bundle carries a "VIP" pill. Right: a price chip (Blue pill, height 40, "₹499"). The whole card is tappable. **Prices and amounts are placeholders from the PRD (100/299, 550/499, 1,200/699, 3,000/999); the Client has not confirmed them, and bundle 1's rate differs from the rest (PRD question #4).**
5. 16 gap, Notice 13 Slate with `shield-check` 20: "Payments are handled securely by the App Store or Google Play." *(proposed copy)*
6. Leave bottom padding above the bar.

Not shown at Launch: first-recharge ribbon, promo code field, UPI and card options.

States to design: loading (skeleton cards); loaded; **prices could not load** ("We couldn't load prices. Try again." + Retry); purchase in progress (a dim overlay with a spinner and "Processing…", no way to double tap); **negative balance** (after a refund; banner "Your balance is below zero because of a refund. Add diamonds to continue."); offline; balance 0 and five-digit; both variants (tab-root and pushed).

---

## Screen 48: Payment Result

| | |
|---|---|
| Entry from | **30**, **22** (after any payment attempt) |
| Goes to | Continue → where the user came from (the call, **16**, **13** or **30**); View receipt → **31**; Try again → **30**; Contact support → support link |
| Top bar | None. No back |
| Canvas | Cream |

Success
1. 64 gap, animation (check mark, 2 s, respects reduced motion) 120 × 120 centred.
2. 24 gap, H1 "+550 💎 added" centred; under it Body Slate "Includes 50 bonus 💎" when there is a bonus.
3. 16 gap, Card: New balance (diamond + number), Order ID (Caption, copyable).
4. Bottom action area: primary "Continue"; ghost "View receipt".

Pending
1. Clock illustration. H2 "Payment processing…". Body Slate "Your diamonds will arrive as soon as the bank confirms, usually in under 5 minutes."
2. Card: Order ID.
3. Bottom: primary "Back to app"; secondary "Check status" (auto-checks every 5 s for 2 minutes; show a small spinner on the button while checking). A push tells the user when it resolves.

Failed
1. Illustration. H2 "That payment didn't go through." Body Slate reason (declined, not enough funds, took too long, store error).
2. Notice: "If any money was taken, it comes back automatically in 5 to 7 business days."
3. Bottom: primary "Try again"; ghost link "Contact support".

Cancelled: no screen. The user just returns to 30.

**In-call compact variant**: when the payment started from 22, show the same three results as a small bottom sheet (not full screen) so the call is never covered.

States: success with and without bonus; pending; failed (four reasons); in-call compact; long order ID.

---

## Screen 38: In-Call Moderation Overlay

| | |
|---|---|
| Entry from | During **19** when the system flags a frame |
| Goes to | I understand → back to **19** (the remote video stays blurred); if the call is ended by the system → **23**; a confirmed violation shows **57** afterwards |
| Type | An overlay on top of the call |

Layout, top to bottom
1. The remote video fully blurred (strong blur), with a Navy 40% scrim.
2. Centred card (White, radius 24, padding 24, 24 side margin): `shield-alert` icon 32 in Warning `#E6A21A`; 12 gap; H3 "Potential policy violation detected"; 8 gap; Body Slate *(softened copy; the PRD wording is stricter)* "Please keep calls respectful. If this continues, the call will end and your account may be restricted."
3. 24 gap, primary button "I understand".

States: first warning; call terminated by the system (full-screen notice "This call was ended because of a policy violation." with primary "OK" → 23); the viewer's own camera flagged (same card, copy "Your camera was flagged. Please check what is visible."). The card must feel calm, not threatening (`design.md` safety tone).

Question: is this overlay shown to the person who is being filmed, the viewer, or both? The PRD describes the remote video being blurred for the viewer.

---

## Screen 39: Report Bottom Sheet

| | |
|---|---|
| Entry from | **16** overflow, **19** shield, **28** overflow, **23** low-rating prompt, **27** request overflow |
| Goes to | Submit Report & Block → confirmation state, then the previous screen |
| Type | Bottom sheet, 90% height |

Layout, top to bottom
1. Grab handle and a close (X).
2. H3 "Report Priya"; 4 gap; Body Slate "Your report is private. They won't know it was you."
3. 16 gap, reasons as radio rows (height 56, radio 24): Nudity or inappropriate content; Harassment or abuse; Underage suspect; Fraud or scam; Impersonation.
4. 16 gap, optional screenshot tile (80 × 80, radius 12, Blue Tint, `image-plus` 24) and thumbnails with a remove `x`. The maximum number of images is not in the PRD (question below).
5. 16 gap, optional comment (Input multiline, min 96 high, placeholder "Tell us what happened (optional)").
6. Notice 13 Slate: "Reporting also blocks this person."
7. Bottom action area: primary "Submit Report & Block" (disabled until a reason is chosen).

Confirmation state: `check-circle` 48 in Success, H3 "Thanks for letting us know", Body "Priya has been blocked.", Caption Slate "Case ID: RPT-20481". Primary "Done". **No "Track this report" link at Launch.**

States: no reason (disabled); reason selected; screenshot uploading; submitting; success; error; offline.

Questions: opened from an active call, does the call end after Submit? How many screenshots are allowed?

---

## Questions for the Project owner (collected from this file)
1. D-DRAWER: confirm the drawer panel width (75% with a 25% scrim) or the 97 px icon rail.
2. D-HOSTNAV: host bottom bar with 5 tabs or 4.
3. Status colours: Busy (PRD says red) and the low-balance banner colour (D-COLOUR).
4. 13: keep or cut the Nearby tab (T-31).
5. 16: the three-button bottom bar versus "one primary CTA".
6. 22: should the call be minimised when "See all bundles" opens 30?
7. 28: the price per paid message (PRD question #2).
8. 38: who sees the overlay; 39: screenshot limit and whether a call ends after a report.
9. Confirm the proposed copy marked *(proposed copy)*.

