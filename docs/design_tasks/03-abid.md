# Design tasks: Abid (host wallet and payouts, safety, settings, system)

| Field | Value |
|---|---|
| Designer | Abid |
| Screens | 19: 31, 32, 33, 34, 34.1 NEW, 35, 51, 41, 42, 56, 57, 59, 40, 40.1 NEW, 60, 63, 64, 65, 68 |
| Journey | Money history and host payouts, account safety and restricted states, Profile and Settings, and the system and legal screens |
| Read first | `00-shared-rules-and-navigation-map.md` (layout constants §3, shell §5, navigation map §8, shared components §9) |
| Source | `PRD.md` §5, §7.9, §7.11, §7.12, §8.1, §8.4 to §8.8, §10.2; `design.md` |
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

## Shared components you own (deliver these early, the other designers reuse them)

1. **ListRow and MenuRow** (the shared file §3.6). The side drawer (Girish) and Profile (40) must use the same MenuRow, so finish it first.
2. **Accordion** (FAQ), **Timeline**, **Stepper**, **StatusPill** (Pending, Processing, Completed, Failed, Verified, In review, Rejected).

## Components you reuse from others
TopBar, BottomNavigation, DiamondPill and diamond glyph (Girish); buttons, Input, OTP field, Card, Avatar, BottomSheet, Dialog, Switch, checkbox, chips, Toast, PersistentBanner, photo picker (Imtiyaz).

## Support contact at Launch
Screens 66 and 67 (ticket screens) are not built at Launch. Everywhere your screens say "Contact Support", the app opens the support contact (email or a form link). Design the link as a text link (Label 14/600 Blue) or a secondary button, and write "Link" in the annotation. Do not draw a ticket screen.

## Suggested order
MenuRow and ListRow, then 40 and 40.1, 60, 41, 63, 65, 68, 64; then 31, 32, 33, 51, 34, 34.1, 35; then 42, 56, 57, 59.

---

## Screen 31: Transaction History

| | |
|---|---|
| Entry from | **30** "Purchase History"; **40** Purchase History row; **00.1** Transaction History row; **48** View receipt |
| Goes to | A row → detail sheet (state of 31); export receipts → "Send to email" sheet; back → previous |
| Top bar | T1 Standard, back, title "Transaction history"; right slot: `mail` (send receipts to email) |

Layout, top to bottom
1. Top bar.
2. 8 gap, filter chips (scrollable, 24 left padding): All, Recharge, Calls, Chat. Selected Blue; unselected Blue Tint. A `calendar` chip "Date" opens a date-range sheet. *(Gift Sent does not exist at Launch.)*
3. 16 gap, list grouped by month with sticky headers (Label 14/600 Slate). Row (ListRow, height 72): leading icon container 48 Blue Tint (`gem` recharge, `phone`/`video` call, `message-circle` chat); title Body Medium ("Recharge", "Call with Priya", "Chat messages"); date and time Caption Slate; receipt ID Caption `#8794A5`; right-aligned diamond delta: positive "+550" in Success `#21A366`, negative "-80" in Navy, with the diamond glyph. A Pending recharge shows a Pending StatusPill under the amount.
4. Pagination spinner row at the end.

Detail sheet: type, date and time, delta, balance after (if available), receipt ID (copyable). For a call: host name, minutes × rate. Under it a Notice 13 Slate "Something wrong with this charge?" and a text link **Contact support** (link; the billing-dispute screen 49 is not built at Launch). For a recharge: bundle, price, payment method, order ID, status.

Purchases tab: at Launch the screen shows All only. The PRD marks a Purchases tab as optional; if the Project owner includes it, add SegmentedTabs "All · Purchases" under the bar and a Purchases list (bundle, amount paid, status StatusPill Success / Pending / Failed / Refunded, order ID; detail shows the receipt with "Download PDF / send to email" and "Check status" for Pending). Draw it as an alternative frame, not the main one.

States: loading skeleton; empty ("No transactions yet. Your recharges and calls will show up here." with a "Recharge" link → 30); empty after a filter; error; offline; long names.

---

## Screen 32: Host Earnings Wallet (host tab 4, "Earnings")

| | |
|---|---|
| Entry from | Host bottom bar tab 4; **24** quick link; **00.1** host drawer |
| Goes to | Request Cash Out → **33** (no payout method yet), **51** (KYC not verified) or **34**; KYC chip → **51**; "Withdrawal history" → **35** |
| Top bar | T2 Tab root: H2 "Earnings" |
| Bottom bar | Host bar, tab 4 active |

Layout, top to bottom
1. Header.
2. 16 gap, **balance card** (Cream Surface `#FFF9EA`, radius 20, padding 24): Caption Slate "Available to cash out"; diamond glyph 32 + amount in H1; 4 gap; Body Slate "About ₹… (estimate)" (the conversion rate is an open item, PRD question #6; show the placeholder as clearly an estimate); a divider; two columns: "Lifetime earned" (diamond + number) and "This month" is not at Launch, so use one column.
3. 16 gap, **KYC row** (Card): left "KYC" Label 14/600, right a StatusPill: Verified (Success style), Pending (Blue Tint), Action needed (Warning style); chevron. Tap → **51**.
4. 16 gap, **commission card** (Card, `percent` icon 24 in Blue Tint container): H4 "How your earnings are calculated", Body Slate "Frndu keeps 30% of each call. The rest is yours." (30% is the default and can change, PRD question #6; use a variable).
5. 16 gap, optional breakdown card (if tax is held back): rows "Gross earned", "Commission", "Tax deducted (TDS)", "Available". Draw it as an optional section.
6. 16 gap, Caption Slate "Minimum cash out: 5,000 💎" (threshold is configurable).
7. 24 gap, ghost link "Withdrawal history" → 35 (Label 14/600 Blue, centred).
8. Bottom action area sits above the host bar: primary "Request Cash Out".

States to design
- Balance 0.
- Below the minimum (button disabled; helper "Reach 5,000 💎 to cash out").
- KYC not started / pending / action needed / verified.
- A withdrawal is pending (info banner "You have a withdrawal in progress").
- Earnings on hold while a report is under review (banner, Warning style).
- Loading skeleton, error, offline.

Not at Launch: Earnings Analytics and Levels links.

---

## Screen 33: Withdrawal Method Setup

| | |
|---|---|
| Entry from | **32** (first cash out), **51** (edit details) |
| Goes to | Submit → **51**; back → **32** |
| Top bar | T1 Standard, back, title "Payout method" |

Layout, top to bottom
1. Top bar.
2. 8 gap, H2 "How should we pay you?" and Body Slate "Add your details once. Our team checks them before your first payout."
3. 24 gap, method list as selectable rows (height 64, radio 24, White Card, 12 apart): Bank transfer (`landmark`), UPI (`smartphone`), PayPal, Local wallet. Selected row: Blue Tint background, 2 px Blue border.
4. 24 gap, fields for the chosen method (label Label 14/600, 8, Input 56, 16 between):
   - Bank: Account holder name; Account number; Confirm account number; IFSC (or SWIFT).
   - UPI: UPI ID.
   - PayPal: PayPal email.
   - Local wallet: wallet provider and number.
   - Always: **PAN / Tax ID** (10 characters, upper case, helper "Used to verify your identity for tax").
5. 16 gap, Notice 13 Slate with `lock` 20: "Your details are encrypted. We only show part of them after you save."
6. Bottom action area: primary "Submit".

States to design
- Empty; one method selected for each of the four; all fields filled (button enabled).
- Field errors: IFSC not valid, PAN not valid, account numbers do not match, name looks different from your profile name.
- Saved (read-only, masked values like "PAN XXXXX1234X", "A/c ••••6789") with an "Edit" link; **edit locked for 7 days** after a change (Edit disabled, Caption "You can change this again on 21 Oct").
- Submitting, error, offline, keyboard open (the active field stays visible).

Question for the Project owner: which of the four payout methods are enabled at Launch? Payouts are manual (bank transfer by Finance) and the PRD lists four.

---

## Screen 34: Withdrawal Confirm

| | |
|---|---|
| Entry from | **32** (Request Cash Out, only when KYC is verified), **51** |
| Goes to | Confirm Withdrawal → **34.1**, then the success state, then **35**; KYC not verified → **51** (this screen can never be opened unless KYC is verified); Change method → **33**; back → **32** |
| Top bar | T1 Standard, back, title "Cash out" |

Layout, top to bottom
1. Top bar.
2. 16 gap, **amount field**: label Label 14/600 "Amount to cash out"; a large Input (height 64, H1-sized number 32/700) with the diamond glyph on the left and a "Max" link (Label 14/600 Blue) on the right; helper Notice 13 Slate "Available: 12,400 💎 · Minimum 5,000 💎".
3. 24 gap, **breakdown card** (Card, rows 12 apart): "You get" (fiat amount, H3 right-aligned), "Platform fee", "Net payout". Currency amounts are estimates until the rate is confirmed.
4. 16 gap, payout method row (ListRow): `landmark` icon, "Bank transfer ••••6789", trailing "Change" link → 33.
5. 16 gap, Notice 13 Slate: "Payouts take 3 to 5 business days."
6. Bottom action area: primary "Confirm Withdrawal".

States to design
- Default; amount below minimum ("The minimum is 5,000 💎"); amount above balance; valid amount.
- **KYC not verified**: the screen is blocked; show a full blocker state with an info banner "Complete KYC to cash out" and a primary "Complete KYC" → 51.
- Calculating (skeleton in the breakdown), submitting, error, offline.
- **Success state** after 34.1: check animation, H2 "Request sent", Body Slate "We'll update you when it's paid.", reference ID Caption, primary "View withdrawals" → 35.

---

## Screen 34.1 (NEW): Re-authentication Sheet

| | |
|---|---|
| Entry from | **34** (Confirm Withdrawal); **42** (Permanently Delete Account) |
| Goes to | Verified → continues the caller's action; cancel → the caller |
| Why it is new | Both 34 and 42 need an OTP or biometric check and the PRD has no screen for it. One shared sheet |
| Type | Bottom sheet, White |

Layout, top to bottom
1. Grab handle, close (X).
2. H3 "Confirm it's you"; Body Slate "We sent a code to +91 ••••• ••210."
3. 24 gap, six OTP boxes (OTP field from Imtiyaz: 50 × 56, gap 8).
4. 12 gap, message slot (error or timer); resend row "Resend code in 00:42".
5. 16 gap, ghost link "Use Face ID instead" / "Use fingerprint instead" (only when available; the biometric prompt itself is the operating system's).
6. 24 gap, primary "Verify".

States: entry; wrong code; lockout ("Too many tries. Try again in MM:SS"); resend counting; verifying; success (check, closes after 600 ms); biometric available / not available; offline.

---

## Screen 35: Withdrawal History

| | |
|---|---|
| Entry from | **32** link; **34** success state |
| Goes to | A row → payout detail sheet (state of 35); back → **32** |
| Top bar | T1 Standard, back, title "Withdrawals" |

Layout, top to bottom
1. Top bar. At Launch there is only the Withdrawals list (no Documents tab).
2. 8 gap, list grouped by month. Row (ListRow, height 80): left, diamond amount H4 and fiat amount Caption Slate; date Caption; reference ID Caption `#8794A5`; right, StatusPill: Pending, Processing, Completed, Failed.
3. Pagination spinner.

Detail sheet: amount, fiat amount, payout method (masked), reference ID (copyable), a Timeline (Requested → Processing → Completed or Failed, with timestamps), and for a failed payout the reason and "Your 💎 were returned to your balance."

States: loading; empty ("No withdrawals yet." with a link "Cash out" → 32); each status; failed with reason; error; offline.

Not at Launch: the Documents tab (statements, receipts, TDS certificates).

---

## Screen 51: KYC Status

| | |
|---|---|
| Entry from | **33** (after Submit); **32** KYC row; **34** blocker |
| Goes to | Complete KYC / Re-upload → upload flow (states of 51); edit payout details → **33**; back to wallet → **32**; Contact support → link |
| Top bar | T1 Standard, back, title "KYC" |

Layout, top to bottom
1. Top bar.
2. 8 gap, status headline H2 ("Verification in progress" / "You're verified" / "We need one more thing") with a StatusPill.
3. 24 gap, **Stepper** (3 steps, vertical on the left): Identity (PAN or Tax ID) → Bank or UPI check → Review. Each step is a Card to the right: title Body Medium, StatusPill (Not started, Submitted, In review, Verified, Rejected), masked data ("PAN XXXXX1234X"), and for Rejected a reason line in Error text with an alert icon.
4. 24 gap, **Timeline** (Timeline component) of events with timestamps (Submitted, Review started, Result).
5. Rejection reasons to design as text *(proposed copy)*: name does not match; PAN not valid or inactive; bank details could not be verified; document is not clear; applicant is under 18.
6. Bottom action area: primary "Complete KYC" (not started), "Re-upload" (rejected), none when Verified or In review; ghost link "Contact support" in every state.

Upload state (state of 51, launched by "Complete KYC" or "Re-upload"): a sheet with two upload tiles (PAN card photo, selfie or proof if the Project owner confirms), camera or gallery choice, preview, progress, "Replace", primary "Submit". Check text sizes and tile states: empty, uploading, uploaded, failed.

States: not started; submitted; in review; verified; rejected for each reason; retries used up ("Our team will review this by hand. We'll update you here."); offline; error. At Launch the checks are manual (reviewed by Finance); do not show any "instant verification" language.

---

## Screen 41: Blocked Users

| | |
|---|---|
| Entry from | **40**, **00.1**, **59** |
| Goes to | Unblock → confirm dialog; back → **40** |
| Top bar | T1 Standard, back, title "Blocked users" |

Layout, top to bottom
1. Top bar.
2. 8 gap, list (ListRow, height 72): Avatar 48, name Body Medium, trailing secondary button "Unblock" (height 40, text Blue).
3. Unblock dialog: title "Unblock Priya?", body "They'll be able to contact you again.", primary "Unblock", ghost "Cancel".

States: loading; empty ("You haven't blocked anyone." with a calm illustration); after unblocking (row removed with a toast "Priya unblocked"); long names; error; offline.

---

## Screen 42: Account Deletion

| | |
|---|---|
| Entry from | **40** Delete Account |
| Goes to | Permanently Delete Account → **34.1**, then logged out → **01**; Keep my account / back → **40** |
| Top bar | T1 Standard, back, title "Delete account" |

Layout, top to bottom
1. Top bar.
2. 8 gap, H2 "Delete your account?" and Body Slate "Your profile will be hidden right away."
3. 16 gap, **grace period card** (Card): `clock` icon, "You have 14 days to change your mind. Log in during that time and choose Restore."
4. 16 gap, **warning banner** (Warning style): "Your diamonds and earnings are lost when your account is deleted." Pending payouts: the user is asked to cash out first *(recommended in the PRD)*; if there is a pending withdrawal show a list row "Pending withdrawal: 12,400 💎" with link "View" → 35.
5. 16 gap, "What happens" list with `check`/`x` icons: profile hidden now; chats removed; personal data deleted after 14 days; some financial records kept as the law requires (anonymised).
6. 16 gap, checkbox row: "I understand I'll lose my diamonds and earnings." *(proposed)*
7. Bottom action area: Destructive button "Permanently Delete Account" (Error `#D9363E`, white text, disabled until the box is ticked); 12; ghost "Keep my account".

States: default; checkbox ticked; pending withdrawal blocker (button disabled, link to 35); deleting (button loading); error; offline. The destructive style is correct here because the action is permanent.

---

## Screen 56: Suspended / Banned

| | |
|---|---|
| Entry from | **01** or **03** when status is suspended or banned; a live "account restricted" event during use |
| Goes to | Contact Support → link; Community Guidelines → **68**; Log Out → **01**. No other screen is reachable |
| Top bar | None. No back |

Layout, top to bottom
1. 40 gap under the safe area, calm illustration (140 high).
2. 24 gap, StatusPill ("Suspended" / "Permanently banned") then H1 "Your account is suspended" / "Your account has been banned".
3. 8 gap, temporary suspension: Body Large Slate "until 21 Oct 2026", with a countdown line H4 "6 days 4 hours left". Permanent: nothing here.
4. 24 gap, **reason card** (Card): rows Reason ("Violation of community guidelines: inappropriate content"), Reference ID (copyable, Caption), Date.
5. 16 gap, **"What this means"** card: "You can't make or receive calls." For hosts: "Pending earnings are held while we review." The wallet wording is an open item (PRD question #25): use a placeholder line.
6. Bottom action area: primary "Contact Support" (link); 12; ghost "Log Out"; centred text link "Community Guidelines" (→ 68) above the buttons.
7. **Appeal at Launch is by email or a form link, not an in-app form.** Add the line "To appeal, contact support within 30 days." *(proposed copy)*

States: temporary suspension with countdown; permanent ban; host variant (with held earnings line); loading; offline. The appeal form and status tracker are Grow screens: do not draw them.

---

## Screen 57: Strike / Warning Notice

| | |
|---|---|
| Entry from | Shown after a call, or on the next app open, after a confirmed violation |
| Goes to | I Understand → the screen the user was going to (**13** or **24**); Community guidelines → **68**; Disagree? Appeal → link |
| Top bar | None. No back. The user can't skip this screen until they acknowledge |

Layout, top to bottom
1. 40 gap, severity tag (StatusPill, height 28): "Warning"; "Strike 1 of 3" or "Strike 2 of 3"; "Final warning". Colours: Warning `#E6A21A` for the first two, Error `#D9363E` for the final warning (text + border on White, plus an icon).
2. 16 gap, H1 for the violation type ("Inappropriate content"), 8, Caption Slate with the date and reference ("Call on 9 Oct, 8:14 pm"). The reporter is never shown.
3. 16 gap, when the case has evidence: a blurred thumbnail (342 × 180, radius 16, heavily blurred, `eye-off` icon 32 centred).
4. 16 gap, **consequence card** (Card): `info` icon and text *(proposed copy, the PRD gives examples)*: "Strike 2: your profile is shown less for 7 days." / "Strike 3: your account will be suspended."
5. 12 gap, Notice 13 Slate "This strike expires on 7 Jan 2027." (default 90 days).
6. Bottom action area: primary "I Understand"; 12; ghost "Disagree? Appeal" (link); centred text link "Community guidelines" → 68.

States: warning; strike 1; strike 2; final warning; with and without a thumbnail; user and host variants (the host consequence mentions ranking); acknowledging (loading); offline. Tone: calm and clear, never scary (`design.md` safety tone). A severe violation that goes straight to suspension shows **56** instead.

---

## Screen 59: Safety Center

| | |
|---|---|
| Entry from | **40** Safety Center; **00.1**; the shield sheet in **19**; **11A**; **57** (guidelines) |
| Goes to | Blocked users link → **41**; Community Guidelines → **68**; Report an emergency → link (safety category) |
| Top bar | T1 Standard, back, title "Safety Center" |

Layout, top to bottom (static content at Launch; plan for CMS content later)
1. Top bar.
2. 8 gap, intro card (Cream Surface, `shield-check` 32): H3 "Your safety comes first", Body Slate one line.
3. 24 gap, **Safety tips** (Card, check list rows with `check-circle` 20 Success): never share personal details, money or OTPs; don't move the chat to other apps; spot common scams.
4. 16 gap, **How we protect you** (Card, three rows with icons): call moderation, hidden phone numbers in chat, verified hosts.
5. 16 gap, **How to report and block** (Card): short steps (open a profile, a call or a chat; choose Report) and a link "Your blocked users" → 41. There is no direct link to the report sheet from here, because the report sheet needs a person.
6. 16 gap, **18+ only** (Card): one short paragraph.
7. 16 gap, **Emergency help** (Card): rows with tap-to-call: India emergency 112; cybercrime helpline 1930. *(Numbers must be checked with Legal before launch.)* Caption: "This doesn't replace local authorities."
8. 16 gap, text link "Community Guidelines" → 68.
9. Bottom action area: primary "Report an emergency" (link; safety category).

States: default; scrolled; loading content; offline (cached); Hindi. Safety controls must be easy to find and calm in tone.

---

## Screen 40: Profile & Settings (user tab 4, "Profile")

| | |
|---|---|
| Entry from | Bottom bar tab 4; **00.1** |
| Goes to | See the wiring below |
| Top bar | T2 Tab root: H2 "Profile" |
| Bottom bar | User bar, tab 4 active |

Layout, top to bottom
1. Header.
2. 16 gap, **info card** (White, radius 20, padding 16): Avatar 72 on the left; to the right the nickname H3 and "ID: 4821930" Caption with a copy icon; a `pencil` button (48 touch area) at the top-right → **40.1**. Under them a row of the user's language chips (read-only).
3. 16 gap, DiamondPill row (Card): "Balance" + pill → **30**.
4. 24 gap, menu groups (each a Card of MenuRows, group labels Label 14/600 Slate above, 12 gap):
   - **Account**: Edit profile → 40.1; Language (trailing "English") → 01.1; Notification Preferences → 60.
   - **Activity**: Purchase History → 31; Blocked Users → 41.
   - **Help & about**: Help & Support → 65; Safety Center → 59; About & App Info → 63.
   - **Legal**: Terms of Service, Privacy Policy, Community Guidelines → 68 (the document name is opened).
   - Approved hosts only: a row "Switch to Host mode" → 24 at the top of the screen under the info card (in host mode the same row reads "Switch to User view" → 13).
5. 24 gap, rows: Log Out (`log-out`, Navy label) → confirm dialog; Delete Account (`trash-2`, label in Error `#D9363E`) → **42**.
6. 24 gap, Caption Slate centred "Frndu v1.0.0".

Log out dialog: title "Log out of Frndu?", body "You can log back in with your phone number.", primary "Log Out", ghost "Cancel" → **01**.

Not at Launch (do not draw): dark/light toggle (D-THEME), Favorites & Friends, Call History, My Reports, My Tickets, Refer & Earn, Earn with Us, Privacy & Security, Change Phone Number.

States: loading; host row visible / not; guest with verification pending (banner under the header); long nickname; offline; dialog open.

---

## Screen 40.1 (NEW): Edit Profile

| | |
|---|---|
| Entry from | **40**, **00.1**, avatar taps |
| Goes to | Save → **40**; back with unsaved changes → discard dialog; photo → photo picker and crop (component from Imtiyaz) |
| Why it is new | The PRD lists "edit profile" in the Settings menu but has no screen |
| Top bar | T1 Standard, back, title "Edit profile" |

Layout, top to bottom
1. Top bar.
2. 16 gap, Avatar 72 centred with a camera badge 24 at its bottom-right; Label 14/600 Blue "Change photo" under it.
3. 24 gap, "Nickname" Input 56 with the counter "0/20".
4. 24 gap, "Date of birth": a read-only field (White background, Slate text) with a `lock` icon 20 and helper Notice 13 "Locked. Contact support if it's wrong."
5. 16 gap, "Gender": read-only field, same locked style.
6. 24 gap, "Languages you speak": chips (1 to 5), same as 06.
7. Bottom action area: primary "Save" (disabled until something changes).

States: unchanged (Save disabled); changed; saving; saved (toast "Profile updated" and back to 40); nickname error; avatar uploading, rejected ("This photo can't be used. Try another one."); tap on a locked field (toast "This can't be changed. Contact support if it's wrong."); discard dialog ("Discard changes?", primary "Discard", ghost "Keep editing"); keyboard open; offline.

---

## Screen 60: Notification Preferences

| | |
|---|---|
| Entry from | **40**, **00.1** |
| Goes to | The "Open Settings" link → system settings; back → previous |
| Top bar | T1 Standard, back, title "Notifications" |

Layout, top to bottom
1. Top bar.
2. 8 gap, **OS notifications off banner** (shown only when the phone setting is off; Warning style, shared file §3.6): "Notifications are off" with the link "Open Settings".
3. 16 gap, a Card with Switch rows (56 high each, label Body Medium, helper Caption Slate under it):
   - **Chat messages**
   - **Payments & wallet**
   - **Call alerts** (hosts only): the Switch is on and locked while the host is Online; helper "Incoming calls can't be turned off while you're online."
   - **Account & safety**: on and locked; lock icon 20; helper "We always send these so you don't miss important notices."
4. 16 gap, **Quiet hours** row (MenuRow): "10:00 PM to 8:00 AM" → time-range sheet (two time pickers, primary "Save").

Not shown at Launch: Presence alerts and Offers & promotions (those pushes are not built). Question for the Project owner: quiet hours only affect those two kinds. Do you want the row visible at Launch?

States: all on; some off; locked rows; host variant; OS off; loading; offline; time-range sheet.

---

## Screen 63: About & App Info

| | |
|---|---|
| Entry from | **40**, **00.1**, **64** (update) |
| Goes to | Terms, Privacy, Community Guidelines, Refund Policy → **68**; Check for update → the store or an "up to date" message; back → previous |
| Top bar | T1 Standard, back, title "About" |

Layout, top to bottom
1. Top bar.
2. 24 gap, logo mark 56 centred; H3 "Frndu"; Caption Slate "Version 1.0.0 (build 12)".
3. 16 gap, secondary button "Check for update" (states below).
4. 24 gap, Card of MenuRows: Terms of Service, Privacy Policy, Community Guidelines, Refund Policy (→ 68); Open-source licenses (opens the standard licenses page); Rate us (opens the store).
5. 24 gap, **Company details** (Card): company name, registered address, **Grievance Officer** name, email and address, support email. *(Content from the Client; use placeholder text marked "from Client".)*
6. 16 gap, MenuRow "Copy diagnostic ID" (shows a toast "Copied").

States: default; checking (spinner on the button); up to date ("You're on the latest version"); update available (button "Update now" opens the store); offline; error.

---

## Screen 64: Global System States

| | |
|---|---|
| Entry from | Any screen (events), **01** at start-up |
| Goes to | Retry → the previous screen; Update Now → the store; Open Settings → system settings |
| Top bar | None on full-screen states. No back |

Frames to design (each is a state of 64)
1. **No internet** (full screen, blocking): illustration, H2 "No internet connection", Body Slate "Check your connection and try again.", primary "Retry", ghost "Open Settings".
2. **Connection lost** (non-blocking): the offline PersistentBanner under the top bar, "You're offline. Reconnecting…". It goes away on its own.
3. **In-call reconnecting** overlay: dimmed call, spinner, "Reconnecting…" (up to 10 s). Draw a generic version; Girish places it on 19 and 20.
4. **Chat message failed**: the Failed delivery state with "Tap to retry" (Girish uses it on 28; you draw the pattern once).
5. **Something went wrong** (server error or timeout): illustration, H2, Body Slate "We couldn't connect right now. Try again in a moment.", Caption "Error code: E-4021" with a copy icon, primary "Retry".
6. **Maintenance** (blocking): illustration, H2 "We'll be right back", Body Slate message and expected time from the server, Caption "Checking again in 30 s", no buttons.
7. **Update required** (blocking): H2 "Update required", Body "Please update Frndu to keep going.", primary "Update Now".
8. **Update available** (bottom sheet, dismissible): H3 "A new version is available", primary "Update", ghost "Later". Comes back after 3 days.
9. **Region unavailable** (optional): H2 "Frndu isn't available in your country yet."

Rules: no blank screens, ever; a state never loses what the user typed; a blocking state has no back button. Tone: kind, never blaming (`design.md` §7).

---

## Screen 65: Help Center (FAQ)

| | |
|---|---|
| Entry from | **40**, **00.1**, **48**, **51**, **56** (links) |
| Goes to | Contact Support → link; back → previous |
| Top bar | T1 Standard, back, title "Help center" |

Layout, top to bottom
1. Top bar.
2. 8 gap, search Input 56 ("Search for help").
3. 16 gap, category cards in a 2-column grid (165 × 88, radius 16, gap 12, icon 24 in a Blue Tint container + Label 14/600): Account & Login, Calls & Billing, Wallet & Payments, Host Verification & Payouts, Safety & Reporting, Chat.
4. 24 gap, "Popular questions" H4 and the FAQ Accordion (your component): question Body Medium Navy, chevron `chevron-down` 20 rotating when open, answer Body Slate, then "Was this helpful?" with two chips Yes / No (Blue Tint).
5. The bottom action area keeps a pinned primary "Contact Support" (link). Leave 24 above it for the list.

Not at Launch: "My Tickets" entry and its badge.

States: category selected (list shows that category only); search results; no results ("We couldn't find that. Try different words or contact support."); expanded and collapsed; loading; offline with cached top questions and a banner; Hindi.

---

## Screen 68: Legal Document Viewer

| | |
|---|---|
| Entry from | **01**, **02**, **06** (links), **11A**, **40**, **56**, **57**, **59**, **63**; and automatically when a legal version changes |
| Goes to | Accept & Continue (blocking variant) → the flow that opened it; back (normal variant) → previous |
| Top bar | T1 Standard, back, title = the document name ("Terms of Service"); right slot: `type` (text size) |

Layout, top to bottom (normal variant)
1. Top bar with a 2 px scroll-progress line along its bottom edge (Blue on `#E2E7EF`).
2. 8 gap, language toggle: SegmentedTabs "हिन्दी | English" (height 40).
3. 12 gap, meta line Caption Slate "Version 2.1 · Effective 1 Oct 2026".
4. 16 gap, document body on a White surface: headings H3, paragraphs Body (15/22) in Navy for legibility, 16 between paragraphs, 24 around the text block.
5. At the end, text link "Open in browser" (Label 14/600 Blue).

Text size sheet: four steps (Small, Medium, Large, Extra large) as a segmented control; the document reflows.

**Blocking variant** (new legal version): no back button, no scroll bar needed in the top bar; the title is "We've updated our Terms"; a short summary at the top; the document below; at the bottom a checkbox row "I have read and agree" and the primary "Accept & Continue" (disabled until the box is ticked). It cannot be skipped or closed.

States: loading; loaded in each text size and each language; blocking; error ("We couldn't load this. Try again."); offline (cached copy with a small banner); a very long document.

---

## Questions for the Project owner (collected from this file)
1. 31: include the Purchases tab at Launch, or All only?
2. 33: which payout methods are enabled at Launch (bank, UPI, PayPal, local wallet)?
3. 32 and 34: currency and conversion rate for the estimate (PRD question #6) and the commission percentage shown to hosts.
4. 51: which documents are collected at Launch for manual KYC (PAN photo only, or also a selfie)?
5. 56: wording about the wallet after a permanent ban (PRD question #25).
6. 59: confirm the emergency numbers with Legal.
7. 60: show quiet hours at Launch?
8. 63: company details and Grievance Officer text from the Client.
9. Confirm the proposed copy marked *(proposed copy)*.

