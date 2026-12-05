# Dilki: Product Requirements (Compact)

| Field | Value |
|---|---|
| Product | Dilki |
| Source date / status | 2026-10-05 / Under Review |
| Target release | **Proposed** public launch: December 27, 2026 (Launch phase), pending client approval. Retain phase: Dec 28, 2026 – Mar 31, 2027. Grow phase: Apr 1 – Jun 30, 2027. Phase names are not calendar quarters. See `launch_phase.md` and `adr/0001-launch-date-and-phase-naming.md` |
| Platforms | Android, iOS; backend REST + WebSocket + WebRTC |
| UI languages | Hindi, English (i18n-extensible) |
| Owner / audience | Product / Mobile, Backend, DevOps, QA, Design, Trust & Safety, Finance |
| Companion | `design.md` (visual system). Full original: `docs/archive/PRD.full.md` |

Conventions: `[OPEN #n]` = unresolved, see §16 (use "Proposed default" until resolved). 💎 = Diamond. Screen IDs are stable (01–68 plus 03A, 09A, 11A, 11B, 13.1, 18.1, 20.1, 24.1). Revision tags ([NEW]/[REV2]) removed; all content retained.

> **Scope note:** This PRD specifies a paid 1-on-1 live interaction platform (users ↔ verified hosters). The source PRD contains no Pods, Mood, Interests, Buddies/Besties, Audio Stories, Home "Live Pods" or mood-based discovery. None are added here. `design.md` (visual system only) still defines Pod card and Mood chip components. See §16.2 D1–D3. All product logic, scope and decisions live in this file; `design.md` covers visuals only.

---

## 1. Product Overview

- **Concept:** Connects **users** with **verified hosters** for pay-per-minute real-time **audio and video** sessions, plus paid text chat beyond a free quota.
- **Economy:** Virtual currency **Diamonds (💎)**. Users buy Diamonds and are charged per minute; hosters earn Diamonds net of platform commission and withdraw as fiat.
- **Target users:** Normal male/female users (callers); verified female hosters; approved male hosters; admins/moderators. India-first (INR, PAN/UPI, DPDP), Hindi + English.
- **Value pillars:** (1) Trust: host identity verification, 18+ gating, automated moderation, report/block. (2) Liquidity: Quick Match, favorites/friends presence pushes, ranking that routes demand to high performers. (3) Monetization: Diamond bundles, per-minute billing, gifts, paid chat. (4) Host earning: transparent commission, leaderboard, payout wallet.

**Goals**
- Phone-OTP onboarding with permanent gender flag and role branching.
- Two-track host verification: Video (1–2 h SLA), Voice (up to 24 h SLA).
- Real-time calls: sub-second presence, accurate per-minute billing, graceful low balance.
- Host availability by channel (Voice, Video, Chat); only matching call types routed.
- Retention loop: post-call rating → favorite/friend → presence push when host online.
- Payout pipeline with KYC (PAN/Tax ID) and lifecycle tracking.

**Non-goals (v1):** group calls; live-streaming rooms; user-to-user calls; host-initiated outbound calls; gender change after confirmation; web client.

**Success metrics (targets to be baselined)**

| Metric | Definition |
|---|---|
| Onboarding completion | % splash → profile complete |
| Host verification pass rate | Approved / submitted, by method |
| Verification SLA adherence | % reviewed within 2 h (video) / 24 h (voice) |
| Call connect rate | Connected / initiated |
| Quick Match latency | % matched ≤ 10 s |
| Payer conversion | % users first recharge within 7 days |
| ARPPU | Revenue per paying user |
| Favorite-push CTR | Opens / presence pushes |
| D1 / D7 / D30 retention | Per role |
| Billing accuracy | Disputed minutes / billed minutes, target < 0.1% |

## 2. Core User Loop

- **Product idea (from original design doc):** "You came here because you feel something. Dilki helps you find someone who understands it."
- **Brief loop:** FEEL → DISCOVER → TALK → CONNECT → RETURN.
- **Loop in this PRD:** Discover (feed / Quick Match / favorites push) → Call → Rate → Add Friend / Favorite → Presence push when host online → Return.
- No mapping between the two is defined in source. [OPEN D4]

## 3. User Types

| Role | Initiate calls | Receive calls | Wallet | Notes |
|---|---|---|---|---|
| Normal Male User | Yes | No | Diamond recharge | Male-host eligibility after 60–90 days tenure, high ratings, zero strikes (Screen 37) |
| Normal Female User | Yes | No | Diamond recharge | Can convert to hoster any time (verification required) |
| Verified Female Hoster | No | Yes | Earnings + payout | Toggles Voice/Video/Chat availability |
| Approved Male Hoster | No | Yes | Earnings + payout | Dedicated host dashboard |
| Admin / Moderator | n/a | n/a | n/a | Back-office web panel (§9) |

Permission rules
- Outbound calls are user-only; a hoster in Host Mode cannot place calls.
- Hoster may switch to "Explore as User" where applicable [OPEN #9]. Hoster → user reversion has a 30-day cooldown (Screens 37, 55).
- Gender stored immutable `MALE | FEMALE` after Screen 04 confirmation; change only via support/admin override with audit log.

## 4. MVP Features (by build phase)

Phases are proposed in `launch_phase.md` (status: Proposed; client sign-off not yet recorded). Launch, Retain and Grow are release phases, not calendar quarters. **Build only the screens assigned to the current phase** (§5). Specs for later phases stay in this file for planning; entry points to unbuilt screens are hidden until those screens ship.

| Phase | Window | Objective | Screens |
|---|---|---|---|
| Launch | Oct 7 – Dec 27, 2026 (proposed public launch) | Launch: safe, billable core loop (sign up → verify host → find host → call → pay → rate → return) | 51 |
| Retain | Dec 28, 2026 – Mar 31, 2027 | Retention and monetization | 9 |
| Grow | Apr 1 – Jun 30, 2027 | Growth, trust depth, host tooling, automation | 16 |

**Launch features**
- Phone OTP auth, 18+ DOB gate, gender, role select, profile, permissions primer, account deletion + restore.
- Host video verification, host languages, pending/result, tutorial + terms.
- Feed, filters, Quick Match (mode picker + radar), host profile, voice/video calls, per-minute billing, low-balance top-up, call summary with rating, Add Friend / Add to Favorites (data stored).
- Host dashboard, host call history, rate/profile config.
- Text chat (free quota, paid messages, contact masking, requests, mute).
- Wallet/store with in-app purchases, payment results, transaction history, host earnings wallet, withdrawal setup/confirm/history, KYC status. Payouts, KYC review, disputes, support and appeals are manual.
- Safety: in-call moderation, report/block, blocked users, strikes, suspension, Safety Center.
- Settings (basic), notification preferences (basic), About, system states, legal viewer, help center (static FAQ + contact).
- Admin: A1 (basic), A2 (video queue), A4, A5, A7 (manual), A9, A13.

**Retain features:** Favorites & Friends list with presence push, Notification Center, user call history, female "Become a hoster", host reviews page, voice verification track, gifts, voice→video upgrade (user requests, host accepts). Infra stage 2. Gift catalog in A9.

**Grow features:** billing disputes, earnings analytics, first-recharge offer and promo codes, purchases and documents tabs, appeals, My Reports, support tickets, banner detail, Refer & Earn, leaderboard, levels, followers, schedule/DND, chat images and voice notes with media viewer, male host program, role reversion, privacy & devices with data export, change phone. Admin: A3, A6, A8, A10, A11, A12; automated KYC and payouts.

## 5. Screen Inventory

Format: ID · Phase · Screen · Purpose · Key components · Primary actions. **Phase** = release phase in which the screen is built (Launch, Retain or Grow; not calendar quarters; see §4 and `launch_phase.md`).

### A. Onboarding, Auth, Role

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 01 | Launch | Splash & Welcome | Resolve auth state, language, legal | Logo, tagline, Lottie bg (≤1 MB), language icon, ToS/Privacy links | Get Started; change language |
| 02 | Launch | Phone Input | Capture phone | Phone field fixed to India (+91, no country picker; decision 30 Oct 2026), privacy text | Send Verification Code |
| 03 | Launch | SMS OTP | Verify phone | 6 boxes, Change Number link, Resend (60 s) | Verify; Resend |
| 03A | Launch | Account Restore | Cancel deletion in grace | Header, X days left, deletion date, summary card (balance, host status, pending withdrawals), forfeiture warning | Restore My Account; Continue with Deletion; Contact Support |
| 04 | Launch | Gender | Set immutable gender | Male/Female cards, permanent badge, confirm dialog | Select; Confirm |
| 05 | Launch | Female Role Select | Choose role | Explore as User / Become a Host & Earn cards | Choose |
| 06 | Launch | Basic Profile | Create profile | Avatar from a live camera photo only (no gallery, no crop screen; decision 30 Oct 2026), nickname, DOB picker, language chips, collapsible referral field; Under-18 blocked state | Complete Setup |

### B. Host Verification

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 07 | Launch | Verification Method | Pick track | Video (Fast Track) and Voice cards | Proceed |
| 08 | Launch | Video Verification | Choose a script language, read a 15 s script aloud on camera | Language sheet, viewfinder, 15 s ring, script card | Continue; Start; Retake; Submit |
| 09 | Retain | Voice Verification | Script recording | Randomized 3-sentence script card, waveform, playback | Record; Retake; Submit |
| 09A | Launch | Host Languages | Capture host languages | Searchable multi-select chips | Continue |
| 10 | Launch | Verification Pending | Await review | Clock art, ETA, persistent banner | Explore as Guest User |
| 11 | Launch | Verification Result | Approved / Rejected | Confetti, reason-code banner | Launch Host Dashboard; Re-apply |
| 11A | Launch | Host Tutorial & Terms | Guidelines + consent | Video player (≥90% to unlock), T&C checkbox | Proceed to Dashboard |
| 11B | Grow | Leaderboard Hub | Earnings ranking | Daily/Weekly/Monthly tabs, ranked list, sticky own-rank pill | View; opt out |
| 12 | Launch | Permissions Primer | Camera, mic, notifications | Explainer modal | Grant Permissions; Not now |

### C. User Core

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 13 | Launch | Home Feed | Discover hosts | Header (avatar, 💎 pill, +, bell), banner carousel, category tabs, 2-col host grid, Favorites row, Quick Match FAB | Open host; recharge; Quick Match; bell |
| 13.1 | Launch | Quick Match Picker | Choose Voice/Video | Bottom sheet, 2 mode cards, "Match my languages first" toggle, balance hint | Start Matching |
| 14 | Launch | Filter & Search | Narrow hosts | Call mode, language, price slider, rating, search, recents | Apply; Reset |
| 15 | Launch | Matching Radar | Random match wait | Sonar animation, mode badge | Cancel Match |
| 16 | Launch | Host Public Profile | Evaluate host | Gallery, intro reel, Host ID, badge, bio, age, languages, talk time, followers, rating, pricing cards, reviews | Send Message; Voice Call; Video Call; Favorite |
| 17 | Launch | Outbound Ringing | Caller wait | Blurred host photo, mode badge, billing reminder | Cancel / Hang Up |
| 43 | Retain | Favorites & Friends | Manage lists | Favorites/Friends tabs, search, rows with status, bell toggle | Call/Chat; remove; notify toggle |
| 44 | Retain | Notification Center | In-app inbox | Filter chips, grouped list | Open item; Mark all read |
| 45 | Retain | User Call History | Call log | Filter chips, rows, bill detail | Call again; Chat; Favorite; Report charge |

### D. Real-Time Communication

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 18 | Launch | Incoming Call (Host) | Accept/decline | Caller card, level/recharge badge, type tag, 30 s countdown | Swipe Accept; Decline |
| 18.1 | Retain | Upgrade Request Modal | Host consents to video | Modal, video rate, est. net earnings, 15 s ring | Accept; Decline |
| 19 | Launch | Video Call | Active video | Remote video, PiP, duration + 💎 ticker pills, toolbar | Mute; flip; video off; End; Gift; Chat; Report/Block |
| 20 | Launch | Voice Call | Active voice | Avatars, waveforms, timer, ticker | Speaker; Mute; Gift; End; Request Video |
| 20.1 | Retain | Upgrade Pending (User) | Await host | Inline overlay, 15 s ring, new rate | Cancel request |
| 21 | Retain | Gift Sheet | Send gift | Tabbed gift grid, balance, Quick Buy | Send gift |
| 22 | Launch | Low Balance Drawer | Quick top-up | Yellow banner, micro-bundle modal | Buy |
| 23 | Launch | Call Ended & Summary | Wrap-up | Metrics, 1–5 stars, compliment tags, text, Add Friend/Favorite (user); earnings (host) | Rate; Add Friend; Add to Favorites; Report charge |

### E. Host Management

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 24 | Launch | Host Dashboard | Availability hub | Online master toggle, Voice/Video/Chat switches, today's summary, health indicator, quick links row, bell | Toggle online/channels |
| 24.1 | Grow | Schedule & DND | Availability planning | DND chips, weekly schedule (≤3 slots/day), toggles | Save |
| 25 | Launch | Host Call History | Earnings log | Filters All/Answered/Missed/Rejected, cards, date range | Open detail |
| 26 | Launch | Host Profile & Rates | Edit profile | Cover uploader, intro audio recorder, greeting, languages editor, rate sliders | Save |
| 52 | Retain | Reviews & Ratings | See feedback | Average, distribution bars, tag counts, review list | Filter/sort; Report review |
| 53 | Grow | Levels & Benefits | Level info | Badge, progress bar, ladder, requirements, history | View |
| 54 | Grow | Followers | Follower list | Count, search, rows, Top supporter badge | Block; Report |

### F. Messaging

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 27 | Launch | Chat List & Inbox | Conversations | Search, list, tabs Chats/Requests/System Notices | Open; mute/delete; Accept/Decline request |
| 28 | Launch | Chat Conversation | 1-on-1 chat | Header, quota banner, bubbles, attachment menu (photo, voice note), delivery states, overflow menu | Send; attach; record |
| 29 | Grow | Media Viewer & Voice Player | View media | Pinch-zoom viewer, voice bubble (waveform, play, scrub) | Play; zoom |

### G. Wallet, Currency, Payouts

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 30 | Launch | Recharge Store | Buy 💎 | Balance header, bundles, first-recharge ribbon, promo field, payment methods | Purchase; Apply promo |
| 31 | Launch | Transaction History | Ledger | Tabs All/Purchases, filters, receipt detail | Filter; export; Check status |
| 32 | Launch | Host Earnings Wallet | Payout wallet | Available, lifetime, fiat estimate, commission card, KYC chip | Request Cash Out |
| 33 | Launch | Withdrawal Setup | Payout method | Methods, fields, PAN | Submit |
| 34 | Launch | Withdrawal Confirm | Request payout | Amount, fiat, fee, net, re-auth | Confirm Withdrawal |
| 35 | Launch | Withdrawal History | Track payouts | Status pills, Documents tab | View; Download |
| 48 | Launch | Payment Result | Payment outcome | Success/Pending/Failed/Cancelled states | Continue; Check status; Try again |
| 49 | Grow | Report a Charge | Billing dispute | Call summary + billing ticks, reason list, comment, screenshots (≤3) | Submit |
| 50 | Grow | Earnings Analytics | Income breakdown | Period selector, KPI cards, stacked chart, source table, top callers, peak-hours heatmap, Gifts Received tab | Change period; export |
| 51 | Launch | KYC Status | KYC progress | Stepper, status per item, masked data, timeline | Complete KYC; Re-upload |

### H. Role Conversion

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 36 | Retain | Become a Hoster (Female) | Conversion entry | Benefits, income calculator | Start Hoster Verification |
| 37 | Grow | Male Host Application | Eligibility + apply | Tenure meter, rating gauge, violation-free check | Apply for Male Host Review |
| 55 | Grow | Hoster → Normal User | Reversion | Warning card, cooldown text, checklist, survey, OTP | Confirm Switch |

### I. Trust, Safety, Settings

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 38 | Launch | In-Call Moderation Overlay | Policy warning | Blurred remote video, notice | Dismiss/acknowledge |
| 39 | Launch | Report Bottom Sheet | Report user | Reasons, screenshot, comment | Submit Report & Block |
| 40 | Launch | Profile & Settings | Account hub | Info card, grouped menu | Navigate; Log Out |
| 41 | Launch | Blocked Users | Manage blocks | List, avatar, name | Unblock |
| 42 | Launch | Account Deletion | Delete account | Grace warning, forfeiture notice, re-auth | Permanently Delete Account |
| 56 | Launch | Suspended / Banned & Appeal | Restricted end state | Status, reason, ref ID, appeal form, tracker | Appeal; Contact Support; Log Out |
| 57 | Launch | Strike / Warning Notice | Inform violation | Severity tag, type, consequence, expiry | I Understand; Appeal |
| 58 | Grow | My Reports | Report tracking | List, status chips, timeline | Add info |
| 59 | Launch | Safety Center | Safety education | Tips, protections, report/block links, emergency resources | Report an emergency |
| 60 | Launch | Notification Preferences | Push control | Category toggles, quiet hours, OS banner | Toggle |
| 61 | Grow | Privacy & Security | Privacy + sessions | Active devices, privacy toggles, app lock, permissions, data | Log out device; Download data |
| 62 | Grow | Change Phone Number | Change identity | 3-step OTP flow | Verify |
| 63 | Launch | About & App Info | App details | Version, links, licenses, Grievance Officer | Check for update |

### J. Support, System, Legal

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 64 | Launch | Global System States | Offline/Error/Maintenance/Update | Full-screen states, banners | Retry; Update Now |
| 65 | Launch | Help Center | FAQ | Search, categories, accordions | Contact Support |
| 66 | Grow | Contact Support | Create ticket | Category, related item, subject, description, attachments, consent | Submit |
| 67 | Grow | My Tickets | Follow tickets | List, thread, timeline | Reply; Reopen; CSAT |
| 68 | Launch | Legal Viewer | Legal docs | Title, version, language toggle, text size, blocking variant | Accept & Continue |

### K. Growth

| ID | Phase | Screen | Purpose | Key components | Primary actions |
|---|---|---|---|---|---|
| 46 | Grow | Banner Detail | Promotion detail | Hero, title, countdown, terms | CTA per config |
| 47 | Grow | Refer & Earn | Referral | Rewards, code, share link, stats, list | Copy; Share |

### Phase notes: screens built in Launch with reduced scope

| Screen | Launch scope | Arrives later |
|---|---|---|
| 06 | Referral field shown; code validation inactive | Referral validation with 47 (Grow) |
| 07 | Video card only | Voice card with 09 (Retain) |
| 13 | Banners use direct deep links; no Favorites row; no bell | Favorites row (Retain, 43); bell + 44 (Retain); banner detail 46 (Grow) |
| 16 | Reviews list and heart toggle (favorites data stored) | Favorites list 43 (Retain) |
| 18, 19, 20 | Accept/decline and call controls only | Gifts 21 and voice→video upgrade 18.1 / 20.1 (Retain) |
| 23 | Rating, tags, Add Friend, Add to Favorites; no "Report a charge" link | Report a charge 49 (Grow) |
| 24 | Toggles, summary, quick links to Launch screens; no Schedule entry | 24.1, 50, 53, 54, 11B (Grow); 52 (Retain) |
| 27, 28 | Chats, Requests, System Notices; text only, attachment menu hidden | Images and voice notes with 29 (Grow) |
| 30 | Bundles; store billing only (Apple IAP, Google Play Billing). The UPI and card options listed in this PRD are not offered at launch | First-recharge ribbon and promo field (Grow); gateway payments only after policy review (open) |
| 31 | All Transactions tab (Purchases tab optional) | Purchases tab (Grow) |
| 35 | Withdrawals tab | Documents tab (Grow) |
| 40, 60 | Menu shows only built destinations; basic categories | Grows as phases ship |
| 56 | Status, reason, reference ID, contact link | Appeal form and tracker (Grow) |
| 11A | Static guidelines, payout structure, code of conduct and terms acceptance. A video tutorial only if the client supplies one | Video tutorial when supplied |
| 33, 51 | Manual KYC: PAN and documents captured and reviewed by Finance in the admin panel (A7). No KYC-provider webhooks or penny-drop | Automated KYC and payouts (Grow) |
| 59, 65 | Static content: Safety Center and FAQ with a contact link | CMS-managed content (A10, Grow) |
| §7.2 presence push | Not built; favorites/friends stored | Retain |

## 6. Core User Flows

```text
Auth:     Splash(01) → Phone(02) → OTP(03) → [new] Gender(04) → …
          [returning] restore session → Feed(13) | Host Dashboard(24)
Male:     Gender(04 Male) → Basic Profile(06) → Permissions(12) → Feed(13)
Female:   Gender(04 Female) → Role(05)
            ├ Explore as User → Profile(06) → Permissions(12) → Feed(13)
            └ Become Host → Method(07) → Video(08) | Voice(09) → Languages(09A) → Pending(10)
                  ├ Approved(11) → Tutorial(11A) → Dashboard(24)
                  └ Rejected(11) → Method(07)
Discover: Feed(13) → Filter(14) | Quick Match(13.1 → 15) | Host Profile(16)
Call:     Host Profile(16) → Ringing(17) → Voice(20) | Video(19) → Ended(23)   [host side: Incoming(18)]
Upgrade:  Voice(20) → Request Video → Pending(20.1) → Host modal(18.1) → Video(19)
Status gates: Splash(01) → BANNED/SUSPENDED → Suspended(56)
              Splash(01)/OTP(03) → DELETING → Restore(03A)
              Splash(01) → maintenance/force update/offline → System States(64)
              Profile(06) → age < 18 → Under-18 blocked state
Feed:     Feed(13) → Bell → Notifications(44) → Prefs(60)
          Feed(13) → Favorites row → Favorites(43)
          Feed(13) → Banner → Banner Detail(46) → Refer(47) | Recharge(30) | Host Profile(16)
Billing:  Profile → Call History(45) → Report a Charge(49) → My Tickets(67)
          Call Ended(23) → Report a Charge(49)
Payments: Recharge(30) → Payment Result(48) → Purchases tab(31)
Payout:   Host Wallet(32) → Analytics(50) | KYC(51) | Levels(53)
          Withdrawal Setup(33) → KYC(51) → Withdrawal(34) → History(35)
Host:     Dashboard(24) → Reviews(52) | Levels(53) | Followers(54) | Schedule(24.1)
Convert:  Profile → Earn with Us(36/37) → Verification(07)…
          Host Profile → Switch to Normal User(55) → 30-day cooldown → (36/37)
Safety:   Moderation(38) | Report upheld(39) → Strike(57) → Appeal → Ticket(66)
          Report(39) → My Reports(58)
Settings: Settings(40) → Prefs(60) | Privacy(61) | Change Phone(62) | About(63) | Safety Center(59)
Support:  Help Center(65) → Contact Support(66) → My Tickets(67)
Legal:    Any screen → Legal Viewer(68)
```

Spec correction: Screen 01 in source routed hosts to "Screen 22"; the dashboard is **Screen 24** (22 = Low-Balance drawer).

---

## 7. Functional Requirements

Build only screens assigned to the current phase (tag after each screen name; see §5). Retain and Grow specs are retained for later phases.

### 7.1 Global Rules & Navigation

**User bottom bar:** Explore/Discover (host feed, banners, category tabs, Quick Match) · Messages/Chat (conversations, system notices, chat requests) · Wallet (balance, history, store) · Profile (account, ratings, settings, host application entry; menu links to 43, 45, 47, 58, 59, 65, 67, 63).

**Host bottom bar:** Host Dashboard (Online/Offline; Voice, Video, Chat; stats; earnings) · Messages/Chat (inbound conversations, quota status) · Call History · Host Wallet & Payout (balance, payout calculator, withdrawals) · Host Profile (badges, intro video preview, rates, reviews, languages; links to 52, 53, 54, 55).

**Global entry points:** Bell → 44 (Feed and Host Dashboard headers); Settings → 40, 60, 61, 62, 63; Help & Support → 65–67; Legal → 68.

- Persistent top banners: host verification in progress (pending), network offline, low balance.
- Mode toggle Host Mode ↔ User view via profile; persisted locally and server-side.
- Localization: all strings externalized; Hindi + English at launch; language selector on Splash and Settings.
- Theming: Light/Dark with system default [see §16 D5].
- Deep links: `app://host/{id}`, `app://chat/{id}`, `app://wallet/recharge`, `app://host-dashboard`.
- Accessibility: touch target ≥ 44×44 pt, dynamic font scaling, screen-reader labels on icon buttons, captions where applicable.

### 7.2 Core Systems

**Diamond economy**
- Users buy 💎 via IAP/UPI/Card; spend on calls, gifts, chat.
- Host earnings = gross × (1 − commission). Default commission 30%, configurable per tier/country [OPEN #6].
- Fiat example: 10,000 💎 = $70.00 (server-configurable, shown as estimate) [OPEN #6].
- Balances are integers. Ledger is append-only, double-entry.

**Billing engine (calls)**

| Rule | Behavior |
|---|---|
| Pre-call check | Balance ≥ 1 minute of chosen rate, else → Screen 30 |
| Minute 1 | Deducted at 00:00 (pickup/connect) |
| Later minutes | Deducted at T+60 s, T+120 s, … |
| Partial minute | Billed as full minute once boundary crossed |
| Balance check | Continuous, server-side; client ticker cosmetic |
| Low balance | Alert when remaining < 2 min talk time (Screen 22) |
| Zero balance | If next minute uncoverable and no top-up within 15 s grace, server ends call cleanly |
| Failure | Server authoritative. WebRTC drop > 10 s ends session; last billed minute stands |
| Idempotency | Unique key `session_id + minute_index` per tick |
| Refund | No media established → minute 1 auto-refunded |

**Presence**
- States `OFFLINE`, `ONLINE`, `BUSY`; per-channel flags `voice_enabled`, `video_enabled`, `chat_enabled`.
- WebSocket heartbeat every 15 s; offline after 45 s without heartbeat.
- Host auto-offline after 3 consecutive unhandled incoming calls.
- Feed does not expose all online hosts; visibility is ranked/filtered. Users reliably see hosts via: ranked feed slice, favorites/friends, Quick Match.

**Favorites & Friends**
- After each call user may rate and optionally Add Friend and/or Add to Favorites (Screen 23).
- Both lists drive presence pushes: push when a favorited or friended host goes Online with the relevant channel enabled.
- Anti-fatigue (server-configurable): only users who favorited/friended that host; max 1 push per host per user per 6 h; global cap 5 presence pushes per user per day; respects OS quiet hours and user mute.

**Recommendation & ranking** (Home Feed ordering and Quick Match)
- Inputs per host: recency-weighted average rating, online time, user retention (repeat callers), net platform revenue (rolling 7/30 days), answer rate, report/strike history, price band, language match, call mode support.
- Reference score (tunable): `score = w1*rating_norm + w2*online_time_norm + w3*retention_norm + w4*net_revenue_norm + w5*answer_rate + w6*language_match − w7*violation_penalty`.
- Higher net revenue and online time → indexed higher and larger share of random-match calls.
- Guardrails (recommended): rating floor (e.g. 3.8) to be boosted; new-host exploration quota (10–15% of match traffic); strikes reduce boost; cap consecutive matches to one host; boosting never overrides explicit user filters.
- Weights in remote config, A/B testable.

**Language model**
- Users select spoken languages at Screen 06. Hosters select multiple languages after verification recording (09A).
- Used for host-card tags, filters (14), `language_match` in ranking.

### 7.3 Auth & Onboarding (01–06, 03A, 12)

**01 Splash** [Launch]
- Read token from secure storage (Keychain/Keystore); `GET /auth/session`. Valid → `USER` → 13, `HOST` → 24 (last-used mode). Invalid/expired/401 → Get Started → 02.
- Loading: logo only, max 2 s timeout, then show CTA.
- Lottie background ≤ 1 MB, pauses on low-power mode. ToS/Privacy open in in-app webview.
- Language sheet Hindi/English; persists locally, syncs to profile later.
- Status routing: BANNED/SUSPENDED → 56; DELETING → 03A; legal version bump → blocking acceptance via 68; offline/maintenance/force-update/error → 64.
- Acceptance: cold start to interactive ≤ 2.5 s on mid-tier Android; routing correct for all 4 auth outcomes.

**02 Phone** [Launch]
- E.164 validation via libphonenumber; strip spaces/dashes; inline error. CTA disabled until valid.
- Country flag + dial code auto-detected from SIM/locale, overridable; searchable picker.
- `POST /auth/otp/send {phone}`; SMS gateway; limits: max 5 sends/hour/phone, 10/hour/IP/device fingerprint; exponential backoff.
- Errors (distinct, translated): invalid number; rate-limited ("Try again in MM:SS"); gateway failure (fallback secondary SMS provider, then generic error); blocked/banned number.
- Delivery: production uses an Indian SMS provider registered on DLT (provider not yet selected); Firebase Phone Auth is for development only (`architecture.md` §9.1, `launch_phase.md` §2.7). The distinct "blocked/banned number" error above conflicts with OTP enumeration protection [OPEN D8].
- Capture device fingerprint + IP; CAPTCHA/attestation (Play Integrity / App Attest) after suspicious pattern.
- Advance to 03 only after 2xx send response.

**03 OTP** [Launch]
- 6-digit boxes; label "Code sent to +XX XXXXX XXXXX" with Change Number link; Resend disabled 60 s with countdown.
- Android SMS Retriever (no SMS permission); iOS `oneTimeCode`; paste support for 6 digits.
- `POST /auth/otp/verify`; TTL 5 min; single-use; resend invalidates previous OTP.
- Lockout: max 5 invalid attempts → 15-minute lockout, server-enforced per phone; UI shows remaining time. 6th attempt blocked even if client modified.
- Timer uses server timestamp (app backgrounding safe).
- Routing: new → 04; returning → restore session (token pair) and route as 01; BANNED/SUSPENDED → 56; DELETING → 03A; UNDERAGE_BLOCKED → Under-18 state (§8.1).

**03A Account Restore** [Launch]
- Shown when `status = DELETING` (after 03 or token-valid launch): "Your account is scheduled for deletion", X days left, permanent deletion date, summary card (diamond balance, host status, pending withdrawals) with forfeiture warning.
- Restore → `POST /account/restore`: `status = ACTIVE`, `deletion_requested_at = null`; profile visible; approved hosts return Offline and toggle Online manually; wallet/ledger intact; no extra auth.
- Continue with Deletion logs out. Contact Support → 66.
- Max 3 restores per rolling 12 months. Banned accounts cannot restore (→ 56). Grace expired → hard-deleted; phone can register as new user (04).
- Force-quit mid-flow → shows again next launch. Restore idempotent; other sessions stay valid.

**04 Gender** [Launch]
- Male/Female cards; badge "Gender cannot be altered once confirmed. Choose carefully."; confirm dialog "Confirm Male/Female? This is permanent."
- Male → `gender = MALE` → 06. Female → `gender = FEMALE` → 05. Write idempotent and immutable via client APIs.
- Female hoster verification tracks: voice up to 24 h, video 1–2 h (source text also said "6–24 h" [OPEN #3]); track chosen at 07.
- Hosters declare video/audio comfort in dashboard/profile (24, 26); only matching call types routed.

**05 Role Select** [Launch]
- Explore as User → 06. Become a Host → 07. Stored as `intended_role`; changeable via 36.
- Back does not reset gender; app killed mid-flow resumes at last completed step (`onboarding_step`, server-side).

**06 Basic Profile** [Launch]
- Avatar upload with 1:1 crop; JPEG/PNG/WebP; client compresses to ≤ 500 KB, max 1080 px; pre-signed URL upload; server moderation scan (nudity) before approval; rejected → default avatar + re-upload prompt.
- Nickname ≤ 20 chars; letters, digits, spaces, underscore, Devanagari; profanity/contact-info filter; uniqueness not required.
- DOB ≥ 18 years computed server-side (UTC date); under-18 → hard block (§8.1) and account flagged. DOB not editable later (support only).
- Languages: min 1, max 5.
- `POST /users/profile` → 12. Fields persisted atomically.
- Referral code (optional): collapsible "Have a referral code?", 6–10 chars, case-insensitive; validated on blur via `GET /referrals/validate`; invalid/expired/self-referral shows inline error without blocking; auto-filled from referral deep link (47).

**12 Permissions Primer** [Launch]
- Modal explains Camera, Microphone, Push Notifications. CTAs: Grant Permissions, Not now.
- Sequential OS prompts; track granted/denied; denied states handled contextually later (re-prompt before first call with Settings deep link).
- Android 13+/iOS notification runtime prompt required. App never crashes if any permission denied.

### 7.4 Host Verification (07–11B)

**07 Method** [Launch]
- Header "Verify Your Identity to Start Hosting"; two selectable cards. Video (Fast Track): SLA 1–2 h; 15 s front-camera video of the host reading a short script aloud. Voice: SLA up to 24 h; 15 s script reading.
- CTA "Proceed with Selected Method" disabled until chosen. Video → 08; Voice → 09. Store `verification_method`.
- Entry from 05, 36, 37 (approved male hosts first-time verification [OPEN #10]). If pending/approved verification exists, bypass to 10 or 24.

**08 Video verification** [Launch]
- Script language first: a sheet lists the script languages (`GET /verification/script-languages`), the app language preselected when a script exists in it, else the server default. One language skips the sheet. A chip in the header reopens it while Ready; keeping the language keeps the script.
- Randomized script per attempt (anti-replay): 3 sentences in the chosen language (`GET /verification/challenge?language=`), shown whole on Ready with three steps (good light, read aloud, 15 seconds).
- Start → 3-2-1 countdown over the viewfinder → recording. The line to read now is highlighted and moves on in proportion to sentence length. Retake keeps the same script.
- Capture 720p/30 fps with audio, front camera only; liveness metadata (face detection frames, device sensors).
- Auto-stop at 15.00 s; encrypted upload (TLS + AES-256 at rest) to verification queue; thumbnails never public.
- Pre-checks: single face, centered, adequate light (luminance threshold), camera and microphone permission (each has its own Permission-Denied dialog).
- Errors: face lost > 2 s (restart prompt), low light warning, upload failure (resume retry), permission denied (Settings deep link).
- Limits: max 5 attempts/day; max 3 rejected applications in 30 days before manual cool-off.
- Submit → 09A → 10.

**09 Voice verification** [Retain]
- Randomized 3-sentence script (Hindi/English per app language); live waveform; Hold/Tap to Record (configurable); playback; Retake; Submit for Review.
- Duration min 10 s, max 20 s (target 15 s); ambient noise (SNR) check before enabling Submit; clipping detection.
- AAC/M4A 44.1 kHz mono, encrypted upload. Errors: too short/long, too noisy, mic denied, upload failure.
- Submit → 09A → 10.

**09A Host languages** [Launch]
- Header "Which languages can you speak?"; searchable server-driven list (Hindi, English, Punjabi, Bengali, Tamil, Telugu, Marathi, Gujarati, Kannada, Malayalam, Urdu, etc.); multi-select min 1, max 8.
- Prefilled from 06 (editable); stores `host_languages[]`; used for host card tags, filters (14), ranking; editable in 26.
- If skipped due to crash, Online toggle blocked until set. Host cannot go Online with 0 languages.

**10 Pending** [Launch]
- Clock art, "Application Under Review", ETA ("1–2 Hours for Video" / "Within 24 Hours for Voice"), secondary CTA "Explore App as Guest User".
- Restricted normal-user permissions; calls permitted per policy [OPEN #13]. Persistent banner "Host verification in progress". Push on decision.
- Admin SLA alerts at 75% of window; escalation on breach.
- Reopen polls `GET /host/verification/status`; also driven by push + WebSocket.

**11 Result** [Launch]
- Approved: confetti, "Host Mode" badge, CTA "Launch Host Dashboard" → 11A (first time) else 24.
- Rejected: banner with reason code mapped to copy (poor lighting, script mismatch, liveness failed, face not visible, suspected minor, duplicate account); "Re-apply Now" → 07. Permanent reject (fraud): support contact, no re-apply.
- Audit: reviewer ID, decision timestamp, reason.

**11A Tutorial & Terms** [Launch]
- Video tutorial (host guidelines, payout structure, code of conduct, call handling); ≥ 90% watched enables "Accept Terms & Conditions" checkbox; CTA "Proceed to Dashboard".
- Store `host_terms_version`, `accepted_at`, IP, device. Re-prompt on version bump.

**11B Leaderboard** [Grow]
- Tabs Daily/Weekly/Monthly; ranked list (avatar, nickname, level badge, total 💎 earned); sticky own-rank pill (rank, 💎 needed for next tier).
- From net earnings ledger; cached, refresh every 5 min; day boundary IST [OPEN #14]; top-100 + own rank.
- Hosts may opt out of public listing (shows "Hidden") [recommended]. Entry: Dashboard card/tab.

### 7.5 Discovery & User Core (13–17, 43, 45)

**13 Home Feed** [Launch]
- Header: avatar, 💎 balance pill, "+" Recharge (→ 30), bell (→ 44, unread badge capped "99+").
- Banner carousel (server-driven, auto-scroll 4 s); tap → 46 or direct deep link per banner config.
- Category tabs: Popular, New, Video Hosts, Audio Hosts, Nearby.
- 2-column cards: cover photo, status badge (Online green / Busy red), nickname, country flag, language tags, per-minute rate (voice/video).
- FAB Quick Match/Random Call (radar icon) → 13.1.
- "Your Favorites" row pinned above grid (only if user has favorites/friends): avatar, status dot, tap → 16, "See all" → 43. Offline favorites/friends may appear here.
- Pull-to-refresh; infinite scroll (page 20, cursor-based); WebSocket presence deltas patch visible cards; debounced to avoid flicker.
- States: empty "No hosts available right now, try Quick Match"; offline shows cached feed with banner.
- Performance: lazy-load images with blurhash; first paint < 1.5 s on 4G.
- Acceptance: status changes reflect ≤ 2 s; filters persist for the session.
- Presence push (favorited/friended host online) deep-links to 16.

**13.1 Quick Match picker (bottom sheet)** [Launch]
- Title "How do you want to talk?"; cards Voice ("from 30 💎/min") and Video ("from 60 💎/min"); hint "Your balance covers about N min"; last choice preselected.
- Toggle "Match my languages first" (default on). CTA Start Matching; close handle.
- Balance must cover ≥ 1 min at lowest active rate for mode; else CTA "Recharge to continue" → 30.
- `POST /match/start` with mode and language preference. If no hosts for a mode, card shows "Few hosts online" (still selectable).
- Opens < 200 ms; chosen mode always matches Screen 15 badge.

**14 Filter & Search (bottom sheet)** [Launch]
- Filters: Call Mode (All/Video Only/Voice Only), Language (multi), Price slider 30–200 💎/min, Host Rating (4.0+, 4.5+, 4.8+). Search nickname/Host ID. Reset Filters, Apply Filters.
- Server-side filtering; filter-count badge on icon; recent searches stored locally (max 10).
- Ranking gating per §7.2 (ratings, active time, retention, net revenue, especially random match). Hosts online often and generating more revenue get larger share of random-call connections.
- Filters never return hosts that don't support the selected mode.

**15 Matching radar** [Launch]
- Sonar animation, user avatar center, host avatars orbiting; text "Matching with available host…"; mode badge; Cancel Match.
- `POST /match/start {mode}`; pool = online, unengaged hosts supporting mode; rank per §7.2; invite top candidate; no accept in 30 s (or decline) → next candidate.
- Target: route to 17 within 10 s; hard timeout 30 s → "No hosts available" with retry.
- Pre-check: balance ≥ 1 min at minimum rate for mode.
- Cancel releases host lock immediately; same-host rematch cooldown 60 s.
- Atomic lock: a host is never matched to two users simultaneously.

**16 Host public profile** [Launch]
- Photo gallery carousel, short intro video reel, Host ID, verification badge; bio, age, languages, total talk time, follower count, rating summary.
- Pricing cards Voice (e.g. 40 💎/min), Video (e.g. 80 💎/min), grayed when mode disabled by host.
- Reviews: ratings breakdown bars 5→1, paginated.
- Bottom bar: Send Message, Voice Call, Video Call. Call tap checks balance ≥ 1 min; insufficient → 30 (return to profile after purchase). Chat disabled if chat mode off.
- Overflow: Block/Report. Heart toggle: Add to Favorites [recommended].

**17 Outbound ringing** [Launch]
- Full-screen blurred host photo, avatar with pulsing ring, "Calling [Host Name]…", mode badge, billing reminder ("80 💎/min, charged from pickup"), red Cancel/Hang Up.
- Creates session `RINGING`; push + socket ring to host; 30 s timeout → "Host Unavailable", session `MISSED`, no charge.
- Accept → WebRTC negotiation → 19/20; billing starts.
- Edge: host goes busy during ring → immediate fail; user network drop → session cancel; ringtone/vibration on caller side.

**43 Favorites & Friends** [Retain]
- Entry: Profile → Favorites & Friends; Feed row "See all"; heart on 16; after 23.
- Tabs Favorites · Friends; search; rows: avatar, nickname, verified badge, status (Online/Busy/Offline + last seen), language tags, voice/video rates.
- Row actions: Voice, Video, Chat (disabled if Offline/Busy or mode disabled); bell toggle "Notify me when online" (default on); overflow Remove, Report, Block.
- Sort: Online first, then most recent interaction. `GET /users/me/favorites`, `/friends`; presence via WebSocket.
- Swipe-to-remove with Undo snackbar (5 s); removal stops presence pushes for that host (≤ 1 min propagation); banned/reverted hosts auto-removed with one-time notice.
- Limits: max 100 favorites and 100 friends (remote-config). Friend and Favorite are one-way follows with identical push behavior in v1 [OPEN #17].
- Empty: "No favorites yet. Rate your next call and tap the heart." + CTA to Explore.
- Bell off blocks pushes for that host only; list reflects status changes ≤ 2 s.

**45 User call history** [Retain]
- Entry: Profile → Call History; Wallet → "Recent calls". Filter chips All · Voice · Video · Not connected.
- Rows: host avatar, nickname, mode icon, date/time, duration, 💎 spent, status (Completed, Not answered, Declined, Failed, not charged).
- Row actions: Call again (respects host status), Chat, Add to Favorites (if not added), Report a charge (→ 49).
- Detail: minutes × rate, gifts sent in call, total; rating given (editable 24 h); host's current status.
- Cursor-paginated; 12-month retention; unconnected calls show "No charge" (or "Refunded" when minute 1 auto-refunded). Totals equal the user's ledger sum for the call.

### 7.6 Real-Time Communication (18–23)

**18 Incoming call (host)** [Launch]
- Full-screen caller card: user avatar, username, account level/recharge badge, call type tag ("Incoming Video/Voice Call"). Swipe to Accept, Decline.
- Custom ringtone + vibration; 30 s countdown; auto-decline when unattended; 3 consecutive unhandled → host auto-Offline (notification explains).
- Delivery: high-priority FCM; CallKit (iOS); full-screen intent (Android); shows on lock screen.
- Only call types enabled in 24 are routed. Hosts cannot initiate calls.
- Voice → Video upgrade: user request during active voice call shows host modal (18.1); explicit acceptance required before video streams; decline keeps voice; 15 s timeout = decline; billing switches to video rate from next billing boundary after acceptance [OPEN #12].

**18.1 Upgrade request modal (host)** [Retain]
- Modal over voice screen: "[User] wants to switch to video"; video rate and host's estimated net earnings per minute; 15 s countdown ring. Accept (green), Decline (red); no ignore; timeout = decline.
- Accept → verify camera permission (denied → Settings prompt, auto-decline after 15 s); renegotiate WebRTC with video track; billing per Screen 18 rule.
- Decline → user toast "Host prefers voice only".
- Guards: host Video Mode disabled → auto-declined server-side, never shown; max 3 requests per call; 60 s cooldown after any decline.
- No video frames sent/rendered before explicit acceptance; both parties see consistent mode after dropped connection.

**19 Video call** [Launch]
- Full-screen remote WebRTC video; movable local PiP (snaps to corners); top pills Call Duration (MM:SS) and 💎 Deduction Ticker ("-80 💎/min").
- Controls: mic mute, camera flip, video on/off (falls back to audio), End Call. Toolbar: Send Gift, Text Chat drawer toggle, Report/Block shield.
- Billing per §7.2. Media: WebRTC, adaptive bitrate, TURN fallback; ≤ 400 ms end-to-end target; auto-degrade to audio on poor bandwidth with prompt.
- Safety: server-side frame sampling for moderation (38); screen-recording detection warning where OS allows.
- Edge: PSTN call interrupts → hold; backgrounded → audio continues, video paused; reconnect window 10 s.

**20 Voice call** [Launch]
- Host and user avatars, animated waveforms, elapsed timer, 💎 ticker. Controls: Speakerphone, Mute, Gift, End Call; "Request Video" (user only) → 20.1.
- Bluetooth/wired headset support; proximity sensor screen-off.

**20.1 Upgrade pending (user)** [Retain]
- Inline overlay "Asking [Host] to switch to video…", 15 s ring, new rate ("Video: 80 💎/min"). Cancel request.
- Balance < 1 min of video rate → request blocked, Recharge prompt (22 drawer).
- Voice billing unchanged until host accepts. Accepted → transition to 19. Declined/timeout → toast; Request Video disabled 60 s.
- Never charged video rate before acceptance; cancel clears host modal immediately.

**21 Gift sheet** [Retain]
- Tabbed animated gift grid (e.g. Rose 10, Heart 50, Crown 500, Sports Car 2,000 💎); current balance; "Quick Buy" (→ 22 / 30).
- Tap gift → confirm if ≥ 500 💎 → instant deduction → Lottie animation on both sides → credit host ledger net of commission → ledger type `GIFT`.
- Insufficient balance disables gift and surfaces Quick Buy; animations cached; combo x2, x5.
- Atomic debit/credit; no gift without sufficient balance under race conditions.

**22 Low balance drawer** [Launch]
- Yellow banner when remaining balance < 2 min of talk time; modal sheet with 1-tap micro-bundles (e.g. 50 💎 for $0.49).
- Call continues during purchase; success updates balance via socket. Balance 0 and no top-up in 15 s grace → clean disconnect with summary.
- Pending UPI extends grace up to 30 s [recommended]; failed payment shows inline error.

**23 Call ended & summary** [Launch]
- User: total duration, 💎 spent; 1–5 star rating; compliment tags ("Friendly", "Great Voice", "Polite"); optional text; required always-visible "Add Friend" and "Add to Favorites" buttons on wrap-up modal.
- Host: duration, gross 💎 earned, commission %, net 💎 credited.
- `POST /calls/{id}/rating`; favorites/friends feed presence pushes; skip allowed; rating prompt only for calls ≥ 30 s.
- Hosts do not see user's rating until review window ends; ratings ≤ 2 trigger optional report prompt.
- User variant, 7 days: link "Something wrong with this charge?" → 49 with call pre-filled.

### 7.7 Host Management (24–26, 52–54)

**24 Host dashboard** [Launch]
- Master toggle Online/Offline (green/gray). Channel switches: Voice Mode, Video Mode, Chat Mode. Host declares comfort with video, audio or both; only matching call types connect.
- Today's summary: 💎 earned, completed calls, talk time (hrs/mins), missed calls. Status indicator "Go Live / Ready" with connection health (network quality, mic/camera status).
- Cannot go Online if both Voice and Video are disabled. Chat-only Online [OPEN #11]. Pre-online checks: permissions granted, languages set, terms accepted.
- Auto-offline after 3 missed calls; app kill → offline after heartbeat timeout.
- Quick links: Reviews (52), Levels (53), Followers (54), Earnings Analytics (50), Leaderboard (11B); bell → 44; "Schedule" → 24.1.

**24.1 Schedule & DND (bottom sheet)** [Grow]
- Do Not Disturb chips: 30 min, 1 hour, 2 hours, Until tomorrow. Weekly schedule: Mon–Sun rows, up to 3 slots/day, device timezone shown.
- Toggles: "Use schedule"; "Remind me when a slot starts" (default on); "Auto go Online at slot start" (default off). Save.
- DND sets host Offline immediately, shows countdown banner, ends automatically (no auto-Online; "Ready to go Online?" push).
- Slot start sends reminder push (or goes Online if auto-online enabled and app running). Slot end sets Offline after any active call finishes. Never forces Online without opt-in.
- Validation: slots cannot overlap; min 30 min; max 16 h/day; changes apply from next slot.
- Active calls are never cut by schedule or DND; DND survives app restart.

**25 Host call history** [Launch]
- Filters All, Answered, Missed, Rejected; date-range filter. Card: caller username, avatar, timestamp, duration, 💎 earned, call type icon.
- Paginated; pull-to-refresh; detail: gross, commission, net, gifts.

**26 Host profile & rates** [Launch]
- Edit mode: cover photo uploader; intro audio snippet recorder; greeting text editor; languages editor.
- Rate sliders: Voice 30–80 💎/min, Video 60–150 💎/min (bounded by platform price bands; may vary by host level).
- Rate changes apply to new calls only; max 1 change per hour; all media moderated before publishing.

**52 Reviews & ratings** [Retain]
- Entry: Dashboard quick link; Host Profile (self view). Large average rating, total reviews, distribution bars 5★→1★, compliment-tag counts; list: reviewer nickname + level badge, stars, tags, text, date.
- Filters All, 5★…1★, With comments; sort Recent / Lowest first.
- Hosts cannot edit/delete reviews. "Report review" (abusive/false/contains contact info) → moderation queue. Contact details in review text masked.
- Recent reviews weighted higher in ranking; ratings ≤ 2 trigger tips notification in 44. No public reply in v1 [OPEN #27].
- Privacy: reviewer shown by nickname only (no phone, no spend). Average equals value used by 13/16; review appears within 1 min of submission after review window.

**53 Levels & benefits** [Grow]
- Entry: Dashboard level badge; 11B rank pill; Screen 32. Current badge + progress bar; ladder with perks (names configurable, e.g. Bronze → Silver → Gold → Platinum → Diamond); requirements table; "How to level up" tips; level history.
- Inputs: rolling 30-day net 💎 earned, average rating, answer rate, violation-free status.
- Perks (configurable): ranking boost multiplier (§7.2), price-band ceiling (26), commission tier [OPEN #22], priority payout, profile badge.
- Evaluated daily 00:00 IST; promotion immediate, demotion after 7-day grace; strikes cap max level; commission/band changes apply to new earnings only; thresholds in remote config.
- Level shown equals badge in feeds and leaderboard; progress % reconciles with ledger.

**54 Followers** [Grow]
- Entry: Dashboard quick link; Host Profile follower count. Count header; searchable list: avatar, nickname, level badge, online status, last interaction; "Top supporter" badge for top 10% by lifetime spend (amounts never shown).
- Actions: Block, Report. Hosts cannot initiate calls; host-initiated chat with follower [OPEN #27].
- Users can hide themselves in 61; hidden followers still count and get pushes; list shows "+N private". `GET /host/followers` cursor-paginated; unfollows not notified.

### 7.8 Messaging & Chat (27–29)

**27 Chat list & inbox** [Launch]
- Search bar; conversation list: avatar, verified host badge, last message preview, timestamp, unread badge. Segmented tabs: Chats · Requests (count badge) · System Notices (announcements, recharge credits, verification updates).
- Realtime via socket; swipe to mute/delete; blocked users hidden.
- Chat Requests (host side): a request is the first message from a user with no existing thread. Row: user avatar, level/recharge badge, first-message preview (contact details masked), time. Actions: Accept (moves to Chats, unlocks replies), Decline (removed silently, user not notified), Block, Report. Auto-expire after 7 days.
- Hosts with Chat Mode disabled receive no requests; users see "This host isn't accepting messages". User side shows thread with "Message sent. Waiting for [Host]" until accepted. Free-quota and paid rules of 28 apply; paid messages on decline [OPEN #19].

**28 Conversation** [Launch]
- Header: contact avatar, name, online dot, direct call buttons (users only). Quota banner "X of N free daily messages remaining today". Bubbles: text, emojis, media.
- Pricing: first 10 messages per user-host pair per UTC calendar day free. From message 11: user charged ₹0.30 (or 💎 equivalent) per text; host earns ₹0.03 per received message [OPEN #2: banner says 3, logic says 10].
- Contact masking: server-side, before delivery, redacts phone numbers/emails/social handles → "XXXXXXXX"; obfuscated variants (e.g. "nine eight…") via ML.
- Pre-send balance check; insufficient → Recharge CTA. Requires host chat mode enabled. Free counter resets 00:00 UTC; deleting messages does not game counter.
- Attachment menu (+): Photo (camera/gallery), Voice note.
- Image: single per message; handles iOS limited-photo access and Android photo picker; client compress ≤ 1 MB, max 1080 px; EXIF/location stripped; preview Send/Cancel; bubble shows "Checking…" until server nudity scan passes; blocked → "Couldn't send this image" and counts toward moderation strike counter (57).
- Voice note: hold mic to record; slide left cancel; slide up lock hands-free; live waveform + timer; min 1 s, max 60 s; AAC; preview before send in locked mode; upload progress with retry; mic denied → inline prompt with Settings deep link. Counts as one message for quota/pricing [OPEN #20].
- Message states: Sending → Sent → Delivered → Read (receipts togglable in 61) → Failed (tap to retry); typing indicator via socket.
- Overflow: View profile, Mute notifications (1 h / 8 h / 1 week / always), Report (→ 39), Block, Clear chat.

**29 Media viewer & voice player** [Grow]
- Full-screen photo viewer (pinch zoom); voice note bubble: waveform, play/pause, scrub.
- Media moderated (nudity scan) before delivery; voice notes max 60 s; media pricing [OPEN #18].

### 7.9 Wallet, Currency & Payouts (30–35, 48–51)

**30 Recharge store** [Launch]

| Bundle | 💎 | Price | Bonus |
|---|---|---|---|
| 1 | 100 | 299 | none |
| 2 | 550 | 499 | +10% |
| 3 | 1,200 | 699 | +20% |
| 4 | 3,000 | 999 | +30% VIP |

- Currency unspecified (assumed ₹); Bundle 1 rate inconsistent with others [OPEN #4]. Prices are placeholders pending client.
- Balance header; payments: Apple IAP, Google Play Billing, UPI, Credit/Debit Card; "Purchase History" link → 31.
- Platform rule: iOS digital currency via Apple IAP; Android Play Billing (UPI via alternative where policy allows).
- Server-side receipt validation; credit only after verified; idempotent on transaction ID; fraud checks; pending state for UPI; refund/chargeback reversal reduces balance (may go negative → block).
- First-recharge offer: only users with zero successful recharges; ribbon "First recharge: extra +X% 💎", optional countdown (e.g. 24 h from registration); eligibility server-side; disappears after first purchase.
- Promo code: collapsible "Have a promo code?" + Apply. Errors: invalid, expired, already used, not eligible. Valid code shows extra bonus before payment. One code per purchase; recorded in `promo_redemptions`.
- After any payment attempt → 48.

**31 Transaction history** [Launch]
- Tabs: All Transactions · Purchases.
- All: date/time, type (Recharge, Call Deduction, Gift Sent, Chat Deduction), diamond delta (+/−), receipt ID; filters by type/date; export-to-email receipts; paginated. Call-deduction row → call detail with "Report a charge" (→ 49).
- Purchases: order list (date, bundle, 💎 + bonus, amount paid + currency, payment method, status chip Success/Pending/Failed/Refunded, order ID). Detail: receipt with invoice number, download PDF / send to email, "Payment issue?" (→ 66 prefilled), "Check status" for Pending.

**32 Host earnings wallet** [Launch]
- Available balance, lifetime earned, estimated fiat (e.g. 10,000 💎 = $70.00); commission explainer card (e.g. 30%); "Request Cash Out".
- Min withdrawal threshold (e.g. 5,000 💎, configurable); KYC must be complete.
- Links: Earnings Analytics → 50; KYC chip (Verified / Pending / Action needed) → 51; Levels → 53; any TDS shown in balance breakdown.

**33 Withdrawal method setup** [Launch]
- Methods: Bank Wire, UPI (India), PayPal, Local Wallet. Fields: account number, IFSC/SWIFT, account holder name, Tax ID / PAN verification.
- PAN validated via KYC provider; name-match against account holder (penny-drop for bank/UPI); sensitive data encrypted, masked in UI; edit cooldown 7 days before withdrawal [recommended].
- On submit → 51. Screen 34 blocked until KYC Verified.

**34 Withdrawal confirm** [Launch]
- Amount input (💎), fiat payout, platform fee, net disbursement. CTA "Confirm Withdrawal" with OTP/biometric re-auth; disclaimer 3–5 business days.
- States: Pending → Processing → Approved/Completed (or Failed with refund of 💎).

**35 Withdrawal history** [Launch]
- Tabs: Withdrawals · Documents. List with status pills Pending, Processing, Completed, Failed; detail: reference ID, failure reason.
- Documents: monthly earnings statements (PDF), per-withdrawal payout receipts, quarterly TDS certificates, annual earnings summary; filter by financial year (Apr–Mar); Download/Share; "Preparing…" state with notification when ready. Availability depends on KYC and jurisdiction.

**48 Payment result** [Launch]
- Success: animation; "+N 💎 added" (bonus separate); new balance; order ID; Continue returns to origin (active call, 16, or Feed); "View receipt" → 31 Purchases.
- Pending: "Payment processing…"; "Diamonds are credited as soon as the bank confirms (usually under 5 minutes)"; order ID; Check status (auto-poll every 5 s for 2 min, then background); Back to app; push on resolution. Never blocks an active call.
- Failed: reason (declined, insufficient funds, timeout, gateway error); Try again (same bundle); Choose another method; Contact support (→ 66 prefilled); note: deducted money auto-refunded, 5–7 business days.
- Cancelled: return silently, no error.
- Logic: server verification + gateway webhooks reconcile final state; idempotent on order ID; unfinished IAP re-checked on launch; orders pending > 30 min raise admin alert (A8).
- Acceptance: 💎 never credited twice; user always sees a terminal or "processing" state.

**49 Report a charge (billing dispute)** [Grow]
- Entry: 23, 45 call detail, 31 call-deduction row, Help Center. Call summary (host, date, duration, 💎 charged) with minute-by-minute billing ticks.
- Reasons: Call dropped / connection problem; Charged but call never connected; Charged after I ended the call; Host left or was inactive; Audio/video unusable; Unrecognized charge; Other. Comment box; optional screenshots (max 3).
- Eligibility: within 7 days of call; one dispute per call.
- Auto-resolve first: `connected_at` null or media never established → instant refund; severe packet loss/very short connect → partial refund; otherwise support queue, SLA 48 h.
- Outcomes: Approved (ledger `REFUND`, host earnings for those minutes reversed), Partial, Rejected with reason. Appears as ticket type BILLING in 67. High dispute rate users flagged for review.
- Refund appears in 31 referencing the dispute; host-side reversal reconciles in 50.

**50 Earnings analytics** [Grow]
- Entry: 32 → Earnings Analytics; Dashboard summary card. Period: Today, 7D, 30D, Custom.
- KPI cards: net 💎, estimated fiat, calls, talk time, average per call, answer rate. Stacked bar chart of earnings over time by source (Voice, Video, Gifts, Chat). Source table (gross, commission, net). Top callers (nickname + level badge only). Peak hours heatmap.
- Tabs: Overview · Gifts Received (animated icon, sender nickname, time, gross/net 💎, linked call).
- Aggregated from ledger; IST day boundary [OPEN #14]; data latency ≤ 5 min; optional CSV export to email. Totals equal 32 after payouts; source sum equals total net; disputes/refunds as negative adjustments.

**51 KYC status** [Launch]
- Entry: after 33 submit; KYC chip on 32; blocker message on 34. Stepper: Identity (PAN / Tax ID) → Bank / UPI verification → Review. Item states: Not started / Submitted / In review / Verified / Rejected (with reason). Masked data (e.g. PAN XXXXX1234X); timeline with timestamps.
- CTAs: Complete KYC, Re-upload, Contact support.
- Rejection reasons: name mismatch, invalid/inactive PAN, bank penny-drop failed, unclear document, applicant under 18.
- Status from KYC provider webhooks; max 3 retries then manual review; withdrawals disabled unless Verified; changing payout details resets bank verification with 7-day cooldown; data encrypted and masked. Non-Indian hosts use Tax ID flow [OPEN #23].
- Screen 34 unreachable when not Verified, even via deep link.

### 7.10 Role Conversion (36, 37, 55)

**36 Become a hoster (female)** [Retain]
- Profile → "Earn with Us". Benefits screen; income calculator (hours/day × avg rate × (1 − commission)).
- CTA "Start Hoster Verification" → 07. Conversion possible any time. If in reversion cooldown (55): CTA disabled, "Available again on DD MMM YYYY".

**37 Male host application** [Grow]
- Header "Male Host Program Application". Trackers: (1) tenure meter "58 / 60–90 days active" (threshold remote-config, default 60 [OPEN #7]); (2) rating gauge "Current 4.8 / Min 4.5"; (3) violation-free record (zero strikes).
- CTA "Apply for Male Host Review" disabled until all criteria met, enabled after backend validation. `GET /host/eligibility` returns per-criterion status; admin review on submit (A3); notification on result.
- Hoster → user reversion enforces 30-day cooldown before re-converting; user → hoster immediate once eligible (no cooldown for first upgrade). Cooldown from 55 also disables this screen.

**55 Hoster → normal user** [Grow]
- Entry: Settings (40) → Switch to Normal User; Host Profile overflow. Warning card: host mode disabled, no incoming calls, removed from leaderboard, level reset, schedule cancelled. Cooldown text "You can become a host again after DD MMM YYYY (30 days)". Pre-condition checklist: no active call; pending withdrawals shown.
- Wallet choice: earnings wallet stays accessible; CTA "Withdraw first" (→ 34) or "Keep balance and withdraw later".
- Components: optional reason survey; confirmation checkbox; OTP re-auth; Confirm Switch (red).
- Logic: `role = USER`, `host_status = REVERTED`, `revert_cooldown_until = now + 30 days`; host forced Offline; schedule and DND cleared; pending payouts continue; 36/37 CTAs disabled with date. Cooldown not bypassable from client; override only by admin with audit.
- Re-conversion re-verification [OPEN #26]: default not required if reverted < 90 days ago and previously Approved.
- Reverted users never receive calls; API rejects re-conversion before `revert_cooldown_until`.

### 7.11 Settings & Account (40, 42, 61–63)

**40 Profile & global settings** [Launch]
- User info card, edit profile (DOB and gender locked), language selection, dark/light toggle. Links: Blocked Users, Community Safety Guidelines, T&C, Privacy Policy, Log Out, Delete Account (GDPR/DPDP compliant), notification preferences (incl. presence-push mute), host application entry (36/37).
- Menu structure: **Account:** Edit profile, Change Phone Number (62), Privacy & Security (61), Notification Preferences (60). **Activity:** Favorites & Friends (43), Call History (45), Purchase History (31), My Reports (58). **Earn:** Refer & Earn (47), Earn with Us / Male Host Program (36/37), Switch to Normal User (55, hosters only). **Help:** Help & Support (65), My Tickets (67), Safety Center (59). **About:** About & App Info (63), legal documents via 68.

**42 Account deletion & data erasure** [Launch]
- 14-day grace period warning; wallet balance forfeiture disclaimer (pending payouts must be withdrawn first [recommended]); re-auth via OTP; "Permanently Delete Account" button.
- Account hidden immediately; login during grace offers restore (03A); after 14 days hard-delete PII; retain financial/legal records per regulation (anonymized).

**61 Privacy & security** [Grow]
- Active devices: device model, OS, approximate location, last active, "This device"; Log out per device; Log out all other devices.
- Privacy toggles: appear in hosts' follower lists; show online/last-seen in chat; read receipts. App lock (optional biometric/passcode) [OPEN #29]. Permissions status (camera/mic/notifications) with Settings deep links. Data: Download my data (request), Delete Account (→ 42), Blocked Users (→ 41).
- Remote logout revokes refresh token and kicks socket within 10 s. Data export: ZIP of JSON by email within 30 days, rate limit 1 per 30 days. Logged-out device cannot call any API with old token.

**62 Change phone number** [Grow]
- Flow: (1) info + OTP to current number; (2) enter new number (E.164, must not belong to existing account); (3) OTP to new number; (4) success: other sessions logged out, confirmation SMS to both numbers.
- Limits: once per 30 days; same OTP rate limits as 03. Lost old number → support-assisted ticket with identity verification (A4). Host payout re-verification cooldown after number change [OPEN #23].
- Old number can register as new account only after change completes.

**63 About & app info** [Launch]
- App version/build; Check for update; Terms, Privacy, Community Guidelines, Refund Policy (→ 68); open-source licenses; Rate us; company details and Grievance Officer contact (Indian IT rules); support email; "Copy diagnostic ID".
- Version compared against `min_supported_version` (64).

### 7.12 Support, System States & Legal (64–68)

**64 Global system states** [Launch]
- No internet: full-screen "No internet connection" with Retry and Open Settings; transient loss → non-blocking top banner; in-call: "Reconnecting…" overlay up to 10 s, then call ends and billing stops (§7.2); chat messages show Failed with retry.
- Server error/timeout: "Something went wrong" + Retry + copyable error code.
- Maintenance: blocking; message and ETA from remote config; auto-retry every 30 s; QA allow-list.
- Force update: blocking "Update required" (`min_supported_version`) + Update Now → store. Soft update: dismissible bottom sheet, re-shown after 3 days.
- Region unavailable (optional): "Service isn't available in your country".
- Driven by `GET /config` at launch and socket 503 events. States never lose unsent input; no blank screens; maintenance flag effective within 60 s.

**65 Help center (FAQ)** [Launch]
- Entry: Settings → Help & Support; links from 48, 49, 51, 56. Search bar; categories: Account & Login, Calls & Billing, Wallet & Payments, Host Verification & Payouts, Safety & Reporting, Chat; FAQ accordions with "Was this helpful?".
- Sticky Contact Support (→ 66); My Tickets with open-ticket badge (→ 67).
- CMS-managed articles in Hindi/English; top FAQs cached offline; search over titles and bodies; article deep links.

**66 Contact support / create ticket** [Grow]
- Category dropdown: Payment issue, Call or billing problem, Verification, Payout / KYC, Account access, Report a bug, Safety emergency, Appeal, Age verification, Other. Related-item selector (recent call/transaction/withdrawal; prefilled from context). Subject; description 20–1000 chars; attachments max 3, 10 MB each; consent toggle to attach diagnostics (app version, device, user ID, network).
- Submit shows ticket ID with SLA by category (Payments 24 h, Verification 24 h, Safety P0).
- Max 5 tickets/day; duplicate detection suggests existing open ticket; Safety category shows authority-contact info. Ticket keeps related-entity link.

**67 My tickets & detail** [Grow]
- List status chips: Open, Awaiting your reply, Resolved, Closed; last update; unread dot.
- Detail: thread (agent replies, attachments), status timeline, linked item, Reply, Reopen (within 7 days of resolution), CSAT (1–5 + comment) on resolve.
- Push on agent reply. Types: BILLING, PAYMENT, KYC, APPEAL, STRIKE_APPEAL, SAFETY, GENERAL. SLA timer visible to agents only.

**68 Legal document viewer** [Launch]
- Single viewer for Terms of Service, Privacy Policy, Community Guidelines, Host Terms, Refund Policy. Title, version, effective date; language toggle Hindi/English; text-size control; scroll progress.
- Blocking variant on version bump: "We've updated our Terms" + Accept & Continue (checkbox required) before app access; acceptance logged (version, timestamp, device). Cannot be bypassed by relaunch.
- Served as CMS HTML, cached offline; "Open in browser". Used by 01, 06, 11A, 40, 56, 59, 63.

### 7.13 Growth & Promotions (46, 47)

**46 Banner / promotion detail** [Grow]
- Entry: banner tap on 13; push deep link. Hero image, title, validity countdown, description, terms bullets. Close.
- Primary CTA per banner config: Recharge (30), Quick Match (13.1), Host Profile (16), Refer & Earn (47), or external page via 68 viewer.
- CMS-driven with audience targeting (country, gender, role, payer status, language); impression/click tracking. Expired → "This offer has ended" + Explore CTA. Banners targeted to one segment never shown to others.

**47 Refer & Earn** [Grow]
- Entry: Settings/Profile; banners; optional post-call prompt. Reward explainer: referrer gets X 💎 when friend completes first recharge of at least a minimum; friend gets Y 💎 welcome bonus (values pending [OPEN #30]).
- Unique referral code + share link; stats: invited, signed up, qualified, rewards earned; referral list (masked name/phone, status). Copy code; Share (system sheet, WhatsApp/SMS shortcuts); Terms (→ 68).
- Attribution via deep link with install referrer or manual code at 06. Rewards credited as bonus 💎, ledger type `REFERRAL`.
- Anti-fraud: self-referral and same device/phone/payment instrument blocked; cap (e.g. 50 qualified referrals/month, remote-config); host eligibility [OPEN #21]. Reward granted exactly once per qualified referee.

---

## 8. Safety & Moderation (non-negotiable)

Canonical for Screens 38, 39, 41, 56, 57, 58, 59 and the Under-18 state.

### 8.1 Identity, age, abuse controls
- Phone verification via OTP (02, 03): rate limits, 5-attempt/15-min lockout, device fingerprint + IP capture, attestation (Play Integrity / App Attest) after suspicious pattern.
- 18+ gate: DOB ≥ 18 computed server-side (06). Under-18 → account flagged.
- **Under-18 blocked state** (component of 06; status `UNDERAGE_BLOCKED`): full-screen, non-dismissable when DOB < 18 or an Underage Suspect report is upheld (39). Illustration; headline "You must be 18 or older to use this app"; short policy text. Components: "Read our policy" (→ 68), "Contact Support" (→ 66, limited to category "Age verification"), "Log Out". No back navigation, no profile created, no feed access. Store only a salted hash of phone + device fingerprint + DOB to block re-registration with a different DOB for 12 months; no other PII beyond legal minimum. Claim of error: user submits ticket; admin verifies ID in back-office (A4) and can lift block with audit entry.
- Host verification safety: randomized liveness prompts (08), script recording (09), duplicate-face/duplicate-voice checks and human review (A2), rate limits (5 attempts/day; 3 rejections/30 days → manual cool-off), permanent reject for fraud.
- Platform/app security: root/jailbreak and emulator detection, certificate pinning, rate limits on all auth/payment endpoints, max 3 account restores per 12 months, max 5 tickets/day, dispute abuse guard (49), referral anti-fraud (47), rate change max 1/hour (26).

### 8.2 Content moderation
- Avatar: server nudity scan before approval (06). Host cover/intro media: moderated before publishing (26). Chat images: nudity scan before delivery (28, 29); blocked images count toward strike counter.
- Nickname: profanity/contact-info filter (06).
- Chat contact masking: phone/email/social handles redacted server-side, incl. obfuscated variants via ML (28). Review text contact masking (52). Chat request previews masked (27).
- Reviews: hosts can report abusive/false reviews → moderation queue.

### 8.3 In-call moderation (Screen 38) [Launch]
- Remote video auto-blurred; notice "Potential policy violation detected. Continued violation will terminate the call and ban your account."
- Trigger: computer-vision frame analysis every 5–10 s (nudity/prohibited content), via server-side frame sampling (19).
- Escalation: 1st detection = warning + blur; repeat within session = call terminated; repeated sessions = suspension/ban. Human review queue for borderline cases; false-positive appeal path.
- Billing during blur continues unless call terminated for host violation (user refunded last minute [recommended]).
- Confirmed violations (automatic repeat or human review) create a strike and show 57 post-call or on next app open.

### 8.4 Report & block (Screens 39, 41) [Launch]
- Entry points: Host Profile overflow (16), call shield (19), chat overflow (28), Favorites overflow (43), Followers (54), review report (52), chat requests (27), Settings.
- Reasons: Nudity/Inappropriate Content, Harassment/Abuse, Underage Suspect, Fraud/Scam, Impersonation. Screenshot upload; optional comment; CTA "Submit Report & Block".
- Auto-block on submit; case created with severity; Underage Suspect = P0 review; reporter anonymity maintained. Confirmation shows case ID and "Track this report" link (→ 58).
- Blocked Users (41): list with avatar, name, Unblock (confirm on unblock). Blocked users hidden from chat list.

### 8.5 My Reports (Screen 58) [Grow]
- Entry: Settings → My Reports; "Track this report" (39); push.
- List: target (nickname or "User"), reason, date, case ID, status chip (Received · Under review · Action taken · No violation found · More info needed). Detail: timeline, generic outcome text, "Blocked ✓" with Unblock link. When *More info needed*: add comment and upload evidence.
- Outcome messages never reveal exact penalty or private data of reported person; push on status change; 12-month retention; repeated unfounded reports trigger a warning to the reporter. Status always matches moderation queue state.

### 8.6 Strikes & warnings (Screen 57) [Launch]
- Full-screen interstitial post-call or on next app open after confirmed violation; also listed in 44.
- Content: severity tag (**Warning**, **Strike n of 3**, **Final warning**); violation type; date; reference (call/chat) without exposing reporter; blurred thumbnail of flagged content (if applicable); consequence text (e.g. "Strike 2: ranking reduced for 7 days", "Strike 3: account suspension"); strike expiry date.
- Components: **I Understand** (required acknowledgement; logged), "Community guidelines" (→ 59/68), "Disagree? Appeal" (→ 66, type STRIKE_APPEAL).
- Ladder: Warning → Strike 1 → Strike 2 → Strike 3 = suspension; severe violations (e.g. solicitation of explicit content) skip to suspension. Strikes expire after configurable period (default 90 days) [OPEN #24].
- Strikes affect ranking (§7.2), host level cap (53), male-host eligibility (37).
- User cannot continue to Feed/Dashboard until acknowledged; strike count matches admin panel.

### 8.7 Suspension, ban & appeal (Screen 56) [Launch (appeal form Grow)]
- Entry: login/launch when `status = SUSPENDED | BANNED`; mid-session forced logout via socket `account.restricted`.
- Temporary: "Account suspended until DD MMM YYYY" with countdown. Permanent: "Account permanently banned". Shows reason category (e.g. "Violation of community guidelines: inappropriate content"), reference ID, date, plain-language "what this means" (calling disabled; wallet per policy).
- Appeal: form with statement (min 50 chars), optional evidence (max 3 files), optional contact email; status tracker Submitted → In review → Decision. Also Contact Support (→ 66), Community Guidelines (→ 68), Log Out.
- One appeal per action within 30 days; creates ticket type APPEAL (SLA 72 h). Overturned: account restored, strike removed, push sent. Upheld: final. Temporary suspensions lift automatically. Hosts' pending earnings held during review. Wallet on permanent ban [OPEN #25]. Underage cases follow 8.1.
- Restricted account cannot reach any other screen even with valid token; appeal status survives re-login.

### 8.8 Safety Center (Screen 59) [Launch]
- Entry: Settings → Safety Center; shield icon in calls ("Safety tips"); 11A tutorial. Reachable within 2 taps from any call screen and Settings.
- Sections: (1) safety tips for calls/chat (never share personal details, money, OTPs; don't move to other apps; recognize scams); (2) how we protect you (moderation, contact-masking, verification); (3) how to report and block (deep links to 39/41); (4) 18+ only policy; (5) emergency resources, country-specific helplines (e.g. India: 112 emergency, 1930 cybercrime; verify numbers with Legal before launch).
- "Report an emergency" → 66 with category Safety (P0 queue; states it does not replace local authorities); Community Guidelines (→ 68). CMS-managed, Hindi/English; country resources chosen by account country.

### 8.9 Harassment, mute & restrict
- Harassment/Abuse is a report reason (8.4) with auto-block. Hosts can Decline calls, Block/Report from followers (54) and chat requests (27).
- Chat mute: notifications only (1 h / 8 h / 1 week / always) (28). Presence-push mute per host (43) and global (60). No other mute/restrict feature is specified in source.
- Admin moderation (A5, A6) and strike/ban tooling in §9.

---

## 9. Admin (Back-Office Web Panel)

Web application separate from mobile. Role-restricted APIs separate from mobile APIs; rate-limited and monitored.

### 9.1 Roles & security

| Role | Scope |
|---|---|
| Super Admin | All modules, config, role management |
| Verification Reviewer | A2, A3 |
| Moderator | A5, A6 |
| Finance | A7, A8 (maker-checker on money movement) |
| Support Agent | A11; read-only user lookup in A4 |
| Content Manager | A10 |
| Analyst | A12 read-only |

- SSO + mandatory 2FA; IP allow-list; least privilege; session timeout 30 min.
- Four-eyes (maker-checker) on wallet adjustments, payout approvals, gender overrides.
- Immutable audit log (A13); PII masked by default, reveal-on-demand logged.

### 9.2 Modules

| ID | Module | Capabilities |
|---|---|---|
| A1 | Dashboard | Live KPIs: online hosts, concurrent calls, revenue today, verification queue depth, SLA breaches, payout backlog, open P0 cases |
| A2 | Verification Review Queue (07–11) | Video/voice player with liveness metadata; duplicate-face and duplicate-voice checks; approve/reject with reason codes mapped to 11 copy; assignment, bulk actions; SLA timers (video 2 h, voice 24 h), escalation at 75%; reviewer productivity stats |
| A3 | Male Host Application Review (37) | Tenure, rating, strike evidence; approve/reject with notes; re-review |
| A4 | User & Host Management | Search by phone/ID/device; profile, ledger, call history; suspend/ban/unban; force logout; gender override (dual approval); underage unblock after ID check; phone-change assistance; device/IP linkage graph; wallet adjustments with approval |
| A5 | Moderation & Reports | Report queue with evidence, flagged call frames, masked chat context; actions warn, strike, suspend, ban; Underage Suspect = P0; false-report tracking |
| A6 | Appeals | Ban and strike appeals, SLA 72 h; overturn/uphold with reasons; user notified via 56/57 flows |
| A7 | Payouts & KYC (32–35, 48–51) | KYC review with masked documents; withdrawal approve/reject; batch payout export or API disbursement; failed-payout retry and 💎 refund; TDS and statement generation; reconciliation reports |
| A8 | Finance & Billing | Revenue and commission dashboards; billing-dispute queue with auto-refund rules (49); manual refunds; payment reconciliation (Apple, Google, UPI/gateway); chargeback handling; stuck-pending order alerts (48) |
| A9 | Configuration | Price bands, 💎 bundles and bonuses, first-recharge offer, promo codes, gift catalog (Lottie upload), ranking weights with A/B, host levels and strike ladder, chat quotas/pricing, min withdrawal, feature flags, maintenance and `min_supported_version` (64) |
| A10 | Content / CMS | Banners with targeting (46), FAQs (65), legal document versions (68), Safety Center content (59), notification templates, broadcast to segments |
| A11 | Support | Ticket inbox with SLAs by category, Hindi/English macros, linked call/transaction context, CSAT reports (66, 67) |
| A12 | Analytics & Reports | Funnels (onboarding → first call → first recharge), supply/demand by hour and language, ranking performance, referral performance, exportable reports |
| A13 | Audit Log | Immutable record of admin actions (who, what, before/after, timestamp, IP); filter/export |

### 9.3 Admin NFRs
- Every state-changing action audited; money actions idempotent and reversible by compensating entries.
- Queues support concurrent reviewers without double-assignment (optimistic locking).
- Admin UI in English; support macros in Hindi and English.

---

## 10. Notifications

### 10.1 Notification Center (Screen 44) [Retain]
- Entry: bell on 13 (user) and 24 (host); tapping a push opens the related screen directly and marks it read.
- Filter chips All · Activity · Offers · System; grouped Today / Yesterday / Earlier; item: icon, title, one-line body, relative time, unread dot.
- Item types: favorite host online; missed call (host); verification result; payment result; withdrawal status; KYC status; billing dispute outcome; ticket reply; strike/warning; offers/promotions; level change; statement ready.
- "Mark all read"; gear → 60; swipe left to dismiss; tap → deep link.
- Server-persisted, 30-day retention, cursor pagination (20); unread count synced across devices via socket. Official announcements are one record shown here (System filter) and in 27 System Notices tab.
- Empty: "You're all caught up". Badge count equals unread items; deep links work from cold start.

### 10.2 Preferences (Screen 60) [Launch]
- Entry: Settings → Notification Preferences; gear in 44. Toggle groups: **Presence alerts** (master; per-host in 43; frequency All / Max 1 per day); **Chat messages**; **Offers & promotions**; **Payments & wallet**; **Call alerts** (hosts: incoming calls cannot be disabled while Online); **Account & safety** (locked on).
- Quiet hours default 22:00–08:00 local, applying to presence and promotional pushes.
- If OS notification permission off: banner "Notifications are off" with Open Settings.
- Stored server-side, enforced in notification service; critical categories (verification, payouts, safety) always delivered with SMS fallback where applicable. Disabled categories never push; §7.2 caps still apply on top.

### 10.3 Catalogue

| Trigger | Recipient | Channel | Rules |
|---|---|---|---|
| Favorited/friended host goes Online | User | Push | Anti-fatigue caps (§7.2); deep link to 16 |
| Incoming call | Host | High-priority push + socket | Ring 30 s |
| Missed call | Host | Push | Batched summary |
| Verification approved/rejected | Applicant | Push + in-app | Immediate |
| Low balance | User | In-call banner | See 22 |
| Withdrawal status change | Host | Push + System Notice | Each state |
| New chat message | Recipient | Push | Collapse per thread |
| Moderation warning/ban | User/Host | In-app + push | Immediate |
| Account deletion reminder | User | Push/SMS | Day 7, day 13 |
| Auto-offline (3 missed calls) | Host | Push | Immediate |
| Payment pending resolved (success/fail) | User | Push + Notification Center | Immediate |
| Billing dispute outcome | User | Push + ticket update | On decision |
| Strike / warning issued | User/Host | In-app interstitial + push | Immediate |
| Appeal decision | User/Host | Push + SMS fallback | On decision |
| Support ticket reply | User | Push | Collapse per ticket |
| KYC status change | Host | Push + SMS fallback | Each state |
| Statement / TDS document ready | Host | Push + Notification Center | On generation |
| Chat request received | Host | Push | Batched, max 1 per 10 min |
| Host level change | Host | Push | Promotion immediate; demotion warning at grace start |
| Schedule slot reminder / DND ended | Host | Push | At slot start / DND end |
| Referral reward credited | User | Push | Immediate |
| Account restore reminder (grace period) | User | Push/SMS | Day 7 and day 13 |

---

## 11. Analytics

Base properties on every event: `user_id`, `role`, `session_id`, `app_version`.

**Metrics:** see §1 success-metrics table (onboarding completion, verification pass rate and SLA adherence, call connect rate, Quick Match latency, payer conversion, ARPPU, favorite-push CTR, D1/D7/D30 retention per role, billing accuracy).

**Events**
- Auth/onboarding: `splash_viewed`, `get_started_tapped`, `language_changed`, `otp_requested`, `otp_verified`, `gender_selected`, `profile_completed`
- Host verification: `verification_started`, `verification_submitted`, `verification_approved`, `verification_rejected`, `host_language_set`
- Discovery: `feed_viewed`, `host_card_clicked`, `filter_applied`, `quick_match_started`, `quick_match_matched`, `quick_match_cancelled`, `quick_match_mode_selected`, `favorites_opened`, `favorite_notify_toggled`, `notification_center_opened`, `notification_opened(type)`, `call_history_viewed`, `call_again_tapped`, `banner_viewed`, `banner_clicked`
- Calls: `call_initiated`, `call_connected`, `call_ended`, `call_failed(reason)`, `billing_tick`, `low_balance_shown`, `video_upgrade_requested`, `video_upgrade_accepted`, `video_upgrade_declined`
- Monetization: `topup_started`, `topup_completed`, `gift_sent`, `recharge_viewed`, `recharge_purchased`, `payment_result_shown(state)`, `promo_applied(result)`, `first_recharge_offer_shown`, `first_recharge_offer_converted`, `billing_dispute_created`, `billing_dispute_auto_resolved`, `billing_dispute_approved`
- Relationship: `rating_submitted`, `favorite_added`, `friend_added`, `presence_push_sent`, `presence_push_opened`
- Chat: `message_sent(free|paid)`, `chat_request_accepted`, `chat_request_declined`, `voice_note_sent`, `chat_image_blocked`
- Host: `withdrawal_requested`, `withdrawal_completed`, `host_schedule_saved`, `dnd_started`, `kyc_status_changed`, `earnings_analytics_viewed`, `host_level_changed`, `role_reverted`
- Safety/account: `report_submitted`, `moderation_warning_shown`, `strike_issued`, `strike_acknowledged`, `appeal_submitted`, `appeal_decided`, `report_status_viewed`, `account_deleted`, `session_revoked`, `phone_change_completed`
- Growth/support/system: `referral_shared`, `referral_qualified`, `help_article_viewed`, `ticket_created`, `ticket_resolved(csat)`, `legal_acceptance`, `system_state_shown(type)`

**Dashboards:** funnel (onboarding → first call → first recharge); host supply/demand by hour and language; ranking performance; SLA; revenue and commission; fraud/moderation.

---

## 12. MVP vs V2

**Scope is phased and proposed in `launch_phase.md` (status: Proposed; client sign-off not yet recorded; ADR-0001).** The source PRD treated all content as v1 and had no V2 list; once approved, the phase split replaces that for scheduling. This PRD was introduced by PR #3 because the PRD on `main` was an empty file. The statement that no requirement was removed is relative to the archived full draft (`archive/PRD.full.md`), not to an earlier version on `main`. Retain and Grow specs stay in this file.

| Phase | Count | Screens |
|---|---|---|
| Launch | 51 | 01, 02, 03, 03A, 04, 05, 06, 07, 08, 09A, 10, 11, 11A, 12, 13, 13.1, 14, 15, 16, 17, 18, 19, 20, 22, 23, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 35, 38, 39, 40, 41, 42, 48, 51, 56, 57, 59, 60, 63, 64, 65, 68 |
| Retain | 9 | 09, 18.1, 20.1, 21, 36, 43, 44, 45, 52 |
| Grow | 16 | 11B, 24.1, 29, 37, 46, 47, 49, 50, 53, 54, 55, 58, 61, 62, 66, 67 |

Reduced-scope Launch screens: see §5 phase notes. Interim manual handling of deferred features: `launch_phase.md` §2.5.

**Explicit non-goals (not in any phase):** group calls; live-streaming rooms; user-to-user calls; host-initiated outbound calls; changing gender after confirmation; web client.

**Post-launch (source default):** biometric app lock (Screen 61) [OPEN #29].

**v1-only scoping decisions in source:** Friend and Favorite behave identically (#17); chat media free (#18); referral rewards users only (#21); host levels affect ranking and price bands only, not commission (#22); no public host reply to reviews, no host-initiated chat to followers (#27).

**Original source milestones (superseded for scheduling by `launch_phase.md` §2.6; kept for scope reference)**

| # | Scope | Screens |
|---|---|---|
| M1 | Auth, onboarding, profile, permissions, settings/deletion. Must also ship 64 (System States) and 68 (Legal Viewer) | 01–06, 12, 40–42, 03A, 64, 68 |
| M2 | Host verification pipeline + admin review panel | 07–11B, 09A |
| M3 | Discovery, presence, ranking, matching | 13–16 |
| M4 | Calling, billing, gifts, low-balance | 17–23 |
| M5 | Wallet, store, payouts, KYC. 48 and 51 must ship with M5 | 30–35, 48, 51 |
| M6 | Chat, moderation, reporting, role conversion | 24–29, 36–39, 52–55 |
| M6b | Trust and settings completion; support/system/legal; growth; supporting wallet screens; discovery extras | 56–63, 64–68, 46, 47, 48–51, 43–45, 03A |
| M7 | Hardening, load tests, beta, store submission | n/a |

**Admin panel (required, out of mobile scope):** verification review queue with SLA timers, report/moderation queue, payout approval, user lookup/ban, config/ranking weights, price bands, gift catalog, banners (§9).

---

## 13. Non-Functional Requirements

| Area | Requirement |
|---|---|
| Performance | API p95 < 300 ms; socket presence propagation < 2 s; call setup (accept → media) < 3 s p90; app size < 60 MB |
| Scalability | Horizontal scaling of socket gateways; 50k concurrent connections at launch, design for 10×; separate media (TURN/SFU) tier |
| Availability | 99.9% for call/billing services; graceful degradation (feed from cache) |
| Reliability | Billing server-authoritative, idempotent, transactional; daily reconciliation job |
| Security & privacy | TLS 1.2+; encryption at rest; PII minimization; secrets in secure storage; verification video access-restricted and deleted seven elapsed days after approval or rejection (owner decision, ADR-0004); pending review retained until decision, unsubmitted uploads expire after 24 hours; minimal review/audit evidence retained separately; contact-info masking; root/jailbreak and emulator detection; certificate pinning; rate limits on all auth/payment endpoints |
| Compliance | 18+ enforcement; DPDP (India)/GDPR; Apple/Google payments policy; RBI/PAN for payouts; TCS/TDS handling; content regulations; recorded consent for terms/privacy |
| Observability | Structured logs; distributed tracing; call-quality metrics (MOS, packet loss, RTT); billing anomaly alerts; crash reporting |
| Localization | Hindi/English; RTL-ready; locale-aware currency |
| Accessibility | WCAG AA contrast; screen-reader support (visual rules in design.md §10; open contrast issues in §16.3) |
| Auth | JWT access (15 min) + rotating refresh (30 days); device binding |

**QA focus areas**
- OTP lockout/rate limit, device change, session restore
- Gender immutability and age-gate bypass attempts
- Billing: double-charge prevention, network drops, grace-period behavior, minute boundaries
- Concurrency: simultaneous match locks, host in two calls
- Presence accuracy and push throttling; per-host mute, caps, quiet hours; favorites removal propagation
- Voice→video upgrade: no video before consent, billing rate switch, auto-decline when host Video Mode off
- Chat: free quota rollover at UTC midnight, masking bypass attempts, chat requests (accept/decline/expiry), image moderation pipeline, voice-note limits
- Payments: receipt validation, refund reversal; Payment Result states (pending → success after delayed webhook, double-callback idempotency, unfinished IAP recovery)
- Billing dispute auto-resolution rules and host-earnings reversal reconciliation
- Payout lifecycle and failure refunds; KYC gating (withdrawals blocked unless Verified, including deep-link bypass)
- Role conversion cooldowns (30-day), enforced server-side
- Account deletion grace/restoration; restore inside/outside grace; max restores; banned account blocked from restore
- Under-18 re-registration attempts with changed DOB/phone/device
- Schedule/DND never cut active calls
- Strike ladder, acknowledgement gating, appeals, suspended-account lockout (token valid but restricted)
- Active-device revoke latency, phone-number change flow, data export
- System states: offline mid-call, maintenance flag, force-update blocking, blocking legal-terms update
- Low-end device and poor-network call quality; Localization (Hindi/English) layout checks

**Definition of Done:** acceptance criteria met; unit/integration tests; security review; analytics events verified; accessibility check; localized strings; crash-free sessions ≥ 99.5% in beta.

---

## 14. Data Model

**Core**
- **User:** `id, phone_e164, gender (immutable), dob, nickname, avatar_url, languages[], role (USER|HOST), host_status, onboarding_step, status (ACTIVE|BANNED|DELETING), created_at, deletion_requested_at` (screens also use `SUSPENDED`, `UNDERAGE_BLOCKED` [OPEN D7])
- **HostProfile:** `user_id, host_id, cover_url, intro_video_url, intro_audio_url, bio, greeting, languages[], voice_enabled, video_enabled, chat_enabled, voice_rate, video_rate, level, rating_avg, rating_count, total_talk_seconds, follower_count, online_status, last_online_at, terms_version, converted_from_user_at, reverted_at, revert_cooldown_until`
- **Verification:** `id, user_id, method (VIDEO|VOICE), media_url, liveness_meta, status (PENDING|APPROVED|REJECTED), reason_code, reviewer_id, submitted_at, reviewed_at, sla_due_at`
- **CallSession:** `id, caller_id, host_id, mode (VOICE|VIDEO), status (RINGING|CONNECTED|ENDED|MISSED|DECLINED|FAILED), started_at, connected_at, ended_at, end_reason, billed_minutes, gross_diamonds, commission_pct, net_diamonds, source (DIRECT|QUICK_MATCH)`
- **BillingTick:** `id, session_id, minute_index, diamonds, created_at` (unique: session_id + minute_index)
- **Wallet:** `user_id, balance, lifetime_earned, lifetime_spent`
- **LedgerEntry:** `id, user_id, type (RECHARGE|CALL|GIFT|CHAT|EARNING|PAYOUT|REFUND|ADJUST), delta, ref_id, balance_after, created_at` (Screen 47 also uses `REFERRAL` [OPEN D7])
- **Message:** `id, thread_id, sender_id, recipient_id, body, media_url, is_free, charge, host_credit, masked, created_at`
- **Favorite / Friend:** `user_id, host_id, type (FAVORITE|FRIEND), created_at`
- **Rating:** `id, call_id, user_id, host_id, stars, tags[], comment, created_at`
- **Payout / WithdrawalMethod / Withdrawal:** `method_type, masked_account, kyc_status, amount_diamonds, fiat_amount, fee, net, status, reference, failure_reason`
- **Report / Block / Strike:** `reporter, target, reason, evidence_url, status, severity`
- **Gift / GiftTransaction, Banner, Notification, RemoteConfig**

**Additional**
- **FavoriteSetting:** `user_id, host_id, notify_on_online, muted_until`
- **ChatRequest:** `id, thread_id, host_id, user_id, status (PENDING|ACCEPTED|DECLINED|EXPIRED), expires_at`
- **PaymentOrder:** `id, user_id, bundle_id, amount, currency, method, status (CREATED|PENDING|SUCCESS|FAILED|CANCELLED|REFUNDED), gateway_ref, promo_id, created_at`
- **Promo / PromoRedemption:** `code, type, value, validity, eligibility, redemption(user_id, order_id)`
- **Referral:** `referrer_id, referee_id, code, status (SIGNED_UP|QUALIFIED|REWARDED|REJECTED), reward_diamonds, fraud_flags`
- **BillingDispute:** `id, call_id, user_id, reason, status (OPEN|AUTO_REFUNDED|APPROVED|PARTIAL|REJECTED), refund_diamonds, resolved_by, created_at`
- **KycRecord:** `host_id, pan_masked, bank_status, identity_status, rejection_reason, attempts, verified_at`
- **HostLevel / LevelHistory:** `host_id, level, metrics_snapshot, evaluated_at, demotion_grace_until`
- **Strike:** `id, user_id, type, severity, source (AUTO|REPORT), ref_id, issued_at, expires_at, acknowledged_at`
- **Appeal:** `id, user_id, target (BAN|STRIKE), statement, evidence[], status, decided_by, decided_at`
- **SupportTicket / TicketMessage:** `id, user_id, category, related_entity, status, sla_due_at, csat, messages[]`
- **UserSession / Device:** `id, user_id, device_model, os, ip_geo, last_active_at, revoked_at`
- **AvailabilitySchedule:** `host_id, slots[{day,start,end}], timezone, auto_online, dnd_until`
- **LegalDocumentVersion / LegalAcceptance:** `doc_type, version, effective_at, user_id, accepted_at, device`
- **StatementDocument:** `host_id, type (MONTHLY|PAYOUT_RECEIPT|TDS|ANNUAL), period, file_url, status`
- **DataExportRequest:** `user_id, status, requested_at, delivered_at`
- **NotificationPreference:** `user_id, category, enabled, quiet_hours`

---

## 15. API & Event Surface (indicative)

**REST (base)**
- Auth: `POST /auth/otp/send`, `POST /auth/otp/verify`, `POST /auth/refresh`, `GET /auth/session`
- Users: `POST /users/gender`, `POST /users/profile`, `GET /users/me`
- Host verification: `POST /host/verification` (method, media), `GET /host/verification/status`, `POST /host/languages`
- Hosts: `GET /hosts` (filters, cursor), `GET /hosts/{id}`, `POST /hosts/{id}/favorite`, `POST /hosts/{id}/friend`
- Match: `POST /match/start`, `POST /match/cancel`
- Calls: `POST /calls` (create), `POST /calls/{id}/accept|decline|end`, `POST /calls/{id}/upgrade-video`, `POST /calls/{id}/rating`
- Wallet: `GET /wallet`, `GET /wallet/ledger`, `POST /wallet/purchase/verify`
- Gifts: `POST /gifts/send`
- Chat: `GET /chats`, `GET /chats/{id}/messages`, `POST /chats/{id}/messages`
- Host: `GET/POST /host/availability`, `GET /host/stats`, `GET /host/leaderboard`, `POST /host/payout-method`, `POST /host/withdrawals`, `GET /host/withdrawals`, `GET /host/eligibility`, `POST /host/apply-male`, `POST /host/revert`
- Safety/account: `POST /reports`, `GET/POST/DELETE /blocks`, `POST /account/delete`, `POST /account/restore`

**REST (additional)**
- Favorites/Friends: `GET /users/me/favorites`, `GET /users/me/friends`, `DELETE /hosts/{id}/favorite|friend`, `PATCH /users/me/favorites/{hostId}` (notify toggle)
- Notifications: `GET /notifications`, `POST /notifications/read`, `GET/PUT /notification-preferences`
- Call history: `GET /users/me/calls`, `GET /users/me/calls/{id}`
- Chat requests/media: `GET /host/chat-requests`, `POST /host/chat-requests/{id}/accept|decline`, `POST /chats/{id}/media`, `POST /chats/{id}/voice-note`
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

**WebSocket events:** `presence.update`, `call.incoming`, `call.accepted`, `call.ended`, `call.upgrade_request`, `billing.tick`, `balance.update`, `message.new`, `verification.result`, `moderation.warning`, `match.found`; plus `account.restricted` (Screen 56).

**Auth:** JWT access (15 min) + refresh (30 days, rotating); device binding.

---

## 16. Open Questions & Conflicts

### 16.1 Source open questions (apply "Proposed default" until resolved)

| # | Issue | Source | Proposed default |
|---|---|---|---|
| 1 | Screen 01 referenced "Screen 22" for Host Dashboard; actual is 24 | 01 | Use 24 |
| 2 | Chat free quota: banner says 3, logic says 10 | 28 | 10 free, configurable |
| 3 | Voice verification SLA "6–24 hr" vs "up to 24 h" | 04 vs 07 | Up to 24 h |
| 4 | Currency of bundles unstated; Bundle 1 pricing inconsistent | 30 | Confirm INR and revise |
| 5 | Micro-bundle priced in USD ($0.49) while store unspecified/INR | 22 | Localize pricing |
| 6 | Commission 30% vs $70 per 10,000 💎: gross or net? | 32 | Define explicitly |
| 7 | Male tenure "60–90 days": fixed or range? | 37 | Configurable, default 60 |
| 8 | Role-change rate limit: 30 days hoster → user; user → hoster immediate | 37 | 30-day cooldown only on reversion |
| 9 | Can a hoster also call as a user? | Roles | Decision needed |
| 10 | Do approved male hosts also need video/voice verification? | 37 | Yes (recommended) |
| 11 | Can host go Online with Chat-only? | 24 | Decision needed |
| 12 | Voice→video upgrade billing: immediate vs next boundary | 18 | Next boundary |
| 13 | Guest users pending verification: can they place calls? | 10 | Yes, as normal users |
| 14 | Leaderboard/analytics timezone | 11B | IST |
| 15 | Ranking boost by revenue vs fairness/quality guardrails | 14 | Apply guardrails in §7.2 |
| 16 | Duplicated "Add Friend/Favorites" note on Screen 23 | 23 | Single required section |
| 17 | Friend vs Favorite semantic difference (is friend mutual?) | §7.2 | Both one-way follows, same push behavior |
| 18 | Chat media pricing | 29 | Free in v1 |
| 19 | Chat requests: paid messages credited before acceptance? refunded on decline? | 27 | Credit only after Accept; refund on Decline |
| 20 | Does a voice note count as one message for quota/pricing? | 28 | Yes, one message |
| 21 | Are hosts eligible for referral rewards (earnings or bonus 💎)? | 47 | Users only in v1 |
| 22 | Do host levels change commission % or only ranking/price bands? | 53 | Ranking and bands only in v1 |
| 23 | Non-Indian hosts: Tax ID/KYC alternative to PAN; payout re-verification after phone change | 51, 62 | Define per-country KYC matrix |
| 24 | Strike ladder numbers and expiry (default 3 strikes, 90 days) | 57 | Confirm with Trust & Safety |
| 25 | Wallet handling on permanent ban (hold, refund, forfeit) | 56 | Legal decision needed |
| 26 | Re-verification required when re-converting to host after cooldown? | 55 | Not required if reverted < 90 days |
| 27 | Can hosts start a chat with followers; can hosts reply publicly to reviews? | 52, 54 | No in v1 (reply-only) |
| 28 | Support SLAs per category, business hours, languages | 65–67 | Payments/Verification 24 h; Safety P0 |
| 29 | Biometric app lock in v1? | 61 | Post-launch |
| 30 | First-recharge offer and referral reward values/eligibility windows | 30, 47 | Business to define |

### 16.2 Cross-document conflicts (added during compression; no product decision changed)

| # | Conflict | Where | Status |
|---|---|---|---|
| D1 | `design.md` defines Pod card, LIVE indicator and Pod anatomy. PRD has no Pods, and live-streaming rooms/group calls are a v1 non-goal. Original design doc also listed "Remove participant" as a safety action | design §6 (Pod card, Live indicator); PRD §12 | Decision needed |
| D2 | `design.md` defines Mood chips; original design doc called Mood a core primitive ("mood-first"), with example moods Chill, Excited, Bored, Talkative, Lonely, Happy. PRD has no mood, interests, or mood-based discovery | design §6 (Mood chip) | Decision needed |
| D3 | Original design doc's nav example was Home, Discover, Pods, Buddies, Profile, plus story surfaces and profile fields Name, Age, Location (optional), Mood, Languages, Interests. PRD has no Buddies/Besties, Audio Stories, or interests. Nearest PRD concept: Friends/Favorites (43). PRD tabs are in §7.1 | archive/design.full.md §21, §32 | Decision needed |
| D4 | Core loop FEEL → DISCOVER → TALK → CONNECT → RETURN has no mapping to PRD flows | §2 | Decision needed |
| D5 | PRD §7.1 requires Light/Dark; `design.md` defines a light palette only | §7.1; design §2 | Decision needed |
| D6 | Original design doc said do not prioritize followers, likes, follower counts, vanity metrics. PRD has follower count (16), Followers (54), Top supporter, Leaderboard (11B), Levels (53) | archive/design.full.md §32; PRD §7.4, §7.7 | Decision needed |
| D7 | Enum gaps: `User.status` lacks `SUSPENDED`, `UNDERAGE_BLOCKED`; `LedgerEntry.type` lacks `REFERRAL` | §14 | Add to schema |
| D8 | PRD Screen 02 shows a distinct error for blocked/banned numbers; the production OTP design requires responses that do not reveal account state (enumeration protection) | PRD §7.3 Screen 02; `architecture.md` §9.1.1 | Decision needed (`tasks.md` T-11) |

### 16.3 Design-system gaps and open issues (moved from design.md)

Components the PRD needs that `design.md` does not define yet: host card, status badge (Online/Busy/Offline), diamond balance pill and diamond glyph, rating stars, level badge, persistent top banner, toast/snackbar, segmented tabs, switch, slider, stepper, timeline, progress ring, waveform, camera viewfinder, call controls and in-call overlays, incoming-call overlay, charts/heatmap, list row, date picker, dropdown, upload/attachment picker, accordion (FAQ), countdown, Lottie gift animation.

Design elements with no PRD counterpart: Pod card, Mood chip, Live indicator, Bottom-nav example tabs (see D1–D3).

Open issues (facts; decision needed from designer/client; nothing changed):
- **Contrast (computed):** #FFFFFF on #5B7CFA 3.68:1; on #E94B4B 3.77:1; #5B7CFA text on cream 3.36:1, on white 3.68:1; #66758A on cream 4.28:1; #8794A5 on white 3.08:1; placeholder #9AA6B5 on white 2.47:1. 16px/700 button text is not WCAG "large text"; §13 targets WCAG AA. Full validation requires manual testing with assistive tech.
- **Fonts:** Plus Jakarta Sans covers Latin, Latin Extended, Cyrillic Extended and Vietnamese; it has no Devanagari. Hindi UI needs a paired Indic font; fixed line heights in design.md §3 may clip Indic scripts.
- **Theme:** only a light palette is defined (see D5).
- **Radii:** 14 (OTP) and 18 (chat bubble) are outside the radius scale (documented in design.md §5).
- **Status colors:** Online green, Busy red, Accept green, Decline/End red, yellow low-balance banner and red Confirm Switch are not mapped to tokens; coral vs error red must stay distinguishable.
- **CTA count:** Screen 16 has three bottom-bar CTAs (Message, Voice, Video) vs design rule "one primary CTA per screen".
