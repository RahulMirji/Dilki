# Dilki backend

The authentication, legal-consent and gender-selection slices run on NestJS/Fastify, PostgreSQL and Valkey. They implement OTP send/verify, token refresh, logout, session retrieval, device registration, versioned legal documents and consent, permanent gender selection, the initial account read, startup config and health endpoints. Other feature files reserve the later API slices described in the [catalogue](../../docs/engineering/api-guidelines.md).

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
| GET | `/v1/legal/{type}` |
| POST | `/v1/legal/accept` |
| POST | `/v1/users/gender` |
| GET | `/v1/users/me` |
| GET | `/v1/profile/options` |

App requests send `X-Device-Id`, `X-App-Version` and `Accept-Language`. Verification includes matching device metadata in its body. Successful verification returns the token pair and the required account/legal/onboarding state. Public legal document reads also work without app/device headers, so signed-out links can load. Profile saving and later onboarding endpoints remain future slices.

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

## Legal documents and consent

Apply migration `202611250005_legal_consent` before starting this version of the API. It adds documents, translations and consent evidence without modifying existing user/session/refresh rows. The API role can read documents and append consent; it cannot publish or rewrite either. Startup checks these privileges. Published versions and existing translations are immutable, including through ordinary owner updates. Publication requires an English translation, and a database trigger serializes it against acceptance validation.

`GET /v1/legal/{type}?lang=en` accepts `terms`, `privacy` and `community_guidelines`. Languages are `en`, `hi`, `kn`, `ta` and `te`; without `lang`, supported `Accept-Language` entries are negotiated by quality weight, preserving header order for ties and accepting regional prefixes. English is the default when none match. Among versions whose publication time and effective date have arrived, the latest publication is selected before choosing its translation. A later emergency publication remains authoritative even if an earlier scheduled version subsequently becomes effective; publish a new version to supersede that hotfix. Missing translations fall back to English from that same version, and `locale` reports the actual language. Drafts and future publication/effective dates stay hidden. Success includes `type`, string `version`, `locale`, `title`, `effective_date`, `published_at` and structured `blocks` (heading, paragraph or list). It sends an ETag and supports `If-None-Match`/304 with `Cache-Control: public, no-cache`: stored responses must be revalidated before reuse. Flutter also requests revalidation, including after a version mismatch. Errors remain uncached.

`POST /v1/legal/accept` takes `{ "type": "terms", "version": "3.2" }` with the signed-in device's bearer token and app headers. It returns `200 { "session": ... }`, matching the existing Flutter screen. Only the currently published, effective version can be accepted; stale versions return 409 `LEGAL_VERSION_MISMATCH`. Duplicate/parallel requests preserve the first acceptance time, device and hashed IP and append only one audit event. The transaction rechecks account and session state. A privacy or community acknowledgment cannot satisfy required terms consent or clear a forced re-consent flag, even when the current terms version was previously accepted.

Terms consent is evaluated during session retrieval and login. Token refresh returns credentials only and leaves consent evaluation to the following session read, avoiding an unused lookup while holding the session lock. New terms therefore reopen the gate for returning users without deleting prior evidence. With no published terms, the gate remains closed. After current terms are accepted, the returned session keeps the onboarding step at `GENDER`; the app opens screen 04. Gender selection follows that gate; later onboarding APIs remain separate slices. The API guide records this single-document, string-version contract in place of its earlier batch/204 proposal.

Migrations intentionally publish no legal content. For the authorized local test, use the explicit owner-only command below. It accepts only local/test settings, requires a loopback migration URL, marks every sample visibly, refuses to replace existing non-sample publications, and is idempotent.

```sh
pnpm backend:build
pnpm --filter @dilki/backend migrate
pnpm --filter @dilki/backend legal:seed:local
```

Production requires approved text. Its owner deployment process must insert a draft document, add translations, then set `published_at` after approval. Admin publishing endpoints remain reserved for a later slice. Create a new version to change published text. Preserve consent evidence until a retention policy is defined; the auth/SMS retention command does not delete it.

Apply forward migration `202611260007_legal_integrity` before starting this revision. It serializes document and translation writes before row locks, protects INSERT/UPDATE/DELETE against both old and new published parents, and validates every translation block before publication. Existing text, acceptances and account/session data remain unchanged. Original migrations 005 and 006 are not rewritten. Draft content can remain incomplete; only valid content with an English translation can be published.

For application rollback, retain the additive tables, integrity triggers and evidence. Stop publishing new versions while mixed server versions are running, since the pre-legal API does not evaluate current publication state. Restore the previous API only as a rollback of this feature; it cannot serve the legal screen. Do not drop consent data to roll back code.

## Gender selection and initial account read

Apply migration `202611250006_user_gender` before starting the API; startup checks that its column exists. It adds nullable `users.gender` with a `MALE`/`FEMALE` check and a trigger preventing the runtime role from changing or clearing a confirmed value. Existing account values and onboarding steps are preserved; no gender is inferred. Application rollback can keep the column and trigger in place. Do not drop confirmed values to roll back code. Privileged owner access is reserved for a future separately approved, audited support/admin workflow; this feature exposes no override endpoint.

`POST /v1/users/gender` takes exactly `{ "gender": "FEMALE" }` or `{ "gender": "MALE" }` with bearer and device/app headers. The first confirmation requires a live session, an ACTIVE account, current terms consent and onboarding step `GENDER` with role `USER`. The transaction shares the legal-publication lock, then locks the account and session, so publication or account/session changes cannot bypass these checks. It saves gender and next step together and appends one `GENDER_SET` audit event. An audit failure rolls back the entire write.

Success returns `200 { "session": ... }`. Female advances to `ROLE` (screen 05); Male advances to `PROFILE` (screen 06), retaining role `USER`. This follows PRD screen 04 and the existing UI. Gender selection grants no host privileges. Repeating the same gender returns the current session without resetting later progress or appending another audit event. A different value returns 409 `USER_GENDER_LOCKED`. Missing current terms on a first confirmation returns 403 `LEGAL_ACCEPTANCE_REQUIRED`; an inconsistent legacy state (advanced onboarding with unset gender) returns 409 `USER_ONBOARDING_STATE_INVALID` for explicit reconciliation.

`GET /v1/users/me` currently returns the account fields needed for gender re-entry: `id`, `gender` (explicitly null before confirmation), `phone_masked`, nullable `nickname` and `avatar_url`, `role`, `status`, `onboarding_step`, and `created_at`. Identity comes only from the authenticated session. The full phone, hashes and tokens are never returned. Full profile fields such as birth date, languages and state will be added with the profile slice; this response does not invent those values.

Flutter uses the generated transport for both operations, locks the confirmed selection immediately, reloads the stored gender after a cross-device conflict, and resumes through the current session. A new legal gate during confirmation reloads the session and opens terms. Role-selection and profile-saving APIs remain separate work. Basic Profile options are implemented below.

## Basic Profile options

`GET /v1/profile/options` serves the form metadata to active signed-in USER and HOST accounts. It returns `nickname.max_length=20`, `date_of_birth.min_age=18`, `date_of_birth.max_age=100`, spoken-language selection limits of 1–5, 12 language choices and 36 state/UT choices. It requires the usual bearer/device/app headers, inherits rate limits and sends `Cache-Control: no-store`. It makes no account changes.

Labels follow the highest-weight supported `Accept-Language` entry, preserving equal-weight order, accepting regional prefixes for `en`, `hi`, `kn`, `ta` or `te`, and falling back to English when none match. `Content-Language` and `Vary` make that choice explicit. Codes remain the existing app catalogue identifiers across languages; they are project identifiers and are not renamed by this change. The backend owns the versioned catalogue in `modules/users/domain/profile-options.catalogue.ts`, including reusable product limits for the future profile-write validators. Production never imports the mock server or test fixtures. The [Ministry of Home Affairs UT reference](https://www.mha.gov.in/union-territories-divisions) supports maintenance of the territory list. No new dependency, secret or database migration is needed.

The response omits the optional `avatar` and `referral` rules while upload/referral services are unavailable. Flutter keeps the avatar upload action disabled and hides the referral row. Options load through the generated client; invalid required metadata still enters the existing form error/retry state. This removes the initial 404 on the Basic Profile screen. Until limits load, nickname entry is disabled. Metadata failures show a Retry action; an in-flight retry keeps the error visible, announces loading and blocks duplicate taps. Picker and submit handlers dismiss the keyboard after tap completion. Nickname checking (`POST /users/nickname/check`) and saving (`POST /users/profile`) remain unimplemented; loading options does not complete profile setup or enforce DOB on a profile write.

## Verification

```sh
pnpm backend:test
make check
make mobile-check
```

Backend tests create disposable databases using the configured migration role and remove them afterwards. They use unique Valkey prefixes and fake SMS. Tests include migration repetition and preservation, constraints, role permissions, concurrent OTP consumption, refresh races, replay, budgets, timeout handling, persistent consent, publication races, localization, ETags, gender immutability/concurrency and actual response-schema validation. The test run regenerates the OpenAPI contract and Dart transport, so CI can compare them with the committed files.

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
