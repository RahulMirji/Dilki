# Product Requirements Document (PRD)
## 1-on-1 Live Interaction Platform (Pay-Per-Minute Audio / Video / Chat)

| Field | Value |
|---|---|
| **Document Date** | October 5, 2026 |
| **Status** | Under Review |
| **Target Release** | Q1 2027 |
| **Languages (App UI)** | Hindi, English (extensible via i18n) |
| **Platforms** | Android, iOS (Backend: REST + WebSocket + WebRTC) |
| **Owner** | Product |
| **Audience** | Engineering (Mobile, Backend, DevOps), QA, Design, Trust & Safety, Finance |

> **Convention:** Items marked **[NEW]** were added from review notes and are not in the original screen list. Items marked **[OPEN]** are ambiguities or conflicts in the source spec that must be resolved before development (consolidated in Section 16). Items marked **[REV2]** were added in Revision 2 (gap-closure update).

> **Revision 2:** Added Screen 03A and Screens 43–68, plus new components inside existing Screens 01, 03, 06, 13, 18, 20, 23, 24, 27, 28, 30, 31, 32, 33, 35, 36, 37, 38, 39, 40. Added Section 15A (Support, System States & Legal), Section 15B (Growth & Promotions) and Section 23 (Admin Panel). New screens carry sequential numbers (43+) and are placed in the section where they belong; see the Screen Index in Section 6A.

---

## Table of Contents
1. Executive Summary
2. Goals, Non-Goals & Success Metrics
3. User Roles & Permissions
4. Global Navigation & Information Architecture
5. Core System Concepts (Economy, Billing, Presence, Matching)
6. Screen Flow Map
6A. Complete Screen Index (original + Revision 2 additions)
7. Section A: Onboarding, Authentication & Role Selection (Screens 01–06, 03A)
8. Section B: Host Verification Flow (Screens 07–12 incl. 09A, 11A, 11B)
9. Section C: Normal User Core Experience (Screens 13–17, 43, 44, 45)
10. Section D: Real-Time Communication (Screens 18–23, incl. overlays 18.1, 20.1)
11. Section E: Hoster Management & Dashboard (Screens 24–26, 52, 53, 54)
12. Section F: Messaging & Chat (Screens 27–29)
13. Section G: Wallet, Currency & Payouts (Screens 30–35, 48, 49, 50, 51)
14. Section H: Role Conversion (Screens 36, 37, 55)
15. Section I: Trust, Safety, Settings & Moderation (Screens 38–42, 56–63)
15A. Section J: Support, System States & Legal (Screens 64–68)
15B. Section K: Growth & Promotions (Screens 46, 47)
16. Open Questions & Spec Conflicts
17. Data Model (Entities)
18. API & Event Surface
19. Notifications Catalogue
20. Non-Functional Requirements
21. Analytics & Instrumentation
22. Release Plan & QA Scope
23. Admin Panel Requirements (Back-Office)

---

## 1. Executive Summary

The 1-on-1 Live Interaction Platform connects **users** with **verified hosters** for **pay-per-minute real-time audio and video sessions** (plus paid text chat beyond a free quota). The ecosystem runs on a virtual token economy called **Diamonds**. Users purchase Diamonds and are charged continuously per minute during calls; hosters earn Diamonds net of a platform commission and withdraw earnings as fiat.

**Key product pillars**
1. **Trust:** Identity verification for hosters (video or voice), 18+ gating, automated moderation, reporting and blocking.
2. **Liquidity:** Quick Match, favorites/friends presence pushes, and a recommendation algorithm that routes demand to high-performing hosters.
3. **Monetization:** Diamond bundles, per-minute call billing, gifts, paid chat.
4. **Host earning:** Transparent commission, leaderboard, payout wallet.

---

## 2. Goals, Non-Goals & Success Metrics

### 2.1 Goals
- Frictionless phone-OTP onboarding with permanent gender flag and role branching.
- Two-track host verification: **Video (1–2 h SLA)** and **Voice (up to 24 h SLA)**.
- Real-time calling with sub-second presence, accurate per-minute billing, and graceful low-balance handling.
- Host-controlled availability by channel: **Voice, Video, Chat** (only matching call types are routed).
- Retention loop: post-call rating → favorite/friend → presence push when that host comes online.
- Robust payout pipeline with KYC (PAN/Tax ID) and lifecycle tracking.

### 2.2 Non-Goals (v1)
- Group calls, live-streaming rooms, user-to-user calls.
- Host-initiated outbound calls (explicitly restricted).
- Changing gender after confirmation.
- Web client.

### 2.3 Success Metrics (targets to be baselined)
| Metric | Definition |
|---|---|
| Onboarding completion | % of splash → profile complete |
| Host verification pass rate | Approved / submitted, split by method |
| Verification SLA adherence | % reviewed inside 2 h (video) / 24 h (voice) |
| Call connect rate | Connected / initiated calls |
| Quick Match latency | % matched ≤ 10 s |
| Payer conversion | % users making first recharge within 7 days |
| ARPPU | Revenue per paying user |
| Favorite-push CTR | Opens / pushes for presence notifications |
| D1 / D7 / D30 retention | Per role |
| Billing accuracy | Disputed minutes / total billed minutes (target < 0.1%) |

---

## 3. User Roles & Permissions

| Role | Description | Can initiate calls | Can receive calls | Wallet | Notes |
|---|---|---|---|---|---|
| **Normal Male User** | Registered caller | Yes | No | Diamond recharge | Eligible for male-host conversion after **60–90 days** active tenure with **high ratings** and zero strikes |
| **Normal Female User** | Registered caller | Yes | No | Diamond recharge | Can convert to hoster **at any time** (verification required) |
| **Verified Female Hoster** | Verified via video or voice | **No** (restricted) | Yes | Earnings + payout wallet | Can toggle Voice / Video / Chat availability |
| **Approved Male Hoster** | Approved after tenure/rating gating | **No** | Yes | Earnings + payout wallet | Dedicated host dashboard |
| **Admin / Moderator** (backend) | Reviews verifications, reports, payouts | n/a | n/a | n/a | Out of scope for mobile UI; required admin panel (see §22) |

**Permission rules**
- Outbound call initiation is **user-only**. A hoster in Host Mode cannot place calls.
- A hoster can switch to "Explore as User" mode where applicable **[OPEN: confirm whether hosters can also act as callers]**. Role reversion (hoster → normal user) is subject to the **30-day cooldown** (Screen 37).
- Gender is stored as immutable `MALE | FEMALE` after Screen 04 confirmation. Changes only via support/admin override with audit log.

---

## 4. Global Navigation & Information Architecture

### 4.1 Normal User Bottom Bar
| Tab | Contents |
|---|---|
| **Explore / Discover** | Host feed, banner carousel, category tabs, Quick Match button |
| **Messages / Chat** | 1-on-1 conversation list, system notifications, chat requests |
| **Wallet** | Diamond balance, transaction history, store purchase packages |
| **Profile** | Account management, ratings, settings, host application entry point. **[REV2]** Menu also links to: Favorites & Friends (43), Call History (45), Refer & Earn (47), My Reports (58), Safety Center (59), Help & Support (65), My Tickets (67), About (63) |

### 4.2 Hoster Mode Navigation (Bottom Bar / Toggle)
| Tab | Contents |
|---|---|
| **Host Dashboard** | Availability switches (Online/Offline; Voice, Video, **Chat**), live stats, earnings |
| **Messages / Chat** | Inbound user conversations, message quota status |
| **Call History** | Completed / missed / rejected calls with per-call earnings |
| **Host Wallet & Payout** | Diamond balance, payout conversion calculator, withdrawal requests |
| **Host Profile** | Verification badges, intro video preview, rate configuration, reviews, **languages**. **[REV2]** Links to: Reviews & Ratings (52), Levels & Benefits (53), Followers (54), Switch to Normal User (55) |

**[REV2] Global entry points (both modes):** Notification bell → Screen 44 (Feed header and Host Dashboard header); Settings → Screens 40, 60, 61, 62, 63; Help & Support → Screens 65–67; Legal documents → Screen 68.

### 4.3 Global UI Rules
- **Persistent banners** (top): "Host verification in progress" (pending state), network-offline, low-balance.
- **Mode toggle:** Hosters switch Host Mode ↔ User view via profile; state persisted locally and server-side.
- **Localization:** All strings externalized; Hindi + English at launch; language selector on Splash and in Settings.
- **Theming:** Light/Dark with system default.
- **Deep links:** `app://host/{id}`, `app://chat/{id}`, `app://wallet/recharge`, `app://host-dashboard`.
- **Accessibility:** Min touch target 44×44 pt, dynamic font scaling, screen-reader labels on all icon buttons, captions where applicable.

---

## 5. Core System Concepts

### 5.1 Diamond Economy
- **User side:** Diamonds purchased via IAP/UPI/Card; spent on calls, gifts, chat messages.
- **Host side:** Diamonds earned = gross spent × (1 − commission). Commission default **30%** (configurable per tier/country). **[OPEN: confirm]**
- **Fiat conversion:** Example given: **10,000 💎 = $70.00 USD** (rate configurable server-side; displayed as estimate).
- All balances are **integers** (no fractional diamonds). Ledger is **append-only, double-entry**.

### 5.2 Billing Engine (Calls)
| Rule | Behavior |
|---|---|
| Pre-call check | Balance ≥ 1 minute of the chosen rate; else route to Recharge Store (Screen 30) |
| Minute 1 | Deducted at **00:00 (pickup / connect)** |
| Subsequent minutes | Deducted at **T + 60s, T + 120s, …** |
| Partial minute | Billed as full minute once the boundary is crossed (since billing is pre-paid at boundary) |
| Balance check | Continuous server-side; client ticker is cosmetic |
| Low balance | Alert when remaining < 2 minutes of talk time (Screen 22) |
| Zero balance | If balance cannot cover next minute and no top-up within **15 s grace**, server ends call cleanly |
| Failure handling | Server authoritative. If WebRTC drops > 10 s, session ends, last billed minute stands |
| Idempotency | Each billing tick has `session_id + minute_index` unique key to prevent double-charge |
| Refunds | If call fails to connect (no media established), minute 1 is auto-refunded |

### 5.3 Presence
- States: `OFFLINE`, `ONLINE` (available), `BUSY` (in call), plus per-channel flags `voice_enabled`, `video_enabled`, `chat_enabled`.
- Transport: WebSocket with heartbeat (every 15 s; considered offline after 45 s without heartbeat).
- Host auto-offline after **3 consecutive unhandled incoming calls**.
- **Visibility rule [NEW]:** The feed does **not** expose all online hosters to every user. Visibility is filtered/ranked by the recommendation engine (§5.5). Users only reliably see hosts via: ranked feed slice, favorites/friends, and Quick Match.

### 5.4 Favorites & Friends [NEW / clarified]
- After each call, user may **rate** and optionally **Add Friend** and/or **Add to Favorites** on Screen 23.
- Both lists drive the **Presence Push Notification Engine**: when any host in a user's favorites **or** friends list toggles to Online (and the relevant channel is enabled), a push is sent to that user.
- **Anti-fatigue rules:** push only to users who favorited/friended that host; max 1 push per host per user per 6 hours; global cap of 5 presence pushes per user per day; respects OS quiet hours and user mute settings. All values server-configurable.

### 5.5 Recommendation & Ranking Algorithm [NEW / clarified]
Used by Home Feed ordering and **Quick Match** selection.

**Inputs per host:** average rating (weighted by recency), active/online time, user retention (repeat callers rate), net platform revenue generated (rolling 7/30 days), answer rate, report/strike history, price band, language match with the user, requested call mode support.

**Reference scoring (tunable):**
```
score = w1*rating_norm
      + w2*online_time_norm
      + w3*retention_norm
      + w4*net_revenue_norm
      + w5*answer_rate
      + w6*language_match
      - w7*violation_penalty
```
- Hosts generating more net revenue and online more are **indexed higher** and receive a **higher share of random-match calls**.
- **Guardrails (recommended):** minimum rating floor (e.g., 3.8) to be boosted; new-host "exploration" quota (e.g., 10–15% of match traffic) so new hosts get data; strike penalties reduce boost; cap on consecutive matches to one host to avoid burnout; boosting never overrides explicit user filters.
- Weights stored in remote config, A/B testable.

### 5.6 Language Model [NEW]
- Users select spoken languages at Screen 06.
- Hosters select **multiple known languages** immediately after the verification recording step (Screen 09A).
- Used for: host cards (language tags), filters (Screen 14), language_match in ranking.

---

## 6. Screen Flow Map

```
Splash(01)
 ├─ valid token ─► User Feed(13) | Host Dashboard(24)
 └─ else ─► Phone(02) ─► OTP(03)
        ├─ returning user ─► restore session
        └─ new ─► Gender(04)
              ├─ Male ─► Basic Profile(06) ─► Permissions(12) ─► Feed(13)
              └─ Female ─► Role Select(05)
                    ├─ Explore as User ─► Basic Profile(06) ─► Permissions(12) ─► Feed(13)
                    └─ Become Host ─► Method Select(07)
                          ├─ Video(08) ┐
                          └─ Voice(09) ┴─► Language Select(09A) ─► Pending(10)
                                                 ├─ Approved(11) ─► Tutorial(11A) ─► Dashboard(24)
                                                 └─ Rejected(11) ─► Method Select(07)

Feed(13) ─► Filter(14) / Quick Match(15) / Host Profile(16)
Host Profile(16) ─► Ringing(17) ─► Active Call(19|20) ─► Ended(23)
Incoming(18) is the host-side counterpart of Ringing(17)
```

> **Spec correction:** Screen 01 in the source routes hosts to "Screen 22 (Host Dashboard)". The dashboard is **Screen 24**; Screen 22 is the Low-Balance drawer. This PRD uses Screen 24.

**[REV2] Extended flows**
```
Splash(01) ─► [status BANNED/SUSPENDED] ─► Suspended & Appeal(56)
Splash(01)/OTP(03) ─► [status DELETING] ─► Account Restore(03A)
Splash(01) ─► [maintenance / force update / offline] ─► System States(64)
Basic Profile(06) ─► [age < 18] ─► Under-18 Blocked state (component of 06)

Feed(13) ─► Quick Match Picker(13.1) ─► Radar(15)
Feed(13) ─► Bell ─► Notification Center(44) ─► Prefs(60)
Feed(13) ─► Favorites row ─► Favorites & Friends(43)
Feed(13) ─► Banner ─► Banner Detail(46) ─► Refer & Earn(47) / Recharge(30) / Host Profile(16)
Profile ─► Call History(45) ─► Report a Charge(49) ─► My Tickets(67)

Voice Call(20) ─► Request Video ─► Upgrade Pending(20.1) ─► Host Modal(18.1) ─► Video Call(19)
Call Ended(23) ─► Report a Charge(49)

Recharge(30) ─► Payment Result(48) ─► Purchases tab(31)
Host Wallet(32) ─► Earnings Analytics(50) / KYC Status(51) / Levels(53)
Withdrawal Setup(33) ─► KYC Status(51) ─► Withdrawal(34)
Withdrawal History(35) ─► Documents tab (statements, TDS)

Host Dashboard(24) ─► Reviews(52) / Levels(53) / Followers(54) / Schedule & DND sheet(24.1)
Host Profile ─► Switch to Normal User(55) ─► (30-day cooldown) ─► Become a Hoster(36/37)

Moderation(38) / Report upheld(39) ─► Strike Notice(57) ─► Appeal ─► Support Ticket(66)
Report(39) ─► My Reports(58)
Settings(40) ─► Notification Prefs(60) / Privacy & Security(61) / Change Phone(62) / About(63) / Safety Center(59)
Help Center(65) ─► Contact Support(66) ─► My Tickets(67)
Any screen ─► Legal Viewer(68)
```

---

## 6A. Complete Screen Index [REV2]

**Original screens (unchanged numbering):** 01–42, including 09A, 11A, 11B (see Sections A–I).

**New screens added in Revision 2**
| Screen | Name | Section | Why it was needed |
|---|---|---|---|
| 03A | Account Restore (Deletion Grace Period) | A | Login during 14-day deletion window had no screen |
| 43 | Favorites & Friends List | C | Drives presence-push; users had no way to manage lists |
| 44 | Notification Center | C | Bell icon had no destination |
| 45 | User Call History | C | Only hosters had a call log |
| 46 | Banner / Promotion Detail | K | Banner carousel taps had no destination |
| 47 | Refer & Earn | K | Growth/referral program |
| 48 | Payment Result (Success / Pending / Failed) | G | No post-payment states |
| 49 | Billing Dispute / Report a Charge | G | No recourse for wrongly charged minutes |
| 50 | Host Earnings Analytics & Gifts Received | G | Hosts had totals but no breakdown |
| 51 | KYC Verification Status | G | PAN/bank verification states not defined |
| 52 | Host Reviews & Ratings | E | Hosts could not see feedback |
| 53 | Host Levels & Benefits | E | Levels referenced but undefined |
| 54 | Followers List (Host) | E | Follower count had no list |
| 55 | Hoster → Normal User Reversion | H | 30-day cooldown had no UI |
| 56 | Account Suspended / Banned & Appeal | I | Bans had no end state or appeal |
| 57 | Policy Strike / Warning Notice | I | Strikes referenced but not surfaced |
| 58 | My Reports & Outcomes | I | Reporters had no status visibility |
| 59 | Safety Center | I | Safety tips, emergency resources |
| 60 | Notification Preferences | I | Settings sub-page |
| 61 | Privacy & Security (incl. Active Devices) | I | Settings sub-page |
| 62 | Change Phone Number | I | Phone is the identity; no change flow |
| 63 | About & App Info | I | Store and legal requirement |
| 64 | Global System States (Offline / Error / Maintenance / Force Update) | J | Only mentioned in Screen 01 |
| 65 | Help Center (FAQ) | J | Store and payment-dispute requirement |
| 66 | Contact Support / Create Ticket | J | Support entry |
| 67 | My Tickets & Ticket Detail | J | Support follow-up |
| 68 | Legal Document Viewer | J | Used by many screens, undefined |

**Components added inside existing screens (no new screen needed)**
| Existing screen | Component added |
|---|---|
| 01 / 03 | Routing to 56, 03A, 64 |
| 06 | Under-18 blocked state; optional referral code field |
| 13 | 13.1 Quick Match Mode Picker; Favorites row; bell badge; banner routing |
| 18 | 18.1 Voice→Video upgrade request modal (host) |
| 20 | 20.1 Upgrade pending state (user) |
| 23 | "Report a charge" link |
| 24 | 24.1 Availability Schedule & Do-Not-Disturb sheet; quick links |
| 27 | Chat Requests tab |
| 28 | Voice-note recorder, image picker, chat overflow menu (mute), delivery states |
| 30 | First-recharge offer, promo code field, links to 31/48 |
| 31 | "Purchases" tab (Purchase History) |
| 32 / 33 | KYC chip and links; KYC gating |
| 35 | "Documents" tab (statements, TDS, receipts) |
| 36 / 37 | Cooldown state; reversion pointer |
| 38 / 39 / 40 | Links to 57, 58, and the new settings sub-pages |

---

## 7. SECTION A: Onboarding, Authentication & Role Selection

### Screen 01: Splash & Welcome
| Aspect | Specification |
|---|---|
| **Purpose** | App entry, auth state resolution, language choice, legal acceptance |
| **Roles** | All |
| **Visuals** | Brand logo, tagline, animated background (Lottie/video loop, ≤ 1 MB, pauses on low-power mode), language selector icon (top-right) |
| **Components** | "Get Started" primary CTA; "Terms of Service" and "Privacy Policy" hyperlinks (open in in-app webview) |
| **Logic** | On launch read stored auth token (secure storage: Keychain/Keystore). Call `GET /auth/session`. Valid → route by role (`USER` → Screen 13; `HOST` → Screen 24, last-used mode). Invalid/expired/401 → show Get Started → Screen 02. |
| **States** | Loading (logo only, max 2 s timeout then show CTA). Offline, Maintenance, Force-update and generic error states are rendered by **Screen 64 (Global System States) [REV2]** |
| **Language selector** | Bottom sheet with Hindi / English; persists to local storage and later syncs to profile |
| **Edge cases** | Token valid but account `BANNED`/`SUSPENDED` → **Screen 56** (Suspended & Appeal); account in deletion grace period → **Screen 03A** (Account Restore); legal document version bumped → blocking acceptance via **Screen 68** |
| **Analytics** | `splash_viewed`, `get_started_tapped`, `language_changed` |
| **Acceptance** | Cold start to interactive ≤ 2.5 s on mid-tier Android; routing correct for all 4 auth outcomes |

### Screen 02: Phone Number Input
| Aspect | Specification |
|---|---|
| **Visuals** | Phone field, country flag + dial-code selector (auto-detected from SIM/locale; user-overridable), privacy disclaimer text |
| **Components** | "Send Verification Code" CTA (disabled until valid), searchable country picker |
| **Validation** | E.164 via libphonenumber; strip spaces/dashes; inline error under field |
| **Logic** | `POST /auth/otp/send {phone}`. Backend triggers SMS via gateway with **rate limiting**: max 5 sends/hour/phone, 10/hour/IP/device fingerprint; exponential backoff on repeats. |
| **Errors** | Invalid number; rate-limited ("Try again in MM:SS"); gateway failure (fallback to secondary SMS provider; then show generic error); blocked/banned number |
| **Security** | Device fingerprint + IP captured; CAPTCHA/attestation (Play Integrity / App Attest) after suspicious pattern |
| **Acceptance** | Valid numbers advance to Screen 03 only after 2xx send response; every error has a distinct, translated message |

### Screen 03: SMS OTP Verification
| Aspect | Specification |
|---|---|
| **Visuals** | 6-digit OTP input (individual boxes), label "Code sent to +XX XXXXX XXXXX" with **Change Number** link |
| **Components** | **Resend OTP** (disabled for 60 s with countdown), **Verify** CTA |
| **Logic** | Android: SMS Retriever API auto-read (no SMS permission). iOS: `oneTimeCode` autofill. `POST /auth/otp/verify`. OTP TTL 5 min, single-use. |
| **Lockout** | **Max 5 invalid attempts → 15-minute lockout** (server enforced per phone; UI shows remaining time). |
| **Routing** | New user → Screen 04. Returning user → restore session (token pair issued), route as Screen 01. **[REV2]** Status `BANNED`/`SUSPENDED` → Screen 56; status `DELETING` → Screen 03A; status `UNDERAGE_BLOCKED` → Under-18 blocked state (Screen 06 component). |
| **Edge cases** | App backgrounded during countdown (timer based on server timestamp); resend invalidates previous OTP; paste support for 6-digit string |
| **Acceptance** | 6th attempt blocked server-side even if client is modified |

### Screen 03A: Account Restore (Deletion Grace Period) [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Let a user who requested deletion (Screen 42) cancel it within the 14-day grace period |
| **Entry** | After OTP verification (Screen 03) or token-valid launch (Screen 01) when `status = DELETING` |
| **Visuals** | Header "Your account is scheduled for deletion"; countdown "X days left"; permanent deletion date; summary card (diamond balance, host status, pending withdrawals) with forfeiture warning |
| **Components** | **Restore My Account** (primary); **Continue with Deletion** (secondary, logs out); Contact Support link (→ Screen 66) |
| **Logic** | Restore → `POST /account/restore`; `status = ACTIVE`, `deletion_requested_at = null`; profile visible again; approved hosts return **Offline** and must toggle Online manually; wallet and ledger intact. OTP just verified, so no extra auth. |
| **Grace expired** | Account is hard-deleted; phone can register as a new user (Screen 04). |
| **Limits** | Max 3 restores per rolling 12 months to prevent abuse of the deletion flow. |
| **Edge cases** | Banned accounts cannot restore (→ Screen 56); user force-quits mid-flow → screen shows again next launch |
| **Acceptance** | Restore is idempotent; no data lost during grace; after restore all sessions on other devices remain valid |

### Screen 04: Gender Selection
| Aspect | Specification |
|---|---|
| **Visuals** | Two prominent cards [Male] [Female] with icons |
| **Components** | Permanent warning badge: "Gender cannot be altered once confirmed. Choose carefully."; confirm dialog on selection ("Confirm Male/Female? This is permanent.") |
| **Logic (Male)** | Set `gender = MALE`; route to Screen 06 (Normal User pipeline). |
| **Logic (Female)** | Set `gender = FEMALE`; route to Screen 05. |
| **Hoster verification note (from review)** | Female hoster verification has **two tracks: voice verification (6–24 h review)** and **live video confirmation (1–2 h review)**. Track selection occurs on **Screen 07** (the additional screen requested). Spec text in source says "voice verification will take 6–24 hr and video 1–2 hours"; this PRD uses **"up to 24 h"** for voice per Screen 07. |
| **Hoster call-type preference** | Hosters declare comfort with **video vs audio** in dashboard/profile; only matching call types are routed (see Screens 24, 26). |
| **Acceptance** | Gender write is idempotent and immutable via client APIs |

### Screen 05: Female Role Selection
| Aspect | Specification |
|---|---|
| **Visuals** | Two large cards: (1) **Explore as User**: browse hosts, call, chat. (2) **Become a Host & Earn**: monetize calls, set availability, earn diamonds. |
| **Logic** | Explore as User → Screen 06. Become a Host → Screen 07. Selection stored as `intended_role`; user may change later via Screen 36. |
| **Edge cases** | Back navigation does not reset gender; if app killed mid-flow, resume at last completed step (`onboarding_step` stored server-side) |

### Screen 06: Basic Profile Setup
| Aspect | Specification |
|---|---|
| **Visuals** | Avatar upload with crop tool (1:1), Nickname field, DOB picker, Spoken Languages multi-select chips |
| **Validation** | Nickname ≤ 20 chars, allowed: letters, digits, spaces, underscore, Devanagari; profanity/contact-info filter; uniqueness not required (display name) |
| | DOB must be **≥ 18 years** (computed on server using UTC date); under-18 → hard block with message, account flagged |
| | Avatar: JPEG/PNG/WebP; client compress to ≤ 500 KB, max 1080 px; server-side moderation scan (nudity) before approval |
| | Languages: min 1, max 5 |
| **Components** | "Complete Setup" CTA |
| **Logic** | Upload avatar to cloud storage (pre-signed URL), `POST /users/profile`. Success → Screen 12 |
| **Edge cases** | Avatar rejected by moderation → default avatar + prompt to re-upload; DOB entered cannot be edited later (support only) |
| **Acceptance** | Underage DOB can never create a profile; all fields persisted atomically |
| **[REV2] Referral code (optional)** | Collapsible field "Have a referral code?" (6–10 chars, case-insensitive); validated on blur via `GET /referrals/validate`; invalid/expired/self-referral shows inline error but does not block setup; auto-filled when app was installed via a referral deep link (Screen 47) |
| **[REV2] Under-18 Blocked State (component)** | Full-screen, non-dismissable state shown when DOB < 18 (or when an Underage Suspect report is upheld, Screen 39). **Visuals:** illustration, headline "You must be 18 or older to use this app", short policy explanation. **Components:** "Read our policy" (→ Screen 68), "Contact Support" (→ Screen 66, limited to category "Age verification"), "Log Out". No back navigation, no profile created, no access to feed. **Logic:** `status = UNDERAGE_BLOCKED`; store only a salted hash of phone + device fingerprint + DOB to block re-registration with a different DOB for 12 months; no other PII retained beyond legal minimum. **Support path:** user claiming an error submits a ticket; admin verifies ID in the back-office (Section 23, A4) and can lift the block with an audit entry. |

---

## 8. SECTION B: Host Verification Flow

### Screen 07: Hoster Verification Method Selection
| Aspect | Specification |
|---|---|
| **Visuals** | Header "Verify Your Identity to Start Hosting"; two selectable cards |
| **Option 1: Video Verification (Fast Track)** | SLA 1–2 hours; 15-second front-camera recording with live facial gestures |
| **Option 2: Voice Verification** | SLA up to 24 hours; 15-second clear voice recording reading a sample script |
| **Components** | "Proceed with Selected Method" CTA (disabled until a card is chosen) |
| **Logic** | Video → Screen 08; Voice → Screen 09. Store `verification_method`. |
| **Entry** | From Screen 05 (new female host) or Screen 36 (conversion) or Screen 37 (approved male host first-time verification **[OPEN: do approved male hosts also verify?]**) |
| **Edge** | If a pending/approved verification exists, bypass this screen to Screen 10 or 24 |

### Screen 08: 15-Second Video Verification
| Aspect | Specification |
|---|---|
| **Visuals** | Circular front-camera viewfinder with face-alignment guide |
| **Components** | 15 s progress ring, dynamic prompt bar (e.g., "Look straight" → "Turn head right" → "Blink naturally" → "Smile"), buttons: **Start Recording / Retake / Submit** |
| **Prompt sequence** | Randomized per attempt (anti-replay); prompts timed within the 15 s window |
| **Capture** | 720p / 30 fps, front camera only; liveness metadata captured (face detection frames, gesture timestamps, device sensors) |
| **Logic** | Auto-stop at **15.00 s**; encrypted upload (TLS + at-rest AES-256) to verification queue; thumbnails never shown publicly |
| **Pre-checks** | Single face detected, face centered, adequate light (luminance threshold), camera/mic permission granted |
| **Errors** | Face lost > 2 s (restart prompt), low light warning, upload failure (retry with resume), permission denied (deep link to settings) |
| **Rate limit** | Max 5 attempts/day; max 3 rejected applications in 30 days before manual cool-off |
| **Next** | Submit → Screen 09A (language selection) → Screen 10 |

### Screen 09: Voice Verification Recording
| Aspect | Specification |
|---|---|
| **Visuals** | Script card with **randomized 3-sentence statement** (Hindi/English per app language), live audio waveform |
| **Components** | "Hold to Record" / "Tap to Record" button (configurable), playback preview, **Retake**, **Submit for Review** |
| **Validation** | Duration min 10 s, max 20 s (target 15 s); ambient noise (SNR) check before enabling Submit; clipping detection |
| **Format** | AAC/M4A 44.1 kHz mono, upload via encrypted channel |
| **Errors** | Too short/long, too noisy, mic permission denied, upload failure |
| **Next** | Submit → Screen 09A → Screen 10 |

### Screen 09A: Hoster Language Selection **[NEW]**
| Aspect | Specification |
|---|---|
| **Purpose** | Capture the languages the hoster speaks (requested right after verification recording) |
| **Visuals** | Header "Which languages can you speak?", searchable list of languages with chips; Hindi, English, Punjabi, Bengali, Tamil, Telugu, Marathi, Gujarati, Kannada, Malayalam, Urdu, etc. (list server-driven) |
| **Components** | Multi-select (min 1, max 8), "Continue" CTA |
| **Logic** | Stores `host_languages[]`; prefilled from Screen 06 languages (editable). Used in host card tags, filters (Screen 14), and ranking. |
| **Edge** | Editable later in Screen 26; if skipped due to crash, dashboard Online toggle is blocked until set |
| **Acceptance** | Host cannot go Online with 0 languages |

### Screen 10: Verification Pending / Under Review
| Aspect | Specification |
|---|---|
| **Visuals** | Clock illustration, "Application Under Review" |
| **Components** | ETA indicator ("1–2 Hours for Video" / "Within 24 Hours for Voice"), "Explore App as Guest User" secondary CTA |
| **Logic** | User has **restricted normal-user permissions** (can browse; calls permitted per policy **[OPEN]**). Persistent top banner: "Host verification in progress". Push on decision. |
| **SLA monitoring** | Admin queue SLA alerts at 75% of SLA window; escalation if breached |
| **Edge** | Re-opening app polls `GET /host/verification/status`; also driven by push + WebSocket event |

### Screen 11: Verification Result (Approved / Rejected)
| State | Specification |
|---|---|
| **Approved** | Congratulatory splash (confetti), "Host Mode" badge unlocked, "Launch Host Dashboard" CTA → Screen 11A (first time) else Screen 24 |
| **Rejected** | Banner with reason code mapped to copy (poor lighting, script mismatch, liveness failed, face not visible, suspected minor, duplicate account); "Re-apply Now" CTA → Screen 07. Permanent reject (fraud) shows support contact, no re-apply |
| **Audit** | Reviewer ID, decision timestamp, reason stored |

### Screen 11A: Hoster Onboarding Tutorial & Terms Agreement
| Aspect | Specification |
|---|---|
| **Visuals** | Video tutorial player (host guidelines, payout structure, code of conduct, call handling) |
| **Components** | Must-watch progress (≥ 90% to enable checkbox), "Accept Terms & Conditions" checkbox, "Proceed to Dashboard" CTA |
| **Logic** | Store `host_terms_version`, accepted_at, IP, device. Re-prompt on version bump |

### Screen 11B: Daily Earnings Leaderboard Hub
| Aspect | Specification |
|---|---|
| **Visuals** | Tabs Daily / Weekly / Monthly; ranked list (avatar, nickname, level badge, total diamonds earned) |
| **Components** | Sticky personal rank pill (current rank, diamonds needed for next tier) |
| **Logic** | Computed from net earnings ledger; cached, refresh every 5 min; timezone **IST** day boundary **[OPEN]**; top-100 shown + own rank |
| **Privacy** | Hosts can opt out of public listing (shows "Hidden") **[recommended]** |
| **Entry** | Host Dashboard card / tab |

### Screen 12: App Permissions Primer
| Aspect | Specification |
|---|---|
| **Visuals** | Modal explaining need for **Camera, Microphone, Push Notifications** |
| **Components** | "Grant Permissions" CTA, "Not now" link |
| **Logic** | Sequential OS prompts; track granted/denied; denied states handled contextually later (e.g., before first call, re-prompt with Settings deep link) |
| **Android 13+/iOS** | Notification permission required via runtime prompt |
| **Acceptance** | App never crashes if any permission is denied |

---

## 9. SECTION C: Normal User Core Experience

### Screen 13: Home Feed & Host Discovery
| Aspect | Specification |
|---|---|
| **Header** | User avatar, Diamond balance pill, "+" Recharge icon (→ Screen 30), Notification bell |
| **Banner carousel** | Promotional banners (server-driven), auto-scroll 4 s |
| **Category tabs** | Popular, New, Video Hosts, Audio Hosts, Nearby |
| **Feed grid** | 2-column cards: cover photo, status badge (Online green / Busy red), nickname, country flag, language tags, per-minute rate (voice/video) |
| **FAB** | "Quick Match / Random Call" with radar icon → mode selector (Voice/Video) → Screen 15 |
| **Visibility rule [NEW]** | Feed does **not** show every online host; slice determined by ranking engine and filters (§5.5). Offline favorites/friends may be shown in a "Favorites" row. |
| **Presence Push Engine** | Triggers push when a **favorited or friended** host goes Online (see §5.4, §19). Deep link opens Host Profile (Screen 16). |
| **Logic** | Pull-to-refresh; infinite scroll (page size 20, cursor-based); real-time WebSocket presence deltas patch visible cards; debounce updates to avoid flicker |
| **Empty/Error states** | No hosts: "No hosts available right now, try Quick Match"; offline: cached feed with banner |
| **Performance** | Image lazy-load with blurhash placeholders; first paint < 1.5 s on 4G |
| **Acceptance** | Status changes reflect in ≤ 2 s; filters persist for the session |
| **[REV2] Bell icon** | Opens **Screen 44** (Notification Center); shows unread count badge (capped "99+") |
| **[REV2] Favorites row** | Horizontal "Your Favorites" row pinned above the grid (only if user has favorites/friends): avatar, status dot, tap → Screen 16; "See all" → **Screen 43** |
| **[REV2] Banner tap** | Opens **Screen 46** (Banner / Promotion Detail) or a direct deep link when the banner config specifies one |
| **[REV2] Quick Match FAB** | Opens **Screen 13.1** (Mode Picker) before the radar |

#### Screen 13.1: Quick Match Mode Picker (Bottom Sheet) [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Let the user choose Voice or Video before the random-match radar (Screen 15), previously implied but unspecified |
| **Visuals** | Title "How do you want to talk?"; two selectable cards: **Voice** ("from 30 💎/min") and **Video** ("from 60 💎/min"); balance hint "Your balance covers about N min"; remembered last choice preselected |
| **Components** | Toggle "Match my languages first" (default on, uses profile languages); **Start Matching** CTA; close handle |
| **Logic** | Balance must cover ≥ 1 minute at the *lowest active rate* for the chosen mode; otherwise the CTA becomes "Recharge to continue" → Screen 30. Mode and language preference passed to `POST /match/start`. If server hint says no hosts available for a mode, that card shows "Few hosts online" (still selectable). |
| **Acceptance** | Sheet opens < 200 ms; chosen mode always matches the badge shown on Screen 15 |

### Screen 14: Host Filter & Search Bottom Sheet
| Aspect | Specification |
|---|---|
| **Filters** | Call Mode (All / Video Only / Voice Only), Language (multi), Price Range slider (**30–200 💎/min**), Host Rating (4.0+, 4.5+, 4.8+) |
| **Components** | Search field (nickname/Host ID), "Reset Filters", "Apply Filters" |
| **Recommendation Algorithm Gating** | Index/boost host visibility using ratings, active time, user retention rates, and **net platform revenue** — particularly in random match queries (details §5.5) |
| **Business rule (from review)** | Hosts who are online often and generate more revenue are indexed higher and receive a larger share of random-call connections |
| **Logic** | Filters applied server-side; applied filter count badge on filter icon; recent searches stored locally (max 10) |
| **Acceptance** | Filters never return hosts that don't support the selected mode |

### Screen 15: Random Call Matching Radar
| Aspect | Specification |
|---|---|
| **Visuals** | Pulsing sonar animation, user avatar center, host avatars orbiting |
| **Components** | "Matching with available host…", Mode badge (Voice/Video), "Cancel Match" |
| **Logic** | `POST /match/start {mode}`; backend queries pool of **online, unengaged hosts supporting the requested mode**, ranks per §5.5, sends invite to top candidate; if no accept in 30 s (or decline), fallback to next candidate. Target: **route to Screen 17 within 10 s**; hard timeout 30 s → "No hosts available" with retry. |
| **Pre-check** | Balance ≥ 1 minute at minimum rate for the mode |
| **Edge** | User cancels → release host lock immediately; user receives call from nothing → n/a; same-host rematch cooldown 60 s |
| **Acceptance** | A host is never matched to two users simultaneously (atomic lock) |

### Screen 16: Host Public Profile
| Aspect | Specification |
|---|---|
| **Visuals** | Photo gallery carousel, short video intro reel, Host ID, Verification Badge |
| **Info** | Bio, age, languages, total talk time, follower count, rating summary |
| **Pricing cards** | Voice rate (e.g., 40 💎/min), Video rate (e.g., 80 💎/min); cards disabled (grayed) if mode disabled by host |
| **Reviews** | Ratings breakdown (5→1 bars), paginated reviews |
| **Bottom bar** | "Send Message", "Voice Call", "Video Call" |
| **Logic** | Call tap → check balance ≥ 1 min; insufficient → Screen 30 (return to profile after purchase). Chat button disabled if chat mode off. Block/Report via overflow menu |
| **Extras** | Add to Favorites toggle on profile (heart) **[recommended]** |

### Screen 17: Outbound Call Ringing (User)
| Aspect | Specification |
|---|---|
| **Visuals** | Full-screen blurred host photo, host avatar with pulsing ring, "Calling [Host Name]…" |
| **Components** | Mode badge, per-minute billing reminder ("80 💎/min, charged from pickup"), red "Cancel / Hang Up" |
| **Logic** | Creates call session `RINGING`; push + socket ring to host; **30 s timeout** → `Host Unavailable` message, session `MISSED`; no charge. Accept → WebRTC negotiation → Screen 19/20 and billing starts. |
| **Edge** | Host goes busy during ring → immediate fail; user network drop → session cancel; ringtone/vibration feedback on caller side |


### Screen 43: Favorites & Friends List [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Let users view and manage the hosts that power the Presence Push Notification Engine (§5.4) |
| **Entry** | Profile → Favorites & Friends; Feed "Your Favorites" row → See all; heart toggle on Screen 16; after Screen 23 actions |
| **Visuals** | Segmented tabs **Favorites** · **Friends**; search bar; list rows with avatar, nickname, verified badge, status (Online / Busy / Offline + "last seen"), language tags, voice and video rates |
| **Row actions** | Quick **Voice**, **Video** and **Chat** buttons (disabled if host is Offline/Busy or the mode is disabled); **bell toggle** "Notify me when online" (default on); overflow: Remove, Report, Block |
| **Sorting** | Online first, then by most recent interaction |
| **Logic** | `GET /users/me/favorites`, `/friends`; presence updates via WebSocket; swipe-to-remove with Undo snackbar (5 s); removing a host immediately stops presence pushes for that host (≤ 1 min server propagation); banned or reverted hosts are removed automatically with a one-time notice |
| **Limits** | Max 100 favorites and 100 friends (remote-config). Friend vs Favorite semantics: both are one-way follows with identical push behavior in v1 (**[OPEN #17]**) |
| **Empty state** | "No favorites yet. Rate your next call and tap the heart." with CTA to Explore |
| **Acceptance** | Toggling the bell off prevents pushes for that host only; list reflects status changes ≤ 2 s |

### Screen 44: Notification Center [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Single in-app inbox for every alert (what the Feed header bell opens) |
| **Entry** | Bell icon on Screen 13 (user) and Screen 24 (host); tapping a push opens the related screen directly and marks it read |
| **Visuals** | Filter chips **All · Activity · Offers · System**; items grouped Today / Yesterday / Earlier; each item: icon, title, one-line body, relative time, unread dot |
| **Item types** | Favorite host online; missed call (host); verification result; payment result; withdrawal status; KYC status; billing dispute outcome; ticket reply; strike/warning; offers/promotions; level change; statement ready |
| **Components** | "Mark all read"; gear → **Screen 60**; swipe left to dismiss; tap → deep link |
| **Logic** | Server-persisted, 30-day retention, cursor pagination (20), unread count synced across devices and pushed via socket. Official announcements are a single record shown both here (System filter) and in Screen 27's System Notices tab. |
| **Empty state** | "You're all caught up" |
| **Acceptance** | Badge count equals unread items; deep links work from cold start |

### Screen 45: User Call History [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Users' own log of calls (hosts have Screen 25) |
| **Entry** | Profile → Call History; Wallet → "Recent calls" |
| **Visuals** | Filter chips **All · Voice · Video · Not connected**; rows: host avatar, nickname, mode icon, date/time, duration, diamonds spent, status (Completed, Not answered, Declined, Failed — **not charged**) |
| **Row actions** | **Call again** (voice/video, respects host status), Chat, Add to Favorites (if not added), **Report a charge** (→ Screen 49) |
| **Detail view** | Bill breakdown: minutes × rate, gifts sent in call, total; rating given (editable for 24 h); host's current status |
| **Logic** | Cursor-paginated; 12-month retention; failed/unconnected calls display "No charge" (or "Refunded" when minute 1 was auto-refunded, §5.2) |
| **Acceptance** | Totals equal the sum of the user's ledger entries for the call |

---

## 10. SECTION D: Real-Time Communication & In-Call Interaction

### Screen 18: Incoming Call Overlay (Host)
| Aspect | Specification |
|---|---|
| **Visuals** | Full-screen caller card: user avatar, username, **account level/recharge badge**, call type tag ("Incoming Video Call" / "Incoming Voice Call") |
| **Components** | Green "Swipe to Accept", red "Decline" |
| **Logic** | Custom ringtone + vibration; **30 s countdown**; auto-decline when unattended; **3 consecutive unhandled calls → host auto-switched Offline** (notification explains) |
| **Delivery** | High-priority FCM/CallKit (iOS) / full-screen intent (Android) so overlay shows on lock screen |
| **Routing restriction** | Only call types the host enabled in Screen 24 are routed |
| **Outbound restriction** | Hosts cannot initiate calls. |
| **Voice → Video upgrade** | During active voice call, a user-initiated video-upgrade request shows an inbound modal to the host requiring **explicit acceptance** before video streams start; decline keeps voice only; 15 s timeout = decline. Billing switches to video rate from the next billing boundary after acceptance **[OPEN: or immediately]** |
| **[REV2] Upgrade modal** | Fully specified in **Screen 18.1** below |

#### Screen 18.1: Voice→Video Upgrade Request Modal (Host) [REV2]
| Aspect | Specification |
|---|---|
| **Visuals** | Modal over the active voice screen: "[User] wants to switch to video"; shows video rate and the host's estimated net earnings per minute; 15 s countdown ring |
| **Components** | **Accept** (green), **Decline** (red). No "ignore" state; timeout counts as decline |
| **Logic** | Accept → verify camera permission (if denied, prompt Settings and auto-decline after 15 s); renegotiate WebRTC with video track; billing switches to video rate per the rule in Screen 18 (next boundary by default). Decline → user sees toast "Host prefers voice only". |
| **Guards** | If host's Video Mode is disabled (Screen 24), request is **auto-declined server-side** and never shown. Max 3 requests per call; 60 s cooldown after any decline. |
| **Acceptance** | No video frames are sent or rendered before explicit acceptance; both parties see consistent mode after a dropped connection |

### Screen 19: Active 1-on-1 Video Call
| Aspect | Specification |
|---|---|
| **Visuals** | Full-screen remote WebRTC video; movable local PiP (snaps to corners); top pills: **Call Duration (MM:SS)** and **Diamond Deduction Ticker** ("-80 💎/min") |
| **Controls** | Mic mute/unmute, camera flip, video on/off (falls back to audio), End Call |
| **Bottom toolbar** | "Send Gift", "Text Chat" drawer toggle, "Report/Block" shield |
| **Billing logic** | Minute 1 at 00:00; subsequent at T+60 s; continuous server-side balance check (§5.2) |
| **Media** | WebRTC, adaptive bitrate, TURN fallback; target ≤ 400 ms end-to-end latency; auto-degrade to audio on poor bandwidth with prompt |
| **Safety** | Server-side frame sampling for moderation (Screen 38); screen recording detection warning where OS allows |
| **Edge** | Incoming PSTN/phone call interrupts → hold state; app backgrounded → audio continues, video paused; reconnect window 10 s |

### Screen 20: Active 1-on-1 Voice Call
| Aspect | Specification |
|---|---|
| **Visuals** | Minimalist: host & user avatars, animated waveforms, elapsed timer, diamond deduction ticker |
| **Controls** | Speakerphone toggle, Mute, Gift, End Call; "Request Video" (user only) |
| **Audio routing** | Bluetooth/wired headset support; proximity sensor screen-off |
| **[REV2] Request Video** | User-only button "Request Video" opens **Screen 20.1** below |

#### Screen 20.1: Video Upgrade Pending State (User) [REV2]
| Aspect | Specification |
|---|---|
| **Visuals** | Inline overlay on the voice call: "Asking [Host] to switch to video…", 15 s countdown ring, new rate shown ("Video: 80 💎/min") |
| **Components** | **Cancel request**; if balance is below 1 minute of the video rate, the request is blocked and a **Recharge** prompt (Screen 22 drawer) appears instead |
| **Logic** | Voice billing continues unchanged until the host accepts. Accepted → animated transition to Screen 19. Declined/timeout → toast and Request Video disabled for 60 s. |
| **Acceptance** | User is never charged video rate before acceptance; cancelling immediately clears the host's modal |

### Screen 21: In-Call Virtual Gift Bottom Sheet
| Aspect | Specification |
|---|---|
| **Visuals** | Tabbed grid of animated gifts (e.g., Rose 10 💎, Heart 50 💎, Crown 500 💎, Sports Car 2,000 💎); current balance; "Quick Buy" link (→ Screen 22 drawer / 30) |
| **Logic** | Tap gift → confirm for high-value (≥ 500 💎) → instant deduction → Lottie animation played on **both** sides → credit host ledger (net of commission) → ledger entry type `GIFT` |
| **Rules** | Insufficient balance disables gift and surfaces Quick Buy; gift animations cached locally; combo support (x2, x5) |
| **Acceptance** | Atomic debit/credit; no gift without sufficient balance even under race conditions |

### Screen 22: Low Balance Warning & Quick Top-Up Drawer
| Aspect | Specification |
|---|---|
| **Visuals** | Yellow banner when remaining balance < 2 minutes of talk time |
| **Components** | Modal sheet with 1-tap micro-bundles (e.g., 50 💎 for $0.49) |
| **Logic** | Call continues uninterrupted while purchasing; on purchase success balance updates via socket; if balance reaches 0 and no top-up within **15 s grace**, call disconnects cleanly with summary |
| **Edge** | Payment pending (UPI) extends grace up to 30 s **[recommended]**; failed payment shows inline error |

### Screen 23: Call Ended & Summary
| Variant | Specification |
|---|---|
| **Normal User** | Metrics: total duration, total diamonds spent. Feedback: **1–5 star rating**, compliment tags ("Friendly", "Great Voice", "Polite"), optional text. **Relationship actions (required, always visible): "Add Friend" and "Add to Favorites"** buttons on wrap-up modal. |
| **Hoster** | Metrics: total duration, gross diamonds earned, platform commission %, net diamonds credited |
| **Logic** | Rating `POST /calls/{id}/rating`; favorites/friends feed the Presence Push Engine (§5.4); skip allowed; rating prompt shown only for calls ≥ 30 s |
| **Edge** | Hosts do not see user's rating until after review window; low ratings (≤ 2) trigger optional report prompt |
| **[REV2] Report a charge** | Small link "Something wrong with this charge?" (user variant only, visible for 7 days) → **Screen 49** with the call pre-filled |

---

## 11. SECTION E: Hoster Management & Dashboard

### Screen 24: Hoster Control Dashboard & Availability Hub
| Aspect | Specification |
|---|---|
| **Master toggle** | Online/Offline (Green/Gray) |
| **Channel switches** | **Voice Mode** (Enabled/Disabled), **Video Mode** (Enabled/Disabled), **Chat Mode [NEW]** (Enabled/Disabled) |
| **Preference** | Host chooses whether she is comfortable with video, audio, or both; **only matching call types are connected** |
| **Today's summary card** | Diamonds earned today, completed calls, talk time (hrs/mins), missed calls |
| **Status indicator** | "Go Live / Ready" with connection health (network quality, mic/camera status) |
| **Logic** | **Cannot go Online if both Voice and Video are disabled.** Chat-only availability **[OPEN: allow Online with chat only?]**. Pre-online checks: permissions granted, languages set, terms accepted. Auto-offline after 3 missed calls; app kill → offline after heartbeat timeout |
| **Extras** | Quick link to leaderboard (11B), earnings, notices |
| **[REV2] Quick links row** | Reviews & Ratings (**52**), Levels & Benefits (**53**), Followers (**54**), Earnings Analytics (**50**), Leaderboard (11B); header bell → **Screen 44** |
| **[REV2] Schedule & DND** | "Schedule" entry opens **Screen 24.1** below |

#### Screen 24.1: Availability Schedule & Do-Not-Disturb (Bottom Sheet) [REV2]
| Aspect | Specification |
|---|---|
| **Visuals** | Two sections. **Do Not Disturb:** quick chips "30 min", "1 hour", "2 hours", "Until tomorrow". **Weekly Schedule:** day rows (Mon–Sun) with up to 3 time slots each, timezone shown (device default) |
| **Components** | "Use schedule" master toggle; "Remind me when a slot starts" (default on); "Auto go Online at slot start" (default off); Save |
| **Logic** | DND sets host Offline immediately and shows a countdown banner; ends automatically (no auto-Online, host gets a "Ready to go Online?" push). Schedule slot start sends a reminder push (or goes Online if auto-online is enabled and the app is running). Slot end sets Offline **after** any active call finishes. The system never forces a host Online without explicit opt-in. |
| **Validation** | Slots cannot overlap; min 30 min; max 16 h/day; changes apply from the next slot |
| **Acceptance** | Active calls are never cut by schedule or DND; DND survives app restart |

### Screen 25: Hoster Call History & Earnings Logs
| Aspect | Specification |
|---|---|
| **Filters** | All, Answered, Missed, Rejected |
| **Card** | Caller username, avatar, timestamp, duration, diamonds earned, call type icon |
| **Logic** | Paginated; tap for detail (gross, commission, net, gifts); pull-to-refresh; date-range filter |

### Screen 26: Host Profile & Rate Configuration
| Aspect | Specification |
|---|---|
| **Visuals** | Edit mode; cover photo uploader; intro audio snippet recorder; greeting text editor; **languages editor [NEW]** |
| **Rate sliders** | Voice **30–80 💎/min**, Video **60–150 💎/min** (bounded by platform price bands; may vary by host level) |
| **Rules** | Rate changes take effect for new calls only; max 1 change per hour; all media goes through moderation before publishing |


### Screen 52: Host Reviews & Ratings [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Let hosts see the feedback that drives their ranking |
| **Entry** | Host Dashboard quick link; Host Profile (self view) |
| **Visuals** | Large average rating, total reviews, distribution bars 5★→1★; **compliment tag counts** ("Friendly", "Great Voice", "Polite"); reviews list: reviewer nickname + level badge, stars, tags, text, date |
| **Filters / sort** | All, 5★…1★, With comments; sort Recent / Lowest first |
| **Logic** | Hosts cannot edit or delete reviews; **Report review** (abusive/false/contains contact info) → moderation queue; contact details inside review text are masked; recent reviews weighted higher in ranking (§5.5); ratings ≤ 2 trigger a tips notification in Screen 44; no public reply feature in v1 (**[OPEN #27 area]**) |
| **Privacy** | Reviewer shown by nickname only; no phone, no spend amount |
| **Acceptance** | Average equals the value used by Screens 13/16; review appears within 1 minute of submission after the review window |

### Screen 53: Host Levels & Benefits [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Define and explain host levels referenced by the leaderboard rank pill (Screen 11B) and dashboard badge |
| **Entry** | Dashboard level badge; Screen 11B rank pill; Screen 32 |
| **Visuals** | Current level badge with progress bar to next level; ladder of levels (names configurable, e.g., Bronze → Silver → Gold → Platinum → Diamond) with perks per level; requirements table; "How to level up" tips; level history |
| **Level inputs** | Rolling 30-day net diamonds earned, average rating, answer rate, violation-free status |
| **Perks (configurable)** | Ranking boost multiplier (§5.5), price-band ceiling (Screen 26), commission tier (**[OPEN #22]**), priority payout, profile badge |
| **Logic** | Evaluated daily 00:00 IST; promotion immediate, demotion after 7-day grace; strikes cap the maximum level; commission or band changes apply to new earnings only; all thresholds in remote config |
| **Acceptance** | Level shown here equals the badge in feeds and leaderboard; progress percentage reconciles with ledger |

### Screen 54: Followers List (Host) [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Show who has favorited/friended the host (source of the follower count on Screen 16) |
| **Entry** | Dashboard quick link; Host Profile follower count |
| **Visuals** | Count header; searchable list: avatar, nickname, level badge, online status, last interaction date; "Top supporter" badge for the top 10% by lifetime spend (spend amounts are never shown) |
| **Actions** | Block, Report. Hosts cannot initiate calls; whether hosts may start a chat with a follower is **[OPEN #27]** |
| **Privacy** | Users can hide themselves from this list in Screen 61; hidden followers still count in the total and receive presence pushes normally |
| **Logic** | `GET /host/followers` cursor-paginated; unfollows are not notified |
| **Acceptance** | List size equals follower count minus hidden followers shown as "+N private" |

---

## 12. SECTION F: Direct Messaging & Chat Ecosystem

### Screen 27: Chat List & Inbox
| Aspect | Specification |
|---|---|
| **Visuals** | Search bar; conversation list (avatar, verified host badge, last message preview, timestamp, unread badge) |
| **Components** | **System Notices** tab (announcements, recharge credits, verification updates) |
| **Logic** | Realtime updates via socket; swipe to mute/delete; blocked users hidden |
| **[REV2] Tabs** | Segmented control: **Chats** · **Requests** · **System Notices**; Requests shows a count badge |
| **[REV2] Chat Requests tab (host side)** | A *request* is the first message from a user with whom the host has no existing thread. **Row:** user avatar, level/recharge badge, first-message preview (contact details masked), time. **Actions:** **Accept** (moves to Chats and unlocks replies), **Decline** (removed silently; user is not notified), **Block**, **Report**. Requests auto-expire after 7 days. Hosts with Chat Mode disabled (Screen 24) receive no requests, and users see "This host isn't accepting messages". The user side shows the thread normally with "Message sent. Waiting for [Host]" until accepted. Free-quota and paid-message rules (Screen 28) apply; handling of paid messages on decline is **[OPEN #19]**. |

### Screen 28: 1-on-1 Chat Conversation
| Aspect | Specification |
|---|---|
| **Header** | Contact avatar, name, online dot, direct call CTA buttons (users only) |
| **Quota banner** | "X of N free daily messages remaining today" |
| **Bubbles** | Text, emojis, media attachments |
| **Pricing & paywall** | First **10 messages per user-host pair per UTC calendar day are free** for users. From message 11: user charged **₹0.30** (or diamond equivalent) per text; host earns **₹0.03** per received message. **[OPEN: banner says 3 free, logic says 10]** |
| **Contact masking** | Automated pattern detection redacts phone numbers/emails/social handles → "XXXXXXXX" (server-side, before delivery; also obfuscated variants like "nine eight..." via ML) |
| **Logic** | Pre-send balance check; insufficient → Recharge CTA; chat requires host chat mode enabled |
| **Edge** | Free counter resets 00:00 UTC; counter not gamed by deleting messages |
| **[REV2] Attachment menu (+)** | Options: **Photo** (camera / gallery) and **Voice note** |
| **[REV2] Image picker** | Single image per message; handles iOS limited-photo access and Android photo picker; client compresses to ≤ 1 MB, max 1080 px, **EXIF/location stripped**; preview with Send/Cancel; sent bubble shows "Checking…" until server moderation (nudity scan) passes; blocked images show "Couldn't send this image" and count toward a moderation strike counter (Screen 57). |
| **[REV2] Voice note recorder** | Hold mic to record, slide left to cancel, slide up to lock hands-free; live waveform and timer; min 1 s, max 60 s; AAC; preview before send in locked mode; upload progress with retry; mic permission denied → inline prompt with Settings deep link. Counts as one message for quota and pricing **[OPEN #20]**. Playback in Screen 29. |
| **[REV2] Message states** | Sending → Sent → Delivered → Read (read receipts togglable in Screen 61) → Failed (tap to retry); typing indicator via socket |
| **[REV2] Overflow menu** | View profile, **Mute notifications** (1 h / 8 h / 1 week / always), Report (→ Screen 39), Block, Clear chat |

### Screen 29: In-Chat Media Viewer & Voice Note Player
| Aspect | Specification |
|---|---|
| **Visuals** | Full-screen photo viewer (pinch zoom); voice note bubble with waveform, play/pause, scrub |
| **Rules** | Media moderated (nudity scan) before delivery; voice notes max 60 s; pricing for media **[OPEN]** |

---

## 13. SECTION G: Virtual Currency, Wallet & Payout Operations

### Screen 30: User Diamond Recharge Store
| Bundle | Diamonds | Price | Bonus |
|---|---|---|---|
| 1 | 100 | 299 | none |
| 2 | 550 | 499 | +10% |
| 3 | 1,200 | 699 | +20% |
| 4 | 3,000 | 999 | +30% VIP |

> **[OPEN]** Currency not specified (assumed ₹ INR). Bundle 1 (100 💎 for 299) is a worse rate than Bundle 2 (550 💎 for 499) by a large margin; verify pricing intent.

| Aspect | Specification |
|---|---|
| **Components** | Balance header; payment: Apple IAP, Google Play Billing, UPI, Credit/Debit Card; "Purchase History" link |
| **Platform rule** | iOS digital currency must use Apple IAP; Android Play Billing (UPI via alternative where policy allows) |
| **Logic** | Server-side receipt validation; credit only after verified; idempotent on transaction ID; fraud checks; pending state for UPI; refund/chargeback reversal reduces balance (can go negative → block) |
| **[REV2] First-recharge offer** | Shown only to users with zero successful recharges: ribbon on bundles ("First recharge: extra +X% 💎") with optional countdown (e.g., 24 h from registration). Eligibility and terms evaluated server-side; offer disappears after first successful purchase. |
| **[REV2] Promo code** | Collapsible "Have a promo code?" field with Apply. Validations: invalid, expired, already used, not eligible for this user/bundle. Valid code shows the extra bonus on the selected bundle before payment. One code per purchase; recorded in `promo_redemptions`. |
| **[REV2] Links** | "Purchase History" → **Screen 31** (Purchases tab). After any payment attempt → **Screen 48** (Payment Result) |

### Screen 31: User Transaction History
| Aspect | Specification |
|---|---|
| **Ledger** | Date/time, type (Recharge, Call Deduction, Gift Sent, Chat Deduction), diamond delta (+/-), receipt ID |
| **Logic** | Filters by type/date; export-to-email for receipts; paginated |
| **[REV2] Tabs** | **All Transactions** (ledger above) · **Purchases** (Purchase History, the destination of the link on Screen 30) |
| **[REV2] Purchases tab** | Recharge orders list: date, bundle, diamonds + bonus, amount paid and currency, payment method, status chip (Success / Pending / Failed / Refunded), order ID. **Detail view:** receipt with invoice number, download PDF / send to email, "Payment issue?" (→ Screen 66 prefilled), "Check status" for Pending orders. |
| **[REV2] Call deduction rows** | Tapping a call-deduction row opens the call detail with a **Report a charge** action (→ Screen 49) |

### Screen 32: Hoster Earnings & Payout Wallet
| Aspect | Specification |
|---|---|
| **Visuals** | Available balance, lifetime earned, estimated fiat value (e.g., 10,000 💎 = $70.00) |
| **Components** | Commission explainer card (e.g., 30% platform fee), "Request Cash Out" CTA |
| **Rules** | Minimum withdrawal threshold (e.g., 5,000 💎, configurable); KYC must be complete |
| **[REV2] Links** | **Earnings Analytics** → Screen 50; **KYC chip** (Verified / Pending / Action needed) → Screen 51; **Level & benefits** → Screen 53; any TDS deducted shown in the balance breakdown |

### Screen 33: Hoster Withdrawal Method Setup
| Aspect | Specification |
|---|---|
| **Methods** | Bank Wire, UPI (India), PayPal, Local Wallet |
| **Fields** | Account number, IFSC/SWIFT, account holder name, Tax ID / **PAN verification** |
| **Logic** | PAN validated via KYC provider; name-match against account holder (penny-drop for bank/UPI); sensitive data encrypted, masked in UI; edit cooldown 7 days after change before withdrawal **[recommended]** |
| **[REV2] KYC status** | On submit, navigate to **Screen 51**. Screen 34 (withdrawal) is blocked until KYC is **Verified**. |

### Screen 34: Withdrawal Request & Confirmation Modal
| Aspect | Specification |
|---|---|
| **Visuals** | Amount input (diamonds), fiat payout, platform fee, net disbursement |
| **Components** | "Confirm Withdrawal" CTA (OTP/biometric re-auth), timeline disclaimer **3–5 business days** |
| **States** | Pending → Processing → Approved/Completed (or Failed with refund of diamonds) |

### Screen 35: Withdrawal History & Tracking
| Aspect | Specification |
|---|---|
| **List** | Past requests with status pills: Pending, Processing, Completed, Failed; tap for detail (reference ID, failure reason) |
| **[REV2] Tabs** | **Withdrawals** (list above) · **Documents** |
| **[REV2] Documents tab** | Monthly earnings statements (PDF), per-withdrawal payout receipts, quarterly TDS certificates, annual earnings summary. Filter by financial year (Apr–Mar). Each item: title, period, "Download" / "Share". Items still being generated show a "Preparing…" state and notify when ready (Notifications Catalogue). Availability depends on KYC and jurisdiction. |


### Screen 48: Payment Result (Success / Pending / Failed) [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Show the outcome of every recharge attempt (Screens 22 and 30) |
| **Entry** | Automatically after the IAP / UPI / card flow returns |
| **State: Success** | Animation; "+N 💎 added" (bonus shown separately); new balance; order ID; **Continue** returns to the origin (active call, Screen 16, or Feed); "View receipt" → Screen 31 Purchases tab |
| **State: Pending** | "Payment processing…"; explanation "Diamonds are credited as soon as the bank confirms (usually under 5 minutes)"; order ID; **Check status** (auto-polls every 5 s for 2 min, then continues in background); **Back to app**; push on resolution. Never blocks an active call. |
| **State: Failed** | Reason (declined, insufficient funds, timeout, gateway error); **Try again** (same bundle), **Choose another method**, **Contact support** (→ Screen 66 prefilled). Note: "If money was deducted it is refunded automatically; this can take 5–7 business days." |
| **State: Cancelled** | User backed out; return silently with no error |
| **Logic** | Server-side verification and gateway webhooks reconcile the final state; idempotent on order ID; unfinished IAP transactions are re-checked on app launch ("restore"); orders pending > 30 min raise an admin alert (Section 23, A8) |
| **Acceptance** | Diamonds are never credited twice; user always sees a terminal or "processing" state, never a blank screen |

### Screen 49: Billing Dispute / Report a Charge [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Give users recourse for wrongly billed minutes |
| **Entry** | Screen 23 link; Screen 45 call detail; Screen 31 call-deduction row; Help Center |
| **Visuals** | Call summary (host, date, duration, diamonds charged) with minute-by-minute billing ticks; reason radio list: *Call dropped / connection problem*, *Charged but call never connected*, *Charged after I ended the call*, *Host left or was inactive*, *Audio/video unusable*, *Unrecognized charge*, *Other*; comment box; optional screenshots (max 3) |
| **Eligibility** | Within 7 days of the call; one dispute per call |
| **Logic** | **Auto-resolve** rules run first: `connected_at` is null or media never established → instant refund; severe packet loss/very short connect → partial refund; otherwise goes to support queue with SLA 48 h. Outcomes: Approved (ledger `REFUND`, host earnings for those minutes reversed), Partial, Rejected with reason. Dispute appears as a ticket (type BILLING) in Screen 67. Abuse guard: users with a high dispute rate are flagged for review. |
| **Acceptance** | Refund appears in Screen 31 with reference to the dispute; host-side reversal reconciles in Screen 50 |

### Screen 50: Host Earnings Analytics & Gifts Received [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Break the wallet total (Screen 32) down so hosts understand and grow their income |
| **Entry** | Screen 32 → Earnings Analytics; Dashboard summary card |
| **Visuals** | Period selector (Today, 7D, 30D, Custom). KPI cards: net diamonds, estimated fiat, calls, talk time, average per call, answer rate. Stacked bar chart of earnings over time by source (**Voice, Video, Gifts, Chat**). Source breakdown table (gross, commission, net). Top callers (nickname + level badge only). **Peak hours** heatmap (when demand is highest) |
| **Tabs** | **Overview** · **Gifts Received** (animated icon, sender nickname, time, gross/net diamonds, linked call) |
| **Logic** | Aggregated from the ledger; day boundary IST by default (**[OPEN #14]**); data latency ≤ 5 min; export CSV to email (optional). Totals must equal Screen 32 balances after payouts. |
| **Acceptance** | Sum of sources equals total net earnings for the period; disputes/refunds are reflected as negative adjustments |

### Screen 51: KYC Verification Status [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Make payout KYC visible and recoverable (previously only form fields in Screen 33) |
| **Entry** | After Screen 33 submit; KYC chip on Screen 32; blocker message on Screen 34 |
| **Visuals** | Stepper: **Identity (PAN / Tax ID)** → **Bank / UPI verification** → **Review**. Each item shows Not started / Submitted / In review / Verified / Rejected (with reason). Masked data (e.g., PAN XXXXX1234X). Timeline with timestamps |
| **Components** | Context CTA: Complete KYC, Re-upload, Contact support |
| **Rejection reasons** | Name mismatch, invalid/inactive PAN, bank penny-drop failed, unclear document, applicant under 18 |
| **Logic** | Status from KYC provider webhooks; max 3 retries then manual review; withdrawals disabled unless **Verified**; changing payout details resets bank verification with a 7-day cooldown; all data encrypted and masked. Non-Indian hosts use a Tax ID flow (**[OPEN #23]**) |
| **Acceptance** | Screen 34 can never be reached with a non-Verified status, even via deep link |

---

## 14. SECTION H: User Role Conversion

### Screen 36: Female "Become a Hoster" Conversion Entry
- Located in **Profile → "Earn with Us"**.
- Benefits screen, income calculator (hours/day × avg rate × (1 − commission)).
- CTA "Start Hoster Verification" → Screen 07. Conversion can happen **any time**. **[REV2]** If the user is inside the 30-day reversion cooldown (Screen 55), the CTA is disabled and shows "Available again on DD MMM YYYY".

### Screen 37: Male "Become a Hoster" Eligibility & Application
| Aspect | Specification |
|---|---|
| **Header** | "Male Host Program Application" |
| **Gating trackers** | (1) **Tenure meter:** "58 / 60–90 days active" (exact threshold remote-config, default 60; **[OPEN: 60 vs 90]**); (2) **Rating gauge:** "Current 4.8 / Min 4.5"; (3) **Violation-free record:** zero community strikes |
| **CTA** | "Apply for Male Host Review" disabled until all criteria met, enabled after backend validation |
| **Rate limit rules** | **Role Reversion Cooldown:** converting hoster → normal user enforces mandatory **30-day** cooldown before re-converting. User → hoster conversion is immediate once eligible (no cooldown for the first upgrade). |
| **Logic** | `GET /host/eligibility` returns per-criterion status; admin review step on submit; notification on result |
| **[REV2] Reversion pointer** | Switching back from hoster to normal user is done in **Screen 55**; the cooldown it creates also disables this application screen |


### Screen 55: Hoster → Normal User Reversion [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Let a hoster step back to a normal user and make the 30-day cooldown visible and enforceable |
| **Entry** | Settings (Screen 40) → Switch to Normal User; Host Profile overflow menu |
| **Visuals** | Warning card listing what changes: host mode disabled, no incoming calls, removed from leaderboard, level reset, schedule cancelled. Cooldown explanation: "You can become a host again after DD MMM YYYY (30 days)". Pre-condition checklist: no active call; pending withdrawals shown |
| **Wallet choice** | Earnings wallet stays accessible after reversion; CTA "Withdraw first" (→ Screen 34) or "Keep balance and withdraw later" |
| **Components** | Optional reason survey; confirmation checkbox; OTP re-authentication; **Confirm Switch** (red) |
| **Logic** | Sets `role = USER`, `host_status = REVERTED`, `revert_cooldown_until = now + 30 days`; host forced Offline; schedule and DND cleared; pending payouts continue; Screens 36/37 CTAs disabled with the cooldown date. Cooldown cannot be bypassed from the client; override only by admin with audit. |
| **Re-conversion** | After cooldown, whether re-verification (Screen 07) is required is **[OPEN #26]**; default: not required if reverted < 90 days ago and previously Approved |
| **Acceptance** | Reverted users never receive calls; API rejects re-conversion before `revert_cooldown_until` |

---

## 15. SECTION I: Trust, Safety, Settings & Moderation

### Screen 38: In-Call Content Moderation Warning Overlay
- Remote video auto-blurred; notice: "Potential policy violation detected. Continued violation will terminate the call and ban your account."
- Trigger: computer-vision frame analysis every **5–10 s** (nudity/prohibited content).
- Escalation: 1st detection = warning + blur; repeat within the session = call terminated; repeated sessions = account suspension/ban. Human review queue for borderline; false-positive appeal path.
- Billing during blur: continues unless call terminated for host violation (user refunded last minute **[recommended]**).
- **[REV2]** Confirmed violations (automatic repeat or human review) create a strike and show **Screen 57** (Policy Strike / Warning Notice) post-call or on next app open.

### Screen 39: Report User Bottom Sheet
- Reasons: Nudity/Inappropriate Content, Harassment/Abuse, Underage Suspect, Fraud/Scam, Impersonation.
- Components: screenshot upload, optional comment, "Submit Report & Block".
- Logic: Auto-block on submit; case created with severity; **Underage Suspect** = priority P0 review; reporter anonymity maintained.
- **[REV2]** After submit, a confirmation shows the case ID and a "Track this report" link to **Screen 58**.

### Screen 40: User Profile & Global Settings
- User info card, edit profile (DOB and gender locked), language selection, dark/light toggle.
- Links: Blocked Users, Community Safety Guidelines, T&C, Privacy Policy, Log Out, Delete Account (GDPR/DPDP compliant), Notification preferences (including presence-push mute), Host application entry (Screen 36/37).
- **[REV2] Menu structure:** *Account:* Edit profile, Change Phone Number (**62**), Privacy & Security (**61**), Notification Preferences (**60**). *Activity:* Favorites & Friends (**43**), Call History (**45**), Purchase History (**31**), My Reports (**58**). *Earn:* Refer & Earn (**47**), Earn with Us / Male Host Program (**36/37**), Switch to Normal User (**55**, hosters only). *Help:* Help & Support (**65**), My Tickets (**67**), Safety Center (**59**). *About:* About & App Info (**63**), legal documents via **68**.

### Screen 41: Blocked Users Management
- List: avatar, name, Unblock button; confirm on unblock.

### Screen 42: Account Deletion & Data Erasure
- **14-day grace period** warning; wallet balance forfeiture disclaimer (pending payouts must be withdrawn first **[recommended]**); re-auth via password/OTP; "Permanently Delete Account" button.
- Logic: account hidden immediately; login during grace offers restore; after 14 days hard-delete PII; retain financial/legal records per regulation (anonymized).


### Screen 56: Account Suspended / Banned & Appeal [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | End state for restricted accounts, with an appeal path |
| **Entry** | Login/launch when `status = SUSPENDED` or `BANNED`; mid-session forced logout via socket (`account.restricted`) |
| **Visuals** | **Temporary:** "Account suspended until DD MMM YYYY" with countdown. **Permanent:** "Account permanently banned". Reason category (e.g., "Violation of community guidelines: inappropriate content"), reference ID, date, plain-language "what this means" (calling disabled; wallet handling per policy) |
| **Appeal section** | **Appeal this decision** → form: statement (min 50 chars), optional evidence (max 3 files), optional contact email; **Appeal status tracker** (Submitted → In review → Decision) |
| **Other components** | Contact Support (→ Screen 66), Community Guidelines (→ Screen 68), Log Out |
| **Logic** | One appeal per action, within 30 days; creates ticket type APPEAL (SLA 72 h). **Overturned:** account restored, strike removed, push sent. **Upheld:** final. Temporary suspensions lift automatically. Hosts' pending earnings are held during review. Wallet handling on permanent bans is **[OPEN #25]**. Underage cases follow Screen 06's blocked state instead. |
| **Acceptance** | A restricted account cannot reach any other screen, even with a valid token; appeal status survives re-login |

### Screen 57: Policy Strike / Warning Notice [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Tell users and hosts clearly when they receive a warning or strike |
| **Entry** | Full-screen interstitial post-call or on next app open after a confirmed violation; also listed in Screen 44 |
| **Visuals** | Severity tag (**Warning**, **Strike n of 3**, **Final warning**); violation type; date; reference (call/chat) without exposing the reporter; blurred thumbnail of flagged content (if applicable); consequence text (e.g., "Strike 2: ranking reduced for 7 days", "Strike 3: account suspension"); strike expiry date |
| **Components** | **I Understand** (required acknowledgement), "Community guidelines" (→ Screen 59/68), "Disagree? Appeal" (→ Screen 66, type STRIKE_APPEAL) |
| **Logic** | Ladder: Warning → Strike 1 → Strike 2 → Strike 3 = suspension; severe violations (e.g., solicitation of explicit content) skip to suspension. Strikes expire after a configurable period (default 90 days, **[OPEN #24]**). Strikes affect ranking (§5.5), host level cap (Screen 53) and male-host eligibility (Screen 37). Acknowledgement is logged. |
| **Acceptance** | User cannot continue to Feed/Dashboard until acknowledged; strike count here matches the admin panel |

### Screen 58: My Reports & Outcomes [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Give reporters visibility into what happened to their report |
| **Entry** | Settings → My Reports; "Track this report" on Screen 39; push notification |
| **Visuals** | List of reports: target (nickname or "User"), reason, date, case ID, status chip (**Received · Under review · Action taken · No violation found · More info needed**). Detail: timeline and generic outcome text; "Blocked ✓" with Unblock link |
| **Components** | When status is *More info needed*: add comment and upload evidence |
| **Logic** | Outcome messages never reveal the exact penalty or any private data of the reported person; push on status change; 12-month retention; repeated unfounded reports trigger a warning to the reporter |
| **Acceptance** | Status always matches the moderation queue state |

### Screen 59: Safety Center [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | One place for safety education and emergency help |
| **Entry** | Settings → Safety Center; shield icon in calls ("Safety tips"); Screen 11A tutorial |
| **Sections** | (1) Safety tips for calls and chat: never share personal details, money, OTPs; don't move to other apps; recognize scams. (2) How we protect you: moderation, contact-masking, verification. (3) How to report and block (deep links to Screens 39/41). (4) 18+ only policy. (5) **Emergency resources**: country-specific helplines, e.g., India: 112 (emergency), 1930 (cybercrime) — **verify numbers with Legal before launch** |
| **Components** | "Report an emergency" → Screen 66 with category Safety (P0 queue; clearly states it does not replace local authorities); Community Guidelines (→ Screen 68) |
| **Logic** | Content is CMS-managed and localized (Hindi/English); country resources chosen by account country |
| **Acceptance** | Reachable within 2 taps from any call screen and Settings |

### Screen 60: Notification Preferences [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Control push categories and quiet hours (supports §5.4 anti-fatigue) |
| **Entry** | Settings → Notification Preferences; gear in Screen 44 |
| **Visuals** | Groups with toggles: **Presence alerts** (master; per-host controls in Screen 43; frequency "All / Max 1 per day"); **Chat messages**; **Offers & promotions**; **Payments & wallet**; **Call alerts** (hosts: incoming calls cannot be disabled while Online); **Account & safety** (locked on). Quiet hours (default 22:00–08:00 local) applying to presence and promotional pushes |
| **Banner** | If OS notification permission is off: "Notifications are off" with Open Settings |
| **Logic** | Stored server-side and enforced in the notification service; critical categories (verification, payouts, safety) always delivered, with SMS fallback where applicable |
| **Acceptance** | Disabled categories never push; caps from §5.4 still apply on top |

### Screen 61: Privacy & Security (incl. Active Devices) [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Privacy toggles and session management |
| **Entry** | Settings → Privacy & Security |
| **Sections** | **Active devices:** list (device model, OS, approximate location, last active, "This device"); **Log out** per device and **Log out all other devices**. **Privacy toggles:** appear in hosts' follower lists, show online/last-seen in chat, read receipts. **App lock:** optional biometric/passcode (**[OPEN #29]**). **Permissions:** camera/mic/notifications status with Settings deep links. **Data:** Download my data (request), Delete Account (→ Screen 42), Blocked Users (→ Screen 41) |
| **Logic** | Remote logout revokes the refresh token and kicks the socket within 10 s; data export produces a ZIP of JSON delivered by email within 30 days (rate limit 1 per 30 days) |
| **Acceptance** | A logged-out device cannot call any API with its old token |

### Screen 62: Change Phone Number [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Phone is the account identity; users need a safe way to change it |
| **Entry** | Settings → Change Phone Number; Privacy & Security |
| **Flow** | 1) Info + OTP to **current** number. 2) Enter new number (E.164, must not belong to an existing account). 3) OTP to **new** number. 4) Success: other sessions logged out, confirmation SMS to both numbers |
| **Limits** | Once per 30 days; same OTP rate limits as Screen 03 |
| **Lost old number** | Support-assisted via ticket with identity verification (admin tool, Section 23, A4) |
| **Hosts** | Payout method re-verification cooldown after a number change is **[OPEN #23 area]** |
| **Acceptance** | Old number can register as a new account only after the change completes |

### Screen 63: About & App Info [REV2]
| Aspect | Specification |
|---|---|
| **Visuals / Components** | App version and build; **Check for update**; Terms, Privacy, Community Guidelines, Refund Policy (→ Screen 68); open-source licenses; Rate us; company details and **Grievance Officer** contact (required by Indian IT rules); support email; "Copy diagnostic ID" for support |
| **Logic** | Version compared against `min_supported_version` (Screen 64) |

---

## 15A. SECTION J: Support, System States & Legal [REV2]

### Screen 64: Global System States (Offline / Error / Maintenance / Force Update) [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Consistent handling of non-happy-path app states |
| **No internet** | Full-screen "No internet connection" with **Retry** and Open Settings. Transient loss shows a non-blocking top banner. In a call: "Reconnecting…" overlay for up to 10 s, then the call ends and billing stops per §5.2. Chat messages show Failed with retry |
| **Server error / timeout** | "Something went wrong" with Retry and a copyable error code |
| **Maintenance** | Blocking; message and ETA from remote config; auto-retry every 30 s; allow-list for QA accounts |
| **Force update** | Blocking "Update required" (`min_supported_version`) with **Update Now** → store. **Soft update:** dismissible bottom sheet, re-shown after 3 days |
| **Region unavailable (optional)** | "Service isn't available in your country" |
| **Logic** | Driven by `GET /config` at launch and socket 503 events; states never lose unsent user input |
| **Acceptance** | No blank screens on any failure; maintenance flag takes effect within 60 s |

### Screen 65: Help Center (FAQ) [REV2]
| Aspect | Specification |
|---|---|
| **Entry** | Settings → Help & Support; links from Screens 48, 49, 51, 56 |
| **Visuals** | Search bar; categories: *Account & Login, Calls & Billing, Wallet & Payments, Host Verification & Payouts, Safety & Reporting, Chat*; FAQ accordions with "Was this helpful?" |
| **Components** | Sticky **Contact Support** (→ Screen 66); **My Tickets** with open-ticket badge (→ Screen 67) |
| **Logic** | CMS-managed articles in Hindi/English; top FAQs cached offline; search over titles and bodies; article deep links |

### Screen 66: Contact Support / Create Ticket [REV2]
| Aspect | Specification |
|---|---|
| **Visuals** | Category dropdown: *Payment issue, Call or billing problem, Verification, Payout / KYC, Account access, Report a bug, Safety emergency, Appeal, Age verification, Other*; related-item selector (recent call/transaction/withdrawal; prefilled when launched from context); subject; description (20–1000 chars); attachments (max 3, 10 MB each); consent toggle to attach diagnostics (app version, device, user ID, network) |
| **Submit** | Ticket ID shown with SLA by category (e.g., Payments 24 h, Verification 24 h, Safety P0 priority) |
| **Rules** | Max 5 tickets/day; duplicate detection suggests the existing open ticket; Safety category shows authority-contact info |
| **Acceptance** | Ticket created with related-entity link so agents see the call/transaction without asking |

### Screen 67: My Tickets & Ticket Detail [REV2]
| Aspect | Specification |
|---|---|
| **List** | Status chips: Open, Awaiting your reply, Resolved, Closed; last update; unread dot |
| **Detail** | Conversation thread (agent replies, attachments), status timeline, linked item (call/withdrawal), **Reply**, **Reopen** (within 7 days of resolution), **CSAT** (1–5 + comment) on resolve |
| **Logic** | Push on agent reply; types include BILLING, PAYMENT, KYC, APPEAL, STRIKE_APPEAL, SAFETY, GENERAL; SLA timer visible to agents only |

### Screen 68: Legal Document Viewer [REV2]
| Aspect | Specification |
|---|---|
| **Purpose** | Single in-app viewer for Terms of Service, Privacy Policy, Community Guidelines, Host Terms, Refund Policy |
| **Visuals** | Title, version and effective date; language toggle (Hindi/English); text-size control; scroll progress |
| **Blocking variant** | When a document version is bumped: "We've updated our Terms" with **Accept & Continue** (checkbox required) before app access; acceptance logged (version, timestamp, device) |
| **Logic** | Served as CMS HTML, cached offline; "Open in browser" option; used by Screens 01, 06, 11A, 40, 56, 59, 63 |
| **Acceptance** | Users cannot bypass a blocking terms update by relaunching |

---

## 15B. SECTION K: Growth & Promotions [REV2]

### Screen 46: Banner / Promotion Detail [REV2]
| Aspect | Specification |
|---|---|
| **Entry** | Banner tap on Screen 13; push deep link |
| **Visuals** | Hero image; title; validity with countdown; description; terms bullets |
| **Components** | Primary CTA driven by banner config: open Recharge (30), Quick Match (13.1), Host Profile (16), Refer & Earn (47) or external page via Screen 68 viewer; Close |
| **Logic** | CMS-driven with audience targeting (country, gender, role, payer status, language); impression/click tracking; expired banners show "This offer has ended" with an Explore CTA |
| **Acceptance** | Banners targeted to one segment are never shown to others |

### Screen 47: Refer & Earn [REV2]
| Aspect | Specification |
|---|---|
| **Entry** | Settings/Profile → Refer & Earn; banners; post-call prompt (optional) |
| **Visuals** | Reward explainer (referrer gets X 💎 when the friend completes a first recharge of at least a minimum; friend gets Y 💎 welcome bonus); unique **referral code** and **share link**; stats: invited, signed up, qualified, rewards earned; referral list (masked name/phone, status) |
| **Components** | Copy code; Share (system share sheet, WhatsApp/SMS shortcuts); Terms (→ Screen 68) |
| **Logic** | Attribution via deep link with install referrer or manual code at Screen 06; rewards credited as bonus diamonds with ledger type `REFERRAL`; anti-fraud: self-referral, same device/phone/payment instrument blocked; cap (e.g., 50 qualified referrals/month, remote-config); host eligibility for referral rewards is **[OPEN #21]** |
| **Acceptance** | Reward is granted exactly once per qualified referee |

---

## 16. Open Questions & Spec Conflicts

| # | Issue | Source | Proposed Default |
|---|---|---|---|
| 1 | Screen 01 references "Screen 22" for Host Dashboard; actual is Screen 24 | Screen 01 | Use 24 |
| 2 | Chat free-message quota: banner says 3, logic says 10 | Screen 28 | 10 free, configurable |
| 3 | Voice verification SLA: "6–24 hr" vs "up to 24 h" | Screen 04 vs 07 | Up to 24 h |
| 4 | Currency of diamond bundles not stated; Bundle 1 pricing is inconsistent vs others | Screen 30 | Confirm INR and revise |
| 5 | Micro-bundle priced in USD ($0.49) while store uses unspecified/INR | Screen 22 | Localize pricing |
| 6 | Commission 30% vs fiat rate ($70 per 10,000 💎): is $70 gross or net? | Screen 32 | Define explicitly |
| 7 | Male tenure "60–90 days": fixed or range? | Screen 37 | Configurable, default 60 |
| 8 | "Rate limiting 30 days for hoster → user; user → hoster immediate" | Screen 37 | 30-day cooldown only on reversion |
| 9 | Can a hoster also call as a user? | Roles | Decision needed |
| 10 | Do approved male hosts require video/voice verification too? | Screen 37 | Yes (recommended) |
| 11 | Can host go Online with Chat-only? | Screen 24 | Decision needed |
| 12 | Voice → video upgrade billing: immediate vs next boundary | Screen 18 | Next boundary |
| 13 | Guest users pending verification: can they place calls? | Screen 10 | Yes, as normal users |
| 14 | Leaderboard timezone | Screen 11B | IST |
| 15 | Ranking boost by revenue vs fairness/quality guardrails | Screen 14 | Apply guardrails in §5.5 |
| 16 | Duplicated "Add Friend/Favorites" note on Screen 23 | Screen 23 | Single required section |
| 17 | Friend vs Favorite semantic difference (is friend mutual?) | §5.4 | Treat both as one-way follows, same push behavior |
| 18 | Chat media pricing | Screen 29 | Free in v1 |
| 19 | Chat requests: do paid messages credit the host before acceptance, and are they refunded on decline? **[REV2]** | Screen 27 | Credit only after Accept; refund paid messages on Decline |
| 20 | Does a voice note count as one message for the free quota and pricing? **[REV2]** | Screen 28 | Yes, one message |
| 21 | Are hosts eligible for referral rewards (and as earnings or bonus diamonds)? **[REV2]** | Screen 47 | Users only in v1 |
| 22 | Do host levels change commission % or only ranking/price bands? **[REV2]** | Screen 53 | Ranking and bands only in v1 |
| 23 | Non-Indian hosts: Tax ID/KYC alternative to PAN; payout re-verification after phone change **[REV2]** | Screens 51, 62 | Define per-country KYC matrix |
| 24 | Strike ladder numbers and expiry (default 3 strikes, 90 days) **[REV2]** | Screen 57 | Confirm with Trust & Safety |
| 25 | Wallet handling on permanent ban (hold, refund, forfeit) **[REV2]** | Screen 56 | Legal decision needed |
| 26 | Is re-verification required when re-converting to host after the 30-day cooldown? **[REV2]** | Screen 55 | Not required if reverted < 90 days |
| 27 | Can hosts start a chat with followers, and can hosts reply publicly to reviews? **[REV2]** | Screens 52, 54 | No in v1 (reply-only) |
| 28 | Support SLAs per category, business hours and supported languages **[REV2]** | Screens 65–67 | Payments/Verification 24 h; Safety P0 |
| 29 | Biometric app lock in v1? **[REV2]** | Screen 61 | Post-launch |
| 30 | First-recharge offer and referral reward values and eligibility windows **[REV2]** | Screens 30, 47 | Business to define |

---

## 17. Data Model (Entities)

**User**: `id, phone_e164, gender (immutable), dob, nickname, avatar_url, languages[], role (USER|HOST), host_status, onboarding_step, status (ACTIVE|BANNED|DELETING), created_at, deletion_requested_at`

**HostProfile**: `user_id, host_id, cover_url, intro_video_url, intro_audio_url, bio, greeting, languages[], voice_enabled, video_enabled, chat_enabled, voice_rate, video_rate, level, rating_avg, rating_count, total_talk_seconds, follower_count, online_status, last_online_at, terms_version, converted_from_user_at, reverted_at, revert_cooldown_until`

**Verification**: `id, user_id, method (VIDEO|VOICE), media_url, liveness_meta, status (PENDING|APPROVED|REJECTED), reason_code, reviewer_id, submitted_at, reviewed_at, sla_due_at`

**CallSession**: `id, caller_id, host_id, mode (VOICE|VIDEO), status (RINGING|CONNECTED|ENDED|MISSED|DECLINED|FAILED), started_at, connected_at, ended_at, end_reason, billed_minutes, gross_diamonds, commission_pct, net_diamonds, source (DIRECT|QUICK_MATCH)`

**BillingTick**: `id, session_id, minute_index, diamonds, created_at` (unique: session_id + minute_index)

**Wallet**: `user_id, balance, lifetime_earned, lifetime_spent`

**LedgerEntry**: `id, user_id, type (RECHARGE|CALL|GIFT|CHAT|EARNING|PAYOUT|REFUND|ADJUST), delta, ref_id, balance_after, created_at`

**Message**: `id, thread_id, sender_id, recipient_id, body, media_url, is_free, charge, host_credit, masked, created_at`

**Favorite / Friend**: `user_id, host_id, type (FAVORITE|FRIEND), created_at`

**Rating**: `id, call_id, user_id, host_id, stars, tags[], comment, created_at`

**Payout / WithdrawalMethod / Withdrawal**: `method_type, masked_account, kyc_status, amount_diamonds, fiat_amount, fee, net, status, reference, failure_reason`

**Report / Block / Strike**: `reporter, target, reason, evidence_url, status, severity`

**Gift / GiftTransaction**, **Banner**, **Notification**, **RemoteConfig**.

**[REV2] Additional entities**
- **FavoriteSetting**: `user_id, host_id, notify_on_online, muted_until`
- **ChatRequest**: `id, thread_id, host_id, user_id, status (PENDING|ACCEPTED|DECLINED|EXPIRED), expires_at`
- **PaymentOrder**: `id, user_id, bundle_id, amount, currency, method, status (CREATED|PENDING|SUCCESS|FAILED|CANCELLED|REFUNDED), gateway_ref, promo_id, created_at`
- **Promo / PromoRedemption**: `code, type, value, validity, eligibility, redemption(user_id, order_id)`
- **Referral**: `referrer_id, referee_id, code, status (SIGNED_UP|QUALIFIED|REWARDED|REJECTED), reward_diamonds, fraud_flags`
- **BillingDispute**: `id, call_id, user_id, reason, status (OPEN|AUTO_REFUNDED|APPROVED|PARTIAL|REJECTED), refund_diamonds, resolved_by, created_at`
- **KycRecord**: `host_id, pan_masked, bank_status, identity_status, rejection_reason, attempts, verified_at`
- **HostLevel / LevelHistory**: `host_id, level, metrics_snapshot, evaluated_at, demotion_grace_until`
- **Strike**: `id, user_id, type, severity, source (AUTO|REPORT), ref_id, issued_at, expires_at, acknowledged_at`
- **Appeal**: `id, user_id, target (BAN|STRIKE), statement, evidence[], status, decided_by, decided_at`
- **SupportTicket / TicketMessage**: `id, user_id, category, related_entity, status, sla_due_at, csat, messages[]`
- **UserSession / Device**: `id, user_id, device_model, os, ip_geo, last_active_at, revoked_at`
- **AvailabilitySchedule**: `host_id, slots[{day,start,end}], timezone, auto_online, dnd_until`
- **LegalDocumentVersion / LegalAcceptance**: `doc_type, version, effective_at, user_id, accepted_at, device`
- **StatementDocument**: `host_id, type (MONTHLY|PAYOUT_RECEIPT|TDS|ANNUAL), period, file_url, status`
- **DataExportRequest**: `user_id, status, requested_at, delivered_at`
- **NotificationPreference**: `user_id, category, enabled, quiet_hours`

---

## 18. API & Event Surface (Indicative)

**REST**
- `POST /auth/otp/send`, `POST /auth/otp/verify`, `POST /auth/refresh`, `GET /auth/session`
- `POST /users/gender`, `POST /users/profile`, `GET /users/me`
- `POST /host/verification` (method, media), `GET /host/verification/status`, `POST /host/languages`
- `GET /hosts` (filters, cursor), `GET /hosts/{id}`, `POST /hosts/{id}/favorite`, `POST /hosts/{id}/friend`
- `POST /match/start`, `POST /match/cancel`
- `POST /calls` (create), `POST /calls/{id}/accept|decline|end`, `POST /calls/{id}/upgrade-video`, `POST /calls/{id}/rating`
- `GET /wallet`, `GET /wallet/ledger`, `POST /wallet/purchase/verify`
- `POST /gifts/send`
- `GET /chats`, `GET /chats/{id}/messages`, `POST /chats/{id}/messages`
- `GET/POST /host/availability`, `GET /host/stats`, `GET /host/leaderboard`
- `POST /host/payout-method`, `POST /host/withdrawals`, `GET /host/withdrawals`
- `GET /host/eligibility`, `POST /host/apply-male`, `POST /host/revert`
- `POST /reports`, `GET/POST/DELETE /blocks`, `POST /account/delete`, `POST /account/restore`

**[REV2] Additional REST endpoints**
- Favorites/Friends: `GET /users/me/favorites`, `GET /users/me/friends`, `DELETE /hosts/{id}/favorite|friend`, `PATCH /users/me/favorites/{hostId}` (notify toggle)
- Notifications: `GET /notifications`, `POST /notifications/read`, `GET/PUT /notification-preferences`
- Call history: `GET /users/me/calls`, `GET /users/me/calls/{id}`
- Chat requests: `GET /host/chat-requests`, `POST /host/chat-requests/{id}/accept|decline`; media: `POST /chats/{id}/media`, `POST /chats/{id}/voice-note`
- Payments: `GET /wallet/orders`, `GET /wallet/orders/{id}`, `POST /wallet/promo/validate`
- Disputes: `POST /calls/{id}/dispute`, `GET /disputes/{id}`
- Host analytics & KYC: `GET /host/analytics?period=`, `GET /host/gifts`, `GET /host/kyc`, `POST /host/kyc`
- Host extras: `GET /host/reviews`, `POST /host/reviews/{id}/report`, `GET /host/level`, `GET /host/followers`, `GET/PUT /host/schedule`, `POST /host/dnd`
- Role reversion: `POST /host/revert` (enforces 30-day cooldown)
- Safety & moderation: `GET /strikes/pending`, `POST /strikes/{id}/ack`, `POST /appeals`, `GET /appeals/{id}`, `GET /reports/mine`
- Account/security: `GET /sessions`, `DELETE /sessions/{id}`, `POST /sessions/revoke-others`, `POST /account/phone/change/start|verify`, `POST /account/data-export`
- Support & legal: `GET /help/articles`, `POST /tickets`, `GET /tickets`, `POST /tickets/{id}/messages`, `POST /tickets/{id}/csat`, `GET /legal/{type}`, `POST /legal/accept`
- Growth: `GET /banners`, `GET /referrals/me`, `GET /referrals/validate`
- Documents: `GET /host/documents?fy=`
- Config: `GET /config` (min version, maintenance, feature flags)

**WebSocket events**: `presence.update`, `call.incoming`, `call.accepted`, `call.ended`, `call.upgrade_request`, `billing.tick`, `balance.update`, `message.new`, `verification.result`, `moderation.warning`, `match.found`.

**Auth**: JWT access (15 min) + refresh (30 days, rotating); device binding.

---

## 19. Notifications Catalogue

| Trigger | Recipient | Channel | Rules |
|---|---|---|---|
| Favorited/friended host goes Online | User | Push | Anti-fatigue caps (§5.4); deep link to Screen 16 |
| Incoming call | Host | High-priority push + socket | Ring 30 s |
| Missed call | Host | Push | Batched summary |
| Verification approved/rejected | Applicant | Push + in-app | Immediate |
| Low balance | User | In-call banner | See Screen 22 |
| Withdrawal status change | Host | Push + System Notice | Each state |
| New chat message | Recipient | Push | Collapse per thread |
| Moderation warning/ban | User/Host | In-app + push | Immediate |
| Account deletion reminder | User | Push/SMS | Day 7, day 13 |
| Auto-offline (3 missed calls) | Host | Push | Immediate |
| Payment pending resolved (success/fail) **[REV2]** | User | Push + Notification Center | Immediate |
| Billing dispute outcome **[REV2]** | User | Push + ticket update | On decision |
| Strike / warning issued **[REV2]** | User/Host | In-app interstitial + push | Immediate |
| Appeal decision **[REV2]** | User/Host | Push + SMS fallback | On decision |
| Support ticket reply **[REV2]** | User | Push | Collapse per ticket |
| KYC status change **[REV2]** | Host | Push + SMS fallback | Each state |
| Statement / TDS document ready **[REV2]** | Host | Push + Notification Center | On generation |
| Chat request received **[REV2]** | Host | Push | Batched, max 1 per 10 min |
| Host level change **[REV2]** | Host | Push | Promotion immediate; demotion warning at grace start |
| Schedule slot reminder / DND ended **[REV2]** | Host | Push | At slot start / DND end |
| Referral reward credited **[REV2]** | User | Push | Immediate |
| Account restore reminder (grace period) **[REV2]** | User | Push/SMS | Day 7 and day 13 |

---

## 20. Non-Functional Requirements

- **Performance:** API p95 < 300 ms; socket presence propagation < 2 s; call setup (accept → media) < 3 s p90; app size < 60 MB.
- **Scalability:** Horizontal scaling for socket gateways; target 50k concurrent connections at launch, design for 10×; separate media (TURN/SFU) tier.
- **Availability:** 99.9% for call/billing services; graceful degradation (feed from cache).
- **Reliability:** Billing is server-authoritative, idempotent, transactional; reconciliation job daily.
- **Security & Privacy:** TLS 1.2+, encryption at rest, PII minimization, secrets in secure storage, verification media access-restricted and auto-purged (e.g., 90 days post-decision), contact-info masking, root/jailbreak and emulator detection, certificate pinning, rate limits on all auth/payment endpoints.
- **Compliance:** 18+ enforcement, DPDP (India)/GDPR, Apple/Google payments policy, RBI/PAN for payouts, TCS/TDS handling, content regulations; recorded consent for terms/privacy.
- **Observability:** Structured logs, distributed tracing, call-quality metrics (MOS, packet loss, RTT), billing anomaly alerts, crash reporting.
- **Localization:** Hindi/English, RTL-ready, locale-aware currency.
- **Accessibility:** WCAG AA contrast, screen-reader support.

---

## 21. Analytics & Instrumentation

Key events (all with `user_id`, `role`, `session_id`, `app_version`):
`otp_requested`, `otp_verified`, `gender_selected`, `profile_completed`, `verification_started/submitted/approved/rejected`, `host_language_set`, `feed_viewed`, `host_card_clicked`, `filter_applied`, `quick_match_started/matched/cancelled`, `call_initiated/connected/ended`, `call_failed(reason)`, `billing_tick`, `low_balance_shown`, `topup_started/completed`, `gift_sent`, `rating_submitted`, `favorite_added`, `friend_added`, `presence_push_sent/opened`, `message_sent(free|paid)`, `recharge_viewed/purchased`, `withdrawal_requested/completed`, `report_submitted`, `moderation_warning_shown`, `account_deleted`.

**[REV2] additional events:** `quick_match_mode_selected`, `favorites_opened`, `favorite_notify_toggled`, `notification_center_opened`, `notification_opened(type)`, `call_history_viewed`, `call_again_tapped`, `banner_viewed/clicked`, `referral_shared`, `referral_qualified`, `payment_result_shown(state)`, `promo_applied(result)`, `first_recharge_offer_shown/converted`, `billing_dispute_created/auto_resolved/approved`, `video_upgrade_requested/accepted/declined`, `chat_request_accepted/declined`, `voice_note_sent`, `chat_image_blocked`, `host_schedule_saved`, `dnd_started`, `kyc_status_changed`, `earnings_analytics_viewed`, `host_level_changed`, `role_reverted`, `strike_issued/acknowledged`, `appeal_submitted/decided`, `report_status_viewed`, `session_revoked`, `phone_change_completed`, `help_article_viewed`, `ticket_created/resolved(csat)`, `legal_acceptance`, `system_state_shown(type)`.

Dashboards: funnel (onboarding → first call → first recharge), host supply/demand by hour & language, ranking performance, SLA, revenue & commission, fraud/moderation.

---

## 22. Release Plan & QA Scope

**Milestones (to Q1 2027 target)**
1. M1: Auth, onboarding, profile, permissions (Screens 01–06, 12, 40–42)
2. M2: Host verification pipeline + admin review panel (07–11B, incl. 09A)
3. M3: Discovery, presence, ranking, matching (13–16)
4. M4: Calling, billing, gifts, low-balance (17–23)
5. M5: Wallet, store, payouts, KYC (30–35)
6. M6: Chat, moderation, reporting, role conversion (24–29, 36–39, 52–55)
   - **M6b [REV2]:** Trust & settings completion (56–63), Support/System/Legal (64–68), Growth (46, 47), supporting wallet screens (48–51) and discovery extras (43–45, 03A). *Note:* 48 and 51 must ship with M5 because payments and payouts cannot launch without them; 64 and 68 must ship with M1.
7. M7: Hardening, load tests, beta, store submission

**Admin panel (required, out of mobile scope; detailed in Section 23):** verification review queue with SLA timers, report/moderation queue, payout approval, user lookup/ban, config/ranking weights, price bands, gift catalog, banners.

**QA focus areas**
- OTP lockout/rate limit, device change, session restore
- Gender immutability and age gate bypass attempts
- Billing: double-charge prevention, network drops, grace-period behavior, minute boundaries
- Concurrency: simultaneous match locks, host in two calls
- Presence accuracy and push throttling
- Voice→video upgrade consent
- Chat free quota rollover at UTC midnight, masking bypass attempts
- Payment receipt validation and refund reversal
- Payout lifecycle and failure refunds
- Role conversion cooldowns (30-day)
- Account deletion grace/restoration
- Low-end device and poor-network call quality
- Localization (Hindi/English) layout checks
- **[REV2]** Account restore inside/outside grace; max restores; banned account blocked from restore
- **[REV2]** Under-18 re-registration attempts with changed DOB/phone/device
- **[REV2]** Voice→video upgrade: no video before consent, billing rate switch, auto-decline when host Video Mode is off
- **[REV2]** Presence push per-host mute, caps, quiet hours; favorites removal propagation
- **[REV2]** Payment Result states: pending → success after delayed webhook, double-callback idempotency, unfinished IAP recovery
- **[REV2]** Billing dispute auto-resolution rules and host-earnings reversal reconciliation
- **[REV2]** KYC gating: withdrawals blocked unless Verified, including deep-link bypass attempts
- **[REV2]** Chat requests (accept/decline/expiry), image moderation pipeline, voice-note limits
- **[REV2]** Schedule/DND never cut active calls; reversion cooldown enforced server-side
- **[REV2]** Strike ladder, acknowledgement gating, appeals, suspended-account lockout (token valid but restricted)
- **[REV2]** Active-device revoke latency, phone-number change flow, data export
- **[REV2]** System states: offline mid-call, maintenance flag, force-update blocking, blocking legal-terms update

**Definition of Done:** acceptance criteria met, unit/integration tests, security review, analytics events verified, accessibility check, localized strings, crash-free sessions ≥ 99.5% in beta.

---

## 23. Admin Panel Requirements (Back-Office) [REV2]

The mobile app cannot operate without a back-office. It is a web application (not part of the mobile screen list) with the modules below.

### 23.1 Roles & Access Control
| Role | Scope |
|---|---|
| Super Admin | All modules, config, role management |
| Verification Reviewer | A2, A3 only |
| Moderator | A5, A6 |
| Finance | A7, A8 (maker-checker on money movement) |
| Support Agent | A11 and read-only user lookup in A4 |
| Content Manager | A10 |
| Analyst | A12 read-only |

**Security:** SSO + mandatory 2FA; IP allow-list; least privilege; **four-eyes (maker-checker)** on wallet adjustments, payout approvals and gender overrides; immutable audit log (A13); session timeout 30 min; PII masked by default with reveal-on-demand logged.

### 23.2 Modules
| ID | Module | Key capabilities |
|---|---|---|
| **A1** | Dashboard | Live KPIs: online hosts, concurrent calls, revenue today, verification queue depth, SLA breaches, payout backlog, open P0 cases |
| **A2** | Verification Review Queue (Screens 07–11) | Video/voice player with liveness metadata; duplicate-face and duplicate-voice checks; approve/reject with reason codes mapped to Screen 11 copy; assignment and bulk actions; **SLA timers** (video 2 h, voice 24 h) with escalation at 75%; reviewer productivity stats |
| **A3** | Male Host Application Review (Screen 37) | Tenure, rating and strike evidence; approve/reject with notes; re-review |
| **A4** | User & Host Management | Search by phone/ID/device; profile, ledger and call history; suspend/ban/unban; force logout; **gender override (dual approval)**; underage unblock after ID check; phone-number change assistance; device/IP linkage graph; wallet adjustments with approval |
| **A5** | Moderation & Reports | Report queue with evidence, flagged call frames, chat context (masked); actions: warn, strike, suspend, ban; **Underage Suspect = P0**; false-report tracking |
| **A6** | Appeals | Ban and strike appeals with SLA 72 h; overturn/uphold with reasons; user notified via Screen 56/57 flows |
| **A7** | Payouts & KYC (Screens 32–35, 48–51) | KYC review with masked documents; withdrawal approve/reject; batch payout export or API disbursement; failed-payout retry and diamond refund; TDS and statement generation; reconciliation reports |
| **A8** | Finance & Billing | Revenue and commission dashboards; **billing-dispute queue** with auto-refund rules (Screen 49); manual refunds; payment reconciliation (Apple, Google, UPI/gateway); chargeback handling; stuck-pending order alerts (Screen 48) |
| **A9** | Configuration | Price bands, diamond bundles and bonuses, first-recharge offer, promo codes, gift catalog (with Lottie upload), ranking weights with A/B, host levels and strike ladder, chat quotas/pricing, min withdrawal, feature flags, maintenance and `min_supported_version` (Screen 64) |
| **A10** | Content / CMS | Banners with targeting (Screen 46), FAQs (Screen 65), legal document versions (Screen 68), Safety Center content (Screen 59), notification templates, broadcast to segments |
| **A11** | Support | Ticket inbox with SLAs by category, macros/canned replies in Hindi/English, linked call/transaction context, CSAT reports (Screens 66–67) |
| **A12** | Analytics & Reports | Funnels (onboarding → first call → first recharge), supply/demand by hour and language, ranking performance, referral performance, exportable reports |
| **A13** | Audit Log | Immutable record of all admin actions (who, what, before/after, timestamp, IP); filter/export |

### 23.3 Admin NFRs
- Role-restricted APIs separate from mobile APIs; rate-limited and monitored.
- Every state-changing action is audited; money actions are idempotent and reversible by compensating entries.
- Queues support concurrent reviewers without double-assignment (optimistic locking).
- Admin UI in English; support macros in Hindi and English.