# Realtime audit fixes — 13 December 2026

The owner authorized fixes after the read-only calling, chat, push and storage audit. The completed changes are included in draft [PR #55](https://github.com/RahulMirji/Dilki/pull/55) into `dev`, together with the mobile motion pass and existing admin operations work. The [branch guide](branch-context.md#local-changes-prepared-for-dev--16-december-2026) records the 16 December integration scope and preserved local files.

## Changes

| Audited failure | Corrected behavior | Regression evidence |
|---|---|---|
| A cancelled paid attempt could be rediscovered; acceptance could reject a simultaneous cancellation. | Paid cancellation records the local dismissal. A caller's cancellation that reaches an active call becomes a normal hang-up. | Paid cancellation and backend cancel-after-accept tests. |
| Delayed calls, matching or media work could use a replacement account's token. | REST and pricing operations retain the initiating account; media ownership follows account changes. Existing network guards reject a substituted account. | Account-switch network and lifecycle tests. |
| Media heartbeats and chat receipts consumed the ordinary request allowance. | Separate authenticated media-state and receipt budgets retain bounded traffic without starving ordinary actions. | Dedicated rate-limit lane tests, including each ceiling. |
| Equal nonces from different senders could collapse messages or remove an unsent local attempt. | Canonical server IDs take precedence; nonce reconciliation requires the same sender direction. | Opposite-sender nonce and durable outbox tests. |
| A late history response could repopulate a cleared conversation. | Initial loads, refreshes and older pages use history revisions. Clear and account changes invalidate older responses. | Delayed refresh/page and account-switch-during-clear tests. |
| Delayed push delivery restarted the invitation's original lifetime. | Registration calibrates native server time. Remaining invitation time consumes transport delay and uses elapsed realtime, with boot and anchor-age checks. | Kotlin transit-delay, expired-invitation and clock-skew tests. |
| Remote avatar publication followed by rollback could lose the erasure key. | A lease-fenced publication intent commits before object-store I/O. Erasure can find the published object after a worker crash. | Publish-then-fail regression verifies both raw and public object cleanup. |
| Hosts could not reach pending requests beyond the first 100. | Stable keyset pages expose an additive `next_cursor`; pool filtering happens before the page limit. Mobile appends pages and fences stale answers. | 102-peer backend fixture; mobile deduplication and accept/page-race tests. |
| Half-open sockets retained connection slots and polling. | Protocol ping/pong reclaims silent sockets while retaining responsive peers. | Dead socket reclamation and responsive-peer tests. |
| Fresh call attempts could repeatedly ring the same host. | Existing account locks serialize a three-attempt pair limit and ten-attempt caller limit per minute. Idempotent recovery remains exempt. | Pair limit, cooldown and idempotent retry tests. |

## Diamond exhaustion and reminders

Paid voice and video calls use the backend's authoritative funded duration. A zero displayed wallet balance can still include already purchased seconds; those seconds remain usable. Exhaustion means no funded seconds remain, rather than a premature cutoff when a whole diamond has been debited.

The media client now arms an independent one-shot timer for the earlier funded/control deadline. It subtracts monotonic request duration, sends the first media acknowledgment immediately and cancels the timer during teardown. A hanging acknowledgment cannot keep an old lease alive. The funded deadline also applies when local media readiness lags the server.

The existing backend billing worker remains authoritative. Exhaustion ends the call with `BALANCE_EXHAUSTED`, removes participant reservations, settles charges once and schedules provider-room closure. Server cleanup runs on the existing one-second worker interval; database/provider delays and OS scheduling prevent a promise of zero-millisecond teardown. Local media expiry does not wait for the next UI poll.

The paying caller receives reminders at five, three and one minute remaining. Copy displays minutes plus seconds, then seconds below one minute. **Add diamonds now** opens the existing in-call store. **Continue call** dismisses the reminder. Reminders do not block call-end navigation and do not appear over a report, another modal, reconnecting media, background UI or PiP. Short calls begin at the most relevant threshold. Each threshold appears at most once per call, including after a recharge or route change. Hosts and non-billable calls receive no recharge reminder.

All five supported locales include the new strings. Widget checks exercise three thresholds, the store action, live seconds, call-end dismissal and a 320-pixel screen at increased text scale in each locale.

## Compatibility and rollout

The migration `202612130001_realtime_audit_indexes` only adds indexes for caller attempts and pending-request pages. It has been exercised in disposable test databases, not applied to the existing application database. Deploy it through the normal migration workflow with the backend changes. `server_time` and `next_cursor` are additive contract fields; the generated Dart contract remains deterministic.

The twelve preserved unfinished paths are byte-for-byte unchanged. Full mobile validation uses an exported candidate that excludes those existing unfinished edits. Backend tests use disposable databases/media and test-process-only payment settings; the original `.env`, local mobile defines, account data and login sessions are unchanged. No local services were restarted and no remote environment was deployed. Live-payment and production-signing boundaries remain intact.

Four targeted regressions fail on the original HEAD and pass on the fixed candidate: paid cancellation, opposite-sender nonce collision, clear versus refresh, and clear versus older-page loading. Backend validation passes 487 tests; native Android validation passes 25 tests; the final focused mobile run passes 110 tests. The full isolated mobile gate passes 2,047 tests, with 436 visual checks skipped because reference PNGs are absent. Localization, static analysis and the content gate pass. Detailed full-suite and artifact results are recorded in the [size budget](mobile-size-budget.md) and [calling runbook](foreground-voice-calls.md).

Physical two-device audio/video, background push/PiP, real recharge-provider confirmation and iOS acceptance remain unverified. No Android device was connected during this task, and the configured LAN API had no local listener when checked. Automated room/media doubles prove the stated state transitions, cleanup and timer behavior; they do not prove two-way physical audio.

## Pre-merge worker contention fix — 16 December 2026

The owner requested local validation and integration into `dev` after the GitHub Actions allocation was exhausted. A fresh backend run exposed a receipt/reminder dispatch race: a worker could commit a delivery lease, lose the account lock briefly to another worker, and then skip its own dispatch. The delivery remained `PROCESSING` until lease expiry despite no provider request being sent.

Receipt dispatch and the claimed reminder phase now wait for the account row lock within their existing bounded transactions. Initial claims still skip locked accounts. After acquiring the lock, dispatch rechecks the current account/deletion state and its own lease before provider I/O. Existing provider keys, ambiguity handling, attempt limits and restoration/revocation protection are retained.

Two deterministic integration tests hold an account lock after the real claim transaction commits. Both fail on the previous implementation and pass with the fix. They verify one accepted attempt after transient contention, and no provider send when a ban or account restoration wins the lock. No real email or SMS is sent.
