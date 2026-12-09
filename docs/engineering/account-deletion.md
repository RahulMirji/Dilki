# Account deletion and restoration

Implemented on 8 December 2026 for both USER and HOST accounts. The existing Flutter settings and restore screens now have matching backend endpoints. No APK was built for this change.

## API and lifecycle

- `GET /v1/account/deletion` returns the deadline, whole-diamond balance, host approval, restore eligibility and retained earnings. `deletion_scheduled` distinguishes an actual request from the legacy prospective deadline returned for active accounts. `erasure_pending` distinguishes a due request awaiting cleanup from a remaining grace day; requesting details does not schedule deletion.
- `POST /v1/auth/step-up/send` and `POST /v1/auth/step-up/verify` accept `ACCOUNT_DELETION`. Challenges use the registered phone and the existing SMS provider, shared send budgets and attempt limits. Login and deletion OTPs use separate challenge namespaces. Challenges and five-minute, single-use tokens are bound to the account, session, device and purpose. Resending invalidates earlier challenges and tokens for that session.
- `POST /v1/account/delete` requires `X-Step-Up-Token`. It checks active calls within the account transaction, schedules a 14-day grace period, hides the account through its `DELETING` status, takes hosts offline and revokes all access/refresh sessions and push destinations. Balances and profile data remain available for restoration during the grace period.
- A fresh login during the grace period returns `DELETING`. `POST /v1/account/restore` returns the restored session, preserves wallets and profile data, and leaves hosts offline. At most three restores are allowed in a rolling twelve months. Retrying a completed restore does not count again. Banned and permanently erased accounts cannot restore. A due request deferred by a media lease or active call remains restorable, subject to the same three-restore limit, until erasure commits. Restore and finalization serialize on the account lock.

## Host earnings and withdrawals

The current host wallet explicitly disables withdrawals and has no withdrawal workflow or withdrawal table. Positive host earnings do not block profile deletion. The retained earnings ledger remains a payable financial claim under the original account UUID and is sealed when erasure completes. Flutter explains this and displays the retained account reference. This preserves funds without requiring an unavailable payout operation or asking the host to forfeit earnings. The API exposes `unpaid_host_earnings` separately from `pending_withdrawals`, so the UI does not invent a pending withdrawal. Existing pending-withdrawal handling remains compatible with a future payout implementation.

Earnings posted after deletion is scheduled remain part of that retained claim and do not wedge erasure. Frozen wallets reject new postings while identical, previously posted operations remain idempotent. Captured recharges received after closure enter `REVIEW` with `ACCOUNT_CLOSED` and retain payment evidence; they do not create unusable diamonds. Provider refund execution remains deferred.

## Permanent erasure

The worker sweeps once per minute and on startup. The database finalizer only processes still-pending requests after their deadline. Login invokes the same finalizer so an expired phone can register a new account without waiting for a worker tick. Active calls and media upload/processing leases defer finalization until safe. Migration `202612080002_review_lifecycle_safety` records `blocked_reason`, `blocked_at` and `last_attempt_at`; the worker emits `ACCOUNT_ERASURE_DEFERRED` with the persisted reason instead of silently discarding a false result.

The finalizer removes the phone, profile PII, avatar references, device push destinations, notification preferences and authored chat text. It clears chat replay snapshots containing personal data, releases incomplete paid-chat holds without charging or crediting them, seals the old wallets and retains financial/legal/safety evidence under the old account UUID. The old phone hash is randomized. Restored requests are never finalized.

Private media is marked deleted before physical removal. Durable unpurged rows retry object-store failures across worker restarts. Cleanup uses the existing local/R2 storage provider and never removes shared presets. Avatar publication now holds the media row lock through the object write, matching verification-video publication and preventing a late writer from recreating erased media.

The [non-payout completion](non-payout-api-completion.md) adds request-specific day-7/day-13 transactional SMS reminders. Restore/erasure cancels pending work, restart catch-up selects only the latest due reminder, and delivery stops at the deletion deadline. Real delivery requires an approved non-OTP gateway/template; local capture evidence does not prove handset delivery. Push destinations remain revoked.

## PR #52 review decisions

The lifecycle corrections remove the positive-earnings deadlock without forfeiting host money, preserve recovery while erasure is deferred, and route late captured payments into manual review. Pending erasure now records its reason and latest attempt. The new migration replaces the finalizer without editing the already-applied migration or rewriting ledger history. Deploy the additive migration before the corrected API and worker. Rolling back application code may retain the new columns and finalizer; no destructive schema rollback is required.

The deletion form warns when the three-restore allowance is exhausted and changes the required acknowledgement to explicitly state that restoration will not be available. `deletion_scheduled` clarifies the legacy prospective deadline without breaking installed clients. Retained earnings and the financial reference are shown before confirmation; manual settlement still requires ownership checks and the payout workflow remains deferred.

Paid-chat metadata aggregates every unsettled block. A four-sent/three-delivered block remains visible when message five reserves the next block. That second reservation is required by the approved four-message pricing; the first diamond cannot fund a fifth message while it secures the first four.

Two review suggestions would change the accepted commercial policy and are deliberately not introduced: automatic expiry of incomplete blocks, and pro-rata/full charging for fewer than four deliveries. [ADR-0005](../adr/0005-mvp-diamond-billing.md) requires cross-day carry and settlement only after four deliveries. Holds therefore remain reserved until the block completes or account erasure releases it. A future expiry or cancellation policy needs an explicit commercial decision; it must define late-delivery treatment and host compensation rather than silently changing customer deductions.

The media publication row lock is retained as an integrity tradeoff. Moving the object write outside it without a durable publication/reconciliation protocol would reintroduce writes after erasure. Each media job processes serially, the transaction has a 30-second timeout, and the worker has a separate pool from the API process. This does not prove upload-load performance; a durable publication protocol and load measurements remain a later optimization.

For an eligible host outside the test-wallet capability, leaderboard reads now return `available: false` with no test scores. Flutter shows a deliberate unavailable state and hides standings/privacy actions. Role, activation and legal-consent checks still apply. This does not enable production billing or production rankings.

Verification for these corrections: 271 account, wallet, leaderboard, auth, chat, call and profile backend tests passed in disposable databases. All 145 focused Flutter deletion, restore, leaderboard and conversation tests passed. The complete mobile gate then passed in an isolated checkout: lockfile-enforced dependency resolution, localization drift checks, analysis, content checks and 1,860 tests; 436 image-parity cases skipped because reference PNGs are absent. `make check` also passed. All twelve existing unfinished files were excluded and their byte hashes remained unchanged. No APK was built and the correction migration was not applied to the live local account database during this review task.

## Verification and local deployment

Migration `202612080001_account_deletion` adds lifecycle history and step-up records, allows a null phone only for permanently deleted accounts, and grants a narrowly scoped finalization function. It does not delete existing accounts or financial data. Rollback may retain the additive schema; rolling back the worker pauses erasure and requires processing the backlog when it resumes.

Validation passed:

- 119 account/auth/wallet/chat regression checks in disposable databases and isolated OTP namespaces.
- 80 account/profile/media checks after the final erasure and publication-lock changes.
- 27 focused Flutter deletion, restore and step-up tests; focused Flutter analysis reported no issues.
- Tests cover both roles, cross-account/session/purpose rejection, wrong/expired/locked OTPs, resends, token expiry, concurrent requests, unpaid earnings, active calls, restore limits, media-removal retries, phone re-registration, financial-history preservation and incomplete chat-hold release.

Before applying the local migration, a private PostgreSQL 18 backup and state fingerprints were saved under `.local/voice/backups/account-deletion-20261208/`. No calls were active. After applying it and restarting API/worker, account, session, wallet-account, journal and ledger-line fingerprints were unchanged. All six live accounts remained active and no live deletion request was created. Loopback and LAN readiness both returned healthy PostgreSQL and Valkey checks.

Current local service PID/log files use `.local/voice/api-account-deletion.*` and `.local/voice/worker-account-deletion.*`. The existing APK, installed app data, account sessions, relay and download listener were preserved. Physical-device deletion was not performed; destructive lifecycle tests used disposable accounts only.
