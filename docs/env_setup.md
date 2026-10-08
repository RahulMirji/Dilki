# Frndu: Environment Setup (Local, Staging, Prod)

| Field | Value |
|---|---|
| Status | Draft v0.1 for review |
| Companion docs | `architecture.md` (design), `launch_phase.md` (schedule), `PRD.md` (features) |
| Rule | Commands, prices and tool versions are from memory or searches. Verify at setup time. Replace every `UPPER_CASE` placeholder |
| Secrets | Never commit secrets. Local secrets live in a git-ignored `.env.local`; staging and prod secrets live in Secret Manager |

---

## 1. Strategy

### 1.1 The three environments

| | Local | Staging | Prod |
|---|---|---|---|
| Purpose | Daily development, tests | Beta, store review accounts, sandbox payments, rehearsal of releases | Real users |
| Runs on | Docker Compose on your Mac | GCP project `frndu-stg` | GCP project `frndu-prod` |
| Cost | ₹0 | Paid from the GCP trial credit, about $15–30/month | Paid from trial credit, then about ₹10–13K/month |
| Exists from | Now | About Nov 23 | About Dec 7 (before the Dec 14 store submission) |
| Data | Seed data, disposable | Fake hosts and test users, resettable | Real, backed up |
| Flutter flavor | `dev` | `staging` | `prod` |

There is no shared cloud "dev" environment. Local covers it.

### 1.2 Parity rules
1. The same container images run everywhere. Only environment variables and secrets differ.
2. Behavior differences are config switches (drivers), never code branches by environment name. See §7.
3. Migrations are the same SQL files in all environments and run before deploys.
4. No prod data in staging or local. Staging never uses live payment, SMS or store keys.
5. Separate Firebase projects, LiveKit projects, Redis databases and secrets per environment.
6. Staging builds install side by side with prod builds (different app IDs).
7. A release goes local → staging → prod by promoting the same image digest (§8).

### 1.3 Identifiers (placeholders until the domain is bought)

| Item | Local (`dev`) | Staging | Prod |
|---|---|---|---|
| Android `applicationId` / iOS bundle ID | `app.frndu.mobile.dev` | `app.frndu.mobile.stg` | `app.frndu.mobile` |
| Firebase project | `frndu-dev` (Spark) plus Auth Emulator | `frndu-stg` (Blaze) | `frndu-prod` (Blaze) |
| API base URL | `http://localhost:8080` (Android emulator `http://10.0.2.2:8080`) | `https://api-stg.frndu.app` | `https://api.frndu.app` |
| Admin URL | `http://localhost:5173` | `https://admin-stg.frndu.app` | `https://admin.frndu.app` |
| CDN base URL | `http://localhost:9000/frndu-local-public` | `https://cdn-stg.frndu.app` | `https://cdn.frndu.app` |

**Decide the domain and bundle IDs before the first TestFlight or Play upload (about Nov 23).** App IDs cannot be changed after a store release.

---

## 2. Calendar and cost control

| Date | Action |
|---|---|
| Oct 9 | Create Firebase project `frndu-dev` (Spark). Start Apple and Google developer accounts |
| Oct 12 | Local stack running for everyone (`make up`) |
| By Nov 10 | Confirm the payment card works for international online payments. **Do not sign up for the GCP trial yet: signing up starts the 90-day clock** |
| Nov 15 | Decide the production OTP provider (Firebase vs MSG91) from India per-SMS prices |
| Nov 23 | Start the GCP trial. Create `frndu-stg`, run the bootstrap (§5), deploy, create Firebase `frndu-stg`, ship first beta builds |
| Dec 7 | Create `frndu-prod` (§6) so the store-review build has a live backend before the Dec 14 submission |
| Jan 15 | Review credit remaining in Billing. Decide the post-trial plan |
| Jan 25 | Upgrade the billing account to paid |
| About Feb 21 | The 90-day trial ends. Upgrade before this date at the latest |

Cost checks (weekly):
- Billing reports in the Cloud Console; budget alerts at $50, $150 and $250 (account budget of $300).
- Look for leftovers: `gcloud run services list`, `gcloud sql instances list`, `gcloud compute instances list` (should be empty), `gcloud storage buckets list`.
- The credit does not cover LiveKit, Upstash, SMS providers, Apple/Google fees or the domain.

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
git clone GIT_URL frndu && cd frndu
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
| `postgres` | `postgres:16` | 5432 | Database `frndu`; volume `pgdata` |
| `redis` | `redis:7` | 6379 | Locks, presence, rate limits, pub/sub |
| `minio` | `minio/minio` | 9000 (S3), 9001 (console) | S3-compatible storage: buckets `frndu-local-quarantine`, `frndu-local-private`, `frndu-local-public` |
| `minio-init` | `minio/mc` | n/a | Creates the buckets and makes `frndu-local-public` readable |
| `livekit` | `livekit/livekit-server` | 7880 (ws), 7881 (tcp), 7882/udp | SFU in dev mode (keys `devkey` / `secret`) |
| `auth-emulator` | Firebase Emulator Suite (run with `firebase emulators:start --only auth`) | 9099 | Phone auth with local test codes, no SMS |
| `moderation` (profile) | built from `apps/moderation` | 8090 | Frame scoring; optional |
| `fake-gcs` (profile, optional) | `fsouza/fake-gcs-server` | 4443 | GCS emulation for resumable uploads (verify support) |

The API (`:8080`), worker loops, and admin (`:5173`) run on the host with hot reload by default. A `--profile app` option runs them in containers for a close-to-prod check.

Minimal `docker-compose.yml`:

```yaml
services:
  postgres:
    image: postgres:16
    environment:
      POSTGRES_USER: frndu
      POSTGRES_PASSWORD: frndu
      POSTGRES_DB: frndu
    ports: ["5432:5432"]
    volumes: ["pgdata:/var/lib/postgresql/data"]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U frndu"]
      interval: 5s
      retries: 10
  redis:
    image: redis:7
    ports: ["6379:6379"]
  minio:
    image: minio/minio
    command: server /data --console-address ":9001"
    environment:
      MINIO_ROOT_USER: frndu
      MINIO_ROOT_PASSWORD: frndu-local-secret
    ports: ["9000:9000", "9001:9001"]
    volumes: ["miniodata:/data"]
  minio-init:
    image: minio/mc
    depends_on: [minio]
    entrypoint: >
      /bin/sh -c "
      until mc alias set local http://minio:9000 frndu frndu-local-secret; do sleep 1; done;
      mc mb -p local/frndu-local-quarantine local/frndu-local-private local/frndu-local-public;
      mc anonymous set download local/frndu-local-public;
      exit 0"
  livekit:
    image: livekit/livekit-server
    command: --dev --bind 0.0.0.0
    ports: ["7880:7880", "7881:7881", "7882:7882/udp"]
volumes:
  pgdata:
  miniodata:
```

For a real phone on the same Wi-Fi, add `--node-ip YOUR_LAN_IP` to the LiveKit command so media can reach your Mac.

### 4.2 Local configuration (`.env.local`)

| Variable | Local value | Notes |
|---|---|---|
| `APP_ENV` | `local` | |
| `ROLE` | `all` | API + worker loops in one process |
| `DATABASE_URL` | `postgresql://frndu:frndu@localhost:5432/frndu` | |
| `REDIS_URL` | `redis://localhost:6379` | |
| `STORAGE_DRIVER` | `s3` | `gcs` in staging/prod for private buckets |
| `S3_ENDPOINT` | `http://localhost:9000` | MinIO |
| `BUCKET_QUARANTINE` / `BUCKET_PRIVATE` / `BUCKET_PUBLIC` | `frndu-local-quarantine` / `-private` / `-public` | |
| `CDN_BASE_URL` | `http://localhost:9000/frndu-local-public` | |
| `LIVEKIT_URL` | `ws://localhost:7880` (phones: `ws://LAN_IP:7880`) | |
| `LIVEKIT_API_KEY` / `LIVEKIT_API_SECRET` | `devkey` / `secret` | Dev-mode defaults |
| `OTP_PROVIDER` | `firebase` | Uses the Auth Emulator |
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
| OTP login (Auth Emulator), profile, uploads (S3 driver), feed, ranking, matching, calls (local LiveKit), billing ticks and ledger, chat, reports, admin | Real SMS delivery, App Check attestation, store purchases (StoreKit sandbox, Play test tracks), iOS CallKit/VoIP push (real iPhone + APNs key), GCS signed URLs and resumable uploads (unless `fake-gcs` works), Cloud Vision moderation, KMS, Cloudflare behavior, load tests |
| FCM push to a real phone using the `frndu-dev` project (free) | Store notifications to `/webhooks/apple` and `/webhooks/google-play` (use scripted fake webhooks locally) |

---

## 5. Staging (`frndu-stg`)

### 5.1 Resources

| Resource | Name | Setting |
|---|---|---|
| GCP project | `frndu-stg` | Linked to the trial billing account |
| Cloud Run `frndu-api` | `ROLE=all` | 1 vCPU / 1 GiB, concurrency 250, timeout 3600 s, CPU always allocated, **min 0**, max 2 |
| Cloud Run `frndu-moderation` | private | 1 vCPU / 2 GiB, min 0, max 2 |
| Cloud Run job `frndu-migrate` | runs migrations | |
| Cloud SQL `frndu-pg` | PostgreSQL 16, Enterprise edition | `db-g1-small`, 10 GB SSD, daily backups; stop when idle |
| Artifact Registry | `frndu` | Docker repo |
| Cloud Storage | `frndu-stg-quarantine`, `frndu-stg-private` | Private, uniform access, public access prevention |
| Cloud KMS | key ring `frndu`, key `frndu-pii` | |
| Pub/Sub | topic `frndu-play-rtdn` | For Play purchase notifications |
| Secret Manager | see §7 | |
| Cloudflare | `api-stg`, `cdn-stg`, `admin-stg` records; R2 bucket `frndu-stg-public` | |
| Firebase | `frndu-stg` (Blaze) | Phone Auth with SMS region `IN` only, App Check, FCM, Crashlytics, Analytics, App Distribution; hosting site `frndu-admin-stg` |
| LiveKit Cloud | project `frndu-stg` | Free Build plan |
| Upstash | `frndu-stg-redis` | Free tier |
| Sentry | project `frndu-stg` | |

### 5.2 Bootstrap commands

Run once. Keep the commands in `infra/bootstrap-gcp.sh`, parameterized by `PROJECT_ID`, so prod uses the same script.

```bash
export PROJECT_ID=frndu-stg
export REGION=asia-south1
export BILLING_ACCOUNT_ID=XXXXXX-XXXXXX-XXXXXX      # from: gcloud billing accounts list
export GH_REPO=ORG/frndu

# Project and billing
gcloud projects create $PROJECT_ID --name="Frndu Staging"
gcloud billing projects link $PROJECT_ID --billing-account=$BILLING_ACCOUNT_ID
gcloud config set project $PROJECT_ID

# APIs
gcloud services enable run.googleapis.com sqladmin.googleapis.com artifactregistry.googleapis.com \
  secretmanager.googleapis.com cloudkms.googleapis.com pubsub.googleapis.com vision.googleapis.com \
  iamcredentials.googleapis.com monitoring.googleapis.com logging.googleapis.com cloudtrace.googleapis.com

# Artifact Registry
gcloud artifacts repositories create frndu --repository-format=docker --location=$REGION

# Service accounts
for SA in sa-api sa-moderation sa-deploy; do
  gcloud iam service-accounts create $SA --display-name="$SA"
done
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/cloudsql.client
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/secretmanager.secretAccessor
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:sa-moderation@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/secretmanager.secretAccessor
# sa-api signs URLs as itself (no key files)
gcloud iam service-accounts add-iam-policy-binding sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/iam.serviceAccountTokenCreator
# deploy identity for CI
for ROLE in roles/run.admin roles/artifactregistry.writer roles/cloudsql.client; do
  gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:sa-deploy@$PROJECT_ID.iam.gserviceaccount.com" --role=$ROLE
done
gcloud iam service-accounts add-iam-policy-binding sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --member="serviceAccount:sa-deploy@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/iam.serviceAccountUser
gcloud iam service-accounts add-iam-policy-binding sa-moderation@$PROJECT_ID.iam.gserviceaccount.com \
  --member="serviceAccount:sa-deploy@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/iam.serviceAccountUser

# Cloud SQL (staging: small and stoppable; prod uses db-custom-1-3840 + PITR + deletion protection)
gcloud sql instances create frndu-pg --database-version=POSTGRES_16 --edition=ENTERPRISE \
  --tier=db-g1-small --region=$REGION --storage-type=SSD --storage-size=10 --storage-auto-increase \
  --backup-start-time=21:00 --availability-type=zonal
gcloud sql databases create frndu --instance=frndu-pg
DB_PASS="$(openssl rand -base64 24 | tr -d '/+=')"
gcloud sql users create frndu_app --instance=frndu-pg --password="$DB_PASS"
printf 'postgresql://frndu_app:%s@/frndu?host=/cloudsql/%s:%s:frndu-pg' "$DB_PASS" "$PROJECT_ID" "$REGION" \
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
gcloud kms keyrings create frndu --location=$REGION
gcloud kms keys create frndu-pii --keyring=frndu --location=$REGION --purpose=encryption
gcloud kms keys add-iam-policy-binding frndu-pii --keyring=frndu --location=$REGION \
  --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/cloudkms.cryptoKeyEncrypterDecrypter

# Pub/Sub for Google Play real-time notifications
gcloud pubsub topics create frndu-play-rtdn
gcloud pubsub topics add-iam-policy-binding frndu-play-rtdn \
  --member="serviceAccount:google-play-developer-notifications@system.gserviceaccount.com" --role=roles/pubsub.publisher
```

`infra/gcs/quarantine-lifecycle.json`:

```json
{ "rule": [ { "action": { "type": "Delete" }, "condition": { "age": 1 } } ] }
```

`infra/gcs/private-lifecycle.json`:

```json
{ "rule": [
  { "action": { "type": "Delete" }, "condition": { "age": 120, "matchesPrefix": ["verification/"] } },
  { "action": { "type": "Delete" }, "condition": { "age": 90,  "matchesPrefix": ["moderation/"] } },
  { "action": { "type": "Delete" }, "condition": { "age": 7,   "matchesPrefix": ["exports/"] } }
] }
```

Secrets (values from the provider consoles; never echo them):

```bash
printf '%s' "$VALUE" | gcloud secrets create SECRET_NAME --data-file=-      # first time
printf '%s' "$VALUE" | gcloud secrets versions add SECRET_NAME --data-file=- # rotate
```

GitHub Actions access without keys (Workload Identity Federation):

```bash
gcloud iam workload-identity-pools create github --location=global
gcloud iam workload-identity-pools providers create-oidc github-oidc --location=global \
  --workload-identity-pool=github --issuer-uri=https://token.actions.githubusercontent.com \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
  --attribute-condition="assertion.repository=='$GH_REPO'"
PROJECT_NUMBER="$(gcloud projects describe $PROJECT_ID --format='value(projectNumber)')"
gcloud iam service-accounts add-iam-policy-binding sa-deploy@$PROJECT_ID.iam.gserviceaccount.com \
  --role=roles/iam.workloadIdentityUser \
  --member="principalSet://iam.googleapis.com/projects/$PROJECT_NUMBER/locations/global/workloadIdentityPools/github/attribute.repository/$GH_REPO"
```

Budget alerts on the billing account (thresholds 17%, 50%, 83% of $300 are about $50, $150, $250):

```bash
gcloud billing budgets create --billing-account=$BILLING_ACCOUNT_ID --display-name="frndu-trial" \
  --budget-amount=300USD --threshold-rule=percent=0.17 --threshold-rule=percent=0.5 --threshold-rule=percent=0.83
```

### 5.3 First deploy

```bash
IMAGE=asia-south1-docker.pkg.dev/$PROJECT_ID/frndu/api:GIT_SHA

# Migrations
gcloud run jobs create frndu-migrate --image=$IMAGE --region=$REGION \
  --service-account=sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --set-cloudsql-instances=$PROJECT_ID:$REGION:frndu-pg --set-secrets=DATABASE_URL=db-url:latest \
  --command=node --args=dist/migrate.js
gcloud run jobs execute frndu-migrate --region=$REGION --wait

# API (with worker loops)
gcloud run deploy frndu-api --image=$IMAGE --region=$REGION --allow-unauthenticated \
  --service-account=sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --cpu=1 --memory=1Gi --concurrency=250 --timeout=3600 --no-cpu-throttling \
  --min-instances=0 --max-instances=2 \
  --add-cloudsql-instances=$PROJECT_ID:$REGION:frndu-pg \
  --set-env-vars=APP_ENV=staging,ROLE=all,OTP_PROVIDER=firebase,STORAGE_DRIVER=gcs \
  --set-secrets=DATABASE_URL=db-url:latest,JWT_SIGNING_KEY=jwt-signing-key:latest,REDIS_URL=redis-url:latest

# Moderation (private; the API calls it with an identity token)
gcloud run deploy frndu-moderation --image=asia-south1-docker.pkg.dev/$PROJECT_ID/frndu/moderation:GIT_SHA \
  --region=$REGION --no-allow-unauthenticated --service-account=sa-moderation@$PROJECT_ID.iam.gserviceaccount.com \
  --cpu=1 --memory=2Gi --min-instances=0 --max-instances=2
gcloud run services add-iam-policy-binding frndu-moderation --region=$REGION \
  --member="serviceAccount:sa-api@$PROJECT_ID.iam.gserviceaccount.com" --role=roles/run.invoker
```

The remaining env vars and secrets follow the matrix in §7. Add the Pub/Sub push subscription after the API URL is final:

```bash
gcloud pubsub subscriptions create frndu-play-rtdn-push --topic=frndu-play-rtdn \
  --push-endpoint=https://api-stg.frndu.app/v1/webhooks/google-play \
  --push-auth-service-account=sa-api@$PROJECT_ID.iam.gserviceaccount.com \
  --push-auth-token-audience=https://api-stg.frndu.app
```

### 5.4 Other staging setup
- **Cloudflare:** `api-stg.frndu.app` proxied to the Cloud Run URL (domain mapping spike result decides how); `X-Edge-Secret` transform rule; WAF skip for `/v1/webhooks/*`; R2 bucket `frndu-stg-public` on `cdn-stg.frndu.app`.
- **Firebase `frndu-stg`:** add Android and iOS apps (`app.frndu.mobile.stg`); run `flutterfire configure`; SMS region policy `IN` only; enable App Check (Play Integrity, App Attest) and enforce for Phone Auth; reCAPTCHA SMS defense on; add a few fictional test phone numbers; upload the APNs auth key (one `.p8` serves normal and VoIP topics).
- **Stores:** TestFlight internal group; Play internal testing track then closed test. StoreKit sandbox testers and Play license testers for purchases.
- **Webhooks:** LiveKit Cloud webhook URL `https://api-stg.frndu.app/v1/webhooks/livekit`; App Store Server Notifications (sandbox URL); Play RTDN topic set in Play Console.
- **Reset:** `make staging-reset` (guarded by `APP_ENV=staging`) wipes and reseeds fake data. Never run it against prod.
- **Save credit:** stop the database when idle with `gcloud sql instances patch frndu-pg --activation-policy=NEVER` (start again with `ALWAYS`); Cloud Run already scales to zero.

---

## 6. Prod (`frndu-prod`)

Create about Dec 7 with the same `infra/bootstrap-gcp.sh` (`PROJECT_ID=frndu-prod`), then deploy the same image digest that passed staging.

### 6.1 Differences from staging

| Item | Staging | Prod |
|---|---|---|
| Cloud SQL tier | `db-g1-small`, no PITR | `db-custom-1-3840`, `--enable-point-in-time-recovery`, `--retained-backups-count=7`, `--deletion-protection` |
| Cloud SQL HA | off | off at launch; `gcloud sql instances patch frndu-pg --availability-type=REGIONAL` by month 3 |
| `frndu-api` | min 0, max 2 | **min 1**, max 5 (worker loops must keep running for billing) |
| `frndu-moderation` | min 0 | min 0, pre-warmed when a call starts ringing; min 1 once video calls are common |
| Domain | `api-stg.frndu.app` | `api.frndu.app` (+ `cdn`, `admin`, `links`) |
| Firebase | Test numbers, sandbox | Live; SMS region `IN` only; App Check enforced |
| LiveKit | `frndu-stg` Build plan | `frndu-prod` (paid plan if the free minutes are not enough) |
| Redis | Upstash free | Upstash pay-as-you-go or fixed plan |
| Stores | Test tracks | Production tracks, live IAP products |
| Backups | Daily | Daily + PITR; weekly sync of R2 public assets to a Nearline bucket `frndu-prod-public-backup`; monthly restore drill |
| Access | Team | Two owners, MFA on all accounts, no standing admin on laptops |
| Alerts | Basic | Full set from `architecture.md` §15 |

Prod Cloud SQL create (replaces the staging command):

```bash
gcloud sql instances create frndu-pg --database-version=POSTGRES_16 --edition=ENTERPRISE \
  --tier=db-custom-1-3840 --region=$REGION --storage-type=SSD --storage-size=20 --storage-auto-increase \
  --backup-start-time=21:00 --enable-point-in-time-recovery --retained-backups-count=7 \
  --availability-type=zonal --deletion-protection
```

### 6.2 Go-live checklist

| Area | Check |
|---|---|
| Config | All secrets present; `EDGE_SECRET_REQUIRED=true`; `APP_CHECK_ENFORCE=true`; `IAP_MODE=live`; `MODERATION_DRIVER=vision`; `KMS_DRIVER=gcp` |
| Auth | Firebase SMS region policy `IN` only; reCAPTCHA SMS defense on; daily SMS spend cap and alert; test numbers removed or limited |
| Money | Live IAP products approved; Apple/Google server notification URLs set; ledger and payment reconcile jobs scheduled; manual payout runbook rehearsed |
| Safety | In-call moderation thresholds set; kill switches tested; admin accounts and roles created; report/ban flow tested |
| Data | Backup verified with a real restore into a scratch instance; retention jobs scheduled |
| Edge | Cloudflare WAF and rate rules on; webhook paths exempt from bot challenges; HSTS on |
| Observability | Uptime checks, alerts, Sentry, Crashlytics live; on-call owner named |
| Cost | Budget alerts active; trial end date in the calendar; upgrade plan ready |
| Store | Demo accounts and review notes; privacy and data-safety forms; builds point at the prod API |

---

## 7. Configuration and secrets

### 7.1 Drivers and switches

Behavior differences between environments are driver choices, never `if (env === 'prod')` branches.

| Setting | Local | Staging | Prod |
|---|---|---|---|
| `APP_ENV` | `local` | `staging` | `prod` |
| `ROLE` | `all` | `all` | `all` at launch, then `api` + `worker` |
| `OTP_PROVIDER` | `firebase` (Auth Emulator) | `firebase` | Decided by Nov 15: `firebase` or `sms` |
| `STORAGE_DRIVER` | `s3` (MinIO) | `gcs` private + `s3` (R2) public | `gcs` private + `s3` (R2) public |
| `KMS_DRIVER` | `local` | `gcp` | `gcp` |
| `MODERATION_DRIVER` | `stub` | `vision` + classifier | `vision` + classifier |
| `IAP_MODE` | `mock` | `sandbox` | `live` |
| `APP_CHECK_ENFORCE` | `false` | `true` | `true` |
| `EDGE_SECRET_REQUIRED` | `false` | `true` | `true` |
| `LIVEKIT_URL` | `ws://localhost:7880` | LiveKit Cloud `frndu-stg` | LiveKit Cloud `frndu-prod` |
| Redis | local container | Upstash `frndu-stg-redis` | Upstash `frndu-prod-redis` |
| Sentry | off | `frndu-stg` | `frndu-prod` |

### 7.2 Secrets

| Secret | Local | Staging / Prod |
|---|---|---|
| `db-url` | `.env.local` | Secret Manager (Cloud SQL socket URL) |
| `redis-url` | `.env.local` | Secret Manager |
| `jwt-signing-key` | local dev key | Secret Manager (ES256 private key, rotated; previous key kept 30 days) |
| `otp-pepper`, `sms-api-key` | not needed with Firebase mode | Secret Manager (server-OTP mode only) |
| `livekit-key`, `livekit-secret` | `devkey` / `secret` | Secret Manager |
| `r2-keys` | MinIO keys in `.env.local` | Secret Manager |
| `apns-key` (`.p8`) | not needed | Secret Manager |
| `edge-secret` | not needed | Secret Manager and Cloudflare rule |
| Play / Apple API credentials | not needed | Play: service account access via `sa-api`; Apple: App Store Server API key in Secret Manager |
| Admin Google OAuth client | local client | Secret Manager |

Flutter flavors read non-secret values from `apps/mobile/env/{dev,staging,prod}.json` through `--dart-define-from-file`. These files hold URLs and public identifiers only.

---

## 8. Release and promotion

### 8.1 Backend

1. Merge to `dev`: CI lints, tests, builds the image, pushes to Artifact Registry, runs `frndu-migrate`, and deploys to staging.
2. Smoke tests and manual checks on staging (signup, call, purchase in sandbox).
3. Promote to prod: approve the `main` deployment in GitHub. CI deploys the **same image digest** without traffic, then shifts traffic:

```bash
gcloud run deploy frndu-api --image=$IMAGE_DIGEST --region=$REGION --no-traffic --tag=candidate
# smoke test the candidate URL, then:
gcloud run services update-traffic frndu-api --region=$REGION --to-revisions=NEW_REVISION=10
gcloud run services update-traffic frndu-api --region=$REGION --to-revisions=NEW_REVISION=100
```

4. Rollback: `gcloud run services update-traffic frndu-api --region=$REGION --to-revisions=PREVIOUS_REVISION=100`.
5. Migrations are forward-only and backward compatible (expand, deploy, contract). Data problems are fixed forward. A bad data event uses point-in-time recovery:

```bash
gcloud sql instances clone frndu-pg frndu-pg-restore --point-in-time=TIMESTAMP_UTC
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
| Run a migration by hand | `gcloud run jobs execute frndu-migrate --region=$REGION --wait` |
| Connect to the database | `gcloud sql connect frndu-pg --user=frndu_app --database=frndu` (allow-list your IP temporarily) or the Cloud SQL Auth Proxy |
| Tail logs | `gcloud run services logs read frndu-api --region=$REGION --limit=100` |
| Restore drill (monthly) | Clone to a scratch instance with a point-in-time, run a read check, delete the clone |
| Tear down staging | Stop Cloud SQL, or delete the project after launch if prod is stable: `gcloud projects delete frndu-stg` |
| Reset local | `make reset` |

Common local problems:
- **Real phone cannot reach the API:** use the Mac's LAN IP, allow the firewall prompt, or use `make tunnel`.
- **No audio or video between phone and local LiveKit:** add `--node-ip LAN_IP` to the LiveKit command and allow UDP 7882.
- **Auth Emulator tokens rejected:** set `FIREBASE_AUTH_EMULATOR_HOST` for the API and point the app's `dev` flavor at the emulator host.
- **Signed upload URLs fail locally:** local uses the S3 driver with MinIO; the GCS resumable path is tested on staging.

---

## 10. Open items
- Domain name and final app IDs (blocks the first TestFlight/Play upload).
- Production OTP provider (Nov 15).
- Cloud Run custom domain mapping in `asia-south1` behind Cloudflare (architecture spike 6).
- Whether `fake-gcs-server` covers resumable uploads well enough for local tests.
- Payment card readiness for the GCP trial and Apple/Google fees.
- Who owns ops, on-call and the monthly restore drill.
