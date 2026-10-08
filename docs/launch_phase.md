# Frndu: Launch Phases (Q1 / Q2 / Q3)

| Field | Value |
|---|---|
| Status | **Locked** by project owner on 2026-10-07. Client sign-off not yet recorded |
| Written | 2026-10-07 |
| Hard target | Public launch **before 2027-01-01** |
| Source of truth for features | `PRD.md` (full scope). This file only sequences it |
| Visual rules | `design.md` |
| Architecture | `architecture.md` (draft v0.2). Environments: `env_setup.md` |

**How to read this**
- **Quarter** counts from project start, not the calendar year. Q1 = Oct 7 – Dec 31, 2026 (build + launch). Q2 = Jan – Mar 2027. Q3 = Apr – Jun 2027.
- Q1 = Tier A (launch blockers). Q2 = Tier B. Q3 = Tier C.
- Every PRD screen (all 76 IDs) is assigned to exactly one quarter in §4.
- `PRD.md` §4, §5 (Phase column and phase notes), §7 tags and §12 now carry this phase assignment. Full specs for all phases remain in `PRD.md`.
- Changes vs the earlier tier list: **03A** and **65** moved into Q1 (small, finish the deletion flow and give store-required support). **36** moved into Q2 (female users who start as users need a path to become hosts).
- Team size is unknown. The plan assumes roughly 2–3 Flutter, 2 backend, 1 designer, 1 QA, plus verification reviewers and support. With less, apply the cut rules in §2.9.

---

## 1. Summary

| | Q1 (Tier A) | Q2 (Tier B) | Q3 (Tier C) |
|---|---|---|---|
| Window | Oct 7 – Dec 31, 2026 | Jan 1 – Mar 31, 2027 | Apr 1 – Jun 30, 2027 |
| Goal | Ship a safe, billable core loop: onboard → verify host → find host → call → pay → payout | Retention and monetization depth | Growth, trust depth, host tooling, automation |
| Screens | 51 | 9 | 16 |
| Exit | Launch gates in §2.8 pass; both stores approved | Exit criteria in §3.5 | Exit criteria in §4.5 |
| Biggest risk | Date, store review, host supply | Support load from manual workarounds | Scope creep, rising RTC and moderation cost |

Core loop kept in Q1 (PRD §2): Discover (feed / Quick Match) → Call → Rate → Add Friend / Favorite → Return.

---

## 2. Q1: Launch (Tier A), Oct 7 – Dec 31, 2026

### 2.1 Goal and success criteria
- A new user can sign up, recharge 💎, find a host, talk with correct per-minute billing, rate, and report/block.
- A new host can verify (video), go Online, receive calls, earn, and request a payout.
- Safety minimums live: 18+ gate, in-call moderation, report/block, strikes, admin ban, contact masking, account deletion.
- Metrics instrumented (PRD §11, Q1 events only); targets baselined during the first weeks.

### 2.2 Screens in Q1 (51)

| Group | Screens | Notes for Q1 |
|---|---|---|
| Onboarding | 01, 02, 03, 03A, 04, 05, 06, 12 | Full. 06 includes Under-18 blocked state and referral code field (code validation can no-op until Q3) |
| Host verification | 07, 08, 09A, 10, 11, 11A | **Video track only**: 07 shows one method. 11A tutorial may be static content |
| Discovery | 13, 13.1, 14, 15, 16, 17 | Banner carousel uses direct deep links only (no detail screen). No Favorites row yet |
| Calls | 18, 19, 20, 22, 23 | 19/20 without gift button and without Request Video. 23 keeps Add Friend / Add to Favorites |
| Host | 24, 25, 26 | 24 without Schedule link; quick links only to Q1 screens |
| Chat | 27, 28 | 27 keeps Chats, Requests, System Notices. 28 text only; attachment menu hidden |
| Wallet | 30, 31, 32, 33, 34, 35, 48, 51 | 30 without first-recharge ribbon and promo field. 31 All Transactions tab only (Purchases tab optional). 35 Withdrawals tab only |
| Safety | 38, 39, 41, 42, 56, 57, 59 | 56 shows status and a contact link instead of the appeal form. 59 static content |
| Settings / system | 40, 60, 63, 64, 65, 68 | 40 menu shows only Q1 destinations. 60 basic categories. 65 static FAQ + contact. 68 includes blocking variant |

### 2.3 Platform and backend scope
Modules, mapped to PRD sections:

| Module | Scope in Q1 | PRD ref |
|---|---|---|
| Auth | Phone verification through an `OtpProvider` (Firebase Phone Auth for dev and staging; production provider decided by Nov 15), JWT + rotating refresh, device binding, account status routing | 02, 03, §15 |
| Users / profile | Profile, immutable gender, languages, DOB age gate, UNDERAGE_BLOCKED, deletion with 14-day grace + restore | 04–06, 03A, 42, 8.1 |
| Host verification | Video upload, review queue hooks, SLA timers, result notifications, host languages, terms acceptance | 07–11A |
| Presence | WebSocket heartbeat (15 s / 45 s), channel flags, auto-offline after 3 unhandled calls | §7.2 |
| Ranking + feed | Cursor feed, filters, ranking score with remote-config weights, new-host exploration quota | 13, 14, §7.2 |
| Matching | Quick Match with atomic host lock, 30 s invite, 60 s rematch cooldown | 13.1, 15 |
| Calls | Signaling, RTC token minting, ringing, accept/decline, reconnect window, end reasons | 17–20 |
| Billing + ledger | Server-authoritative per-minute ticks, idempotency key, low-balance and grace, minute-1 refund, append-only double-entry ledger | §7.2, 22 |
| Wallet / IAP | Bundles, receipt validation, idempotent credit, pending states, payment result, refund/chargeback reversal | 30, 31, 48 |
| Host earnings | Commission, host wallet, payout requests, manual admin approval, KYC data capture | 32–35, 51 |
| Chat | Threads, requests, free quota (UTC reset), paid messages, contact masking, delivery states, mute | 27, 28 |
| Safety | In-call frame sampling + warning/termination, reports, auto-block, strikes, suspension, Safety Center content | 38, 39, 41, 56, 57, 59 |
| Notifications | FCM/APNs: incoming call (high priority / CallKit / full-screen intent), verification, withdrawal, chat, moderation, deletion reminders | §10.3 |
| Config / system | `GET /config`, maintenance, force update, feature flags, remote-config weights | 64, A9 |
| Legal | Versioned documents, blocking acceptance, acceptance log | 68 |
| Analytics | Q1 events only | §11 |

Data to capture from day one even if the UI ships later: favorites and friends (feeds Q2 presence push), ratings with tags, strike history, call/billing ticks, notification preferences.

### 2.4 Admin scope in Q1

| Module | Q1 scope |
|---|---|
| Access | Roles, SSO/2FA, session timeout, audit trail |
| A1 Dashboard | Basic live KPIs, queue depth, SLA breaches |
| A2 Verification queue | Video player, liveness metadata, approve/reject with reason codes, SLA timers, assignment |
| A4 User / host management | Search, ledger and call history, suspend/ban/unban, force logout, wallet adjustments (maker-checker), gender override (dual approval), underage unblock, phone-change assistance |
| A5 Moderation | Report queue, evidence and flagged frames, warn/strike/suspend/ban, Underage Suspect P0 |
| A7 Payouts / KYC | Manual KYC document review, withdrawal approve/reject, payout export or manual transfer, failed-payout refund |
| A9 Configuration | Price bands, bundles, ranking weights, chat quota/pricing, min withdrawal, feature flags, maintenance, `min_supported_version` |
| A13 Audit log | Immutable log |

Not in Q1: A3, A6, A8 (queue), A10, A11, A12. See §2.5 for interim handling.

### 2.5 Deferred features and interim handling

| Deferred | Interim handling during Q1 |
|---|---|
| Billing disputes (49) | Users email support; Finance issues `REFUND` via A4 with approval |
| Support tickets (66, 67) | Shared inbox or external helpdesk; link from 65 |
| Appeals (56 form, A6) | Email/form link from 56 and 57; Moderator handles in A5 |
| Automated payouts and KYC provider | Manual KYC review and manual bank transfer, approved in A7. Needs Finance sign-off |
| Promo codes, first-recharge offer, referrals | None. Campaigns run later |
| Gifts (21) | Not shown. Gift ledger type stays in schema |
| Voice → video upgrade (18.1, 20.1) | Not shown. A video call must be started as video |
| Voice verification track (09) | Not offered |
| Presence push and Favorites list (43) | Favorites data stored; no push, no list |
| Notification center (44) | Push + System Notices tab in 27 |
| User call history (45) | Wallet ledger shows call deductions |
| Host reviews page (52) | Hosts see average on dashboard; users see reviews on 16 |
| Schedule / DND (24.1) | Manual Online/Offline only |
| Chat images and voice notes (29) | Text only |
| Change phone (62) | Support-assisted via A4 |
| Data export, active devices (61) | Support-assisted request; logout via account deletion/ban tools |
| Leaderboard, levels, followers (11B, 53, 54) | None. Ranking uses ratings and activity |
| Male host program (37), reversion (55) | Hosts are verified female hosters only |
| Analytics dashboards (A12) | Product analytics tool + SQL views |

Open item for Legal: confirm whether any deferred item is required at launch (data export, grievance flow, appeals).

### 2.6 Timeline

| Week (Mon) | Focus | Checkpoint |
|---|---|---|
| Oct 7–11 | Scope lock with client. Start all external signups (§2.7). Answer blocking questions (§2.10) | Scope approved |
| Oct 12 / 19 | Design core flows and fix design-system gaps (PRD §16.3). Scaffold backend and local Docker environment (`env_setup.md`), CI. Auth with Firebase test numbers | Core designs approved Oct 25 |
| Oct 26 / Nov 2 | Verification flow and A2, profile, feed + ranking, presence | |
| Nov 9 / 16 | Quick Match, calls, RTC, billing ledger, IAP recharge | **Nov 20: call + billing works end to end on real devices** |
| Nov 15 | OTP production provider decided (Firebase vs MSG91) from India per-SMS prices | Decision |
| Nov 23 | Start the GCP $300 trial and create `frndu-stg`. First beta builds (TestFlight, Play internal/closed). Start Play 14-day clock if a personal account is used | Beta live |
| Nov 30 | Chat, moderation, report/block, host wallet, settings, deletion. **Dec 1: Q1 feature freeze** | Freeze |
| Dec 7 | Create `frndu-prod` (store-review build needs a live backend). Beta fixes, load test, security pass, legal docs live, store listing + review notes | |
| Dec 14 | **Submit to Apple and Google** | Submitted |
| Dec 21 | Review responses, rejection buffer, staged rollout, host seeding | Code freeze Dec 18 except blockers |
| Dec 23–27 | No new apps/updates accepted by App Store Connect in past years' holiday windows. Check the 2026 notice | |
| Dec 28 | Go/no-go (§2.8). Public launch by Dec 31, else slip to first week of January | Go / No-go |

### 2.7 External dependencies (start now)

| Item | Lead time risk | Start by |
|---|---|---|
| Apple Developer (org) + Paid Applications agreement, banking, tax | D-U-N-S can take days to weeks | Oct 9 |
| Google Play developer account | Org accounts are exempt from closed testing. Personal accounts created after Nov 13, 2023 need 12 testers for 14 days | Oct 9 |
| IAP products on both stores | Must be approved with the build | Nov 2 |
| India SMS DLT (entity, sender ID, OTP templates). Needed only if MSG91 is chosen as primary or fallback | Days to weeks | Oct 9 (start; drop if Firebase is chosen) |
| Firebase `frndu-dev` (Spark, Auth Emulator, test numbers) now; `frndu-stg` and `frndu-prod` on Blaze with SMS region policy for `+91` and App Check enforcement | Blaze needs the GCP billing account | `frndu-dev` Oct 9; `frndu-stg` Nov 23 |
| GCP $300 / 90-day trial and billing account. Budget alerts at $50, $150, $250. Upgrade to paid by late January (credit likely runs out before the 90 days end, about Feb 21) | Signing up starts the 90-day clock. Check beforehand that the card allows international online payments | Card check by Nov 10; start trial Nov 23 |
| Prod GCP project `frndu-prod` created, so the store-review build has a live backend | After staging is stable | Dec 7 |
| Payment gateway (UPI/card) merchant onboarding | KYC / business verification | Oct 12 |
| RTC vendor account and moderation vendor | Frame-capture support must be tested early | Oct 12 |
| PAN / bank KYC and liveness vendor | Contract + integration | Oct 19 |
| Legal documents: ToS, Privacy (DPDP), Community Guidelines, Host Terms, Refund Policy, Grievance Officer | Drafting and review | Oct 12 |
| Content: tutorial video, FAQ, Safety Center copy, brand and store assets | Client dependency | Oct 19 |
| Verification reviewers + support staff for launch | Video SLA is 1–2 h, so coverage hours are needed | Nov 16 |
| Host seeding: onboard and verify a first batch of hosts during beta (number to agree with client) | Quick Match needs hosts online | Nov 23 |

### 2.8 Launch gates (go / no-go on Dec 28)

| Area | Gate |
|---|---|
| Function | Tier A flows pass on a mid-tier Android and a current iPhone: signup, host verification, feed, Quick Match, call (voice and video), recharge, rating, chat, report/block, deletion |
| Performance | API p95 < 300 ms, presence propagation < 2 s, call setup < 3 s p90 (PRD §13) |
| Money | No double-charge in tests (idempotent ticks), receipt validation idempotent, refund path works, daily reconciliation runs, manual payout runbook rehearsed |
| Safety | 18+ gate cannot be bypassed in tests, in-call moderation live, contact masking live, admin ban and force logout work, strike flow works, verification reviewers scheduled |
| Compliance | Legal documents published, Grievance Officer listed, account deletion works, DLT templates approved |
| Store | IAP approved, privacy/data forms filled, content rating, demo accounts (user and host) and review notes provided, moderation and report/block explained to reviewers |
| Ops | Monitoring and alerts, on-call owner, runbooks (stuck payments, RTC outage, billing anomaly), tested backup restore, budget alerts, maintenance flag, kill switch for moderation sampling |
| Supply | Agreed number of verified hosts online at peak hours |
| Quality | Crash-free sessions ≥ 99.5% in beta (PRD Definition of Done) |

### 2.9 Cut rules if behind
Never cut: auth, host verification, calls, billing/ledger, IAP, report/block, in-call moderation, deletion, legal, system states.

Cut in this order if a checkpoint is missed:
1. 14 Filters reduced to category tabs and a mode filter.
2. 25 Host call history reduced to the wallet ledger.
3. 26 Rates fixed by admin config; host editing later.
4. 11A Tutorial replaced by static guidelines page.
5. 60 Preferences reduced to a global mute.
6. 57 Strike interstitial replaced by a banner.
7. 63 About reduced to version and legal links.
8. If calls + billing miss the Nov 20 checkpoint, slip the date. Do not launch billing untested.

These cuts change PRD behavior and need client approval first.

### 2.10 Blocking decisions (by Oct 25)
From PRD §16 (use proposed defaults where noted):
- Pricing placeholders for bundles, rates, commission and fiat rate (#4, #5, #6). Real values can arrive later, but the structure must be agreed.
- Chat quota: 3 vs 10 free messages (#2).
- Hoster as caller (#9), Chat-only Online (#11), guest calls while pending (#13).
- Strike ladder numbers (#24), wallet on permanent ban (#25), support SLAs (#28).
- Product identity conflicts D1–D3 and Light/Dark D5.
- Payout approach for launch: manual vs automated.
- OTP production provider (Firebase vs MSG91). If Firebase is used in production, PRD Screens 02–03 limits (5 sends/hour/phone, 15-minute lockout, secondary SMS provider) are not fully enforceable and need a PRD decision.

### 2.11 Risks

| Risk | Mitigation |
|---|---|
| Store rejection (UGC, live calling, payments) | Early TestFlight and review notes, demo accounts, submit by Dec 14, buffer for two cycles |
| Date slips on external accounts | Start Oct 9; use org accounts where possible |
| Host supply too thin | Seed during beta; staged rollout |
| Moderation cost or accuracy | Cap sampling rate with a kill switch; human review for borderline |
| Manual payouts and support become heavy | Daily batch, templates, helpdesk; Q2 buffer for automation |
| Team too small | Apply §2.9 cuts early, not late |

---

## 3. Q2: Retention and monetization (Tier B), Jan 1 – Mar 31, 2027

### 3.1 Goal
Stabilize, then add the features that improve return visits and revenue.

### 3.2 Screens in Q2 (9)

| Screen | Name | Notes |
|---|---|---|
| 43 | Favorites & Friends | Plus Favorites row on 13; bell toggles per host |
| 44 | Notification Center | Includes preferences gear to 60 |
| 45 | User Call History | Adds "Call again" and Report a charge entry points |
| 36 | Become a Hoster (female) | Entry from Profile |
| 52 | Host Reviews & Ratings | Review reports go to moderation |
| 09 | Voice Verification | Adds voice option to 07; A2 audio player |
| 21 | Gift Sheet | Needs gift catalog and Lottie art from client |
| 18.1 | Upgrade Request Modal (host) | Voice → video |
| 20.1 | Upgrade Pending (user) | Enables Request Video on 20 |

### 3.3 Scope beyond screens
- Presence push engine with anti-fatigue rules (1 per host per user per 6 h, 5 per day, quiet hours).
- Gift catalog and gift ledger in A9; host gift earnings.
- Infrastructure stage 2 (see `architecture.md`): worker service, HA Postgres, Redis pub/sub verified under load.
- Replace per-image moderation API with a self-hosted classifier if cost review supports it.
- Q1 manual workflows reviewed for automation candidates.

### 3.4 Timeline

| Dates | Work |
|---|---|
| Jan 1–15 | Launch support: hotfixes, billing reconciliation, fraud watch, metrics baseline, host onboarding |
| Jan 16 – Feb 12 | 43 + presence push, 44, 45, 36 |
| Feb 13 – Mar 12 | 21 gifts, 18.1 / 20.1, 09 voice verification |
| Mar 13 – Mar 31 | 52 reviews, load test, infra stage 2, Q2 exit review |

### 3.5 Exit criteria
- Q1 metrics baselined (PRD §1, §11); targets set with the client.
- Presence push CTR and unsubscribe/mute rate measured.
- No unresolved billing-accuracy or double-charge defects.
- Support load from manual workflows within agreed limits.

---

## 4. Q3: Growth, trust depth, host tooling (Tier C), Apr 1 – Jun 30, 2027

### 4.1 Goal
Reduce manual work, deepen trust and safety, and add growth levers.

### 4.2 Screens in Q3 (16)

| Group | Screens |
|---|---|
| Money and disputes | 49 Report a Charge, 50 Earnings Analytics, plus: 30 first-recharge offer and promo field, 31 Purchases tab, 35 Documents tab |
| Trust | 56 appeal form, 58 My Reports, 66 Contact Support, 67 My Tickets |
| Growth | 46 Banner Detail, 47 Refer & Earn |
| Host tooling | 11B Leaderboard, 24.1 Schedule & DND, 53 Levels, 54 Followers |
| Chat media | 29 Media Viewer & Voice Player, with images and voice notes on 28 |
| Role and account | 37 Male Host Application, 55 Reversion, 61 Privacy & Security (devices, data export), 62 Change Phone |

(56, 30, 31 and 35 are Q1 screens whose remaining components land in Q3. They count once, in Q1, in the 76-screen assignment.)

### 4.3 Admin and automation
- A3 male host review, A6 appeals, A8 dispute queue and reconciliation, A10 CMS (banners, FAQs, legal versions, notifications), A11 support, A12 analytics.
- Automated KYC and payouts, TDS and statement generation (35 Documents).
- RTC cost review: vendor volume pricing or self-hosting only if bandwidth costs justify it.

### 4.4 Timeline

| Dates | Work |
|---|---|
| Apr | 49 disputes, 58, appeals, 66/67 tickets, 35 Documents, 50 analytics, A6, A8, KYC and payout automation |
| May | First-recharge and promo, 46, 47, 11B, 53, 54, 24.1 |
| Jun | Chat images and voice notes with 29, 37 + A3, 55, 61, 62, final hardening, Q3 exit review |

### 4.5 Exit criteria
- Disputes, appeals and tickets handled in-app with SLAs measured.
- Payout cycle fully tracked with KYC and documents.
- Referral/promo fraud controls tested.
- Cost per call-minute (RTC + moderation) reviewed against net revenue per call-minute.

---

## 5. Screen assignment (all 76 PRD screens)

| Quarter | Screens |
|---|---|
| Q1 | 01, 02, 03, 03A, 04, 05, 06, 07, 08, 09A, 10, 11, 11A, 12, 13, 13.1, 14, 15, 16, 17, 18, 19, 20, 22, 23, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 35, 38, 39, 40, 41, 42, 48, 51, 56, 57, 59, 60, 63, 64, 65, 68 |
| Q2 | 09, 18.1, 20.1, 21, 36, 43, 44, 45, 52 |
| Q3 | 11B, 24.1, 29, 37, 46, 47, 49, 50, 53, 54, 55, 58, 61, 62, 66, 67 |

## 6. Open items for the client
- Approve the Q1 / Q2 / Q3 cut (this file).
- Provide gift art, level names, tutorial video, FAQ, legal text, helplines, brand assets (PRD §16.3).
- Confirm payout approach, host seeding target, and support/reviewer coverage hours.
- Resolve product conflicts D1–D7 in PRD §16.2.
