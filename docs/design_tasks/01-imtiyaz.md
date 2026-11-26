# Design tasks: Imtiyaz (onboarding and host side)

| Field | Value |
|---|---|
| Designer | Imtiyaz |
| Screens | 19: 01, 01.1 NEW, 02, 03, 03A, 04, 05, 06, 06.1 NEW, 12, 07, 08, 09A, 10, 11, 11A, 24, 25, 26 |
| Journey | First launch, sign-in, profile set-up, host verification, then the host's daily screens |
| Read first | `00-shared-rules-and-navigation-map.md` (layout constants §3, shell §5, navigation map §8, shared components §9) |
| Source | `PRD.md` §5, §7.3, §7.4, §7.7, §8.1; `design.md` |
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

Master button set (Primary, Secondary, Destructive, Ghost), Input, OTP field, Card, Avatar (with the one fallback), BottomSheet, Dialog, selectable card, checkbox, date picker, multi-select chip, photo picker and 1:1 crop, camera viewfinder with progress ring, countdown, Switch, Slider, PersistentBanner, Toast. Every state of each (default, pressed, focused, disabled, loading, error, selected) is drawn once, named once, and published. Layout rules for these are in the shared file §3.

## Components you reuse from others
TopBar and BottomNavigation (Girish), ListRow/MenuRow and StatusPill (Abid), host-side Diamond glyph/pill and RatingStars (Girish).

## Screen order that makes sense
01, 01.1, 02, 03 first: they are the approved login/OTP direction (`design.md` §6 and §12) and set the visual language for everything else. Then 03A, 04, 05, 06, 06.1, 12, then 07 to 11A, then 24 to 26.

---

## Screen 01: Splash & Welcome

| | |
|---|---|
| Entry from | App start (cold launch) |
| Goes to | Get Started → **02**; language icon → **01.1**; Terms / Privacy → **68**. Automatic routing (no tap): valid session user → **13**; valid session host → **24**; banned or suspended → **56**; deleting → **03A**; new legal version → **68** (blocking); offline, maintenance, force update, error → **64** |
| Top bar | Custom: no back. Language icon (Lucide `languages`) in the right action slot (shared file §3.2) |
| Canvas | Cream `#FFF4D6`; blue organic shape top-right and coral organic shape bottom-left, cropped by the screen edges, low contrast, never under text |

Layout, top to bottom
1. Safe area, then a 56 px bar. Right slot: language icon 24, Navy.
2. Lottie background behind everything (max 1 MB, pauses in low-power mode; show a static frame then).
3. Vertical centre block (centred on the screen, not on the content): Logo mark (two overlapping smiling chat bubbles, Blue `#5B7CFA` and Coral `#E94B4B`), 80 × 80.
4. 16 gap, then wordmark "Frndu", Display 36/700 Navy, centred.
5. 8 gap, then tagline, Body Large 17 Slate, centred, max two lines. *(proposed copy)* "Real people. Real conversations."
6. Bottom action area (shared file §3.4): above the button, legal line Notice 13 Slate centred: "By continuing you agree to our **Terms of Service** and **Privacy Policy**" (the two links Blue, 600).
7. 12 gap, then primary button "Get Started".

States to design
- Loading (checking the saved session): logo and wordmark only, no tagline, no button. Stays for at most 2 seconds, then the button appears.
- Ready (button visible).
- Low-power mode (static background).
- Offline on first launch is handled by **64**; do not draw it here.

Notes
- This frame is the first impression. Keep it calm: one logo, one line, one button.
- Hindi version: check the tagline and the legal line wrap on two lines without clipping.

---

## Screen 01.1 (NEW): Language Sheet

| | |
|---|---|
| Entry from | **01** language icon; **40** Language row; **00.1** Language row |
| Goes to | Choosing a language applies it and closes the sheet, returning to the caller |
| Why it is new | The PRD mentions a language sheet inside 01 and in Settings but has no screen. One sheet, reused in three places |

Layout, top to bottom (bottom sheet, shared file §3.5)
1. Grab handle.
2. Title "Choose your language", H3 22/700 Navy.
3. 16 gap, then two option rows, each 64 high, radius 12: native name Body Medium 15/500 ("हिन्दी", "English"), and the English name Caption slate under it for Hindi. Trailing: Lucide `check` 24 Blue on the selected row. Selected row background Blue Tint `#EAF0FF`.
4. 24 bottom padding.

States: selected / unselected / pressed; loading (language switching, 200 ms); the sheet opened from 01 and from 40 look the same.

Notes: only Hindi and English at Launch. If more languages are added later the list must scroll; design the list so it can grow. Check the Hindi title for clipping (`design.md` fixed line heights).

---

## Screen 02: Phone Input

| | |
|---|---|
| Entry from | **01** Get Started; **03** Change Number |
| Goes to | Send Verification Code → **03** (only after the server accepts the request); back → **01**; Terms / Privacy text links → **68**; country field → country picker (sheet, state of 02) |
| Top bar | T1 Standard, back button, no title |
| Canvas | Cream with the blue/coral organic shapes (login direction, `design.md` §6 and §12) |

Layout, top to bottom (follows the hierarchy in `design.md` §6: Logo, tagline, headline, description, phone input, button, privacy, legal)
1. Safe area, top bar (back).
2. 16 gap, Logo mark 56 × 56, left aligned at x = 24.
3. 8 gap, brand tagline Caption 12/500 Slate. *(proposed copy)* "Real people. Real conversations."
4. 32 gap, headline H1 32/700 Navy: "How should we reach you?"
5. 8 gap, description Body Large 17 Slate: "We'll text you a code to confirm it's you." *(proposed copy)*
6. 32 gap, phone Input, height 56, radius 16, White, 1 px `#E2E7EF` border. Inside: left segment (country flag 24 + dial code Body Medium + Lucide `chevron-down` 20, 12 padding, then a 1 px divider), then the number field 16/500 Navy, placeholder `#9AA6B5` ("98765 43210"). Numeric keyboard.
7. 8 gap, error slot: Notice 13/500 in Error `#D9363E` with an alert icon 20 (never colour alone). Reserve this height so nothing jumps.
8. 12 gap, privacy line: Lucide `lock` 20 Slate + Notice 13 Slate *(proposed copy)* "We only use your number to sign you in."
9. Bottom action area: legal line Notice 13 Slate ("By continuing you agree to our Terms and Privacy Policy", links Blue), 12 gap, primary button "Send Verification Code".

States to design
- Empty: button disabled (`#D8DDE5`, white text).
- Focused: input border 2 px Blue.
- Filled and valid: button enabled.
- Invalid number: input border Error, message "That number doesn't look right. Check it and try again."
- Rate limited: message "Too many tries. Try again in MM:SS" with a live countdown; button disabled.
- Could not send (gateway failure): "We couldn't send the code right now. Try again in a moment."
- Blocked number: draw a placeholder message "This number can't be used. Please contact support." **OPEN decision (D8 / `tasks.md` T-11)**: the PRD asks for a distinct blocked-number message but that reveals account state. Do not finalise this copy.
- Sending: button loading spinner, same size, no layout shift.
- Offline.
- Country picker (sheet): search input (56), list rows 56 high (flag 24, country name Body Medium, dial code Body Slate right-aligned), selected row shows `check` Blue. Auto-detected country is preselected; the user can change it.
- Keyboard open: input and button both visible (button 16 above the keyboard).

---

## Screen 03: SMS OTP

| | |
|---|---|
| Entry from | **02** |
| Goes to | Verify, new user → **04**; Verify, returning user → **13** or **24**; banned or suspended → **56**; deleting → **03A**; under-18 blocked → **06.1**; Change Number → **02**; back → **02** |
| Top bar | T1 Standard, back button, no title |
| Canvas | Cream with organic shapes |

Layout, top to bottom (`design.md` §6: Back, logo, "Enter the OTP", phone number, OTP inputs, Resend, Verify)
1. Top bar (back).
2. 16 gap, Logo mark 56.
3. 24 gap, H1 "Enter the OTP".
4. 8 gap, Body Slate "Code sent to **+91 98765 43210**" (number in Body Medium Navy), and next to or under it the link "Change number" (Label 14/600 Blue, 44 px touch height).
5. 32 gap, six OTP boxes: 50 wide × 56 high, radius 14, gap 8, total 340, centred. Empty border `#E2E7EF`, focused border 2 px Blue, entered digit 700 Navy, error border Error.
6. 12 gap, message slot (Notice 13): error text or lockout text.
7. 24 gap, resend row centred: before the timer ends "Resend code in 00:42" Notice Slate; after: "Resend code" Label 14/600 Blue.
8. Bottom action area: primary button "Verify".

States to design
- Empty, partly filled (3 digits), complete (6 digits, button enabled).
- Verifying: button loading.
- Wrong code: boxes in error state, message "That code isn't right. Try again."
- Lockout after 5 wrong tries: boxes disabled, message "Too many tries. Try again in MM:SS" with countdown; button disabled.
- Resend counting down (60 s), resend available, resend sending, "Code sent again" toast.
- Code expired (5 minutes): message "This code has expired. Request a new one."
- Offline.
- Keyboard open (numeric).

Notes: autofill suggestions come from the OS (Android SMS retriever, iOS one-time code). Pasting 6 digits fills all boxes. No extra UI is needed for that, but check that autofilled boxes look the same as typed ones.

---

## Screen 03A: Account Restore

| | |
|---|---|
| Entry from | **01** or **03** when the account is in its 14-day deletion grace period |
| Goes to | Restore My Account → **13** (or **24** for a host); Continue with Deletion → **01** (logged out); Contact Support → support link (the ticket screen 66 is not built at Launch) |
| Top bar | None. No back (the user must choose). Nothing in the bar |
| Canvas | Cream |

Layout, top to bottom
1. Safe area, then 24 gap.
2. Illustration area, 160 high, in a Cream Surface `#FFF9EA` rounded block (radius 20). *(simple illustration, not decorative noise)*
3. 24 gap, H1 "Your account is scheduled for deletion".
4. 8 gap, countdown line H2 26/700 Navy: "12 days left". Under it Body Slate: "Your account will be permanently deleted on 21 Oct 2026."
5. 24 gap, summary Card (White, padding 16, radius 16): three rows, each Label 14/600 Slate on the left and value Body Medium Navy on the right, 12 between rows. Rows: Diamond balance (diamond glyph + number), Host status ("Approved host" / "Not a host"), Pending withdrawals (amount or "None").
6. 16 gap, warning banner (shared file §3.6): Warning icon + Notice 13 "Diamonds and earnings are lost when your account is deleted." *(proposed copy)*
7. Bottom action area: primary "Restore My Account"; 12; ghost "Continue with Deletion"; 12; centred link "Contact Support" (Label 14/600 Blue).

States to design: normal; last day ("Last day" instead of a number); restoring (button loading); restore limit reached (maximum 3 restores in 12 months: primary disabled, message "You've reached the restore limit. Contact support."); error; offline.

Notes: a host who restores goes back as Offline and has to switch Online manually. Mention nothing about that on this screen.

---

## Screen 04: Gender

| | |
|---|---|
| Entry from | **03** (new user) |
| Goes to | Continue, then Confirm dialog: Male → **06**; Female → **05**. Re-entry after confirmation shows the locked state |
| Top bar | None at first entry (the phone is verified, nothing to go back to) |
| Canvas | Cream |

Layout, top to bottom
1. 24 gap under the safe area, then H1 "Choose your gender".
2. 8 gap, Body Large Slate "This can't be changed later, so choose carefully." *(proposed copy)*
3. 32 gap, two selectable cards side by side, each 165 wide, height 168, gap 12, radius 20, padding 16: illustration or icon 56 at top, 16 gap, label H4 18/700 ("Male", "Female"). Unselected: White, 1 px `#EEF1F5` border. Selected: Blue Tint background, 2 px Blue border, `check` badge 24 (Blue circle, white check) at the top-right.
4. 24 gap, permanence banner (Coral Tint `#FDE8E8`, radius 12, padding 12 × 16): Lucide `lock` 20 + Notice 13 Navy "Gender cannot be altered once confirmed. Choose carefully."
5. Bottom action area: primary "Continue" (disabled until a card is selected).

States to design
- Nothing selected (button disabled).
- Male selected; Female selected.
- Confirm dialog (shared file §3.5), not dismissible by the scrim: title "Confirm Male?" (or "Confirm Female?"), body "This is permanent.", primary "Confirm", ghost "Go back".
- Saving (button loading).
- Locked re-entry state: the confirmed card selected, other card disabled, banner "Your gender is locked.", button "Continue". (Reached with Back from 05, because Back does not reset gender.)
- Error / offline.

---

## Screen 05: Role Select (female users only)

| | |
|---|---|
| Entry from | **04** (Female) |
| Goes to | Explore as User → **06**; Become a Host & Earn → **07**; back → **04** (locked state) |
| Top bar | T1 Standard, back button, no title |

Layout, top to bottom
1. Top bar (back).
2. 8 gap, H1 "How would you like to use Frndu?" *(proposed copy)*
3. 8 gap, Body Large Slate "You can change this later." *(proposed copy; the PRD says the role can be changed from the Earn with Us screen, which is not built at Launch. Confirm the sentence before using it)*
4. 32 gap, role card 1 (full width 342, height 120, radius 20, padding 16): icon container 48 × 48 radius 12 Blue Tint with Lucide `users` 24 Blue; title H4 "Explore as User"; description Body Slate "Talk to hosts and enjoy conversations."
5. 12 gap, role card 2 same size: icon `badge-check`; title "Become a Host & Earn"; description "Get verified and earn from your conversations."
6. Selected card: Blue Tint background and 2 px Blue border, `check` badge 24 at the top-right (same selected style as 04).
7. Bottom action area: primary "Continue" (disabled until a card is selected).

States: nothing selected, each card selected, loading, error.

Question for the Project owner: the PRD says "Choose" as the action. This design uses select-then-Continue so it behaves like 04 and 07. Confirm.

---

## Screen 06: Basic Profile

| | |
|---|---|
| Entry from | **04** (Male); **05** (Explore as User) |
| Goes to | Complete Setup → **12**; age under 18 → **06.1**; back → previous (04 or 05); Terms link → **68** |
| Top bar | T1 Standard, back button, title "Your profile" |
| Canvas | Cream. The form scrolls; the button is pinned |

Layout, top to bottom
1. Top bar.
2. 8 gap, H2 "Set up your profile", 8 gap, Body Slate "This is how people will see you."
3. 24 gap, avatar block centred: Avatar 72 with a camera badge 24 (Blue circle, white Lucide `camera` 20) at the bottom-right. Tap opens the photo sheet (Take photo, Choose from gallery, Remove) and then the 1:1 crop screen. Below it a Label 14/600 Blue "Add photo".
4. 24 gap, field "Nickname": label Label 14/600 Navy, 8, Input 56. Right-aligned counter in Notice 13 Slate ("0/20"). Helper Notice 13 Slate "Letters, numbers, spaces and underscore."
5. 24 gap, field "Date of birth": label, 8, Input-style 56 field with `calendar` icon 20 on the right, opens the date picker (bottom sheet). Helper "You must be 18 or older. You can't change this later."
6. 24 gap, field "Languages you speak": label, helper "Choose 1 to 5", 12, multi-select chips (height 40, radius 999, padding 12 × 16, Label 14/600), wrapping, 8 between. Selected chip Blue background and white text; unselected Blue Tint with Navy text. Counter "2 of 5".
7. 24 gap, collapsible row "Have a referral code?" (Label 14/600 Blue, `chevron-down` 20). Expanded: Input 56 with placeholder "Enter code" (6 to 10 characters), inline error slot.
8. 24 gap bottom padding above the pinned area.
9. Bottom action area: primary "Complete Setup" (disabled until nickname, date of birth and at least one language are set).

Crop screen (full screen, state of 06, reused by 40.1 and 26): T3 media close at top-left position (same as back), square crop window 342 × 342 with a circular preview option, pinch/drag, primary "Use photo", ghost "Choose another".

States to design
- Empty form; partly filled; ready (button enabled).
- Avatar: empty (fallback letter avatar), uploading (progress ring over the avatar), rejected by moderation (default avatar plus message "This photo can't be used. Try another one." with the Add photo link), done.
- Nickname: error "Please keep phone numbers and bad words out of your nickname." *(proposed copy)*; counter at limit.
- Date picker open; date under 18 selected (the app goes to 06.1 after Complete Setup).
- Languages: limit reached (unselected chips disabled, helper "You can pick up to 5").
- Referral: collapsed, expanded, invalid code error (non-blocking). At Launch the code is accepted without validation, so only the layout matters.
- Keyboard open with each field focused (the focused field stays visible, button reachable).
- Saving, error, offline.

Question for the Project owner: is a profile photo required? The PRD allows a default avatar after a rejected photo, which suggests it is optional.

---

## Screen 06.1 (NEW): Under-18 Blocked

| | |
|---|---|
| Entry from | **06** (date of birth under 18) and **03** (account marked under-18 blocked). The PRD describes this as a state of 06; it is drawn here as its own full screen |
| Goes to | Read our policy → **68**; Contact Support → support link (age verification only); Log Out → **01** |
| Top bar | None. No back. Not dismissible |

Layout, top to bottom
1. 40 gap under the safe area, illustration (160 high, calm, not scary) centred.
2. 24 gap, H1 "You must be 18 or older to use this app", centred.
3. 12 gap, Body Slate centred, 2 to 3 lines *(proposed copy)*: "Frndu is for adults only. If you think this is a mistake, contact support and we'll look into it."
4. Bottom action area: secondary button "Read our policy" (no primary on this screen); 12; secondary "Contact Support"; 12; ghost "Log Out".

States: default only, plus the Hindi version and the long-text version. Tone: respectful, not accusing.

---

## Screen 12: Permissions Primer

| | |
|---|---|
| Entry from | **06** (Complete Setup) |
| Goes to | Grant Permissions → system permission prompts one after another, then **13**; Not now → **13** |
| Top bar | T4 Sheet: a full-height sheet with a grab handle. No back |

Layout, top to bottom
1. Grab handle.
2. 24 gap, illustration 120 high.
3. 16 gap, H2 "Let's get you set up" *(proposed copy)*, 8, Body Slate "We'll ask for three permissions so calls and updates work."
4. 24 gap, three rows (24 between): icon container 48 × 48 radius 12 Blue Tint with a Lucide icon 24 Blue (`camera`, `mic`, `bell`); title Label 14/600 Navy; description Body Slate. Camera: "So you and your host can see each other on video calls." Microphone: "So you can talk on voice and video calls." Notifications: "So you don't miss incoming calls and messages." *(proposed copy)*
5. Bottom action area: primary "Grant Permissions"; 12; ghost "Not now".

States to design
- Default.
- Contextual "permission needed" dialog (reused before the first call, and on 08): title "Camera access is off", body "Turn it on in Settings to use video.", primary "Open Settings", ghost "Not now". One variant each for camera, microphone, notifications.
- The system prompts themselves are not designed.

---

## Screen 07: Verification Method (Video only at Launch)

| | |
|---|---|
| Entry from | **05** (Become a Host & Earn); **11** (Re-apply) |
| Goes to | Proceed with Selected Method → **08**; back → **05** |
| Top bar | T1 Standard, back button, no title |

Layout, top to bottom
1. Top bar.
2. 8 gap, H2 "Verify Your Identity to Start Hosting".
3. 8 gap, Body Slate "A quick video helps us make sure every host is real." *(proposed copy)*
4. 32 gap, one selectable card (342 × auto, radius 20, padding 16): icon container 48 with Lucide `video`; title H4 "Video (Fast Track)"; description Body Slate "A 15-second recording with a few simple gestures."; a small badge "Review in 1 to 2 hours" (pill, Blue Tint bg, Blue text, Caption 12/600). **The Voice card is not shown at Launch.**
5. 16 gap, privacy note with `lock` icon, Notice 13 Slate *(proposed copy, to confirm with Legal)*: "Only our review team sees your video. It is never shown publicly."
6. Bottom action area: primary "Proceed with Selected Method" (disabled until the card is selected).

States: card unselected (button disabled) and selected. Question: with one card, should it come preselected? Draw both; the Project owner picks. Loading state while the app checks for an existing application (it may skip to 10 or 24).

---

## Screen 08: Video Verification

| | |
|---|---|
| Entry from | **07** |
| Goes to | Submit → **09A**; back → **07** (not available while recording or uploading) |
| Top bar | T3 Media: back button at the standard position |
| Canvas | Cream around a circular camera window (keeps the brand feel; the live camera is only inside the circle) |

Layout, top to bottom
1. Top bar (T3).
2. 8 gap, H3 "Follow the prompts" centred; 8, Body Slate "Keep your face in the circle."
3. 24 gap, the circular viewfinder: diameter 280, centred, live front camera inside. Around it a progress ring (4 px stroke, track `#E2E7EF`, progress Blue) that fills over 15 seconds. The remaining time "00:15" counts down in Label 14/600 centred just below the circle, 12 gap.
4. 24 gap, prompt bar: White card, radius 16, padding 12 × 16, centred text H4 18/700 with the current prompt ("Look straight", "Turn your head right", "Blink naturally", "Smile"); small step dots under the text (4 dots, 8 px, current one Blue). Prompts change in a random order on every attempt.
5. 16 gap, three pre-check chips in a row (Face centred, Good light, Mic on): each pill with an icon; green check when passed (Success `#21A366`), alert icon with Warning `#E6A21A` when not.
6. Bottom action area: primary "Start".

States to design
- Ready (permissions granted, pre-checks passing): "Start" enabled.
- Pre-check failing: banner "We need better light." / "Centre your face in the circle." and "Start" disabled.
- Recording: ring animating, prompts changing, no button (or a small ghost "Cancel").
- Review after recording: the recorded clip plays inside the circle with a play/pause control; primary "Submit", ghost "Retake".
- Face lost for more than 2 seconds: banner "We lost your face. Let's start again." and the ring resets.
- Uploading: progress bar in the bottom area, "Uploading… 60%".
- Upload failed: "Upload paused. Check your connection." with primary "Try again" (resumes).
- Camera or microphone permission denied: the Permission dialog from screen 12.
- Daily limit reached (5 attempts): "You've used all your tries for today. Come back tomorrow." button disabled.
- Offline.

---

## Screen 09A: Host Languages

| | |
|---|---|
| Entry from | **08** (after Submit). Also opened as a sheet from **24** (pre-online check) and **26** (edit languages) |
| Goes to | Continue → **10** (as a sheet: saves and closes) |
| Top bar | T1 Standard, back button hidden while the upload is running; title none |

Layout, top to bottom
1. Top bar.
2. 8 gap, H2 "Which languages can you speak?"
3. 8 gap, Body Slate "Pick up to 8. Callers use this to find you."
4. 24 gap, search Input 56 with `search` icon 20, placeholder "Search languages".
5. 16 gap, selected counter Notice 13 Slate "3 of 8 selected".
6. 12 gap, chips wrapping (same chip as screen 06, 8 between, 12 between rows). The chips that came from the user's profile are already selected.
7. Bottom action area: primary "Continue" (disabled when nothing is selected).

States: prefilled; none selected (button disabled); limit reached (8 selected, others disabled, helper "That's the maximum"); searching; no result "We couldn't find that language"; loading (chip skeletons); list failed to load (retry); offline.

---

## Screen 10: Verification Pending

| | |
|---|---|
| Entry from | **09A** |
| Goes to | Explore App as Guest User → **13**; when a decision arrives (push or live update) → **11** |
| Top bar | None. No back |

Layout, top to bottom
1. 40 gap under the safe area, clock illustration (160 high) on a Cream Surface block, centred.
2. 24 gap, H1 "Application Under Review", centred.
3. 8 gap, Body Large Slate centred "Usually 1 to 2 hours for video." (ETA from the PRD)
4. 24 gap, info Card (padding 16): Lucide `bell` 24 Blue and Body "We'll let you know as soon as there's a decision."
5. Bottom action area: secondary button "Explore App as Guest User".

Persistent banner (component you own, shown on 13 and other guest screens while pending): Blue Tint banner under the top bar, `clock` icon 20, Notice 13 Navy "Host verification in progress". Draw one frame of the banner over a blank screen so Girish can place it on 13.

States: waiting; taking longer than expected (copy "This is taking a little longer than usual. We're on it."); offline banner; decision received (cross-fade to 11).

---

## Screen 11: Verification Result

| | |
|---|---|
| Entry from | **10** (live update or push) |
| Goes to | Approved: Launch Host Dashboard → **11A** (first time) or **24**. Rejected: Re-apply Now → **07**. Permanent reject: Contact Support (link), no re-apply |
| Top bar | None |

Variant A, approved
1. 40 gap, short confetti animation behind the content (once, 2 s, respect reduced motion).
2. "Host Mode" badge (pill, Blue, white text, Label 14/600) centred.
3. 16 gap, Display 36/700 "You're verified!" *(proposed copy)*, centred.
4. 8 gap, Body Large Slate "Welcome to Frndu hosting." *(proposed copy)*
5. Bottom action area: primary "Launch Host Dashboard" (Coral `#E94B4B` allowed here: emotional moment).

Variant B, rejected
1. Illustration (calm).
2. H1 "We couldn't verify you this time", centred.
3. Reason banner (Coral Tint `#FDE8E8`, radius 12, padding 12 × 16, `info` icon 20, Notice 13 Navy), copy by reason code *(proposed copy for all six)*:
   - Poor lighting: "The light was too low. Try again in a brighter place."
   - Script mismatch: "We couldn't match what you said to the script. Try again."
   - Liveness failed: "We couldn't confirm the gestures. Follow the prompts and try again."
   - Face not visible: "We couldn't see your face clearly. Keep it centred in the circle."
   - Suspected minor: "We couldn't confirm that you meet our age requirement."
   - Duplicate account: "This looks like an account that already exists."
4. Bottom action area: primary "Re-apply Now".

Variant C, permanent rejection (fraud): same as B without the button; Body "We can't approve this application." and a link "Contact Support". Never mention how the decision was reached.

States: three variants plus the Hindi/long-text check for all six reason texts.

---

## Screen 11A: Host Tutorial & Terms

| | |
|---|---|
| Entry from | **11** (first time). Re-shown when the Host Terms version changes |
| Goes to | Proceed to Dashboard → **24**; terms link → **68** |
| Top bar | T1 Standard, no back (first-time gate), title "Host guidelines" |

Layout, top to bottom
1. Top bar.
2. 8 gap, H2 "Before you start".
3. 16 gap, optional video card (only if the Client supplies a video): 16:9 player, radius 16, with a progress bar underneath and Caption "Watch at least 90% to continue".
4. 16 gap, four guideline cards (White, padding 16, radius 16, 12 apart), each with an icon 24 and an H4 title and 3 to 4 lines of Body: Host guidelines, Payout structure, Code of conduct, Call handling. Cards can expand. Text comes from the Client; use placeholder text marked "content from Client".
5. 24 gap, checkbox row (checkbox 24 inside a 48 × 48 touch area): "I accept the **Host Terms & Conditions**" (link Blue → 68).
6. Bottom action area: primary "Proceed to Dashboard" (disabled until the box is ticked).

States
- Static variant (no video): the checkbox becomes active after the user scrolls to the end of the guidelines (proposal; confirm with the Project owner).
- Video variant: checkbox locked until 90% watched, then unlocks with a short highlight.
- Checkbox unchecked, checked.
- Terms updated (banner on top "Our Host Terms have been updated").
- Saving, error, offline.

---

## Screen 24: Host Dashboard (host tab 1)

| | |
|---|---|
| Entry from | **11A**, **01** (host session), host bottom bar tab 1, **23** (host variant), **18** decline |
| Goes to | Avatar → **00.1** (host variant); quick links: Call history → **25**, Earnings → **32**, Profile & rates → **26**. Incoming call → **18** (an overlay, not a tap). Bottom bar → **24**, **27**, **25**, **32**, **26** |
| Top bar | T2 Tab root. Left: Avatar 40 at x = 24, then "Hi, {nickname}" H4 at x = 72. Right: empty at Launch (no bell) |
| Bottom bar | Host bar (shared file §5.2), tab 1 active |

Layout, top to bottom
1. Header row (56): avatar + greeting.
2. 16 gap, persistent banners if needed (offline, auto-offline notice).
3. 16 gap, **Master card** (White, radius 20, padding 16, shadow): left, H3 "You're Offline" / "You're Online", Caption Slate "Go online to receive calls." Right, the large master Switch (on: Success green `#21A366`; off: `#D8DDE5`). Online state: a small green dot beside the text.
4. 12 gap, **Channels card** (White, radius 16): three rows, each 56 high: icon 24 + label Body Medium + Switch (on: Blue). Voice Mode, Video Mode, Chat Mode. Caption under the card "Turn on at least Voice or Video to go online."
5. 24 gap, section title Label 14/600 "Today", 12, a 2 × 2 grid of stat cards (165 × 88, gap 12): 💎 earned, Calls completed, Talk time (e.g. "1h 20m"), Missed calls. Value H2 26/700, label Caption Slate.
6. 24 gap, **Connection health** card: title Label 14/600, three indicators (Network, Microphone, Camera) each an icon with a text status ("Good", "Ready") and a check or alert icon.
7. 24 gap, **Quick links**: three tiles (106 × 88, gap 12) each with an icon 24 above a Label 14/600: "Call history" → 25, "Earnings" → 32, "Profile & rates" → 26.
8. Content scrolls under the bottom bar; leave 24 above it.

States to design
- Offline (master off), Online (master on).
- Online and on a call: master card reads "On a call", switch disabled.
- Both Voice and Video off: master Switch disabled with the helper line.
- **"Before you go online" sheet** (state of 24, opens when going online is blocked): title H3, a checklist of three rows, each with a status icon (check or alert) and a Label "Fix" link: Permissions (camera, microphone, notifications) → dialog from 12; Languages → 09A as a sheet; Terms accepted → 11A.
- Notice after 3 missed calls: banner "You were set to Offline after 3 missed calls." (a message the host sees on the next open).
- Loading (skeleton cards), error with retry, offline connection banner.

Notes: Reviews, Levels, Followers, Analytics, Leaderboard and Schedule are not built at Launch and must not appear anywhere on this screen.

---

## Screen 25: Host Call History (host tab 3)

| | |
|---|---|
| Entry from | Host bottom bar tab 3; **24** quick link |
| Goes to | Row → call detail sheet (state of 25). Bottom bar |
| Top bar | T2 Tab root: H2 "Call history" at x = 24; right slot: `calendar` icon (date-range filter) |
| Bottom bar | Host bar, tab 3 active |

Layout, top to bottom
1. Header row.
2. 12 gap, filter chips (horizontally scrollable, 24 left padding): All, Answered, Missed, Rejected. Chip height 40, selected Blue bg + white text, unselected Blue Tint.
3. 16 gap, list grouped by date with sticky date headers (Label 14/600 Slate, 24 side margin). Each row card (White, radius 16, padding 16, 12 apart): Avatar 48; caller username Body Medium Navy; timestamp Caption Slate; call-type icon (`phone` or `video`, 20, Slate) next to the duration; right side, 💎 earned (diamond glyph + "+120", Label 14/600 Navy). For missed and rejected rows the right side shows a status text instead ("Missed", "Rejected") and no earnings.
4. End of list: loading row (spinner) while the next page loads.
5. Pull-to-refresh.

Date-range sheet (state of 25): two date fields, quick options "7 days", "30 days", primary "Apply", ghost "Reset".

Call detail sheet: caller avatar and name, date, duration, then rows: Gross 💎, Commission (%), Net 💎. (No gifts row at Launch.)

States: loading skeletons; empty "No calls yet. Go online to start receiving calls." with a "Go to dashboard" link; empty after filtering "No calls match these filters." with "Reset filters"; error; offline cached list with banner.

---

## Screen 26: Host Profile & Rates (host tab 5)

| | |
|---|---|
| Entry from | Host bottom bar tab 5; **24** quick link |
| Goes to | Save → stays on 26 with a toast; "Account settings" row → **40**; "Switch to User view" row → **13**; languages Edit → **09A** (sheet); photo → picker and crop (from 06) |
| Top bar | T2 Tab root: H2 "My profile" at x = 24 |
| Bottom bar | Host bar, tab 5 active. The Save button appears above the bar only when something changed |

Layout, top to bottom
1. Header row.
2. 16 gap, **Cover photo uploader**: 342 × 192, radius 16. Empty: Blue Tint block with `camera` 24 and Label "Add cover photo". With photo: image with a "Change" chip bottom-right. While moderation is pending: a pill "Under review" (Warning border style) top-left.
3. 24 gap, **Intro audio** card (White, radius 16, padding 16): title Label 14/600, a round record button 56 (Coral `#E94B4B`, white `mic` icon), waveform area, timer. States below.
4. 24 gap, **Greeting**: label, multiline Input (min 96 high), counter Notice 13.
5. 24 gap, **Languages**: label, selected chips (read only) and an "Edit" link (Label 14/600 Blue) → 09A sheet.
6. 24 gap, **Rates** card: "Voice" row: label, current value in a pill (diamond glyph + "40/min"), then the Slider with track `#E2E7EF`, fill Blue, thumb 24 White with a Blue 2 px border (you design this once), end captions "30" and "80". "Video" row: range 60 to 150. Helper Notice 13: "New rates apply to new calls. You can change them once an hour."
7. 24 gap, rows (MenuRow): "Account settings" → 40; "Switch to User view" → 13.
8. Save button area (shown only when there are changes): primary "Save", pinned above the bottom bar.

States to design
- View (no changes, no Save button); edited (Save appears); saving; saved (toast "Saved").
- Cover: empty, uploading (progress), under review, rejected ("This photo can't be used. Try another one.").
- Audio recorder: empty, recording (timer, live waveform), recorded (play, delete, re-record), uploading, under review. Maximum length is not in the PRD: Question for the Project owner.
- Greeting at the character limit (limit not in the PRD: Question).
- Rate slider locked after a change: slider disabled, helper "You can change your rate again in 42 min."
- Offline, error.
- Unsaved changes dialog when leaving the tab: "Save your changes?" primary "Save", ghost "Discard".

---

## Questions for the Project owner (collected from this file)
1. Is the profile photo required in 06?
2. 07: should the single Video card come preselected?
3. 05: select-then-Continue versus tap-to-go. Is the sentence "You can change this later" correct for Launch?
4. 11A static variant: unlock the checkbox on scroll to end?
5. 26: maximum lengths for the audio snippet and the greeting.
6. 02: final blocked-number message (open item D8, `tasks.md` T-11).
7. Confirm the proposed copy lines marked *(proposed copy)*.

