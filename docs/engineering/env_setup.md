# Dilki: Environment Setup (Local, Staging, Prod)

| Field | Value |
|---|---|
| Status | Draft v0.2 for review (updated 2026-10-09: PR #3 review follow-up). **Documentation phase:** the local environment has not been set up and no command in this document has been run |
| Companion docs | `architecture.md` (design), `launch_phase.md` (schedule), `PRD.md` (features) |
| Rule | Commands, prices and tool versions are from memory or searches. Verify at setup time. Replace every `UPPER_CASE` placeholder |
| Secrets | Never commit secrets. Local secrets live in a git-ignored `.env.local`; staging and prod secrets live in Secret Manager |

---

## 1. Strategy

### 1.1 The three environments

| | Local | Staging | Prod |
|---|---|---|---|
| Purpose | Daily development, tests | Beta, store review accounts, sandbox payments, rehearsal of releases | Real users |
| Runs on | Docker Compose on your Mac | GCP project `dilki-stg` | GCP project `dilki-prod` |
| Cost | ₹0 | Paid from the GCP trial credit, about $15–30/month | Paid from trial credit, then about ₹10–13K/month |
| Exists from | Now | About Nov 23 (planned) | About Dec 7 (before the proposed Dec 10 store submission) |
| Data | Seed data, disposable | Fake hosts and test users, resettable | Real, backed up |
| Flutter flavor | `dev` | `staging` | `prod` |

There is no shared cloud "development" environment: local Docker is the development environment, and the `dev` Git branch deploys to staging. The project owner's brief calls the `dev` target the "development environment", so this naming is **Open** until confirmed (`tasks.md` T-12).

### 1.2 Parity rules
1. The same container images run everywhere. Only environment variables and secrets differ.
2. Behavior differences are config switches (drivers), never code branches by environment name. See §7.
3. Migrations are the same SQL files in all environments and run before deploys.
4. No prod data in staging or local. Staging never uses live payment, SMS or store keys.
5. Separate Firebase projects, LiveKit projects, Redis databases and secrets per environment.
6. Staging builds install side by side with prod builds (different app IDs).
7. A release goes local → staging → prod by promoting the same image digest (§8).

### 1.3 Identifiers (the domain is bought; the cloud project names are still plans)

| Item | Local (`dev`) | Staging | Prod |
|---|---|---|---|
| Android `applicationId` / iOS bundle ID | `in.dilki.mobile.dev` | `in.dilki.mobile.stg` | `in.dilki.mobile` |
| Firebase project | `dilki-dev` (Spark) plus Auth Emulator | `dilki-stg` (Blaze) | `dilki-prod` (Blaze) |
| API base URL | `http://localhost:8080` (Android emulator `http://10.0.2.2:8080`) | `https://api-stg.dilki.in` | `https://api.dilki.in` |
| Admin URL | `http://localhost:5173` | `https://admin-stg.dilki.in` | `https://admin.dilki.in` |
| CDN base URL | `http://localhost:9000/dilki-local-public` | `https://cdn-stg.dilki.in` | `https://cdn.dilki.in` |

**The domain is `dilki.in`. Confirm the app IDs in this table before the first TestFlight or Play upload (about Nov 23).** App IDs cannot be changed after a store release. Nothing is set up on the domain for these hosts yet: DNS has no records for `api`, `api-stg`, `admin`, `cdn` or `links` (checked on 20 Nov). Mail for the domain is hosted at Titan; whether the `support@` and `grievance@` mailboxes exist has not been checked.

---

## 2. Calendar and cost control

| Date | Action |
|---|---|
| Oct 9 | Create Firebase project `dilki-dev` (Spark). Start Apple and Google developer accounts. Start production OTP registration on the Indian DLT system (**Not Started** until someone initiates it, `tasks.md` T-04) |
| Oct 19 (proposed) | Local stack running for everyone (`make up`), after the local storage replacement is verified (`tasks.md` T-06) |
| By Nov 10 | Confirm the payment card works for international online payments. **Do not sign up for the GCP free trial yet: signing up starts the trial clock (about 90 days)** |
| Nov 15 (proposed) | Select the production SMS provider (Indian provider; Firebase Phone Auth is development-only) from quotes and test sends |
| Nov 16 (proposed) | Project owner verifies Google's upgrade and credit-retention policy (`tasks.md` T-08) |
| Nov 23 (planned) | Activate the GCP free-trial credit (about $300), subject to eligibility and successful activation. Create `dilki-stg`, run the bootstrap (§5), deploy, create Firebase `dilki-stg`, ship first beta builds |
| Dec 7 | Create `dilki-prod` (§6) so the store-review build has a live backend before the proposed Dec 10 submission |
| Jan 15 | Review credit remaining in Billing. Decide the post-trial plan after the policy in T-08 is verified |
| Trial end | The trial period is about 90 days from activation. Upgrade timing is decided after T-08; this document assumes nothing about unused credit after an upgrade |

Cost checks (weekly):
- Billing reports in the Cloud Console; budget alerts at $50, $150 and $250 (account budget of $300).
- Look for leftovers: `gcloud run services list`, `gcloud sql instances list`, `gcloud compute instances list` (should be empty), `gcloud storage buckets list`.
- The credit does not cover LiveKit, Upstash, SMS providers, Apple/Google fees or the domain. Planned LiveKit spend: paid Ship plan, about $50/month, not purchased (`tasks.md` T-07).

---

## 3. Machine setup (macOS)

### 3.1 Tools

| Tool | Used for | Install |
|---|---|---|
| Xcode + command line tools | iOS builds, simulators | App Store; then `xcode-select --install` and `sudo xcodebuild -license accept` |
| CocoaPods | iOS dependencies | `brew install cocoapods` |
| Android Studio | Android SDK, emulator | `brew install --cask android-studio` (use its bundled JDK) |
| Docker runtime | Local services | OrbStack: `brew install --cask orbstack`, or Docker Desktop: `brew install --cask docker` |
| Node (via fnm) + pnpm | API, worker, admin | `brew install fnm`; `fnm install --lts`; `corepack enable` |
| Flutter (via FVM) | Mobile app | `brew tap leoafarias/fvm && brew install fvm`; then `fvm install stable` |
| uv | Python for the moderation service | `brew install uv` |
| Google Cloud CLI | Deploy, bootstrap | `brew install --cask google-cloud-sdk` |
| Firebase CLI | Emulators, hosting | `npm install -g firebase-tools` |
| FlutterFire CLI | Firebase config for Flutter | `dart pub global activate flutterfire_cli` |
| Fastlane | Store uploads | `brew install fastlane` |
| k6 | Load tests | `brew install k6` |
| LiveKit CLI (`lk`) | Token tests, load tests | `brew install livekit-cli` |
| cloudflared | HTTPS tunnel to localhost for webhooks and real-device tests | `brew install cloudflared` |
| Utilities | Scripts | `brew install git gh jq make` |

One-shot install (after Xcode and Android Studio):

```bash
brew install cocoapods fnm uv fastlane k6 livekit-cli cloudflared git gh jq make
brew install --cask orbstack google-cloud-sdk
brew tap leoafarias/fvm && brew install fvm
fnm install --lts && corepack enable
npm install -g firebase-tools
dart pub global activate flutterfire_cli
```

### 3.2 Sign-ins and checks

```bash
gh auth login
gcloud auth login
gcloud auth application-default login     # lets local code use your Google identity (no key files)
firebase login
fvm install stable && fvm flutter doctor -v
docker version && node -v && pnpm -v && uv --version
```

### 3.3 Devices
- Two real phones at minimum: one iPhone (CallKit and VoIP push cannot be tested on the simulator) and one Android.
- Register the iPhone in the Apple Developer account; enable Developer Mode on both phones.
- Android: create an upload keystore once, store it in the password manager, and enroll in Play App Signing.

### 3.4 First run

```bash
git clone GIT_URL dilki && cd dilki
pnpm install
cp .env.example .env.local        # fill the few non-default values
make up                           # starts Docker services
make migrate && make seed
make api                          # NestJS on :8080 (hot reload)
cd apps/mobile && fvm flutter pub get && fvm flutter run --flavor dev --dart-define-from-file=env/dev.json
```

---

## 4. Local environment

### 4.1 Services (Docker Compose)

| Service | Image | Ports | Purpose |
|---|---|---|---|
| `postgres` | `postgres:16` | 5432 | Database `dilki`; volume `pgdata` |
| `redis` | `redis:7` | 6379 | Locks, presence, rate limits, pub/sub |
| `fake-gcs` (proposed, pending verification) | `fsouza/fake-gcs-server` | 4443 | Local object storage emulating Google Cloud Storage; buckets `dilki-local-quarantine`, `dilki-local-private`, `dilki-local-public`. Replaces the unavailable MinIO images (§4.1.1) |
| `livekit` | `livekit/livekit-server` | 7880 (ws), 7881 (tcp), 7882/udp | SFU in dev mode (keys `devkey` / `secret`) |
| `auth-emulator` | Firebase Emulator Suite (run with `firebase emulators:start --only auth`) | 9099 | Phone auth with local test codes, no SMS. **Not yet part of the compose file or `make up`** (Open, `tasks.md` T-18) |
| `moderation` (profile) | built from `apps/moderation` | 8090 | Frame scoring; optional |

The API (`:8080`), worker loops, and admin (`:5173`) run on the host with hot reload by default. A `--profile app` option runs them in containers for a close-to-prod check.

Illustrative `docker-compose.yml` (not run; every `<PIN_AT_SETUP>` must be replaced with a verified digest, see §4.1.1):

```yaml
services:
  postgres:
    image: postgres:16@sha256:<PIN_AT_SETUP>
    environment:
      POSTGRES_USER: dilki
      POSTGRES_PASSWORD: dilki
      POSTGRES_DB: dilki
    ports: ["5432:5432"]
    volumes: ["pgdata:/var/lib/postgresql/data"]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U dilki"]
      interval: 5s
      retries: 10
  redis:
    image: redis:7@sha256:<PIN_AT_SETUP>
    ports: ["6379:6379"]
  fake-gcs:
    image: fsouza/fake-gcs-server@sha256:<PIN_AT_SETUP>
    # Flags below are a starting point; verify against the image documentation at setup.
    command: ["-scheme", "http", "-port", "4443", "-external-url", "http://localhost:4443", "-backend", "filesystem", "-filesystem-root", "/data"]
    ports: ["4443:4443"]
    volumes: ["./infra/local/gcs:/data"]   # each sub-folder is a bucket: dilki-local-quarantine, dilki-local-private, dilki-local-public
  livekit:
    image: livekit/livekit-server@sha256:<PIN_AT_SETUP>
    command: --dev --bind 0.0.0.0
    ports: ["7880:7880", "7881:7881", "7882:7882/udp"]
volumes:
  pgdata:
```

For a real phone on the same Wi-Fi, add `--node-ip YOUR_LAN_IP` to the LiveKit command so media can reach your Mac.

### 4.1.1 Local object storage: finding, options and recommendation

**Finding (PR #3 review F-02).** The earlier draft used `minio/minio` and `minio/mc`. On 2026-10-09 the Docker Hub API returned HTTP 404 for both repositories, and the `minio/minio` GitHub repository was archived with its last push on 2026-04-24. Third-party reports say the Docker Hub repositories were deleted on 2026-09-11 and that the community edition was archived in April 2026. Treat these reports as needing re-verification at setup. Nothing has been installed or run. **Status: replacement not yet verified or approved** (`tasks.md` T-06).

**Requirements** (from `architecture.md` §9.2, §9.3, §11):
1. The `gcs` driver for quarantine and private buckets: V4 signed URLs and GCS resumable upload sessions, because the 15 MB host-verification video upload is the riskiest path.
2. The `s3` driver for the public bucket (Cloudflare R2 is S3-compatible): presigned PUT and GET.
3. Runs on Apple Silicon and x86; maintained; a license the project can accept; small footprint; image pinned by digest.
4. Lifecycle rules are not needed locally (unit tests and staging cover them).

| Option | Covers | Pros | Cons and unknowns (all unverified until the T-06 check) |
|---|---|---|---|
| `fake-gcs-server` | GCS API emulation, including resumable uploads | Matches the production `gcs` driver for the highest-risk path; single small container; preloads buckets from folders | Does not cover the `s3` driver. Signed URLs are accepted but signature validation fidelity is unclear; project issues report small differences from real GCS in resumable status handling. License and arm64 image to check |
| SeaweedFS | S3 API | Open-source, listed as a MinIO alternative | More components than a single binary; S3 feature coverage and presigned URL behavior to check; license to check |
| Garage | S3 API | Lightweight, designed for self-hosting | Needs cluster layout bootstrap; S3 feature coverage (presigned URLs, multipart) to check; AGPL license to review |
| RustFS | S3 API | Positioned as a MinIO drop-in | New project; maturity and license to check |
| MinIO built from source | S3 API | Familiar | Archived: no security fixes. **Not recommended** |
| Real cloud buckets (GCS and R2 free tiers) for development | Both drivers, real behavior | Highest fidelity | Needs network and cloud credentials; breaks offline work; may incur cost |

**Recommendation (proposed, not final).** Use `fake-gcs-server` as the single local object store, with `STORAGE_DRIVER=gcs` for the quarantine and private buckets and `STORAGE_DRIVER_PUBLIC=gcs` for the public bucket locally. This matches production behavior for the riskiest path without a second storage container. The `s3` driver (used for R2) is then covered by unit tests with a mocked S3 client and by a real test against R2 on staging. If the team later wants offline `s3` tests, add Garage or SeaweedFS as an optional compose profile after verifying it. Trade-off: the production `s3` code path is not exercised locally.

**Setup changes required.** (a) Remove the MinIO services and the `miniodata` volume (done in the illustrative compose above). (b) Add `infra/local/gcs/<bucket>/.gitkeep` folders so the emulator preloads the three buckets. (c) Set `STORAGE_EMULATOR_HOST=http://localhost:4443` for the API and worker (Google's client libraries honor it). (d) Replace the `S3_ENDPOINT` variable with `STORAGE_DRIVER_PUBLIC` (see §4.2).

**Verification before approval (owner TBD, target before the local setup milestone M2).** Run a resumable upload of a 15 MB file with the intended client path; test a signed PUT and GET; confirm an arm64 image and the license; record the verified image digests. If any check fails, fall back to the next option in the table.

**Image pinning.** Every image (`postgres:16`, `redis:7`, `livekit/livekit-server`, `fsouza/fake-gcs-server`) must be pinned by immutable digest (`image: name@sha256:<digest>`). Obtain the digest at setup with `docker buildx imagetools inspect name:tag`, record the tag in a comment, and review it when updating. No digest is recorded in this document because none has been verified.

### 4.2 Local configuration (`.env.local`)

| Variable | Local value | Notes |
|---|---|---|
| `APP_ENV` | `local` | |
| `ROLE` | `all` | API + worker loops in one process |
| `DATABASE_URL` | `postgresql://dilki:dilki@localhost:5432/dilki` | |
| `REDIS_URL` | `redis://localhost:6379` | |
| `STORAGE_DRIVER` | `gcs` (against the emulator) | Proposed, pending T-06. Staging/prod: `gcs` for private buckets |
| `STORAGE_DRIVER_PUBLIC` | `gcs` (emulator) | Staging/prod: `s3` (Cloudflare R2) |
| `STORAGE_EMULATOR_HOST` | `http://localhost:4443` | Honored by Google's storage client libraries |
| `BUCKET_QUARANTINE` / `BUCKET_PRIVATE` / `BUCKET_PUBLIC` | `dilki-local-quarantine` / `-private` / `-public` | |
| `CDN_BASE_URL` | `http://localhost:4443/storage/v1/b/dilki-local-public/o` | Objects are read with `?alt=media` (proposed; built by the storage driver) |
| `LIVEKIT_URL` | `ws://localhost:7880` (phones: `ws://LAN_IP:7880`) | |
| `LIVEKIT_API_KEY` / `LIVEKIT_API_SECRET` | `devkey` / `secret` | Dev-mode defaults |
| `OTP_PROVIDER` | `firebase` | Development only; uses the Auth Emulator. Production uses `sms` |
| `FIREBASE_AUTH_EMULATOR_HOST` | `localhost:9099` | Makes `firebase-admin` accept emulator tokens |
| `APP_CHECK_ENFORCE` | `false` | Debug provider on devices |
| `KMS_DRIVER` | `local` | Envelope key from an env var, never used outside local |
| `MODERATION_DRIVER` | `stub` | `vision` and the real model in staging/prod |
| `IAP_MODE` | `mock` | Fake verifier accepting test receipts |
| `EDGE_SECRET_REQUIRED` | `false` | |
| `SENTRY_DSN` | empty | |

### 4.3 Make targets

| Target | Action |
|---|---|
| `make up` / `make down` | Start / stop Compose services |
| `make reset` | Wipe volumes, migrate, seed (local only) |
| `make migrate` | Apply SQL migrations |
| `make seed` | Insert seed data |
| `make api` / `make worker` / `make admin` | Run each app with hot reload |
| `make auth-emulator` | Start the Firebase Auth Emulator |
| `make test` / `make lint` | Run tests / linters |
| `make openapi` | Regenerate the OpenAPI spec and Dart/TypeScript clients |
| `make tunnel` | `cloudflared tunnel --url http://localhost:8080` for HTTPS and webhooks |
| `make logs` | Follow Compose logs |

Seed data: a few test users (phone numbers `+91 99999 00001` to `00010`, matching Auth Emulator test numbers), several verified hosts with rates and languages, wallets with diamonds, bundles, `remote_config` defaults (rates, commission, chat quota), feature flags, legal documents (versions 1), an admin user.

### 4.4 Running the Flutter `dev` flavor

| Target device | API base URL | Notes |
|---|---|---|
| Android emulator | `http://10.0.2.2:8080` | Auth Emulator host `10.0.2.2:9099` |
| iOS simulator | `http://localhost:8080` | |
| Real phone, same Wi-Fi | `http://LAN_IP:8080` | Allow the Mac firewall; `ws://LAN_IP:7880` for LiveKit |
| Real phone, any network | HTTPS from `make tunnel` | Needed to receive webhooks or test off Wi-Fi |

Cleartext HTTP is allowed only in the `dev` flavor manifest and iOS ATS exception.

### 4.5 What works locally

| Works locally | Needs staging or real services |
|---|---|
| OTP login (Auth Emulator), profile, uploads (GCS emulator, once verified), feed, ranking, matching, calls (local LiveKit), billing ticks and ledger, chat, reports, admin | Real SMS delivery, App Check attestation, store purchases (StoreKit sandbox, Play test tracks), iOS CallKit/VoIP push (real iPhone + APNs key), fidelity of GCS signed URLs and resumable uploads (unverified against the emulator, T-06), Cloud Vision moderation, KMS, Cloudflare behavior, load tests |
| FCM push to a real phone using the `dilki-dev` project (free) | Store notifications to `/webhooks/apple` and `/webhooks/google-play` (use scripted fake webhooks locally) |

---

## 5. Staging (`dilki-stg`)

### 5.1 Resources

| Resource | Name | Setting |
|---|---|---|
| GCP project | `dilki-stg` | Linked to the trial billing account |
| Cloud Run `dilki-api` | `ROLE=all` | 1 vCPU / 1 GiB, concurrency 250, timeout 3600 s, CPU always allocated, **min 0**, max 2 |
| Cloud Run `dilki-moderation` | private | 1 vCPU / 2 GiB, min 0, max 2 |
| Cloud Run job `dilki-migrate` | runs migrations | |
| Cloud SQL `dilki-pg` | PostgreSQL 16, Enterprise edition | `db-g1-small`, 10 GB SSD, daily backups; stop when idle |
| Artifact Registry | `dilki` | Docker repo |
| Cloud Storage | `dilki-stg-quarantine`, `dilki-stg-private` | Private, uniform access, public access prevention |
| Cloud KMS | key ring `dilki`, key `dilki-pii` | |
| Pub/Sub | topic `dilki-play-rtdn` | For Play purchase notifications |
| Secret Manager | see §7 | |
| Cloudflare | `api-stg`, `cdn-stg`, `admin-stg` records; R2 bucket `dilki-stg-public` | |
| Firebase | `dilki-stg` (Blaze) | App Check, FCM, Crashlytics, Analytics, App Distribution; hosting site `dilki-admin-stg`. Phone Auth only with fictional test numbers; the staging OTP provider is Open (`tasks.md` T-05) |
| LiveKit Cloud | project `dilki-stg` | Free Build plan (hard limit of 100 concurrent connections; development and small tests only) |
| Upstash | `dilki-stg-redis` | Free tier |
| Sentry | project `dilki-stg` | |

### 5.2 Bootstrap commands

Run once. Keep the commands in `infra/bootstrap-gcp.sh`, parameterized by `PROJECT_ID`, so prod uses the same script.

```bash
export PROJECT_ID=dilki-stg
export REGION=asia-south1
export BILLING_ACCOUNT_ID=XXXXXX-XXXXXX-XXXXXX      # from: gcloud billing accounts list
export ENV_SHORT=stg                               # stg or prod
export GH_REPO=ORG/dilki

# Project and billing
gcloud projects create $PROJECT_ID --name="Dilki Staging"
gcloud billing projects link $PROJECT_ID --billing-account=$BILLING_ACCOUNT_ID
gcloud config set project $PROJECT_ID

# APIs
gcloud services enable run.googleapis.com sqladmin.googleapis.com artifactregistry.googleapis.com \
  secretmanager.googleapis.com cloudkms.googleapis.com pubsub.googleapis.com vision.googleapis.com \
  iamcredentials.googleapis.com monitoring.googleapis.com logging.googleapis.com cloudtrace.googleapis.com

# Artifact Registry
gcloud artifacts repositories create dilki --repository-format=docker --location=$REGION

# Service accounts
for SA in sa-api sa-moderation sa-deploy-$ENV_SHORT; do
  gcloud iam service-accounts create $SA --display-name="$SA"
done
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/cloudsql.client
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/secretmanager.secretAccessor
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:sa-moderation@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/secretmanager.secretAccessor
# sa-api signs URLs as itself (no key files)
gcloud iam service-accounts add-iam-policy-binding sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/iam.serviceAccountTokenCreator
# deploy identity for CI: least privilege (no Secret Manager, no Cloud SQL, no run.admin)
DEPLOY_SA="sa-deploy-$ENV_SHORT@$PROJECT_ID.iam.gserviceaccount.com"
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:$DEPLOY_SA" --role=roles/run.developer
gcloud artifacts repositories add-iam-policy-binding dilki --location=$REGION \
  --member="serviceAccount:$DEPLOY_SA" --role=roles/artifactregistry.writer
gcloud iam service-accounts add-iam-policy-binding sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --member="serviceAccount:$DEPLOY_SA" --role=roles/iam.serviceAccountUser
gcloud iam service-accounts add-iam-policy-binding sa-moderation@$PROJECT_ID.iam.gserviceaccount.com \
  --member="serviceAccount:$DEPLOY_SA" --role=roles/iam.serviceAccountUser
# Cloud SQL (staging: small and stoppable; prod uses db-custom-1-3840 + PITR + deletion protection)
gcloud sql instances create dilki-pg --database-version=POSTGRES_16 --edition=ENTERPRISE \
  --tier=db-g1-small --region=$REGION --storage-type=SSD --storage-size=10 --storage-auto-increase \
  --backup-start-time=21:00 --availability-type=zonal
gcloud sql databases create dilki --instance=dilki-pg
DB_PASS="$(openssl rand -base64 24 | tr -d '/+=')"
gcloud sql users create dilki_app --instance=dilki-pg --password="$DB_PASS"
printf 'postgresql://dilki_app:%s@/dilki?host=/cloudsql/%s:%s:dilki-pg' "$DB_PASS" "$PROJECT_ID" "$REGION" \
  | gcloud secrets create db-url --data-file=-
unset DB_PASS

# Buckets (private) with lifecycle rules from infra/gcs/*.json
for B in quarantine private; do
  gcloud storage buckets create gs://$PROJECT_ID-$B --location=$REGION \
    --uniform-bucket-level-access --public-access-prevention
  gcloud storage buckets add-iam-policy-binding gs://$PROJECT_ID-$B \
    --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/storage.objectAdmin
done
gcloud storage buckets update gs://$PROJECT_ID-quarantine --lifecycle-file=infra/gcs/quarantine-lifecycle.json
gcloud storage buckets update gs://$PROJECT_ID-private --lifecycle-file=infra/gcs/private-lifecycle.json
gcloud storage buckets add-iam-policy-binding gs://$PROJECT_ID-private \
  --member="serviceAccount:sa-moderation@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/storage.objectCreator

# KMS for PAN / bank encryption
gcloud kms keyrings create dilki --location=$REGION
gcloud kms keys create dilki-pii --keyring=dilki --location=$REGION --purpose=encryption
gcloud kms keys add-iam-policy-binding dilki-pii --keyring=dilki --location=$REGION \
  --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/cloudkms.cryptoKeyEncrypterDecrypter

# Pub/Sub for Google Play real-time notifications
gcloud pubsub topics create dilki-play-rtdn
gcloud pubsub topics add-iam-policy-binding dilki-play-rtdn \
  --member="serviceAccount:google-play-developer-notifications@system.gserviceaccount.com" --role=roles/pubsub.publisher
```

`infra/gcs/quarantine-lifecycle.json`:

```json
{ "rule": [ { "action": { "type": "Delete" }, "condition": { "age": 1 } } ] }
```

`infra/gcs/private-lifecycle.json` (legacy GCS deployment example):

Verification video cleanup uses the review-decision deadline in the application worker,
not an upload-age lifecycle rule. Delete both originals and processed videos seven days
after review; see [ADR-0004](../adr/0004-verification-video-retention.md). The previous
120-day `verification/` rule is superseded and must not be reused for verification media.

```json
{ "rule": [
  { "action": { "type": "Delete" }, "condition": { "age": 90,  "matchesPrefix": ["moderation/"] } },
  { "action": { "type": "Delete" }, "condition": { "age": 7,   "matchesPrefix": ["exports/"] } }
] }
```

Secrets (values from the provider consoles; never echo them):

```bash
printf '%s' "$VALUE" | gcloud secrets create SECRET_NAME --data-file=-      # first time
printf '%s' "$VALUE" | gcloud secrets versions add SECRET_NAME --data-file=- # rotate
```

GitHub Actions access without keys (Workload Identity Federation). **Planned, not executed** (`tasks.md` T-10). One pool and provider per project, restricted by branch **and** environment (`architecture.md` §16.1). Staging example (the `dev` branch only):

```bash
gcloud iam workload-identity-pools create github --location=global
gcloud iam workload-identity-pools providers create-oidc github-oidc --location=global \
  --workload-identity-pool=github --issuer-uri=https://token.actions.githubusercontent.com \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref,attribute.environment=assertion.environment" \
  --attribute-condition="assertion.repository=='$GH_REPO' && assertion.ref=='refs/heads/dev'"
PROJECT_NUMBER="$(gcloud projects describe $PROJECT_ID --format='value(projectNumber)')"
# Bind the specific subject (the GitHub Environment), not the whole repository
gcloud iam service-accounts add-iam-policy-binding $DEPLOY_SA \
  --role=roles/iam.workloadIdentityUser \
  --member="principal://iam.googleapis.com/projects/$PROJECT_NUMBER/locations/global/workloadIdentityPools/github/subject/repo:$GH_REPO:environment:staging"
```

Production repeats these commands in `dilki-prod` with the condition `assertion.repository=='$GH_REPO' && assertion.ref=='refs/heads/main' && assertion.environment=='production'` and the subject `repo:$GH_REPO:environment:production`. Optionally pin the deploy workflow with the `job_workflow_ref` claim. On the GitHub side: Environments `staging` (limited to branch `dev`) and `production` (limited to branch `main`, required reviewers, self-approval prevented), branch protection on both branches, `CODEOWNERS` on `.github/workflows/` and `infra/`, third-party actions pinned by commit SHA, and no cloud credentials for pull requests or forks. The production deploy identity must not exist in the staging project, and the reverse.

Budget alerts on the billing account (thresholds 17%, 50%, 83% of $300 are about $50, $150, $250):

```bash
gcloud billing budgets create --billing-account=$BILLING_ACCOUNT_ID --display-name="dilki-trial" \
  --budget-amount=300USD --threshold-rule=percent=0.17 --threshold-rule=percent=0.5 --threshold-rule=percent=0.83
```

### 5.3 First deploy

```bash
IMAGE=asia-south1-docker.pkg.dev/$PROJECT_ID/dilki/api:GIT_SHA

# Migrations
gcloud run jobs create dilki-migrate --image=$IMAGE --region=$REGION \
  --service-account=sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --set-cloudsql-instances=$PROJECT_ID:$REGION:dilki-pg --set-secrets=DATABASE_URL=db-url:latest \
  --command=node --args=dist/migrate.js
gcloud run jobs execute dilki-migrate --region=$REGION --wait

# API (with worker loops)
gcloud run deploy dilki-api --image=$IMAGE --region=$REGION --allow-unauthenticated \
  --service-account=sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --cpu=1 --memory=1Gi --concurrency=250 --timeout=3600 --no-cpu-throttling \
  --min-instances=0 --max-instances=2 \
  --add-cloudsql-instances=$PROJECT_ID:$REGION:dilki-pg \
  --set-env-vars=APP_ENV=staging,ROLE=all,OTP_PROVIDER=firebase,STORAGE_DRIVER=gcs,STORAGE_DRIVER_PUBLIC=s3 \
  --set-secrets=DATABASE_URL=db-url:latest,JWT_SIGNING_KEY=jwt-signing-key:latest,REDIS_URL=redis-url:latest

# Moderation (private; the API calls it with an identity token).
# MOD_CONCURRENCY (calls per instance) must come from spike 1 (Open, tasks.md T-35); no value is assumed. All flags are proposals.
gcloud run deploy dilki-moderation --image=asia-south1-docker.pkg.dev/$PROJECT_ID/dilki/moderation:GIT_SHA \
  --region=$REGION --no-allow-unauthenticated --service-account=sa-moderation@$PROJECT_ID.iam.gserviceaccount.com \
  --cpu=1 --memory=2Gi --no-cpu-throttling --timeout=3600 --concurrency=$MOD_CONCURRENCY \
  --min-instances=0 --max-instances=2
gcloud run services add-iam-policy-binding dilki-moderation --region=$REGION \
  --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/run.invoker
```

The remaining env vars and secrets follow the matrix in §7. Add the Pub/Sub push subscription after the API URL is final:

```bash
gcloud pubsub subscriptions create dilki-play-rtdn-push --topic=dilki-play-rtdn \
  --push-endpoint=https://api-stg.dilki.in/v1/webhooks/google-play \
  --push-auth-service-account=sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --push-auth-token-audience=https://api-stg.dilki.in
```

### 5.4 Other staging setup
- **Cloudflare:** `api-stg.dilki.in` proxied to Cloud Run. The routing option is **Open**: Cloud Run domain mapping is not supported in `asia-south1` (see `architecture.md` §6 and `tasks.md` T-17); `X-Edge-Secret` transform rule; WAF skip for `/v1/webhooks/*`; R2 bucket `dilki-stg-public` on `cdn-stg.dilki.in`.
- **Firebase `dilki-stg`:** add Android and iOS apps (`in.dilki.mobile.stg`); run `flutterfire configure`; enable App Check (Play Integrity, App Attest); use Phone Auth only with fictional test numbers. If real SMS is ever enabled in a Firebase project, set the SMS region policy to `IN` only, enforce App Check and turn on reCAPTCHA SMS defense. Production OTP does not use Firebase Phone Auth. Upload the APNs auth key (one `.p8` serves normal and VoIP topics).
- **Stores:** TestFlight internal group; Play internal testing track then closed test. StoreKit sandbox testers and Play license testers for purchases.
- **Webhooks:** LiveKit Cloud webhook URL `https://api-stg.dilki.in/v1/webhooks/livekit`; App Store Server Notifications (sandbox URL); Play RTDN topic set in Play Console.
- **Reset:** `make staging-reset` (guarded by `APP_ENV=staging`) wipes and reseeds fake data. Never run it against prod.
- **Save credit:** stop the database when idle with `gcloud sql instances patch dilki-pg --activation-policy=NEVER` (start again with `ALWAYS`); Cloud Run already scales to zero.

---

## 6. Prod (`dilki-prod`)

Create about Dec 7 with the same `infra/bootstrap-gcp.sh` (`PROJECT_ID=dilki-prod`), then deploy the same image digest that passed staging.

### 6.1 Differences from staging

| Item | Staging | Prod |
|---|---|---|
| Cloud SQL tier | `db-g1-small`, no PITR | `db-custom-1-3840`, `--enable-point-in-time-recovery`, `--retained-backups-count=7`, `--deletion-protection` |
| Cloud SQL HA | off | **Open** (`tasks.md` T-15): HA at launch, or formally revise the 99.9% target. Current draft: off at launch; `gcloud sql instances patch dilki-pg --availability-type=REGIONAL` by month 3 |
| `dilki-api` | min 0, max 2 | **min 1** (worker loops must keep running for billing); max instances **Open** (5 here vs 10 in `architecture.md`, against socket targets, `tasks.md` T-16) |
| `dilki-moderation` | min 0 | min 0, pre-warmed when a call starts ringing; min 1 once video calls are common |
| Domain | `api-stg.dilki.in` | `api.dilki.in` (+ `cdn`, `admin`, `links`) |
| Firebase | Test numbers, sandbox | Live FCM, App Check enforced, Crashlytics. Phone Auth not used for production OTP |
| LiveKit | `dilki-stg` Build plan | `dilki-prod` paid Ship plan (about $50/month; approved as a planned expense, **not purchased**; verify pricing and limits before purchase, `architecture.md` §12.3) |
| Redis | Upstash free | Upstash pay-as-you-go or fixed plan |
| Stores | Test tracks | Production tracks, live IAP products |
| Backups | Daily | Daily + PITR; weekly sync of R2 public assets to a Nearline bucket `dilki-prod-public-backup`; monthly restore drill |
| Access | Team | Two owners, MFA on all accounts, no standing admin on laptops |
| Alerts | Basic | Full set from `architecture.md` §15 |

Prod Cloud SQL create (replaces the staging command):

```bash
gcloud sql instances create dilki-pg --database-version=POSTGRES_16 --edition=ENTERPRISE \
  --tier=db-custom-1-3840 --region=$REGION --storage-type=SSD --storage-size=20 --storage-auto-increase \
  --backup-start-time=21:00 --enable-point-in-time-recovery --retained-backups-count=7 \
  --availability-type=zonal --deletion-protection
```

### 6.2 Go-live checklist

| Area | Check |
|---|---|
| Config | All secrets present; `EDGE_SECRET_REQUIRED=true`; `APP_CHECK_ENFORCE=true`; `IAP_MODE=live`; `MODERATION_DRIVER=vision`; `KMS_DRIVER=gcp` |
| Auth | Production SMS provider integrated with approved DLT templates; OTP limits enforced server-side; Firebase Phone Auth not used for production OTP; daily SMS spend cap and alert |
| Money | Live IAP products approved; Apple/Google server notification URLs set; ledger and payment reconcile jobs scheduled; manual payout runbook rehearsed |
| Safety | In-call moderation thresholds set; kill switches tested; admin accounts and roles created; report/ban flow tested |
| Data | Backup verified with a real restore into a scratch instance; retention jobs scheduled |
| Edge | Cloudflare WAF and rate rules on; webhook paths exempt from bot challenges; HSTS on |
| Observability | Uptime checks, alerts, Sentry, Crashlytics live; on-call owner named |
| Cost | Budget alerts active; trial end known; upgrade timing decided after the owner verifies Google's policy (T-08) |
| Store | Demo accounts and review notes; privacy and data-safety forms; builds point at the prod API |

---

## 7. Configuration and secrets

### 7.1 Drivers and switches

Behavior differences between environments are driver choices, never `if (env === 'prod')` branches.

| Setting | Local | Staging | Prod |
|---|---|---|---|
| `APP_ENV` | `local` | `staging` | `prod` |
| `ROLE` | `all` | `all` | `all` at launch, then `api` + `worker` |
| `OTP_PROVIDER` | `firebase` (Auth Emulator) | `firebase` until the SMS provider is integrated (Open, T-05) | `sms` (Indian provider via DLT; provider not yet selected) |
| `STORAGE_DRIVER` / `STORAGE_DRIVER_PUBLIC` | `gcs` / `gcs` (emulator; proposed, T-06) | `gcs` private / `s3` (R2) public | `gcs` private / `s3` (R2) public |
| `KMS_DRIVER` | `local` | `gcp` | `gcp` |
| `MODERATION_DRIVER` | `stub` | `vision` + classifier | `vision` + classifier |
| `IAP_MODE` | `mock` | `sandbox` | `live` |
| `APP_CHECK_ENFORCE` | `false` | `true` | `true` |
| `EDGE_SECRET_REQUIRED` | `false` | `true` | `true` |
| `LIVEKIT_URL` | `ws://localhost:7880` | LiveKit Cloud `dilki-stg` | LiveKit Cloud `dilki-prod` |
| Redis | local container | Upstash `dilki-stg-redis` | Upstash `dilki-prod-redis` |
| Sentry | off | `dilki-stg` | `dilki-prod` |

### 7.2 Secrets

| Secret | Local | Staging / Prod |
|---|---|---|
| `db-url` | `.env.local` | Secret Manager (Cloud SQL socket URL) |
| `redis-url` | `.env.local` | Secret Manager |
| `jwt-signing-key` | local dev key | Secret Manager (ES256 private key, rotated; previous key kept 30 days) |
| `otp-pepper`, `sms-api-key` | not needed locally (Auth Emulator) | Secret Manager (production server-OTP; staging once the SMS provider is integrated) |
| `livekit-key`, `livekit-secret` | `devkey` / `secret` | Secret Manager |
| `r2-keys` | not needed locally | Secret Manager |
| `apns-key` (`.p8`) | not needed | Secret Manager |
| `edge-secret` | not needed | Secret Manager and Cloudflare rule |
| Play / Apple API credentials | not needed | Play: service account access via `sa-api`; Apple: App Store Server API key in Secret Manager |
| Admin Google OAuth client | local client | Secret Manager |

Flutter flavors read non-secret values from `apps/mobile/env/{dev,staging,prod}.json` through `--dart-define-from-file`. These files hold URLs and public identifiers only.

---

## 8. Release and promotion

### 8.1 Backend

1. Merge to `dev`: CI lints, tests, builds the image, pushes to Artifact Registry, runs `dilki-migrate`, and deploys to the non-production environment (staging) through the GitHub Environment `staging`. Pull requests and feature branches deploy nothing.
2. Smoke tests and manual checks on staging (signup, call, purchase in sandbox).
3. Promote to prod: a merge to `main` starts the GitHub Environment `production`, which requires reviewer approval. CI then deploys the **same image digest** without traffic, then shifts traffic (security model: `architecture.md` §16.1; not yet implemented):

```bash
gcloud run deploy dilki-api --image=$IMAGE_DIGEST --region=$REGION --no-traffic --tag=candidate
# smoke test the candidate URL, then:
gcloud run services update-traffic dilki-api --region=$REGION --to-revisions=NEW_REVISION=10
gcloud run services update-traffic dilki-api --region=$REGION --to-revisions=NEW_REVISION=100
```

4. Rollback: `gcloud run services update-traffic dilki-api --region=$REGION --to-revisions=PREVIOUS_REVISION=100`.
5. Migrations are forward-only and backward compatible (expand, deploy, contract). Data problems are fixed forward. A bad data event uses point-in-time recovery:

```bash
gcloud sql instances clone dilki-pg dilki-pg-restore --point-in-time=TIMESTAMP_UTC
# verify, then repoint the DATABASE_URL secret and redeploy
```

### 8.2 Mobile

| Step | Command or action |
|---|---|
| Android bundle | `fvm flutter build appbundle --flavor staging --dart-define-from-file=env/staging.json --obfuscate --split-debug-info=build/symbols` |
| iOS archive | `fvm flutter build ipa --flavor staging --dart-define-from-file=env/staging.json --obfuscate --split-debug-info=build/symbols` |
| Upload | Fastlane: `pilot` to TestFlight, `supply` to Play tracks; upload symbols to Crashlytics |
| Promote | Same code, `prod` flavor build, production tracks after staging sign-off |
| Version | `version: X.Y.Z+BUILD` in `pubspec.yaml`; build number increases on every upload |

---

## 9. Maintenance

| Task | How |
|---|---|
| Rotate a secret | `gcloud secrets versions add NAME --data-file=-`, redeploy the service |
| Run a migration by hand | `gcloud run jobs execute dilki-migrate --region=$REGION --wait` |
| Connect to the database | `gcloud sql connect dilki-pg --user=dilki_app --database=dilki` (allow-list your IP temporarily) or the Cloud SQL Auth Proxy |
| Tail logs | `gcloud run services logs read dilki-api --region=$REGION --limit=100` |
| Restore drill (monthly) | Clone to a scratch instance with a point-in-time, run a read check, delete the clone |
| Tear down staging | Stop Cloud SQL, or delete the project after launch if prod is stable: `gcloud projects delete dilki-stg` |
| Reset local | `make reset` |

Common local problems:
- **Real phone cannot reach the API:** use the Mac's LAN IP, allow the firewall prompt, or use `make tunnel`.
- **No audio or video between phone and local LiveKit:** add `--node-ip LAN_IP` to the LiveKit command and allow UDP 7882.
- **Auth Emulator tokens rejected:** set `FIREBASE_AUTH_EMULATOR_HOST` for the API and point the app's `dev` flavor at the emulator host.
- **Signed upload URLs fail locally:** local uses the GCS emulator (proposed). Its signed-URL and resumable fidelity is unverified (T-06); confirm real behavior on staging.

---

## 10. Open items

Owners and dates are in `tasks.md`.
- Domain name and final app IDs (blocks the first TestFlight/Play upload).
- Production SMS provider selection and DLT registration (Not Started): T-04, T-05.
- Local object storage replacement and verification: T-06.
- Auth Emulator not yet in the compose file or `make up`: T-18.
- Bootstrap gaps: APIs needed for WIF and budgets, organization policy for public Cloud Run, `sa-worker`, restore step: T-19.
- Domain routing for Cloud Run in `asia-south1`: T-17.
- Cloud SQL HA vs the 99.9% target; Cloud Run max instances: T-15, T-16.
- Environment naming (`dev` branch → staging): T-12.
- GCP credit eligibility and upgrade policy verification: T-08.
- CI/CD security implementation (not started): T-10.
- Who owns ops, on-call and the monthly restore drill: T-29.
