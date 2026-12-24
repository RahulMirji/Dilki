# Remote developer-team TEST server

## Unified server billing cutover — 24 December 2026 UTC

The owner replaced fund-age tariffs with current published pricing for every wallet and confirmed that active calls retain their starting version. [ADR-0006](../adr/0006-server-pricing-unified-wallets.md) supersedes the legacy-fund behavior in the dated records below. New calls now use database version 3 at **10 diamonds/minute voice** and **60/minute video**, regardless of fund origin. Existing funded chat blocks retain their version; new blocks select current publication. Optional client pricing UUIDs cannot select cheaper prices or block a server-selected tariff.

The backend fixes the observed PostgreSQL deadlock by taking all wallet-notification recipient user locks in UUID order before foreign-key inserts and the chat event-order lock. Final call settlement closes a recent server-verified media interval at hangup, under the existing three-second observation bound. Unknown long gaps remain uncharged. No historical call was repriced or backcharged.

### Deployment and preservation

The tested source commit is `2a25164b`; all 1,132 allowlisted image inputs matched that source. The deployed image is `dilki/backend:test-server-billing-9dd11625767d`, image ID `sha256:7d36cac814ad885b4fc1f5792ddb6ff1cd96742d4cc75b83122963ac4ca73c21`. The image context SHA-256 is `9dd11625767d236af5b400ee97418d1f5b3c59afd0f92614e3801bc7a037d8ef`.

A verified preflight dump was copied privately off-server before changes. A session-held paid-admission lock and zero-active-call check preceded temporary HTTP 503 maintenance. API/worker stopped for a second checked dump and migration `202612240001_unified_spending_funds`; 53 migrations are now applied. Before/after fingerprints match for balances, holds, users, mobile/admin sessions, authentication hashes, orders, journals/lines, calls, usage, messages, chat billing, blocks, and delivery earnings. The separate reviewer stack and runtime provider settings are unchanged. The migration adds a commercial audit of the old funding metadata, then clears only obsolete partitions. Exact balances remain **3,600** and **435,900** subunits, or **12** and **1,453** diamonds. No hold remains.

The first attempt stopped before migration when Caddy's service user could not read its root-only configuration. Reload now uses `root:caddy` mode `0640`; the cutover writer preserves that service-readable mode. The original configuration contents were restored after verified maintenance. An early rollback restarted the original API without changing the database. The successful retry opened traffic only after preservation and health checks passed. Sensitive environment files remain root-only.

The owner's existing admin now has `finance_read` and `pricing_write`; granting pricing access added an audit event and preserved passwords, auth versions, and sessions. Reload the existing Commerce page to edit displayed diamond/rupee amounts and publish with a reason. Each publication records its actor and previous version. A publication orders against new call/block admission; active calls continue their starting voice/video and host-earning rates. No GitHub secret or mobile rebuild is required.

### Verification and limits

All **543 backend tests pass locally**, with no skips; repository checks, dependency audit, and deterministic contracts pass. The independent KVM financial gate passes **201 tests** across calls, chat, wallets, pricing, host earnings, and authenticated admin operations. Regressions cover final-second settlement, exact 60-second voice/video debits of 10/60 diamonds, stale/absent client hints, mixed historical funds, late capture, migration preservation, publication ordering, active-call snapshots, delivered chat blocks, funding cutoff, idempotency, and the notification/call lock race.

A broader KVM runtime run passed **542 of 543** checks. Its sole failure occurs while generating a rotated video fixture: packaged FFmpeg 5 does not recognize the test's `-display_rotation:v:0` input option. That test fails before the normalization function runs; it passes with the newer local/CI toolchain. This limitation is recorded rather than reported as a green full KVM suite. Billing tests do not depend on that fixture.

Authenticated public HTTPS requests using both existing wallet sessions return **10/60** quotes and matching host-card/profile prices, preserve the balances above, and report no active calls. The public admin API stays 404, and private unauthenticated admin access stays 401. These checks do not place calls or create sessions. Post-deploy checks show no new database deadlocks, no unbalanced journals, no ended-call holds, and no API/worker restart or OOM.

The existing profile ARM64 APK remains **49,743,727 bytes**, SHA-256 `16f6e20c6d4e0f7581f269407296650f6c441e19b8e2a7bc8b43bd5c18ffc0f7`. A fresh public download matches it. No app data or session was reset. Automated media observations use isolated test fixtures; a fresh two-device billing/media acceptance remains for the owner before client handoff. Razorpay remains TEST; previously deferred withdrawals and new-photo moderation are not enabled by this change.

Receipts, source archive, logs, and cutover backups are under `/opt/dilki/releases/server-billing-9dd11625767d/`, with protected off-server evidence under `/Users/apple/.local/share/dilki/hostinger-test/server-billing-9dd11625767d/`. Disposable local PostgreSQL/Valkey and KVM test containers were removed; the Mac admin, SSH tunnel, APK server, original workspace, and stopped local VM were preserved. Follow the ADR rollback boundary: preserve subsequent financial activity and use a compatible forward fix instead of restoring an old database.

## Published host-card and profile prices — 24 December 2026 UTC

The owner clarified that the voice/video buttons must show the latest published prices regardless of an existing wallet's legacy balance. Discovery and host profiles now select the active database tariff for their listed `voice_rate` and `video_rate`. KVM returns **10/min voice** and **60/min video** on both responses. The mobile card already renders these API fields, so this change requires no APK rebuild or reinstall and introduces no hardcoded mobile prices.

Account-eligible billing quotes remain separate at `/wallet/pricing`, and call admission still checks the accepted version before charging. Existing funds, reservations and historical usage were not converted or repriced. The regression reproduces the original 1/min card against a published 10/min tariff, then verifies current card/profile prices alongside the original legacy quote and actual legacy call billing. All **136 focused call, wallet and MVP tests** pass with disposable PostgreSQL/Valkey, plus repository checks. Two earlier broader runs exposed intermittent existing millisecond reporting/deadline assertions; the final complete focused run passes without changing those tests or their production code.

The deployed image is `dilki/backend:test-display-cd2c51121416`, image ID `sha256:731a52a4fd5d069c41a61ac35bd32bb277c7b51141ffdedcb4ff3fedd5e0b5c9`. A verified database backup and a zero-active-call check preceded replacement of API/worker. Runtime settings, active pricing version 3, ledger state, users, mobile/admin sessions, migrations and the isolated reviewer stack matched before and after deployment. Authenticated public HTTPS verifies the card/profile display, separate billing quote and new catalog. After an app resume refreshed the feed, the existing staging emulator visibly shows **10/min voice** and **60/min video**, retaining its **20.52-diamond** balance and login. The installed artifact still matches the shared APK. The host's real availability remains authoritative; an offline host keeps disabled call controls.

The deployment receipt and rollback backup are under `/opt/dilki/releases/published-price-display-cd2c51121416/`, with protected off-server copies under `/Users/apple/.local/share/dilki/hostinger-test/published-price-display-cd2c51121416/`. Restore the backup's `stack.env` and recreate API/worker through `/opt/dilki/compose/dc` to return to the previous image. Keep current financial data and pricing publication intact; no database restore is needed for this display rollback.

## MVP pricing publication — 24 December 2026 UTC

The owner identified that the updated business rules were already implemented while KVM still exposed the original development catalog. Read-only auditing confirmed the MVP implementation from commit `ae67f0fe` was merged through PR #52 into `origin/dev` and was present in the deployed image. No newer unpushed pricing implementation was found across local branches, existing worktrees or stashes. The missing rollout step was database publication, not an APK rebuild.

After verifying a fresh PostgreSQL backup and zero active paid calls, the existing `publish-mvp-pricing.js` command ran in a one-shot container with the migration connection and `APP_ENV=test`. KVM now has active pricing version **3**, policy `WHOLE_DIAMOND_SECONDS`: voice **10 diamonds/minute**, video **60/minute**, and **one diamond per four delivered paid messages** after ten free outgoing messages per IST day. Independent host earnings are 148/700 paise per voice/video minute and ten paise per completed chat block. All twelve selected packages are published, starting at 200 diamonds for ₹49 and ending at 35,000 for ₹5,949. Ultimate contains 25,000 diamonds for ₹4,275.

Ledger balances/reservations, journals/lines, users, mobile/admin session IDs and all 52 migrations matched before and after publication. No service restart or account reset was required. The existing spending account retains **6,155 legacy subunits** under the prior version. Its eligible call rates can therefore remain **1/3 diamonds per minute**, even while the Store offers the new catalog. New purchases fund the new partition; the existing service-selection rule spends eligible legacy funds first. Use a fresh caller account with a new TEST recharge to exercise the new tariff immediately. Never relabel existing funds or rewrite historical orders to change that display.

Prices are server-driven: runtime selects immutable database pricing versions, the discovery API returns account-eligible `voice_rate`/`video_rate`, and the mobile host card renders those response fields. MVP constants are used by the one-time publication script, not as runtime mobile price fallbacks. Call/chat admission checks the accepted pricing version again inside its database transaction. Current runtime pricing reads query PostgreSQL directly; a fixed five- or ten-minute pricing cache has not been implemented. The app's offline feed stores earlier real responses and is separate from authoritative billing. A future display cache must preserve account/funding/version boundaries and keep accepted-price validation fresh.

The verified database dump, before-state fingerprint, publication log and receipt are under `/opt/dilki/releases/mvp-pricing-20261224T064059Z/`, with protected off-server copies under `/Users/apple/.local/share/dilki/hostinger-test/mvp-pricing-20261224T064059Z/`. Publication records one `MVP_PRICING_PUBLISHED` audit event. Rollback requires deliberate compatible pricing publication while preserving new-policy funds and historical snapshots; do not restore the pre-publication database over subsequent financial activity.

## Mac APK download and KVM admin access — 24 December 2026 UTC

The existing staging APK is also available over the Mac's private LAN. Select its flavor explicitly; the default remains the local Dev APK:

```sh
VOICE_APK_FLAVOR=staging infra/scripts/voice-local.sh apk
```

The helper prints `http://<Mac-LAN-IP>:8091/apk`. The phone must use the same Wi-Fi, and the Mac/download process must remain running. The served staging artifact remains **49,743,727 bytes** and matches the installed emulator APK. This APK connects directly to KVM HTTPS; the Mac's local backend VM is not required. The public HTTPS download remains the alternative for remote testers.

The existing admin UI now connects to KVM through an SSH tunnel bound only to `127.0.0.1:18080`, forwarding to the KVM API's loopback port 8080. Its ignored server-only configuration uses `ADMIN_API_URL=http://127.0.0.1:18080`. Build and run the admin app with the repository's Node version; the current Mac service listens only on `127.0.0.1:3000`. Open its configured base path followed by `/login`. Keep the tunnel and admin service running while reviewing. The public API domain still returns 404 for `/admin/v1/*`.

KVM previously had no admin account. Owner-authorized provisioning copied only the existing owner's email, name and Argon2id password hash into a new remote admin account. The password is unchanged; local admin sessions and OTP challenges were not copied. The separate `dilki_admin` database login passes the application's restricted-role startup check. The account has host video review, financial KYC review, Users read and finance read capabilities. User mutation/deletion, pricing changes and payout operations remain unavailable to this account. Existing real email-provider configuration supplies login OTPs; end-to-end delivery awaits the owner's sign-in. No password or OTP bypass was introduced.

Host application videos appear under `/kyc`; financial identity submissions appear separately under `/financial-kyc`. At verification, KVM had **one pending host video application**, zero financial KYC submissions, two mobile users and two preserved mobile sessions. Approval remains the reviewer's action. Host video approval still requires the applicant to finish languages and host terms before activation. Financial KYC and withdrawals retain the existing provider gates described below.

The verified database dump, prior/current private backend environment and deployment receipt are under `/opt/dilki/releases/admin-access-20261224T055610Z/`. Protected off-server copies are under `/Users/apple/.local/share/dilki/hostinger-test/admin-access-20261224T055610Z/`. Only API/worker were recreated after checking for active calls. The image, all unrelated runtime values, migrations, ledger records, existing mobile sessions and isolated reviewer stack were preserved. The local VM was used only for a read-only owner-account export and returned to its previous stopped state.

To disable this admin connection, restore `backend.env.before` from that backup as `/opt/dilki/env/backend.env`, then recreate API/worker through `/opt/dilki/compose/dc`. This leaves application data and the newly provisioned restricted account intact; database recovery is a separate deliberate operation. The Mac download server, admin server and tunnel have PID/log records in the active checkout's ignored `.local/lan-admin/` directory.

## Public TEST client access — 24 December 2026 UTC

The owner authorized new remote testers to register directly and exercise the complete TEST wallet, chat and calling flows. The current KVM image is `dilki/backend:test-public-2d15206811dc`, image ID `sha256:58055a9040c99f6297b70b96be35a34e2f775f7de2f7f2d718961e743bc010b7`. This supersedes the six-phone admission configuration recorded below. The API remains at `https://api-stg.dilki.in/v1` and RTC signaling at `wss://rtc-stg.dilki.in`.

`TEST_PUBLIC_ACCESS_ENABLED=true` requires `APP_ENV=test`, real `two_factor` SMS, team phone admission off, and Razorpay TEST collection credentials. Production/staging environments, fake OTP, live collection keys and simulated payout modes fail startup with this option. OTP budgets, normal onboarding, legal consent, account restrictions, block checks and host verification remain active. Any supported Indian mobile number may register with real SMS; the normal user must finish onboarding before accessing wallet or chat.

`WALLET_ENABLED=true` automatically admits current and future authenticated TEST accounts without UUID-list updates. New accounts receive no starting credit. Existing recharge, capture, duplicate-event, reservation and settlement logic remains authoritative. Both chat and calls use the TEST paid pool; `LOCAL_CHAT_ENABLED=false` and `LOCAL_VOICE_CALLS_ENABLED=false` keep the separate free-test modes off. Retained RTC credentials enable paid TEST calls. Quick Match queries eligible hosts directly for the public TEST pool while preserving presence, channel, block and busy checks. Chat lists, requests and unread queries remain scoped to the owning thread participant. Paid-call capacity remains five concurrent calls. TEST promotions are enabled against the existing campaign configuration.

The owner confirmed that RazorpayX TEST credentials are not yet available and requested enabling the other features first. `PAYOUTS_MODE=disabled` and `PAYOUTS_DISPATCH_ENABLED=false` remain in effect. No simulated withdrawal provider was substituted. An approved, genuinely onboarded host must still complete verification, accept host terms, select channels and go online before another tester can place a call. At activation the KVM database contained one completed normal user and zero hosts.

### Client APK distribution

The verified private [staging APK](https://api-stg.dilki.in/downloads/dilki-staging.apk) is served by Caddy from `/opt/dilki/public/downloads/dilki-staging.apk`. It is the existing `in.dilki.mobile.stg` profile ARM64 build: **49,743,727 bytes**, SHA-256 `16f6e20c6d4e0f7581f269407296650f6c441e19b8e2a7bc8b43bd5c18ffc0f7`. A full HTTPS download matches the checked and installed artifact; range requests return the APK content type. This distribution uses no second Play listing and works independently of the Mac.

### Storage and moderation

Uploaded files currently use actual private KVM filesystem storage at `/opt/dilki/data/media`, mounted into API/worker as `/var/lib/dilki/media`. No R2 or Google Cloud storage bucket is configured. Upload tickets remain time-limited; personal media is served through authenticated application routes. Shared preset avatars are already available.

ClamAV remains real and enabled. New avatar moderation uses the Google Vision adapter, which still lacks active project billing and a server identity authorized for Vision. Read-only billing inspection found all three visible billing accounts closed. Billing is needed for the photo-safety service; it is separate from disk storage. No automatic moderation approval was enabled. RazorpayX setup, independent off-server media backups and durable production object storage remain separate prerequisites.

### Validation and rollback

All **539 backend tests** pass with disposable PostgreSQL/Valkey, including real HTTP public signup, automatic account admission, owned chat lists/requests/unread counts and paid Quick Match block/offline checks. The dependency audit and repository checks pass. Authenticated public HTTPS requests against the real signed-in user's existing session return 200 for wallet store/balance, chat, active-call admission, home and hosts; the catalogue contains 12 packages. The chat WebSocket completes `auth.ok` through public WSS. This diagnostic creates or rotates no session. The emulator's wallet Retry action now displays the recharge catalogue.

The verified pre-activation database dump and configuration backup are at `/opt/dilki/releases/team-api-2d15206811dc/backup-20261224T052807Z`; the same release directory contains `public-test-activation.json`. Protected off-server copies are under `/Users/apple/.local/share/dilki/hostinger-test/public-test-2d15206811dc/`. All 52 migrations, the existing KVM user/session, and the isolated reviewer's user/three sessions were preserved. Restore the backup's Caddy configuration first, then its backend/stack environment files and API/worker image to return to the previous restricted team mode. Database recovery is a separate deliberate action. Live payments, physical two-device media and FCM delivery are not established by these API checks.

## Team API activation — 23 December 2026 UTC

The team app now reaches the real Hostinger backend at `https://api-stg.dilki.in/v1`. The [team Caddy configuration](../../infra/stack/caddy/Caddyfile.test.team) forwards `/v1/*` and chat's `/ws` to the loopback API on port 8080. LiveKit signaling stays at `wss://rtc-stg.dilki.in`. The [staging app configuration](../../apps/mobile/env/staging.json) already selects this API.

The owner approved team admission for all six phone numbers present in the existing local database. `TEST_TEAM_ACCESS_ENABLED=true` and `TEST_TEAM_PHONE_HASHES` restrict OTP send/verify, session authentication and refresh to those phones. Each hash uses the remote server's existing phone-hash key. Private phone exports and hash values stay outside Git. Admission requires `APP_ENV=test` and the real `two_factor` SMS provider. Unknown phones receive HTTP 403 with `TEAM_ACCESS_REQUIRED`. The existing OTP budgets and trusted-loopback proxy configuration also apply.

The current image, refreshed on 24 December 2026 UTC, is `dilki/backend:test-team-e60917914de9`, image ID `sha256:ce2eb274e3c18dcaa889b8cb1505fedeb197bcd26c2cf466fc7c49c11dd55778`. It includes the audited `mysql2` 3.25.0 dependency and all 20 immutable avatar presets needed by onboarding. The owner also approved copying the current published local legal documents into the remote test database. The copied versions are terms `3.2-diamonds`, privacy `2.1`, community guidelines `1.4` and host terms `1.0`, including the existing English/Hindi terms translations.

The activation preserves the existing 52 migrations. The team database had zero users and sessions before and after deployment. The isolated reviewer services retain their existing database and sessions on loopback port 18081. Public requests on `api-stg.dilki.in` now use team admission and real SMS. A fresh team login creates an account in the remote database and follows normal onboarding.

Validation passes 497 backend tests with disposable PostgreSQL 17 and Valkey, Node 24 and UTC. The app's generated Dart transport and startup/legal parsers pass against the public HTTPS endpoint. Readiness reports PostgreSQL and Valkey healthy. All 20 public avatar responses match the repository bytes. External checks confirm that ports 5432, 6379, 8080, 18081 and 3310 remain closed. Real handset SMS sign-in, FCM delivery and two-device media still require acceptance. Wallet, calling admission and payouts retain their staged enablement steps.

### Updating team admission

Read the approved E.164 phones from the owner's private source, compute their hashes with the existing remote `PHONE_HASH_KEY`, and replace the private `TEST_TEAM_PHONE_HASHES` setting. Preserve `TEST_TEAM_ACCESS_ENABLED=true`. Recreate only API and worker with `/opt/dilki/compose/dc --profile backend up -d --no-deps --wait api worker`, then check readiness and an excluded phone's HTTP 403 response. Recheck existing sessions after removing a phone because session and refresh admission use this same list.

Before changing the active proxy, validate `Caddyfile.test.team`, the guarded API image and its actual runtime admission configuration. The maintenance [bootstrap configuration](../../infra/stack/caddy/Caddyfile.test) remains available for closed setup.

### Rollback

The latest deployment receipt and verified database dump are stored under `/opt/dilki/releases/team-api-e60917914de9/`. Its backup is `backup-20261224T042811Z`, which restores the previous guarded team image. Restore and reload the selected backup's Caddy configuration first, then restore its backend/stack environment files and recreate API/worker.

The initial pre-team backup remains at `/opt/dilki/releases/team-api-77c7f32f8f37/backup-20261223T204208Z`. Use that configuration when returning to the closed bootstrap state. Restoring its Caddy configuration first closes the team proxy before starting the older backend. Keep PostgreSQL, Valkey, LiveKit, provider credentials and signing files in place. Protected off-server copies of both deployments are available under `/Users/apple/.local/share/dilki/hostinger-test/`. Database dumps support a separate, deliberate data-recovery procedure.

## Bootstrap record

## Purpose and boundary

The owner subsequently authorized a separate [staging Firebase project and signed AAB](04-staging-firebase.md). The server now uses `dilki-staging` with Android package `in.dilki.mobile.stg`; older development-project notes below describe the initial bootstrap. Google billing remains disabled and public application routes remain closed.

This is the owner-authorized remote internal-testing environment on Hostinger KVM 2, India, at `62.72.13.62`. It is separate from the Mac's local database and from the future public production environment. The backend uses `APP_ENV=test`; this configuration does not enable live payments or production admission.

The checkout is on `codex/android-production-readiness`, based on reviewed `origin/dev` at `8228e147d5f3795207a5f69d48d8925688f19251`. Application source is unchanged by this infrastructure bootstrap. The original working folder's unrelated edits, local database, account sessions, existing APK and upload keystore remain preserved.

## Deployment files

- [Backend Dockerfile](../../infra/backend/Dockerfile): pinned Node 24.17.0 and pnpm 11.25.0, frozen lockfile, Prisma generation, TypeScript build, non-root runtime and FFmpeg/FFprobe for verification videos. Runtime ownership must allow the `node` user to read the migrations. The image build checks that the migration directory is accessible.
- [Build-context allowlist](../../infra/backend/Dockerfile.dockerignore): only selected source files and package manifests enter the Docker context. Environment files, signing material, local data and provider credentials are excluded.
- [Base stack](../../infra/stack/compose.yaml) and [TEST override](../../infra/stack/compose.test.yaml): PostgreSQL and Valkey on loopback, optional `voice` and `backend` profiles, persistent host data and bounded container memory.
- [Bootstrap Caddyfile](../../infra/stack/caddy/Caddyfile.test): trusted HTTPS for both test subdomains, LiveKit signaling proxy, and an explicit HTTP 503 maintenance response for all application routes. That maintenance response is not application readiness.

On the host, use `/opt/dilki/compose/dc`; it selects the correct environment override and preserves per-service configuration hashes. `infra/scripts/deploy.sh` deploys the base services and configuration, not the backend image or database migrations. Keep existing data and secrets when repeating a deployment.

## Host and private state

Ubuntu 24.04 LTS runs Docker Engine and Compose from Docker's official repository, Caddy from its official stable repository, Fail2ban, unattended security updates, Monarx and ClamAV. SSH password authentication is disabled; key authentication was verified after hardening. Automatic reboots are disabled. Root's console password remains available for provider-console recovery.

The firewall allows TCP 22, 80, 443 and 7881, plus UDP 7882 and 3478. PostgreSQL 5432, Valkey 6379, backend 8080 and ClamAV 3310 bind only to loopback. LiveKit 7880 is blocked externally and exposed through Caddy on HTTPS instead. Caddy's HTTP/3 UDP listener is not opened. TURN/UDP is enabled; TURN/TLS on 443 remains pending and must not be claimed as tested.

Private configuration lives under `/opt/dilki/env` with a root-only parent directory. `stack.env` contains distinct database/Valkey passwords and the backend image tag. `backend.env` contains only runtime database credentials and selected provider settings; `migrate.env` contains the owner connection for the one-shot migration container. Docker's `--env-file` takes literal values, so do not surround the migration URL with quotes. Compose's runtime environment file uses its own dotenv parsing.

The API and worker share a new ES256 authentication key pair, the remote-only RTC credentials and `/opt/dilki/data/media`. They do not receive the migration URL or the mobile upload keystore. The private JWT and RTC files are mounted read-only for UID/GID 1000. Media is writable only by that application identity. A protected local backup lives at `/Users/apple/.local/share/dilki/hostinger-test`; never commit or paste its contents.

Database backups are under `/opt/dilki/backups`. A backup was created before the first migration attempt. Off-server automated backups, restore acceptance and a VPS reboot acceptance test remain required before public release.

## Application configuration and remaining gates

The remote API binds to `127.0.0.1:8080`. Caddy keeps application routes closed while dependencies and team admission are completed. App Check is off only within this isolated TEST instance; do not expose these authentication routes publicly without explicit team access controls or completed attestation.

SMS uses the existing real 2Factor configuration. Razorpay uses the existing `rzp_test_` collection credentials. This bootstrap has not sent an SMS or created a payment. Wallet admission, free calling/chat allowlists, outbound delivery and payouts remain disabled. No simulated payout or automatic media-approval adapter is enabled.

Media uses actual private VPS filesystem storage for this TEST instance, real ClamAV scanning and the real Google Vision adapter. Production still requires the separately configured R2 buckets and lifecycle policies. Vision cannot moderate uploads until its API, project billing and a suitable server identity are ready.

The current Android developer package is `in.dilki.mobile.dev`, registered to Firebase/Google Cloud project `dilki-development`. That project is already named in the existing backend and Android client configuration. It is not a new project created for this VPS. Initial read-only inspection found Firebase messaging enabled, Vision disabled and billing disabled. The owner subsequently chose to skip the billing setup and continue FCM independently. [FCM is available at no cost on Spark](https://firebase.google.com/pricing); [Vision requires project billing](https://cloud.google.com/vision/docs/setup).

TEST call/chat push is now enabled. A protected service-account credential was created for the existing `dilki-call-push` identity, after verifying that its only project role is `roles/firebasecloudmessaging.admin`. No new project role was granted. The credential is backed up outside the repository and mounted read-only into the worker only, at `/run/dilki/fcm-service-account.json`, through `GOOGLE_APPLICATION_CREDENTIALS`. Its absence fails the worker mount rather than creating a directory in place of the credential. The server's authenticated FCM HTTP v1 request passed with `validate_only=true`, which delivers no notification. Real Android foreground/background delivery remains pending a registered-device test. Google billing remains disabled and Vision is deferred; uploads are not automatically approved as a substitute.

Use separate Firebase projects for release environments. The final production Android package, production Firebase client and Play listing still need deliberate setup before the first public-package upload. See [Firebase environment guidance](https://firebase.google.com/docs/projects/dev-workflows/general-best-practices).

## Verification requirements

The deployed backend image is `dilki/backend:test-52eaafb4-vps2`, image ID `sha256:7b84c6e4c865165dddd10fc4a2dc27a1ba2fc51b952804c9915f2acd291b697c`. All 52 migrations are applied to the fresh remote database, which has zero user rows. The non-root API is healthy and its loopback readiness response is `{"status":"ok","checks":{"postgres":"ok","valkey":"ok"}}`. The worker initializes with zero error lines; both application containers have zero restarts. The runtime database role can connect and cannot create tables. FFmpeg and FFprobe run in the image. Public application routes still return maintenance HTTP 503.

Before claiming the API is deployed, verify all 52 repository migrations are applied and the actual non-root API returns PostgreSQL and Valkey readiness on loopback. Prisma's successful exit alone is insufficient: its CLI can report no migrations when image permissions hide the migration directory. Check the worker's running state and logs separately.

Infrastructure checks already passed trusted TLS for both subdomains, rejection of anonymous RTC administrative calls, authenticated temporary room creation/listing/deletion, authenticated WSS signaling, a STUN response on UDP 3478, clean-stream ClamAV scanning and detection of the standard EICAR antivirus test stream. Database/cache/signaling ports were checked externally and were unreachable. These checks do not prove two-device media, TURN relay allocation, TURN/TLS fallback, push delivery or payment completion.

Repository validation uses `make check`, including merged Compose configuration, shell checks, documentation links, workflow validation and the secret scan. Provider credentials remain outside the source tree and build context.
