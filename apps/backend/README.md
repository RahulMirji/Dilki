# Dilki backend

The authentication slice runs on NestJS/Fastify, PostgreSQL and Valkey. It implements OTP send/verify, token refresh, logout, session retrieval, device registration, startup config and health endpoints. Other feature files reserve the later API slices described in the [catalogue](../../docs/engineering/api-guidelines.md).

## Local setup

Use Node 24.17.0 from `.node-version` and pnpm 11.25.0. On the current Mac, Node 24 is installed under `/usr/local/bin`.

```sh
node --version
pnpm install --frozen-lockfile
limactl start dilki-dev --tty=false
make stack-up
pnpm backend:build
pnpm --filter @dilki/backend migrate
pnpm --filter @dilki/backend start
```

The API binds to `127.0.0.1:8080` by default. Android's emulator reaches it through the existing `apps/mobile/env/dev.json` URL. Stop the mock server before starting the backend on that port.

The developer's ignored `apps/backend/.env` already contains local database URLs and generated hashing/signing secrets. Other developers copy `.env.example`, set runtime and migration URLs from the infra runbook and generate their own secrets. Set three independent 32-byte hexadecimal hashing keys. Generate a P-256 private key and its public key at the paths named by `JWT_PRIVATE_KEY_PATH` and `JWT_PUBLIC_KEY_PATH`. Use permissions 0600 for credentials and key files.

Use `OTP_PROVIDER=two_factor` with `TWOFACTOR_API_KEY` for SMS. The template name is optional. The adapter uses the custom-code operation documented by 2Factor and validates codes in Dilki. It makes one provider request for each accepted send action. An uncertain timeout preserves the code and cooldown so a delivered code can still be verified.

For local development without SMS, select `OTP_PROVIDER=fake`. The fake provider exposes sent codes only to the in-process test harness. Developers can explicitly list their local test numbers in `OTP_TEST_NUMBERS` to use code `000000`. Fake SMS, test numbers and App Check off are accepted only with an explicit `APP_ENV=local` or `test`. There is no default environment.

Staging and production must set `TRUSTED_PROXY_CIDRS` to the actual ingress proxy networks, including prefix lengths. Empty lists, malformed CIDRs and `/0` fail startup outside development. Trusting arbitrary forwarders would let callers choose the IP used for limits. Migrations require `MIGRATE_DATABASE_URL`; they never fall back to the runtime URL. Startup rejects a runtime role with UPDATE, DELETE or TRUNCATE access to `auth_events`.

## Implemented operations

| Method | Path |
|---|---|
| GET | `/v1/health/live` |
| GET | `/v1/health/ready` |
| GET | `/v1/config` |
| POST | `/v1/auth/otp/send` |
| POST | `/v1/auth/otp/verify` |
| POST | `/v1/auth/refresh` |
| POST | `/v1/auth/logout` |
| GET | `/v1/auth/session` |
| POST | `/v1/devices` |

App requests send `X-Device-Id`, `X-App-Version` and `Accept-Language`. Verification includes matching device metadata in its body. Successful verification returns the token pair and the required account/legal/onboarding state. The next feature slices implement the gated legal and profile endpoints.

Authenticated requests read live session and account state from PostgreSQL. This makes logout and family revocation independent of a cache entry. Both rotation and revocation serialize on the session row. `POST /auth/logout` accepts `{ "refresh_token": "…" }` and the matching device header, including after access-token expiry. It revokes the entire family and clears push registrations. Unknown or already revoked refresh tokens return 204. Empty-body logout remains compatible with a valid bearer token.

OTP challenges, failed guesses and locks belong to a phone hash and device ID. The phone cooldown and send cap remain shared across devices. Independent IP, device and /24 IPv4 or /48 IPv6 subnet limits precede the send budget. No raw phone or IP is stored in Valkey keys. The API logs `OTP_BUDGET_HALF_USED` once per hourly/daily window at 50% of its cap; connect that event to deployment monitoring. Limits reduce abuse but do not replace app attestation.

All matched routes except liveness share the public IP limit, including config, readiness and encoded auth paths. Readiness coalesces probes and caches the result for two seconds. Each session also has a separate refresh-attempt limit of six per minute by default. Mobile keeps tokens on 403/422, and only a rejected refresh (401) ends the session. A response arriving after sign-out or a new sign-in cannot replace the current tokens.

Run the separate worker process for expired-session cleanup.

```sh
pnpm --filter @dilki/backend worker
```

The worker removes up to 1,000 dead session families per hourly run, with a separate 30-second transaction per family. It retains all ancestor tokens while a family can still authenticate, including ancestors whose individual expiry has passed. Deleting only expired ancestors would break the rotation foreign key and erase reuse evidence. Dead families become eligible after a one-day safety period; indexes cover expiry and parent/session lookups.

Schedule the owner-only history command hourly in the deployment scheduler, using a separate maintenance environment containing the migration URL. It removes up to 10,000 rows per table per run, in 1,000-row batches, after 180 days for audit events or 30 days for SMS deliveries. Monitor backlog and increase its frequency if ingestion exceeds cleanup capacity. The API runtime never receives history deletion permission.

```sh
pnpm --filter @dilki/backend retention
```

Apply migration `202611250004_auth_hardening` before starting the updated API/worker. It adds expiry/parent indexes and unique non-null push/VoIP ownership. Ambiguous legacy push destinations are cleared so the app can register them again; user, session and refresh history remain intact. Application rollback can leave these additive indexes and audit revocations in place. Do not roll back by deleting token-family history. Phone-hash rotation preserves account identity through the unique normalized phone; outstanding OTPs and phone-budget hashes reset, so rotate during a controlled window.

## Verification

```sh
pnpm backend:test
make check
make mobile-check
```

Backend tests create a disposable database using the configured migration role and remove it afterwards. They use a unique Valkey prefix and fake SMS. Tests include migration repetition, constraints, role permissions, concurrent OTP consumption, refresh races, replay, budgets, timeout handling and actual response-schema validation. The test run regenerates the OpenAPI contract and Dart transport, so CI can compare them with the committed files.

The generated Dart package provides HTTP transport. The existing Flutter repository maps those responses into the app's models and preserves compatibility for screens still using the mock API.

To regenerate without running tests, use a configured local backend environment.

```sh
pnpm --filter @dilki/backend contract
```

For a single handset check, set `OTP_SMOKE_PHONE=+91…` in `.env` and run the following command. It sends one SMS, prompts for the received code, then checks session retrieval, refresh and logout. The script does not print tokens.

```sh
pnpm --filter @dilki/backend smoke:sms
```

Verified on 25 Nov 2026: one real 2Factor SMS reached the configured handset, and its code passed verification, session retrieval, refresh and logout. This check exercised the backend routes in process; Flutter handset sign-in and relaunch remain to be verified separately.

App Check is off for loopback development. OTP delivery and verification use 2Factor, Valkey and PostgreSQL without Firebase. Firebase is proposed only for app attestation, which helps reject unauthorized clients before they spend SMS credits. The Flutter HTTP client accepts its token provider through `appCheckTokenProvider`; its platform SDK and project are not configured yet. Public deployment remains blocked until an attestation approach is selected, configured and tested. If Firebase is selected, integrate limited-use tokens with server consumption on sensitive operations and verify legitimate retry behavior before enabling replay protection. Current server verification does not consume tokens. Do not enable enforcement against an app build that cannot provide attestation.
