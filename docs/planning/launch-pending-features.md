# First-release pending features (Q1)

**Historical backlog:** this snapshot predates the implemented calling, wallet, chat, KYC and admin work. For the owner's 21 December Android-only Q1 scope, real-money launch blockers and iOS Q2 follow-up, use the [Android production readiness plan](android-production-readiness.md).

| Field | Detail |
|---|---|
| Status | Proposed implementation backlog, 29 Nov 2026; completion requires real integration and verification. |
| Scope | “Q1” means the first-release **Launch** scope here, not calendar Q1 2027. No dates or effort estimates committed. |
| Related | [Built-so-far handoff](../engineering/handoffs/handoff.md), [launch scope](launch_phase.md), [product requirements](../product/PRD.md). Newer approved product changes take precedence over older designs. |

**Already built:** login/session handling, user onboarding/profile creation, host video onboarding/review/activation, basic discovery/presence, host availability/channel preferences, account editing and logout. Extend these; do not rebuild them. Existing screens alone do not complete the features below.

## Remaining feature checklist

| # | Feature | What still needs implementation | Critical completion check |
|---|---|---|---|
| 01 | Call lifecycle and real-time events | Authenticated signaling, create/ring/accept/decline/cancel/end, busy state, reconnect and authoritative end reasons. | Two callers cannot claim one host; duplicate/late events and app restarts cannot resurrect an ended call. |
| 02 | Real voice/video calling | Replace `NoCallMedia` with RTC SDK/token integration; real tracks, audio routing, permissions and reconnect behavior. | Two physical phones exchange media; interruptions, Bluetooth, backgrounding and network loss recover or end cleanly. |
| 03 | Diamond ledger and call billing | Append-only double-entry ledger, price snapshots, balance checks, per-minute charges, commission and low-balance termination. | Server owns time/money; concurrent spends, retried ticks and worker restarts never double-charge or double-credit. |
| 04 | Recharge and purchase history | Real bundles, platform billing SDKs, server receipt verification, pending/failed/success states, orders and transaction history. | Only verified purchases credit diamonds; replayed receipts credit once and pending purchases survive app termination. |
| 05 | Refunds and money reconciliation | Failed-connection refunds, purchase reversals/chargebacks, reconciliation jobs and operator correction tools. | Repeated webhooks/refunds are idempotent; balances reconcile with ledger and provider records. |
| 06 | Native incoming calls | FCM/APNs delivery, device-token lifecycle, iOS CallKit/Android call UI and accept/decline routing. | Foreground/background and supported terminated-app cases work on both platforms; stale/cancelled calls never keep ringing. |
| 07 | Finish discovery and pricing | Extend existing feed with availability/busy/block checks, agreed ranking, new-host exposure and complete supported filters/search. Supply real server prices. | Unavailable/blocked hosts cannot be called; feed/profile agree; unsupported filters stay hidden. No return of removed owner-profile rate controls. |
| 08 | Quick Match | Real quote/match/cancel APIs, atomic host reservation, invite timeout, cancellation cleanup and cooldown. | Parallel matches never reserve the same host; cancellation, expiry and disconnect release reservations. |
| 09 | Real history and dashboard metrics | Persist call outcomes/duration; expose host call history, measured Today stats, earnings and host-wallet totals. | Summaries match call records and ledger; unavailable values remain `—` until measured data exists. |
| 10 | Ratings and relationship data | Eligible completed-call ratings/tags/reviews; persist Favorite/Add Friend actions and profile aggregates. | Only call participants can rate; retries do not duplicate reviews; removal/blocking is respected. Dedicated favorites/reviews screens stay deferred. |
| 11 | Text chat | Threads, host requests/acceptance, durable messages, delivery/read states, mute, free quota and agreed paid-message rules. | Reconnect/retries do not duplicate messages or charges; contact masking and blocks apply before delivery. Images/voice notes stay deferred. |
| 12 | Reports, blocks and Safety Center | Real report/evidence uploads, block/unblock/list APIs, vetted safety content and moderation routing. | Blocks affect discovery, calls, matching and chat; evidence access is restricted and retained only as agreed. |
| 13 | In-call safety | Real frame/face checks, moderation sampling/processing, warnings, escalation and server-enforced termination. | Define behavior during detector/provider failure; test false positives, evidence privacy and delayed results. Existing avatar moderation is separate. |
| 14 | Strikes, suspension and host reliability | Persist strike/acknowledgment flows, suspension/ban enforcement, forced logout and missed-call availability rules. | Enforcement reaches active sessions/calls; disabling a host prevents new calls/matches across devices. |
| 15 | Host cash-out and financial KYC | Earnings balances, secure bank/UPI setup, payout quotes/holds/limits, KYC capture/review, withdrawal/history and manual payout administration. | Separate financial KYC from completed host video verification; prevent duplicate payouts; failed transfers restore funds exactly once. |
| 16 | Sensitive-action verification | Step-up authentication for withdrawals/deletion and agreed payout-method changes; audit and retry protections. | Tokens expire, are purpose/account bound and cannot be replayed for another action; secrets and document details stay out of logs. |
| 17 | Account deletion and restoration | Real delete/restore APIs, agreed grace period, access revocation, media/data cleanup and financial-history retention. | Deletion is idempotent; restoration obeys its deadline; cleanup preserves required money/audit evidence. |
| 18 | Finish profile/settings destinations | Persist notification preferences; supply real About/help/contact content and launch settings data. Keep the approved profile layout. | Save/reload/relogin preserves settings; failed saves are visible; placeholder financial figures are never presented as real. |
| 19 | Notifications and deep links | Chat, verification, payout, safety and deletion notifications; preferences, quiet hours, unread state and authenticated routing. | Permission denial/token rotation are handled; notifications open only authorized records and retries avoid duplicate delivery. |
| 20 | Extend admin operations | Add user/host lookup, suspend/ban/force logout, moderation queue, manual KYC/payout review, pricing/config and controlled ledger adjustments. | Separate permissions, audit every sensitive action and require additional approval for money adjustments. Existing login/video review remains in use. |
| 21 | Remaining workers and job reliability | Call timeouts/billing reconciliation, match expiry, notifications, reversals, deletion and payout jobs; durable event delivery where needed. | Crash/retry/duplicate-job tests pass; leases, retries, failure visibility and manual recovery exist. Reuse existing DB job patterns where suitable. |
| 22 | Production operations and analytics | Real product events/KPIs, call-quality telemetry, alerts, backup/restore, retention schedules, service supervision and outage runbooks. | Rehearse restore and stuck-payment/worker/RTC recovery; validate load and enforce money invariants without exposing sensitive data. |
| 23 | Platform and release completion | iOS build/device validation, production providers/storage/scanning, mobile app attestation, approved legal/support content and store submissions. | Full Android/iOS core loop passes with real services; privacy/payment/store requirements are checked against current rules before submission. |

## Decisions to settle before dependent work

- **Money:** bundles/currency, voice/video price rules, commission, connection/refund timing, chat quota/charging, payout conversion/fees/holds and chargeback responsibility. Keep values configurable; do not ship example prices.
- **Behavior:** host-as-caller policy, chat availability, rating eligibility, missed-call limits, reconnect windows and moderation/appeal policy. Preserve current role/profile decisions unless explicitly changed.
- **Operations:** RTC/payment/push providers, manual KYC/payout ownership, evidence/deletion retention, reviewer/support coverage and release owners. Existing adapters do not prove live-service readiness.

## Build order and finish line

Start with **01–03 + 06**: one real voice call between two devices, correct server state and refund-safe test billing. Add video, then purchases/reconciliation, matching/history/ratings, text chat and payout flows. Build safety and admin controls alongside these; they are release blockers, not post-launch polish.

**Launch is complete when:** a user signs up, buys diamonds, finds/matches a host, calls with correct charges, rates/chats/reports/blocks; the host receives calls, sees reconciled earnings and completes an approved payout. Deletion/restore, notifications, safety enforcement and operator recovery also pass on Android and iOS.

**Keep outside this backlog unless scope changes:** gifts, voice-to-video upgrades, voice verification, favorites/presence-push screens, notification center, separate user call-history/reviews screens, schedules/DND, chat attachments, referrals/promos, levels/leaderboards, male-host/reversion programs, automated KYC/payouts, advanced analytics and full support-ticket/dispute portals. Existing leaderboard UI does not make its backend a launch requirement.
