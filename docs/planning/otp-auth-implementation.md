# OTP authentication implementation plan

| Field | Value |
|---|---|
| Status | Authentication slice implemented on `feature/otp-sms`, 25 Nov 2026. One real handset SMS, OTP verification, session retrieval, refresh and logout passed through the backend smoke script |
| Purpose | Build phone sign-in through 2Factor with persistent sessions, reviewed SQL migrations and Flutter integration |
| Related | [API guidelines](../engineering/api-guidelines.md), [endpoint files](../engineering/api-endpoint-files.md), [backend architecture](../architecture/backend-and-portability.md), [database runbook](../infra/02-base-stack.md) |

## Current code and dependencies

The auth files now implement the startup and sign-in operations below. Their package manifest, compiler configuration, SQL migrations and generated contract are present. Local PostgreSQL 18.7 and Valkey 8.1.12 run in the existing Lima VM, with separate runtime and migration roles.

The real 2Factor smoke check passed on 25 Nov 2026 using one SMS and the code received on the configured handset. The script exercised the backend routes in process. A Flutter handset sign-in/relaunch check and Firebase App Check configuration remain separate deployment checks.

The shell currently selects Node 22.23.1. Node 24.17.0 is installed separately. Pin Node 24 for this workspace during bootstrap. Use matching Nest core and Fastify adapter versions. Pin the Prisma CLI, client and PostgreSQL adapter to 7.10.1. The registry's Prisma CLI `latest` tag currently selects an 8.0 release candidate, whose migration format differs from the SQL workflow chosen for this repository. Keep dependency versions and the lockfile explicit.

The Flutter app already sends `X-Device-Id`, `X-App-Version` and `Accept-Language`. It stores tokens securely and queues concurrent refresh requests. Several contract changes must accompany the backend implementation.

| Existing code | Required change |
|---|---|
| `apps/mobile/lib/features/auth/data/auth_remote.dart` submits only phone and code to verify | Add device metadata and ensure its ID matches the existing request header |
| The same file parses the whole session response as `SessionInfo` | Parse the documented nested `session` object in `{ user, session }` |
| `apps/mobile/lib/core/network/app_failure.dart` reads `error.attempts_left` | Read `error.details.attempts_left` for the real API and preserve compatibility while mock-based screens remain in use |
| `OtpSent` reads durations only | Accept server timestamps and use server time for countdowns across app backgrounding |
| Restricted-account screens use the mock's reason and date names | Align the mapper, backend response DTO and fixtures with the guide's restriction schema, retaining the date fields the screen requires |
| The HTTP client has no App Check header | Add attestation before enabling enforcement in staging and production |
| Welcome loads `/config` before phone sign-in | Implement the startup configuration response required by that parser in the foundation slice |

## Provider contract

Use the custom OTP operation in the supplied [2Factor collection](https://documenter.getpostman.com/view/301893/TWDamFGh#9cd1d2b1-deb6-4eb1-99bc-c1d77a48ec7e). Its method, optional template and response contract are recorded in API guidelines §6.3. Dilki generates and checks the code. The provider adapter performs SMS delivery.

The adapter percent-encodes each URL segment, requires HTTPS, disables redirects and validates both the HTTP status and response body. It treats the returned identifier as opaque. Logs and exceptions expose a provider error category and request ID. The full provider URL contains credentials and must be redacted from HTTP logs and tracing.

An empty `TWOFACTOR_TEMPLATE_NAME` selects the documented default. A branded message uses the approved template name configured in the account. Confirm phone formatting and template behavior with one real delivery before connecting Flutter to the live provider. SMS delivery callbacks for the custom OTP operation require a documented authentication mechanism before their route is implemented.

## Implementation order and acceptance

Complete and verify each slice before filling in the next group of placeholders.

| Slice | Work | Completion condition |
|---|---|---|
| 1 | Backend workspace, validated environment loading, database and Valkey connections, request IDs, error serializer, validation, `/v1/health/live`, `/v1/health/ready`, minimal `/v1/config` | Backend starts with valid local configuration. Readiness reports dependency failures. Flutter can reach phone entry |
| 2 | Auth SQL migrations and Prisma mappings | Fresh migration, second deployment, constraints and runtime permissions pass against real PostgreSQL |
| 3 | `POST /v1/auth/otp/send`, OTP policy, Valkey scripts, fake provider and 2Factor adapter | Limits and failure cases pass, then one real SMS is delivered with the configured key |
| 4 | `POST /v1/auth/otp/verify`, user/device creation, session creation and signing | A correct code creates exactly one session. Parallel verification consumes the code once |
| 5 | `POST /v1/auth/refresh` | Rotation, lost-response grace and family-reuse cases pass with independent database connections |
| 6 | `POST /v1/auth/logout`, `GET /v1/auth/session`, `POST /v1/devices` | Revocation blocks subsequent access and refresh. Device registration and session routing pass |
| 7 | Generated contract, Flutter changes and integration checks | Real phone sign-in, relaunch, refresh, logout and account gates work through the app |

Configuration and health belong to the startup foundation. The first auth operation implemented is OTP send. Step-up OTP follows in a separate slice when implementing withdrawals or deletion.

## SQL migrations

Use plain SQL migration files under `apps/backend/prisma/migrations/` with matching Prisma models. Generate a migration draft with the pinned Prisma 7 tooling, review the SQL and add constraints that need hand-written SQL. Apply migrations as `dilki_owner` through `MIGRATE_DATABASE_URL`. The API connects as `dilki_app` through `DATABASE_URL`.

| Migration | Tables and rules |
|---|---|
| `auth_identity` | `users` and `devices`. Application-generated UUIDv7 primary keys, unique normalized phone and phone hash, unique `(user_id, device_id)`, role/status/onboarding constraints, foreign keys and UTC timestamps |
| `auth_sessions` | `sessions` and `refresh_tokens`. One active session per user/device using a partial unique index. Unique token hash and one current refresh token per session using a partial unique index. Parent-token links stay within their session. Session and token expiry constraints apply |
| `auth_delivery_audit` | `auth_events` and `sms_deliveries`. Indexed timestamps, hashed phone/IP values, sanitized result categories and unique non-null `(provider, provider_message_id)` |

The initial auth schema covers these six tables. Add the step-up token table with its own feature migration. Refresh-token history must remain available while its family can still authenticate, so the purge job cannot delete rotated tokens merely because a newer one exists.

Verify migration application from an empty test database, a second deploy with zero additional changes, foreign-key and uniqueness failures, and the app role's inability to alter the schema. Run destructive migration tests only in a disposable test database. Use the existing database backup/runbook before applying changes to an environment that holds valuable data.

## OTP send behavior

1. Validate headers and a normalized Indian mobile number. Check attestation according to the environment setting.
2. Apply independent IP, device and subnet limits before the phone budget. Subnets use /24 for IPv4 and /48 for IPv6. Count provider attempts against hourly and daily spend caps. Emit a sanitized warning at 50% of either cap. Return the documented `Retry-After` on a limit.
3. In Valkey, atomically reserve the phone cooldown and a send lease. Generate a six-digit cryptographic code and store its HMAC with a random challenge ID and a five-minute TTL. Challenges, failed guesses and locks are scoped to the phone hash and device ID; cooldowns and phone send caps remain shared. Phone and IP identifiers in keys are keyed hashes.
4. Call the provider outside any database transaction with a bounded timeout. A second request cannot replace a challenge while its send lease is held.
5. A confirmed rejection clears only the challenge belonging to this send. An ambiguous timeout keeps its code valid until expiry because the SMS may already have been delivered. It returns a retryable send error and retains the cooldown and spend counters. Automatically repeating an uncertain SMS request could send and charge twice, so the adapter does not retry an ambiguous timeout.
6. Record the delivery attempt and sanitized audit result. Audit persistence failing after provider acceptance must not invalidate a delivered code. Emit a metric for that failure.
7. Return `resend_after`, `expires_in`, `resend_at` and `expires_at`. Account existence and restriction state do not change the send response.

The initial policy uses a 300-second lifetime, a cooldown starting at 60 seconds and doubling up to 480 seconds, five sends per phone per hour, and ten per IP and device per hour. Local spend caps are 20 provider calls per hour and 100 per day. Production caps require traffic-based values. Valkey failure returns 503 rather than skipping limits.

These timeout and send-lease rules refine §6.7 and §6.13 of the API guide. The guide records the implemented one-call timeout policy.

## Verification and session creation

Verification takes `phone`, a six-digit `code` and `device`. The device ID must match `X-Device-Id`. The caller never chooses the user ID, account status or role.

Check the code, update attempts and consume a successful challenge atomically in Valkey. Five wrong codes cause a 900-second lock. Resending preserves the wrong-attempt count. Return attempts remaining in `error.details.attempts_left`. Used, missing and expired challenges share the documented expiry response.

In a short database transaction, find or create the user, upsert its device, revoke an earlier session for that device, and create the session and hashed refresh token. Compute `is_new_user` from the committed insertion result. Return a new user at the gender onboarding step. A database failure after consuming the code requires a new code. Never restore a consumed code after an uncertain commit.

Sign ES256 access tokens using the configured private key. Include issuer, audience, user, session, device, role, status and expiry claims. Access tokens last 15 minutes. Refresh tokens use 256 random bits with only their hash persisted, expire after 30 days and remain bounded by the proposed 180-day absolute session lifetime.

## Refresh and revocation

All token-family mutations lock the session row first. Re-read the presented token and current token under that lock. A normal refresh rotates the current token. One grace retry is permitted within 30 seconds only when the presented token is the direct parent of the current, unexpired token. Revoke that child before issuing its replacement.

Reusing an ancestor after another rotation revokes the family. Commit that revocation and its audit record before returning 401. The error handler must not roll back a security revocation. Test the family after parent/current races and after errors, not only the HTTP response.

Logout accepts the saved refresh token and matching device header, even after access expiry. It commits family revocation and clears the device's push tokens. Legacy empty-body logout still requires a valid bearer token. JWT authorization checks session revocation and current account status. The current guard reads PostgreSQL on every authenticated request, so cache loss cannot revive a revoked session. Connection failures return 503; other database errors return a sanitized 500. A future revocation cache must pass the same tests before replacing that live check. Return restricted accounts' session information through the explicit status allow-list.

Refresh attempts are limited per session. The worker drains dead families in bounded individual transactions, retaining live ancestry for reuse checks. Owner-only retention removes old audit and delivery rows without granting mutation rights to the API. See the backend README for scheduler cadence, limits and migration rollback behavior.

## Contract and Flutter integration

Implement DTOs and response schemas before controller methods. Keep public auth routes on an explicit allow-list and document their required headers. Match the guide's 422 validation errors, 410 expired-code response, 429 lock/rate responses and 503 dependency errors. Localize safe messages while keeping error codes stable.

Generate OpenAPI from the implemented operations and validate actual responses against it. Generate the Dart client for these operations and adapt the existing repository behind `AuthRepository`. Update the mock fixtures alongside the parser changes so screens still under development can continue to use them.

The config response must provide the fields the welcome parser requires, including `min_supported_version`, `maintenance`, `features` and `otp.length`. Confirm the nullability and full restriction/deletion details of the session contract before finalizing DTOs.

Use App Check off for loopback development. Enable monitor mode on a private staging environment while integrating attestation, then enforce it before public exposure. A publicly accessible production API must reject missing attestation on sensitive auth routes.

## Environment and real delivery

The backend loads `apps/backend/.env` explicitly. Prisma's migration configuration loads the same file and chooses the migration URL. The ignored file already contains local database URLs, three independent hashing secrets and paths to locally generated ES256 keys. Keep the private key and `.env` at mode 0600. Shared defaults are in `apps/backend/.env.example`.

The developer supplies `TWOFACTOR_API_KEY`. `TWOFACTOR_TEMPLATE_NAME` is optional for the first delivery using the provider default. For a branded template, supply its approved name. Stage and production use separate credentials, hashing/signing keys, attestation configuration and budgets.

Start the existing Lima VM and base stack during implementation validation. The first paid check is a single SMS to the developer's own number after the key is configured. Record the sanitized success/failure category and message ID, then verify the received code through Dilki. Acceptance by the SMS API does not establish handset delivery.

## Required verification

- Successful send and verify for new and returning users, including a six-digit code with a leading zero.
- Four wrong codes, resend, then a fifth wrong code still produces the lock. Sending while locked also fails.
- Concurrent sends honor the lease/cooldown. Concurrent correct verification creates one session.
- Provider errors, malformed provider JSON, network timeout, Valkey failure and database failure produce the documented safe result.
- Neither logs nor exception reports contain a code, API key, complete provider URL, bearer token or full phone number.
- Independent IP/device throttles and both spend caps hold under concurrent requests.
- Two normal refreshes, a parent grace retry, a grandparent replay and logout produce the intended persisted token-family state.
- Fresh and repeat migrations pass against PostgreSQL, and constraint/permission violations fail for the intended reason.
- Flutter parses the real session and error envelopes and preserves one refresh in flight.
- Every implemented operation's generated schema matches its real HTTP response. CI runs build, type checks, the relevant tests and the repository checks.

The first reviewable implementation is the startup foundation and OTP send with provider and concurrency tests. Subsequent commits fill in verify, refresh and session operations in the order above.
