# Dilki security audit, December 2026

| Field | Detail |
|---|---|
| Status | Audit complete. Findings are open; none are fixed by this document. |
| Purpose | Record every security, safety and launch-blocking issue found in a full source review, with location, impact and fix. |
| Related | [`SECURITY.md`](../../SECURITY.md), [`03-remote-test-server.md`](../infra/03-remote-test-server.md), [`android-production-readiness.md`](../planning/android-production-readiness.md) |
| Commit audited | `dev` at `1cd1f5d` (Merge PR #75), 23 December 2026 |
| Type | Defensive, read-only source review. No exploit was run, no service was started, no external system was scanned. |
| Scope | Every tracked file: backend, mobile (Dart, Kotlin, Swift), admin, website, Prisma schema and migrations, infra, CI workflows, tools, tests, docs, OpenAPI contract. Comments and commented-out code were included. |
| Method | 26 review slices, each read line by line by a dedicated reviewer. Every Medium-or-higher finding that drives the summary was traced in code by the lead reviewer. Automated scanners: Gitleaks (working tree plus all 247 commits), Semgrep (411 rules, 1,889 files), OSV-Scanner, pnpm audit, Trivy. |

Severities assume the code later handles real money and real users. Wallet, payouts and calling run only in local/test mode today, so nothing below is currently exploitable against live money.

## Summary

No Critical issues were found. Authentication, the ledger, payment signature checks and webhook handling are well built. There are no secrets in the repository or its history, all SQL is parameterized, and the admin console has no XSS or CSRF gaps.

The findings that matter most are:

1. **Production sign-in cannot work** (High, functional). The production backend requires App Check, but the app never sends a token.
2. **Emergency 112 and helpline buttons do nothing** (High, safety). The link opener drops `tel:` links silently.
3. **Billing gaps in calls and chat** (Medium). A modified caller app can avoid most call charges, a muted camera keeps billing at the video rate, and unfilled paid-chat blocks lock diamonds forever.
4. **Money that never comes back** (Medium). Refunds after crediting are never reversed, failed payouts lock host funds, and old unpaid orders can be paid at old prices.
5. **Anyone can lock out logins** (Medium). A few IPs can exhaust the global OTP budget, and anyone who knows an admin email can keep that admin locked out.
6. **The remote test server must not be opened as-is** (Medium, latent). It runs `APP_ENV=test` with relaxed login rules, and the documented origin protection does not exist.
7. **Admin and database permissions are too broad** (Medium). Any admin can approve hosts and watch verification videos. The admin and app database roles can rewrite KYC, payout-account and balance rows, so a leaked database credential leads directly to payout theft.
8. **The Android signing job trusts the branch, not the reviewer** (Medium). Anything merged to `dev` runs beside the upload keystore. Confirm in GitHub that `dev` and `main` require an approving code-owner review.

| Severity | Count after merging duplicates |
|---|---|
| Critical | 0 |
| High | 2 |
| Medium | 23 |
| Low | about 70 |
| Info | about 80 |

## High

### H-1: The production app cannot sign in or refresh tokens
- Areas: mobile, backend auth. Reported as M1-2; verified by lead.
- `app-check.guard.ts` returns 403 for OTP send, OTP verify, refresh and step-up when `APP_CHECK_MODE=enforce`, and `environment.ts` requires `enforce` in production.
- The app sends `X-App-Check` only when `appCheckTokenProvider` is set (`api_client.dart:81-84`). That provider defaults to `null` (`app_providers.dart:28`), nothing overrides it, and `firebase_app_check` is not a dependency.
- Impact: every login and every token refresh fails in production.
- Fix: add `firebase_app_check` with Play Integrity / App Attest, override `appCheckTokenProvider`, and add an integration test against a backend in `enforce` mode.

### H-2: Emergency 112 and every helpline button silently do nothing
- Areas: mobile safety. Reported as M4-1 (Medium); raised to High by lead.
- `safety_repository.dart:47` builds `tel:<number>`, and `safety_screen.dart:15` passes it to `openExternalLink`. `external_links.dart:23-29` accepts only `https`, `mailto`, `market` and `itms-apps`, and returns with no feedback for anything else. Tests replace the launcher, which hides the bug.
- Impact: a user who feels unsafe on a one-to-one call with a stranger taps "Call 112", and nothing happens.
- Fix: allow `tel:` with a digits-only path. If the launch fails, show the number so the user can dial it manually. Add a test that uses the real `isAllowedExternalLink`.

## Medium

### Billing and money

| ID | Finding | Location | Source |
|---|---|---|---|
| M-1 | A modified caller app that unpublishes its mic and briefly republishes it about every 8 s avoids most call charges. The first observation of each media interval bills 0 ms, and one ready observation resets the 10 s drop timer. While the mic is off the host hears nothing, so the caller gets free silent listening. | `usage-billing.service.ts:126-133,206-207`; `prisma-calls.repository.ts:493-505` | B5-1 (rated High), B3-3; lead: Medium |
| M-2 | A muted camera or mic counts as live media. `participants()` checks only that a track exists and never reads `muted`. A host who stops video keeps earning the video rate, or the call drops after 10 s, depending on SDK behaviour. | `livekit.provider.ts:34-44` | M2-2 |
| M-3 | A paid-chat block settles only when all its messages are delivered. Blocks that never fill (after a block, or when the host stops replying) keep the user's diamonds reserved forever, and the host is never paid. The only release is account erasure. | `usage-billing.service.ts:379-395` | B6-1, B3-4 |
| M-4 | A refund or chargeback after an order succeeds is never reversed. The disputes module is empty, so there is no clawback of host earnings either. | `wallet.service.ts:510-518`; `modules/disputes` | B3-1, B4 |
| M-5 | Unpaid `CREATING`/`PENDING` orders can be resumed at any later time with their original amount and pricing version. There is no age limit, and expired orders don't count toward the 5-checkout cap. | `wallet.service.ts:323-389,416-419` | B3-2 |
| M-6 | A RazorpayX payout status of `failed` moves the withdrawal to REVIEW without releasing funds. The worker skips REVIEW, reconciling returns the same branch, and no admin path releases it. | `withdrawals.service.ts:534-539,763` | B4-1 |

### Availability and abuse

| ID | Finding | Location | Source |
|---|---|---|---|
| M-7 | Global hourly and daily OTP send caps (20/h, 100/day in the example config) are shared by all users. A handful of IPs can exhaust them, which blocks login, deletion step-up and payout step-up for everyone. | `valkey-otp.store.ts:22-29` | B2-1 |
| M-8 | Anyone who knows an admin email can keep that admin locked out. Five wrong passwords lock the email for 15 min, and the lock is checked before the password. The per-IP limit is shared by every admin, because the admin app forwards its own server IP. The login audit log also records only that IP. | `admin-auth.service.ts:71-90`; `admin-otp.store.ts:64-76` | B2-2, A1-2 |
| M-9 | The chat websocket counts unauthenticated sockets toward a 100-socket process cap, 10 per address. 10 addresses can hold every slot by reconnecting every 5 s. Even without an attacker, the 101st online user is refused. | `chat-realtime.ts:68,78,128-131` | B1-1, B6-2 |

### Access control and privacy

| ID | Finding | Location | Source |
|---|---|---|---|
| M-10 | Host verification has no capability check. Any admin session, including read-only ones, can list and watch face/voice videos and approve or reject hosts. Other admin areas do check capabilities. | `admin-verification.controller.ts:43`; `admin-verification.service.ts:21,81,111,130` | A1-1, B8-8 |
| M-11 | Database roles can approve and redirect payouts. Every admin role has UPDATE on every column of `host_financial_kyc` and `host_payout_methods`; review needs only 4 KYC columns and `verification`. The KYC trigger guards only `dilki_app` changing the status, so `identity_encrypted` can still be swapped on a VERIFIED row. `host_payout_methods` has no trigger at all, and `dilki_app` can set `verification='MANUAL_TEST'`, `fund_account_id` and `withdraw_after`, which are exactly what withdrawals check. With an admin DB credential or a runtime DB compromise, someone can point a host's verified payout method at their own account. Requires DB access; no SQL injection was found. | migration `202612090001_test_payouts:98,104-111,129`; `manage-admin.ts:37`; `withdrawals.service.ts:137,588` | B10-1 (rated High), B11-2, B4-6 |
| M-11b | Ledger balances are a writable cache. `dilki_app` can UPDATE `ledger_accounts.balance` and `frozen` directly; nothing ties balance to the append-only, balanced `ledger_lines`, and no reconciliation job exists. One UPDATE could create withdrawable host earnings. Default privileges also leave DELETE on `chat_delivery_earnings` and the paid-chat tables, and settled orders, withdrawals and stored webhook payloads stay rewritable. | migration `202612040001_wallet_billing:28-40,153`; `202612050007:17-35`; `prisma.service.ts:92-126` | B10-2, B10-3, B3-6 |
| M-11c | All admin logins share one set of DB privileges. Capability flags are enforced only in app code (except the SECURITY DEFINER user functions). Admin audit rows accept any caller-supplied actor, and nothing bounds pricing inserts, so a ₹1 bundle could credit unlimited diamonds. | `manage-admin.ts:24-46`; `commerce.controller.ts:82,164-196` | B10-4 |
| M-12 | The admin dashboard cannot make a rejection permanent and never writes `underage_blocks`. A suspected minor or duplicate account can reapply right away. | `admin-verification.service.ts:121`; `verification.service.ts:57` | B8-1 |
| M-13 | The host earnings leaderboard is opt-out. `leaderboard_visible` defaults to true, so up to 100 hosts' nicknames, photos and exact earnings are shown to other hosts. | `schema.prisma:290`; migration `202612060001` | B9-1 |
| M-14 | Video calls, the PiP window and the recents thumbnail can be screenshotted, recorded or cast (no `FLAG_SECURE`). The "is recording" banner is never triggered. Financial screens have the same gap (M3-3). | `MainActivity.kt`; `call_media.dart:35,51` | M2-1, M3-3 |
| M-15 | The host's chat on/off switch and "accept new requests" setting are stored but never enforced. | users/hosts and chat modules | B7-1, B6-3 |

### Environment and launch readiness

| ID | Finding | Location | Source |
|---|---|---|---|
| M-16 | The internet-facing remote test server uses `APP_ENV=test`, the same value as the test suites. That allows fake OTP, fixed `000000` codes for test numbers, App Check off and no trusted-proxy list. The loopback-bind safeguard does not help, because Caddy proxies public traffic to loopback. It is latent only because Caddy currently returns 503 for the API. | `environment.ts:58-91`; `docs/infra/03-remote-test-server.md:7` | B11-1, B2-3 |
| M-17 | The documented origin protection (`X-Edge-Secret`) does not exist in code, Caddy or infra. Once the API opens, anyone with the server IP (published in the docs) can bypass Cloudflare. | `infra/stack/caddy/Caddyfile.test` | F3A-1 |
| M-17b | The Android signing job builds whatever is on `dev` or `main` with the upload keystore and passwords in its environment. The `android-staging-signing` and `android-production-signing` environments are selected only by branch name, and only production publishing has a documented reviewer. Anyone who can merge to `dev` can run their own Gradle or build code next to the signing key. Whether branch protection requires an approving review and code-owner review can't be seen from the repo; check it in GitHub Settings. | `android-release.yml:22-25,68-72`; `mobile.yml:150-168`; `.github/CODEOWNERS` | W1-1 |
| M-18 | The shared QA APK is a Flutter `profile` build, so it is debuggable and debug-signed. On a test phone, ADB can read stored tokens and private data. This is the build `rules.md` requires for handoff. | Android build config; `rules.md` | M1-1 |
| M-19 | The Safety Center tells users "Calls are moderated. We blur and end calls that break our rules." in five languages. No such mechanism exists. | l10n strings; Safety Center | D1-2 |
| M-20 | Admin authentication is documented as Google SSO, TOTP, an IP allow-list and a 30-min timeout. The code uses password plus email OTP with an 8 h session; the SSO and TOTP files are empty. | `docs/architecture/architecture.md` | F3A-2 |

## Low (grouped)

**Authentication and sessions:** the OTP wrong-guess lockout applies per phone and device ID rather than per phone as documented; the per-phone send limit caps an attacker at about 25 guesses an hour (B2-4, F3A-3). Device binding gives no protection against stolen tokens (B2-5). Someone else's device ID or push token can be used to move their push registration (B2-6, B9-3). Concurrent refreshes log the user out (B2-7). App Check tokens can be replayed (B1-5, B2-8). Admin sessions have no idle timeout and no deactivate command (B2-9). Offline logout leaves the server session active (M4-9).

**Rate limits and availability:** non-`/ws` upgrade requests are never closed (B1-2). The RazorpayX webhook gets the public IP bucket (B1-3). Carrier-NAT users share one IP budget (B1-4). Quick Match attempts are not rate-limited (B5-5). Reports have no per-reporter limit (B6-5). One applicant can monopolise the verification queue (B8-3). The leaderboard loads every host uncached (B9-2). The app polls the calls API heavily (M2-4). Failed list pages are re-requested on every scroll event with no backoff (F4-1).

**Money:** unknown payout-create outcomes lock funds (B4-2). Webhook event IDs are not signed, so bodies can be replayed under new IDs without changing balances (B4-3). The older reconcile route skips newer gating (B4-5). Late reconciliation drops billed time (B5-2). There is no ledger reconciliation job (B3-6). Promotion grants stay bound after a crash (B3-7). Retrying a paid message accepts a new price silently (M4-3). A rejected withdrawal keeps sending OTPs for 5 min (M3-1). Recharge keys are lost if the app is killed (M3-4). Demo earnings from the seed script are withdrawable (B11-5).

**Privacy and data:** the presence API lets any user build minute-by-minute online timelines for every host (B7-2). `pan_masked` shows 5 of 10 PAN characters (B4-4). Razorpay payer PII is kept forever (B3-5). The host call history cache is plaintext (M4-7, T3-1). The feed cache survives sign-out (M5-1). KYC, avatar and verification media are left in the app cache (M3-2, M5-2, M5-5). Old avatars are never deleted (B8-4). `funded_until` reveals the caller's balance to the host (B5-4). PAN and bank numbers use one static key, not KMS as documented (F3A-4). PAN, bank account, IFSC and UPI inputs allow select, copy and share to the clipboard, because the `sensitive` flag only turns off autocorrect (F4-2).

**Hardening:** ffmpeg runs with the full worker environment, including R2 keys and the DB URL (B8-2). The worker container that runs ffmpeg also holds the JWT signing private key (W1-2). The runtime image ships dev dependencies, compiled test fixtures with a fake-OTP backend, and admin-grant scripts (W1-3). W1-4 to W1-8 cover further infra and CI hardening. PR test selection skips tests that reach a changed feature only through another feature (W1-6). There are no CSP or HSTS headers on the admin or website, and a second `workers.dev` origin exists (A1-3, A1-4). The default admin path is committed (A1-5). Cleartext RTC URLs are accepted (B5-7, T3-2). There is no certificate pinning (M1-3). Release builds log stack traces (M1-4). AES-GCM decrypt doesn't pin the tag length (S1-2). Remote-config links have no scheme allowlist (M4-5). The minimum version and maintenance flag are not enforced (B9-4).

**Database:** media RLS trusts session variables any app connection can set (B10-5). The deletion finalizer cancels pending withdrawals during the grace period (B10-6). Erasure leaves report comments and payout identifiers (B10-7). Phone, DOB and email are plaintext (B10-8). Admin phone lookups are audited without the target (B10-9). Several money columns accept negatives (B10-10). Guard triggers deny by role name instead of allowing a named role (B10-11).

**Business logic:** either party can choose the end reason (B5-3). Camera consent is held in memory and defaults to allowed (M2-3). Nicknames have no reserved-name or lookalike checks (B7-3). Quiet hours are not enforced (B6-4). The documented maker-checker and first-payout hold are missing (F3A-5).

**Tests and tooling:** security-critical paths have no tests (B11-13). The admin suites skip outside CI (B11-7). Tests can leave admin DB roles behind (B11-8). The manage-admin script reports success for unknown emails (B11-4). Operator identity is free text (B11-3). rtc-smoke serves an APK over LAN HTTP (B11-6). Payout tests cover a path production never takes (T2-1). The order ID is not URL-encoded (T2-2). The real avatar draft repository's per-account scoping has no test; the test that claims it uses a mock (T4-1, Info).

**Supply chain:** mysql2 3.24.4 (CVE-2026-139877) comes in only through the Prisma CLI and is unreachable (S1-1). Dependabot has no cooldown and pnpm supply-chain settings are unset (S1-3). There is no Docker HEALTHCHECK (S1-4).

## What was checked and found sound

- **Secrets:** none in the working tree or in any of the 247 commits (Gitleaks, Trivy, manual).
- **Auth:** OTP HMAC hashing, JWT algorithm/issuer/audience checks, refresh rotation with reuse detection, single-use step-up tokens bound to account/session/device/purpose, and Argon2id admin passwords.
- **Money:** the server sets every amount. Razorpay HMAC is checked in constant time. Unique operation keys and row locks prevent double credit, journals must balance, and balance CHECK constraints exist. Withdrawals re-check balance, limits, cooldown and KYC inside the transaction.
- **Calls:** LiveKit tokens last 30 s, are bound to room and identity, and carry no admin grants. Data publishing and screen share are off. Video upgrade consent is enforced on the server, and blocks are enforced across chat, calls and discovery.
- **Admin:** cookies are `__Host-`, HttpOnly and SameSite=Strict, and session tokens are stored hashed. Server Actions cover CSRF. There is no `dangerouslySetInnerHTML`, no open redirect, and no secrets in the client bundle.
- **Mobile:** chat storage is encrypted, lock-screen notifications are generic, messages render as plain text, and the socket authenticates.
- **Infra:** Postgres and Valkey are bound to 127.0.0.1 in the test and local compose files.
- **CI:** no `pull_request_target`, every action is pinned by commit SHA, and workflow permissions are scoped. Signing secrets are written as owner-only files and deleted afterwards. Play publishing uses short-lived Workload Identity tokens, with no service-account key file.
- **Database:** every SECURITY DEFINER function sets `search_path`. No cascade delete reaches financial or audit tables, and idempotency keys are unique on every money table.
- **Code hygiene:** 30+ modules and folders are empty placeholder files, and nothing imports them. No commented-out code disables a security check.

## Coverage notes

- Coverage cross-check: of 2,086 tracked text files, 1,823 appear in a reviewer's coverage list. The rest are 234 empty placeholder files, 11 generated l10n files (pattern-checked), and 18 small config, drawable and licence files that the lead read in full. No non-empty file went unreviewed. Binary images and fonts were not reviewed.
- Generated l10n (58,000 lines) was checked by pattern search and a placeholder audit.
- `openapi.yaml` was checked operation by operation for security requirements.
- Three reviewers were interrupted by API rate limits or network errors. Their slices were reassigned or finished by the lead.
- Not verified because it is outside the repo: the remote server's real env file, Cloudflare settings, Firebase and Play Console configuration, and runtime LiveKit SDK behaviour (M-1 and M-2 need a device test).

## Suggested order of work

1. Before any production launch: H-1, H-2, M-16, M-17, M-17b, M-18, M-19.
2. Before real money: M-1 to M-6, M-11, M-11b, M-11c, plus B4-2.
3. Next: M-7 to M-10, M-12 to M-15, then the Low items by area.

Finding IDs in brackets (for example B5-1, M2-2) refer to the per-slice working reports. Those reports hold exact code quotes and step-by-step fixes, and together with the lead reviewer's verification notes they are kept outside the repository and can be shared on request.
