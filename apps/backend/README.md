# Dilki backend

## Verification video processing

`pnpm backend:dev` builds and starts both the API and background worker. Keep both running: uploaded videos remain queued until the worker processes them. Production runs the existing `start` and `worker` entrypoints as separate supervised processes.

The mobile app prepares each recording before review as H.264/AAC MP4, with a 2,000,000-byte maximum and identifying metadata removed. It signs the checksum of those prepared bytes, uploads to private quarantine, calls `POST /v1/uploads/{id}/complete`, then polls the asset until processing finishes. Completion accepts a bodyless POST; callers must not label an empty body as JSON. A successful storage PUT is reused when completion is retried.

The verification worker verifies size/checksum, scans the source for malware, and runs bounded FFmpeg decoding/re-encoding. It accepts the existing H.264/AAC and Android H.264/AMR-NB camera formats, normalizes orientation into pixels, emits H.264/AAC with one video and one audio track, strips identifying metadata and chapters, enforces the 2 MB output cap, and checks that the full recording was preserved. FFmpeg and ffprobe must be installed. The output is scanned again before publication. Local/test scanning uses the existing deterministic stub; production requires ClamAV and fails closed when scanning is unavailable.

Camera input may contain dropped frames, including 8–10 fps recordings from the emulator. Input validation accepts 5–60 fps while retaining the existing duration, dimensions, codec and audio checks. FFmpeg normalizes published video to 30 fps, and final validation still requires at least 15 fps. Local preparation and publication therefore enforce frame-rate requirements at the appropriate stage.

New objects use `verification-videos/<asset-id>.mp4` inside the dedicated private `R2_VERIFICATION_BUCKET`. Existing `verification/` objects remain readable and purgeable. Local development uses the same prefixes under the private media root. The database stores the object key, normalized checksum/size/dimensions and processing state; `source_sha256` retains the uploaded-byte checksum. It never stores an expiring delivery URL as the permanent reference.

The owner-only review CLI and authenticated admin API generate fresh, short-lived reviewer locations through `StorageProvider.reviewerLocation`. Remote URLs expire after at most five minutes and never outlive the seven-day deletion deadline after either review decision. Pending reviews have no decision-based expiry. Raw quarantine bytes are removed after successful processing, and retention preserves review/account evidence while deleting media. This workflow does not make verification videos public.

The [Next.js admin workspace](../admin/README.md) adds email/password and Resend email OTP authentication, an overview, and the host verification queue at `/admin/v1`. It uses a separate restricted PostgreSQL login and opaque admin sessions. Admin configuration is optional; unavailable configuration never grants access. The existing mobile role cannot read admin credentials or write review decisions. Approval preserves host onboarding and terms requirements. Follow the admin README to provision the separate login, grant access, bootstrap an account, and configure email delivery.

The authentication, legal-consent, profile, avatar-upload and female-host-onboarding slices run on NestJS/Fastify, PostgreSQL and Valkey. They implement OTP send/verify, token refresh, logout, session retrieval, device registration, versioned legal documents and consent, permanent gender selection, profile setup, private verification video, human review, host activation, dashboard readiness, startup config and health endpoints. Other feature files reserve the later API slices described in the [catalogue](../../docs/engineering/api-guidelines.md).

Host dashboard availability requires additive migration `202611280004_host_presence_ownership`. Apply migrations before deploying this backend. Availability responses carry device ownership, expiry/server timestamps, and a lease generation. Renewals (`renew: true` with `online: true` and `lease_id`) can only extend the owning device's active lease; preferences never renew it. Shell summaries expose the host discovery ID and return null for unavailable earnings; host stats explicitly return `available: false`. [Dashboard lifecycle and rollback details](../../docs/engineering/host-onboarding-completion.md#host-dashboard-and-discovery).

Host discovery now lists available online hosts by their most recent Online transition, followed by busy and offline hosts. Apply `202612030001_discovery_online_recency` first. Heartbeats do not promote hosts. [Ordering, cursor compatibility, measured query costs and rollback](../../docs/engineering/discovery-ranking.md).

JWT-required API routes use a separate coarse pre-authentication IP budget (`PROTECTED_REQUESTS_PER_IP_PER_MIN`, default 1200/minute) so shared LAN/NAT clients and discovery photos do not spend the public endpoint quota. Public/authentication and admin routes retain `PUBLIC_REQUESTS_PER_IP_PER_MIN` (default 60), even with an untrusted bearer header. Live JWT/session validation and account checks still precede the unchanged per-user limits: general API 120/minute, discovery photos 600/minute and call polling 90/minute. Call polling also retains its separate coarse IP limit of 600/minute. The protected IP budget is an abuse ceiling, not a production capacity guarantee; tune it using measured shared-IP traffic. The local TCP relay presents its clients as loopback, making quota separation important for development as well as shared networks.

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
| POST | `/v1/users/nickname/check` |
| POST | `/v1/users/role` |
| POST | `/v1/users/profile` |
| POST | `/v1/users/permissions` |
| GET | `/v1/shell/summary` |
| GET | `/v1/home` |
| GET | `/v1/hosts` |
| GET | `/v1/hosts/presence` |
| GET | `/v1/wallet/offer` |
| POST | `/v1/uploads/sign` |
| POST | `/v1/uploads/{id}/complete` |
| GET | `/v1/uploads/{id}` |
| GET | `/v1/verification/script-languages` |
| GET | `/v1/verification/challenge` |
| POST | `/v1/host/verification` |
| GET | `/v1/host/verification/status` |
| GET, POST | `/v1/host/languages` |
| GET | `/v1/host/tutorial` |
| POST | `/v1/host/terms/accept` |
| GET, POST | `/v1/host/availability` |
| GET | `/v1/host/stats` |

App requests send `X-Device-Id`, `X-App-Version` and `Accept-Language`. OTP verification includes matching device metadata in its body. Successful OTP verification returns the token pair and the required account/legal/onboarding state. Public legal document reads also work without app/device headers, so signed-out links can load. Profile saving, permissions completion, avatar upload, host onboarding, and the post-onboarding shell/home bootstrap routes are implemented below. Live host discovery, calls, and ledger-backed earnings remain separate slices.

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

Migrations intentionally publish no legal content. For the authorized local test, use the explicit owner-only command below. It accepts only local/test settings, requires a loopback migration URL, refuses to replace existing unrelated publications, and is idempotent.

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

`GET /v1/users/me` currently returns the account fields needed for gender re-entry: `id`, `gender` (explicitly null before confirmation), `phone_masked`, nullable `nickname` and `avatar_url`, `role`, `status`, `onboarding_step`, and `created_at`. Identity comes only from the authenticated session. The full phone, hashes and tokens are never returned. The profile slice adds nullable date_of_birth, state, intended_role and avatar identifiers, plus languages; values remain unset until profile completion.

Flutter uses the generated transport for both operations, locks the confirmed selection immediately, reloads the stored gender after a cross-device conflict, and resumes through the current session. A new legal gate during confirmation reloads the session and opens terms. Role-intent selection and profile saving are implemented in the profile slice below. Basic Profile options are implemented below.

## Basic Profile options

`GET /v1/profile/options` serves the form metadata to active signed-in USER and HOST accounts. It returns `nickname.max_length=20`, `date_of_birth.min_age=18`, `date_of_birth.max_age=100`, spoken-language selection limits of 1–5, 12 language choices and 36 state/UT choices. It requires the usual bearer/device/app headers, inherits rate limits and sends `Cache-Control: no-store`. It makes no account changes.

Labels follow the highest-weight supported `Accept-Language` entry, preserving equal-weight order, accepting regional prefixes for `en`, `hi`, `kn`, `ta` or `te`, and falling back to English when none match. `Content-Language` and `Vary` make that choice explicit. Codes remain the existing app catalogue identifiers across languages; they are project identifiers and are not renamed by this change. The backend owns the versioned catalogue in `modules/users/domain/profile-options.catalogue.ts`, including reusable product limits for the future profile-write validators. Production never imports the mock server or test fixtures. The [Ministry of Home Affairs UT reference](https://www.mha.gov.in/union-territories-divisions) supports maintenance of the territory list. No new dependency, secret or database migration is needed.

The response includes avatar input/output limits and ten preset URLs matching the confirmed account gender. Flutter enables camera, gallery and character selection. Referral rules remain omitted while referral services are unavailable, so the referral row stays hidden. Options load through the generated client; invalid required metadata still enters the existing form error/retry state. This removes the initial 404 on the Basic Profile screen. Until limits load, nickname entry is disabled. Metadata failures show a Retry action; an in-flight retry keeps the error visible, announces loading and blocks duplicate taps. Picker and submit handlers dismiss the keyboard after tap completion. Nickname checking (`POST /users/nickname/check`) and saving (`POST /users/profile`) enforce the profile rules described below; loading options itself never changes account state.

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

## Profile completion and permanent avatar URLs

Apply forward migrations `202611260008_profile_media`, `202611260009_media_cleanup`, `202611260010_private_avatar_rls` and `202611260011_remove_live_photo_and_onboarding_permissions` before starting API and worker. They preserve existing accounts, gender, sessions and legal evidence, migrate any `LIVE_PHOTO` rows to `PERMISSIONS`, backfill numeric `users.public_id`, and add per-device permission flags. The application requires the new columns at startup. Roll back application code without dropping profile/media records or underage hashes.

`POST /v1/users/nickname/check` accepts `{ "nickname": "Aarav_22" }`, returns an empty 204 and never changes the account. Authentication, live account checks and rate limits apply. The shared policy trims and NFC-normalizes input, counts at most 20 grapheme clusters, allows Unicode letters/marks/decimal digits, spaces and underscores, rejects invisible/control characters and applies versioned token-based profanity/contact rules. Five contact digits, including separated/non-ASCII digits, are rejected. Names are not unique. Rejections use 422 `PROFILE_NICKNAME_INVALID` or `PROFILE_NICKNAME_REJECTED` with `details.fields`. The initial profanity dictionary is intentionally explicit and versioned; expand it with reviewed multilingual abuse evidence rather than claiming exhaustive automated detection.

`POST /v1/users/profile` accepts `nickname`, `date_of_birth` (`YYYY-MM-DD`), `state`, optional 1–5 distinct supported `languages`, and either optional `avatar_upload_id` or `avatar_preset_id`. Profile Setup collects languages in inline pills for Kannada, Hindi, Telugu and Tamil. The wire field remains optional for older clients; omission preserves existing selections and never invents a default. These field names follow the existing app. Referral metadata remains hidden; a supplied referral code grants no reward and does not block setup. The server revalidates profile fields and current terms/account/session inside the transaction. Uploaded avatars must be owned AVATAR assets in APPROVED state. Presets are twenty fixed IDs, `v1-male-01` through `v1-male-10` and `v1-female-01` through `v1-female-10`. `GET /profile/options` provides limits, confirmed avatar.gender and only the ten matching catalogue URLs. Before gender confirmation its catalogue is empty. Profile saving rejects opposite-gender preset IDs; personal photo uploads remain available for both genders.

Success returns 200 `{ "session": ... }`. Adult USER accounts advance to `PERMISSIONS` (screen 12); host intent or existing HOST accounts advance to `HOST_VERIFICATION`. `POST /users/permissions` saves per-device `camera`, `microphone`, and `notifications` flags and advances `PERMISSIONS` to `DONE` (Home screen 13, served alongside `GET /shell/summary`, `GET /home`, `GET /hosts`, `GET /hosts/presence`, and `GET /wallet/offer`). `POST /users/role { "role": "USER" | "HOST" }` records female onboarding intent and advances ROLE to PROFILE. It never grants HOST privileges. The optional session `intended_role` controls onboarding presentation. A choice can change while profile setup remains unfinished. Completed-profile retries preserve progress and append no duplicate completion audit event. Profile/session/audit writes commit together. The app follows the returned session, including new terms and underage gates.

Age is calculated on the `Asia/Kolkata` (IST) calendar date. Under-18 requests commit `UNDERAGE_BLOCKED` and a phone-keyed HMAC hold in `underage_blocks` retained for 12 months (blocking re-login/re-registration until expiry or back-office unblock via `pnpm --filter @dilki/backend underage:unblock <user-uuid>`), return that restricted session, and create no profile or stored DOB. Dates more than 100 years old or invalid dates return validation errors. `GET /users/me` now includes the signed-in account's profile fields and selected avatar identifiers; it still omits full phone and hashes.

### Avatar upload contract

1. `POST /uploads/sign` with `{ "purpose": "AVATAR", "content_type": "image/jpeg", "size_bytes": 12345, "sha256": "<64 lowercase hex characters>" }`. Allowed formats are JPEG, PNG and static WebP. Input is at most **5,000,000 bytes**; signing is limited to 20 requests/account/hour. It returns 201 with `upload_id`, `method: PUT`, `url`, exact required `headers`, `expires_in: 300` and `expires_at`.
2. PUT the bytes using the returned headers and a separate HTTP client with no API bearer token. R2 signatures cover Content-Type, exact Content-Length and If-None-Match, preventing in-place overwrite while an object exists. The local emulator uses an HMAC ticket and an endpoint with a 5 MB route/body limit. Normal JSON endpoints retain their 100 KB body limit. Completion and processing verify actual object size/checksum independently.
3. `POST /uploads/{id}/complete` verifies ownership and storage, rechecks the live account/session, and durably marks the asset UPLOADED. It returns 202. Missing bytes return 409; invalid files never become selectable.
4. Run the existing worker entrypoint. PostgreSQL asset rows are the durable queue: SKIP LOCKED claims, expiring leases, bounded retries and compare-and-set completion avoid a database/queue dual-write gap. Work is idempotent after crashes. `GET /uploads/{id}` is the owner's status source: PENDING_UPLOAD, UPLOADED, SCANNING, APPROVED, REJECTED, NEEDS_REVIEW or DELETED. Only APPROVED returns a delivery URL. The app maps these states and polls with bounded delay.
5. ClamAV scans original bytes. An isolated child process checks format, limits input to 20 MP, rejects animation/truncation, corrects orientation, crops square, strips source EXIF/GPS/ICC/XMP metadata, and creates sRGB WebP up to 512×512. It has a 15-second timeout, bounded output and limited JS heap; deploy the worker with OS/container memory and CPU limits as well, since native allocations are outside the JS heap. Output targets 40–100 KB with a strict **100,000-byte ceiling**. Valid smaller results are not padded. Vision SafeSearch moderates the sanitized output. Incomplete/failed scans stay private; borderline content enters NEEDS_REVIEW. This slice has no admin approval bypass.
6. Only approved output becomes readable by its owner. Profile saving attaches the selected asset; worker completion never overwrites a user's choice. Raw uploads remain in a **separate private quarantine bucket**; sanitized personal photos are stored in a persistent private avatar bucket. Cleanup removes abandoned/rejected/finished originals, tracks completed cleanup to prevent starvation, and retains borderline originals for up to seven days. Configure a matching seven-day quarantine bucket lifecycle as a backstop. Published profile images and presets are not included in expiry cleanup.

**Profile image URLs never contain an expiry or signature.** Shared presets use one immutable CDN object per catalogue ID, reused by every account. Browsing the carousel loads bundled previews and saves account-scoped IDs locally; account identity is resolved once per open controller, and no upload, profile save or catalogue request runs per swipe. Complete Setup sends only the selected preset ID.

Personal images use a permanent `GET /v1/uploads/{id}/image` API URL. The route requires the owner's live bearer/device session and reads sanitized bytes from `R2_AVATAR_BUCKET`; it never redirects to a signed URL. Responses use `Cache-Control: private, no-store`. The generated client streams these bytes through refreshing authenticated transport; setup restoration, account settings, home headers and the drawer use it. Anonymous access, cross-account reads and the former public `/media/avatars/...` route are denied. Public `/media/presets/...` URLs remain immutable and shared.

PostgreSQL RLS on `media_assets` denies unscoped runtime reads and writes. Request transactions bind the verified user ID using transaction-local settings. Trusted server workers explicitly bind their worker context; neither context is accepted from request input or returned to clients. Transaction-local settings reset before a pooled connection is reused. The migration owner retains administrative access. Stop old API/worker binaries before applying migration 010, then start this revision; old unscoped binaries fail closed. Preserve rows, RLS and private objects during rollback; a rollback build must retain the private reader and transaction bindings.

New uploads require three distinct buckets: temporary private quarantine, persistent private avatars, and public shared presets. The quarantine lifecycle must never cover sanitized avatar objects. Before upgrading an environment containing previously public personal images, copy those objects to the private avatar bucket, verify the copies, update stored delivery URLs to the permanent authenticated endpoint, remove the former public copies and purge their CDN cache. A SQL migration cannot retract bytes already cached by a public CDN.

### Local and production operation

Local/test defaults use disk storage and deterministic scanner/moderation fakes. The fake scanner recognizes the EICAR marker for tests; it is not a production malware engine. Production/staging reject local storage or fake scanner/moderation. Set `MEDIA_STORAGE_DRIVER=r2`, `MEDIA_SCANNER=clamav`, `MEDIA_MODERATION=vision`, stable HTTPS `MEDIA_API_BASE_URL` and `MEDIA_PUBLIC_BASE_URL`, R2 endpoint/bucket-scoped credentials, and ClamAV connection settings from `.env.example`. Use distinct private quarantine, persistent private avatar and public preset buckets. Set `R2_AVATAR_BUCKET` to the private avatar bucket, with public access disabled. Enable Vision and configure Application Default Credentials for the worker. Run ClamAV on a private network with current signature updates and health monitoring; scanner failure never approves a file. R2/CDN provisioning and external service credentials are deployment requirements, not created by local tests.

The twenty generated portraits live in `packages/media/avatars`; identical bundled previews live in `apps/mobile/assets/avatars`. Their generation prompts and hashes are recorded in `packages/media/avatar-manifest.json`. After configuring real storage, publish the immutable preset objects before exposing catalogue selection:

```sh
pnpm backend:build
pnpm --filter @dilki/backend migrate
pnpm --filter @dilki/backend media:publish-presets
pnpm --filter @dilki/backend worker
```

Local preset reads use the checked-in shared assets directly. Android emulator defaults use `10.0.2.2:8080`; use a reachable stable origin for physical phones or iOS simulators. Keep `.local/media` across local API restarts. The Flutter picker checks input size, decoder checks dimensions before allocating pixels, and client compression reduces bandwidth. Server processing remains authoritative. Failed uploads retain a retryable preview and block completion until uploaded, replaced or removed. Presets submit catalogue IDs without uploading image bytes.

Verification includes real image re-encoding/metadata inspection, byte caps, MIME/checksum spoofing, ownership, unsigned/expired tickets, overwrite protection, scanner outages, concurrent jobs/completion, transactional profile retries, legal/account gates, host intent and underage persistence. Live R2, ClamAV signature freshness and Vision credentials require deployment smoke checks; local fakes cannot prove those external services.

Avatar drafts are saved as account-scoped asset/preset IDs on the device. Reopening setup restores approved uploads through the owner-only status endpoint and a bounded metadata-free preview, or loads a bundled preset. Writes are serialized; a late restore cannot replace a newer selection. Explicit removal and successful profile completion clear the draft. No nickname or DOB is persisted by nickname checking or this draft cache. Local draft persistence is best effort when device storage is unavailable.

## Female user and host onboarding

Migration `202611260013_host_onboarding` adds host challenges, applications, profiles and immutable reviewer evidence. Apply it before starting this API. Female users choosing Explore as User keep the existing profile, permissions and user-home flow. Choosing Host saves intent only: the account remains USER through recording, host language selection and review. An approved applicant becomes HOST/DONE only after accepting the current host terms with at least one confirmed host language. Session responses derive `host_onboarding.stage` from the saved application, languages and current consent, including after restart or a new host-terms publication.

Verification uses `GET /verification/challenge?language=en`, then shared upload signing with purpose `HOST_VERIFICATION_VIDEO`, `content_type=video/mp4`, `size_bytes` and SHA-256. Complete the upload and poll its status before submitting `{ asset_id, challenge_id, method: "VIDEO" }` to `POST /host/verification`. Clips remain private; `/uploads/{id}/image` never serves verification video. The worker requires FFmpeg and `ffprobe` on PATH. It checks size/checksum and malware, then normalizes bounded H.264/AAC or Android H.264/AMR-NB camera input (5–60 fps) to a private MP4 no larger than 2 MB. Published output remains H.264/AAC with audio and video durations of 14–16.5 seconds, 720p minimum, 1920 px maximum dimension and 15–60 fps. Media APPROVED means technically validated and ready for human review; it does not approve the host.

Challenges expire after 30 minutes. Local retakes reuse a challenge. Successful duplicate submissions reuse the same application and consume no extra attempt. Limits are five submissions per India calendar day and three rejection decisions in a rolling 30 days. Permanent rejection prevents reapplication. The worker records SLA warning/breach markers at 90 minutes and two hours and emits structured logs. Foreground review screens poll every 30 seconds and refresh on resume; push delivery is not part of this slice.

Human review currently uses the owner-only CLI below. It requires MIGRATE_DATABASE_URL with the dilki_owner role. Runtime app credentials cannot update decisions or write reviewer evidence. `show` records a view and returns a local private file path or a five-minute signed R2 URL. The reviewer must inspect the clip and spoken challenge before deciding. An authenticated admin web UI is a separate integration.

```sh
pnpm backend:build
pnpm --filter @dilki/backend migrate
pnpm --filter @dilki/backend legal:seed:local
pnpm --filter @dilki/backend host:review retention-preview
pnpm --filter @dilki/backend worker
```

Run the API separately with `pnpm --filter @dilki/backend start`. In another terminal, use:

```sh
pnpm --filter @dilki/backend host:review list
pnpm --filter @dilki/backend host:review show <application-uuid> <reviewer-id>
pnpm --filter @dilki/backend host:review decide <application-uuid> <reviewer-id> APPROVED
pnpm --filter @dilki/backend host:review decide <application-uuid> <reviewer-id> REJECTED POOR_LIGHTING
```

`legal:seed:local` publishes clearly marked local host terms alongside existing sample documents. Production migrations publish no legal content. Publish approved `host_terms` and translations through the existing owner publication process. Tutorial sections come from that current document, with English fallback. Host terms use string versions and acceptance records the device, hashed IP and time. Generic `POST /legal/accept` cannot activate a host; use `POST /host/terms/accept`.

For R2, provision a fourth, separate private bucket and set `R2_VERIFICATION_BUCKET`; public access must remain disabled. Verification videos are deleted seven elapsed days after the review decision, including approvals, rejections and permanent rejections. Pending review media remains available; unsubmitted uploads expire after 24 hours. Cleanup and video publication coordinate through processing leases and row locks. Retain the additive tables and consent/review evidence during application rollback. [ADR-0004](../../docs/adr/0004-verification-video-retention.md) supersedes the earlier 90-day policy.

Apply additive migration `202611260014_verification_media_retention` before starting the updated API or worker. It adds nullable `media_assets.purged_at` completion evidence without modifying existing media, reviews, host roles or consent. Before enabling the new cleanup worker, preview eligible existing data:

```sh
pnpm --filter @dilki/backend host:review retention-preview
```

This owner-only command is read-only. It reports reviewed/unsubmitted counts and up to 20 sample IDs, statuses and deadlines; it never returns video locations or deletes bytes. Existing reviewed videos older than seven days become eligible when the updated worker starts. Reviewer `show` refuses expired media even before cleanup, and R2 playback signatures last at most five minutes or the remaining retention window, whichever is shorter. Its `expires_at` reports signed-link expiry; `deletion_due_at` reports the separate retention deadline. Local file paths have no signed-link expiry.

The worker checks every minute and processes up to 100 eligible files per run, oldest deadline first. It marks expired media inaccessible, deletes both original and processed objects, and sets `purged_at` only after confirmed deletion. Partial failures retain object keys, release the purge lease, and retry after five minutes. Connect `VERIFICATION_PURGE_RETRY` and `VERIFICATION_RETENTION_OVERDUE` errors to deployment monitoring; successful completion emits `VERIFICATION_MEDIA_PURGED`. Alert if cleanup is more than five minutes overdue or the worker stops reporting. A DELETED status alone is not proof of physical deletion.

Before production rollout, inspect the private bucket, replication/export destinations and backup policy. Remove or expire older versions and copies against the same review-based deadline; do not retain verification videos in a longer-lived backup. Do not set a blanket seven-day upload-age lifecycle on pending reviews. Publish revised privacy and host terms as new legal-document versions through the existing owner process. Local tests and disk-storage checks do not validate live R2 lifecycle or backup settings. Roll back code without dropping completion/review evidence; already deleted video cannot be recovered, and a published seven-day promise must not silently revert to 90 days.

Activated hosts enter the dashboard offline. Going online requires current host terms, confirmed languages, reported camera/microphone/notification permissions and at least one enabled call channel. Flutter synchronizes current device permission flags through the existing permissions endpoint. Online leases last 45 seconds and the active app renews them every 15 seconds, including across host-tab navigation. Backgrounding stops renewal; resuming reads the current server state. New-host dashboard activity is zero until call and ledger services supply activity. Calls, historical earnings, payouts, host profile editing and admin web review are separate slices.

## Host discovery and shared profile photos

Apply migrations `202611280003_host_discovery` and `202611280004_discovery_query_indexes` before deploying the API. It adds the `discovery_hosts` view, a pagination index, and a SELECT-only avatar RLS policy. Eligibility requires an ACTIVE HOST account, completed profile/onboarding, activation, confirmed languages, latest approved verification, and acceptance of current user and host terms. Discovery, public profiles, presence, and shared photo reads use the same view. Offline hosts remain discoverable.

`GET /v1/hosts` accepts `category`, `mode`, comma-separated language codes, and an opaque cursor bound to those filters. It returns 20 hosts per page ordered by activation time and UUID descending. Language selection matches any selected code; displayed languages and states follow `Accept-Language`. `POPULAR` and `NEW` share this stable order until ranking data exists. `NEARBY` is unavailable. `GET /v1/hosts/filters` returns the language catalog. `GET /v1/hosts/:id` returns the real public profile; unavailable statistics and prices are null, and unsupported favorite/chat actions are disabled.

`GET /v1/hosts/:id/photo` serves the currently selected approved avatar to every active authenticated platform account, including hosts and accounts still onboarding. It uses a transaction-local viewer identity, never worker access or the target host's owner identity. The SELECT-only policy shares only that eligible host's selected AVATAR asset. Existing upload/status APIs remain owner-only, and verification videos, unselected photos, rejected uploads, and other users' personal media remain private. Preset avatars use the same delivery endpoint. Responses are WebP with `private, no-store`; Flutter rebases only recognized host-photo paths onto its configured authenticated API, streams at most 100,000 bytes, and never forwards credentials to external image origins. A session-scoped in-memory LRU holds at most 100 photos for five minutes, survives tab navigation and session metadata refreshes, and clears on sign-out or account-status changes. Failed fetches are not retained in that cache; pull-to-refresh and visible-screen resume also retry failed photo providers. Host photo requests have a separate `HOST_PHOTO_REQUESTS_PER_USER_PER_MIN` budget (default 600), so image traffic cannot exhaust the general authenticated API budget (default 120). HTTP responses remain `private, no-store` and every network read rechecks eligibility.

`GET /v1/hosts/presence` accepts up to 50 distinct UUIDs, normalizes whitespace/casing, and returns ONLINE or OFFLINE under canonical lowercase keys. An omitted or empty ID list returns an empty presence map; malformed IDs are rejected. Missing or ineligible hosts return OFFLINE. A live 45-second database lease determines status; no expiry worker is required. Flutter batches larger feeds, polls home/profile every 15 seconds while visible, pauses in background, and refreshes on resume. Cached feeds display Offline badges. With successful polling, an explicit Offline change appears within 15 seconds and a lost heartbeat within approximately 60 seconds of the last renewal.

Flutter renders discovery cards as inset portraits with a progressive navy fade and blur, white host details, outlined language chips, and overlaid call/message controls. The [approved card reference](../../docs/engineering/images/home-host-card-approved.png) defines the layout; its second host is illustrative. The feed lazily builds nearby cards. Card height adapts to keep two cards above Quick Match on standard phone viewports without banners/notices; banners, notices and larger text retain taller cards, and smaller screens scroll. Feed message actions follow `chat_enabled` (false until chat integration is available). The floating action respects the bottom navigation safe area. Portraits and labels remain API-backed; test-only two-host renders are exported under `apps/mobile/build/previews/` by `flutter test --dart-define=WRITE_HOST_PREVIEWS=true test/unit/host_overlay_layout_test.dart`; ordinary test runs do not write previews.

Both migrations preserve existing data and owner/worker policies. The follow-up migration keeps the keyset pair on `host_profiles` and makes the viewer UUID check indexable; it changes neither eligibility nor response shape. Deploy the migration first, then API and mobile changes. Application rollback can retain the additive view, index, and SELECT policy. To revoke shared reads, roll back the new API first, then drop only `media_host_avatar_read`; keep the existing owner/worker policies and media data.


### Quick Match

`POST /v1/calls/quick-match` accepts `{ "mode": "voice", "languages": ["kn", "hi"] }` with a UUID `Idempotency-Key`. It prefers any requested language, falls back to another available host, and atomically allocates the same real call lifecycle as `POST /v1/calls`. `POST /v1/calls/quick-match/{attempt}/cancel` safely cancels in-flight or completed allocation attempts. Existing local/test admission and Safety checks remain enforced. Apply `202612030002_quick_match_attempts` before starting the new backend. See the [Quick Match contract and rollout](../../docs/engineering/quick-match.md) for retry, cancellation, retention and measured cost details.
