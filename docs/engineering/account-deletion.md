# Account deletion and restoration

Implemented on 8 December 2026 for both USER and HOST accounts. The existing Flutter settings and restore screens now have matching backend endpoints. No APK was built for this change.

## API and lifecycle

- `GET /v1/account/deletion` returns the deletion deadline, whole-diamond balance, host approval, restore eligibility and financial blockers. Active accounts receive a prospective deadline; requesting details does not schedule deletion.
- `POST /v1/auth/step-up/send` and `POST /v1/auth/step-up/verify` accept `ACCOUNT_DELETION`. Challenges use the registered phone and the existing SMS provider, shared send budgets and attempt limits. Login and deletion OTPs use separate challenge namespaces. Challenges and five-minute, single-use tokens are bound to the account, session, device and purpose. Resending invalidates earlier challenges and tokens for that session.
- `POST /v1/account/delete` requires `X-Step-Up-Token`. It checks financial blockers and active calls within the account transaction, schedules a 14-day grace period, hides the account through its `DELETING` status, takes hosts offline and revokes all access/refresh sessions and push destinations. Balances and profile data remain available for restoration during the grace period.
- A fresh login during the grace period returns `DELETING`. `POST /v1/account/restore` returns the restored session, preserves wallets and profile data, and leaves hosts offline. At most three restores are allowed in a rolling twelve months. Retrying a completed restore does not count again. Banned accounts and expired requests cannot restore.

## Host earnings and withdrawals

The current host wallet explicitly disables withdrawals and has no withdrawal workflow or withdrawal table. Positive host earnings therefore block deletion with `ACCOUNT_EARNINGS_UNPAID`; Flutter directs the host to support for settlement. The API exposes `unpaid_host_earnings` separately from `pending_withdrawals`, so the UI does not invent a pending withdrawal. Existing pending-withdrawal handling remains compatible with a future payout implementation.

The earnings check runs again when deletion is committed, including earnings received after OTP verification. Final erasure also stops if unpaid host earnings appear later. This protects funds instead of silently forfeiting them.

## Permanent erasure

The worker sweeps once per minute and on startup. The database finalizer only processes still-pending requests after their deadline. Login invokes the same finalizer so an expired phone can register a new account without waiting for a worker tick. Active calls and media upload/processing leases defer finalization until safe.

The finalizer removes the phone, profile PII, avatar references, device push destinations, notification preferences and authored chat text. It clears chat replay snapshots containing personal data, releases incomplete paid-chat holds without charging or crediting them, seals the old wallets and retains financial/legal/safety evidence under the old account UUID. The old phone hash is randomized. Restored requests are never finalized.

Private media is marked deleted before physical removal. Durable unpurged rows retry object-store failures across worker restarts. Cleanup uses the existing local/R2 storage provider and never removes shared presets. Avatar publication now holds the media row lock through the object write, matching verification-video publication and preventing a late writer from recreating erased media.

The architecture's day-7/day-13 reminder delivery remains outside this implementation; the repository has no general reminder sender. No reminder SMS or push delivery is claimed.

## Verification and local deployment

Migration `202612080001_account_deletion` adds lifecycle history and step-up records, allows a null phone only for permanently deleted accounts, and grants a narrowly scoped finalization function. It does not delete existing accounts or financial data. Rollback may retain the additive schema; rolling back the worker pauses erasure and requires processing the backlog when it resumes.

Validation passed:

- 119 account/auth/wallet/chat regression checks in disposable databases and isolated OTP namespaces.
- 80 account/profile/media checks after the final erasure and publication-lock changes.
- 27 focused Flutter deletion, restore and step-up tests; focused Flutter analysis reported no issues.
- Tests cover both roles, cross-account/session/purpose rejection, wrong/expired/locked OTPs, resends, token expiry, concurrent requests, unpaid earnings, active calls, restore limits, media-removal retries, phone re-registration, financial-history preservation and incomplete chat-hold release.

Before applying the local migration, a private PostgreSQL 18 backup and state fingerprints were saved under `.local/voice/backups/account-deletion-20261208/`. No calls were active. After applying it and restarting API/worker, account, session, wallet-account, journal and ledger-line fingerprints were unchanged. All six live accounts remained active and no live deletion request was created. Loopback and LAN readiness both returned healthy PostgreSQL and Valkey checks.

Current local service PID/log files use `.local/voice/api-account-deletion.*` and `.local/voice/worker-account-deletion.*`. The existing APK, installed app data, account sessions, relay and download listener were preserved. Physical-device deletion was not performed; destructive lifecycle tests used disposable accounts only.
