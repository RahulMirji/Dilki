# ADR-0006: Server pricing and unified wallet funds

| Field | Value |
|---|---|
| Status | Accepted owner decision, 24 December 2026. |
| Supersedes | The fund-age tariff and balance-partition decisions in [ADR-0005](0005-mvp-diamond-billing.md). |
| Scope | New call and chat pricing, existing funds, final settlement, and publication ordering. |

## Decision

The server selects the active immutable database pricing version when admitting a new paid call. Every spending wallet uses that version, regardless of when its diamonds were purchased. The current published customer rates are 10 diamonds per voice minute and 60 per video minute. These are published database values, not client constants.

An active call retains its starting version, including both voice and video rates if it upgrades. Publishing new prices does not reprice an active call. A funded chat block also retains its version; the next block uses the then-current publication. The current chat policy remains ten free outgoing customer messages per IST day, followed by one diamond per four delivered messages in a conversation. Host replies remain free.

Admin publication takes an exclusive transaction advisory lock. New financial pricing snapshots take the matching shared lock until admission commits. This orders publication against concurrent admissions. Publication inserts a new version and an audit event with the admin, reason, and previous version; prior versions remain available for existing calls, blocks, purchases, and reports. The admin interface accepts displayed diamond/rupee amounts and converts them to exact accounting units on the server action.

Clients request the peer, call mode or message, and idempotency key. The optional `pricing_version` input remains accepted for older installed apps, but cannot select a tariff or prevent the server from choosing current pricing. Responses identify the version and price actually selected by the server. Quotes and discovery displays read current database prices; display caches never authorize a debit.

## Balance and history preservation

Spending uses one aggregate balance minus aggregate reservations, under the existing account lock. The additive migration records former funding metadata in commercial audit events, then clears the obsolete legacy partition fields. It does not change aggregate balances, aggregate holds, orders, journals, lines, call charges, chat charges, or host earnings.

Exact historical fractions remain in the balance. They can combine with later credits; migration never rounds or discards them. New whole-diamond service debits still follow the published whole-diamond policy. A late old payment credits its original purchased quantity once, with its original purchase snapshot. That credit becomes part of the unified spendable balance and does not restore old tariffs for future services.

The compatibility response `legacy_balance_subunits` is zero after migration. `new_balance_subunits` contains the unified balance. Neither field changes the recorded total or the historical denomination of an order.

## Media and timing

Only server-observed RTC media establishes a billable interval. Client readiness acknowledgements remain diagnostic. Waiting, ringing, and unknown reconnect/crash gaps do not become billable from a client timer or elapsed wall clock.

The server reserves a rolling funded window, posts customer debits and independent host earnings atomically, and ends unfunded calls. Unique operation keys keep repeated reads, acknowledgements, worker runs, and end requests from charging twice. Cumulative whole-diamond rounding retains time already paid for; completed verified seconds determine usage.

At server hangup, settlement closes an open, recently verified media interval even if the app has already left RTC. The existing three-second observation bound also caps this final interval. A closed interval or a gap longer than three seconds receives no reconstructed tail. Thus wall-clock duration can exceed billable duration after a provider outage; the server does not invent missing media evidence. Automated acceptance covers 60 billable seconds charging exactly 10 voice diamonds or 60 video diamonds, final-second settlement, repeated end requests, funding cutoff, and reconnect gaps.

## Lock ordering

Call and chat interaction transactions lock users in UUID order. Wallet notification delivery now prelocks every distinct recipient in the same order before inserting any `chat_events` rows or taking the event-order advisory lock. This prevents the observed cycle between call user locks and notification foreign-key locks. A regression reproduces the reversed outbox order with a real PostgreSQL blocker and verifies exactly-once delivery after the fix.

## Rollout boundary

Back up the database on and off the server. Hold new paid-call admission, verify zero active calls, temporarily hold API traffic, stop API/worker, and apply `202612240001_unified_spending_funds`. Start the candidate API and compare balances, holds, financial history, and user/session identities before reopening traffic. Preserve the separate reviewer stack and runtime provider settings.

Rollback must preserve current financial history. Before traffic reopens, a failed cutover may restore only the saved funding metadata and previous application settings if the financial fingerprints still match. After new financial activity, use a compatible forward fix; never overwrite the live database with a pre-cutover dump. A metadata rollback requires reapplying the idempotent unification SQL before a later candidate start, even if Prisma already recorded the migration.

KVM remains a TEST environment. This change neither enables real withdrawals nor certifies two-way media on physical devices.
