# Frndu: System Architecture

| Field | Value |
|---|---|
| Status | Draft v0.2 for review (updated 2026-10-07: GCP trial plan, `OtpProvider`, consolidated launch). Choices marked **Default** are proposals to confirm |
| Written | 2026-10-07 |
| Scope | Q1 launch build, with extension points for Q2 and Q3 |
| Inputs | `PRD.md` (features), `design.md` (visuals), `launch_phase.md` (phases) |
| Environments | Local, staging, prod: see `env_setup.md` |
| Region | GCP Mumbai (`asia-south1`). India-only launch |
| Budget | About ₹25K/month placeholder until the client confirms; set budgets as % of revenue after launch. Pre-launch is local Docker (₹0); the GCP $300 / 90-day trial starts about Nov 23 and funds staging plus the first weeks of prod (§17) |
| Rule | Prices, versions and free-tier limits below are from memory or searches. Verify at scaffold time |

---

## 1. Goals, constraints, assumptions

**Goals**
- Ship the Q1 core loop by Dec 31, 2026: OTP signup → host verification → feed/Quick Match → call with per-minute billing → in-app purchase → chat → report/block → manual payout.
- Near-zero fixed cost at launch; scale without a rewrite.
- Server is the source of truth for money, call state and moderation. Clients are untrusted.

**Constraints**
- Small team, 12 weeks. Prefer managed services and one codebase over many moving parts.
- Flutter mobile app (Android and iOS). One app, with Host Mode and User view.
- India-only: INR, DPDP Act, SMS DLT, Play Billing and Apple IAP rules.

**Traffic assumptions (from the client)**

| Stage | Registered | DAU | Design target (sockets / concurrent calls) |
|---|---|---|---|
| Launch | 1k–5k | 200–1k | 500 / 100 |
| 3 months | 10k | 2k | 1.5k / 250 |
| 6 months | 25k–50k | 5k–10k | 3k / 500 |

Load-test at 2× the 6-month target before scaling decisions.

**Deviation from PRD:** PRD §13 states 50k concurrent connections at launch. That does not match the traffic plan above. This design sizes for the table and treats 50k as the growth ceiling. Needs a product decision.

---

## 2. Decisions

| # | Area | Default | Alternative if it fails |
|---|---|---|---|
| D1 | Cloud | GCP, Mumbai (`asia-south1`). $300 / 90-day free trial from about Nov 23, paid account after | AWS Mumbai |
| D2 | Backend | One modular NestJS (TypeScript) codebase. At launch API and worker run in one Cloud Run service (`ROLE=all`); split when load requires | Go for the WebSocket gateway later |
| D3 | Database | PostgreSQL 16 on Cloud SQL | Supabase / AlloyDB |
| D4 | Cache and realtime fan-out | Upstash Redis | Memorystore (fixed price) |
| D5 | Job queue | `pg-boss` on Postgres (no extra infrastructure) | BullMQ on Redis, Cloud Tasks |
| D6 | Calls | LiveKit Cloud (SFU + TURN) | Agora; self-hosted LiveKit later |
| D7 | Realtime to app | Raw WebSocket (`ws`), JSON envelope, Redis pub/sub | Socket.IO |
| D8 | OTP | `OtpProvider` interface. Firebase Phone Auth for dev and staging (test numbers, no SMS cost). Production provider decided by Nov 15 after comparing India per-SMS prices: Firebase, or MSG91 + secondary | The other provider |
| D9 | App attestation | Firebase App Check (Play Integrity, App Attest) | Direct Play Integrity API |
| D10 | Push | FCM (Android and normal iOS) + direct APNs VoIP for iOS calls | None |
| D11 | In-app purchases | Direct verification: Google Play Developer API + RTDN, Apple App Store Server API + notifications | RevenueCat |
| D12 | UPI/card | Gateway module behind a feature flag (Razorpay or Cashfree); off until policy-compliant | None |
| D13 | Private storage | Google Cloud Storage, Mumbai | None |
| D14 | Public asset storage + CDN | Cloudflare R2 behind Cloudflare CDN (free egress) | GCS public bucket + Cloud CDN |
| D15 | Image moderation | Google Cloud Vision SafeSearch (low volume) | Sightengine, Rekognition |
| D16 | In-call frame moderation | Self-hosted NSFW classifier (ONNX) in a Python worker, borderline frames escalated | Per-image vendor API |
| D17 | Edge | Cloudflare (DNS, proxy, WAF, rate limits) | GCP external load balancer |
| D18 | Admin | React + Vite + Refine, hosted on Firebase Hosting, same API | None |
| D19 | Analytics | Firebase Analytics → BigQuery export → Looker Studio; server events for money in Postgres | PostHog |
| D20 | CI/CD | GitHub Actions + Workload Identity Federation → Cloud Run; Flutter via Fastlane | Codemagic |
| D21 | Money model | Integer diamonds, double-entry ledger, two wallet kinds per user (`SPEND`, `EARNINGS`) | None |
| D22 | Payouts in Q1 | Manual: admin approves, Finance transfers from CSV | Razorpay X / Cashfree Payouts in Q3 |
| D23 | ORM | Drizzle ORM + SQL migrations | Prisma with raw SQL for locks and partial indexes |
| D24 | Cost plan | Local Docker until about Nov 23, then GCP trial; consolidated managed stack (Cloud Run + Cloud SQL); self-host LiveKit later when the call bill passes about ₹8–10K/month | Single VM (rejected: too much ops for a small team) |
| D25 | Environments | Local (Docker Compose), staging, prod. Same images; config by environment variables; see `env_setup.md` | None |

---

## 3. System overview

```
                     ┌───────────────── Flutter app (Android / iOS) ─────────────────┐
                     │ UI (design.md tokens) · Riverpod · go_router · Drift cache     │
                     └────┬───────────────┬────────────────────┬──────────────┬──────┘
               HTTPS REST │      WebSocket│              WebRTC│         PUT  │ upload
                          ▼               ▼                    ▼              ▼
                    ┌─────────────── Cloudflare (DNS, WAF, rate limit) ───────────────┐
                    └────┬──────────────┬────────────────────────────┬────────────────┘
                         ▼              │                            ▼
         ┌──────── Cloud Run: frndu-api (REST + WS) ───────┐   LiveKit Cloud (SFU + TURN)
         │ auth · users · hosts · feed · match · calls     │      │ webhooks
         │ wallet · chat · reports · admin · uploads       │◄─────┘
         └───┬──────────────┬───────────────┬──────────────┘
             │              │               │
             ▼              ▼               ▼
      Cloud SQL Postgres  Upstash Redis   GCS (private) / R2 (public) / Secret Manager
      (frndu-pg)          presence, locks
             ▲
             │ jobs, ticks, timers
      Cloud Run: frndu-worker (pg-boss)  ──►  FCM · APNs VoIP · Firebase Auth / MSG91 · Vision API
      Cloud Run: frndu-moderation (Python) ──► joins calls as hidden subscriber, scores frames
      Firebase Hosting: frndu-admin (React) ──► frndu-api /admin/v1
```

At launch the worker loops run inside `frndu-api` (`ROLE=all`); `frndu-worker` is deployed separately when load requires. `frndu-moderation` scales to zero.

### Layer map

| Layer | Responsibility | Main technology | PRD areas |
|---|---|---|---|
| 1. Client | UI, local state, device APIs, calls, purchases | Flutter, Dart | All screens |
| 2. Edge | DNS, TLS, WAF, rate limiting, CDN | Cloudflare | All traffic |
| 3. API | REST + WebSocket contracts, auth, validation, rate limits | NestJS | PRD §15 |
| 4. Business logic | Domain modules and rules | NestJS modules, pg-boss | PRD §7–§10 |
| 5. Data | Relational, cache, object storage | Cloud SQL, Upstash, GCS, R2 | PRD §14 |
| 6. Realtime media | Calls | LiveKit Cloud | Screens 17–23 |
| 7. Integrations | OTP, push, stores, moderation, KYC | Firebase Phone Auth or MSG91, FCM, APNs, Play/Apple, Vision | §8–§10 |
| 8. Platform | Deploy, observe, secure | GCP, GitHub Actions, Sentry | PRD §13 |

---

## 4. Environments and repository

| Env | Purpose | GCP project |
|---|---|---|
| local | Docker Compose: Postgres, Redis, MinIO, `livekit-server` (dev mode), optional moderation. Firebase dev project (Spark) with test phone numbers. Used by the `dev` Flutter flavor | none (₹0) |
| staging | Beta, IAP sandbox, TestFlight and Play testing, store review accounts. Created about Nov 23 on the GCP trial; Cloud Run scales to zero | `frndu-stg` |
| prod | Production. Created about Dec 7, so the store-review build has a live backend | `frndu-prod` |

Naming: `frndu-{env}-{resource}`. All GCP resources in `asia-south1`. Setup commands and the config matrix are in `env_setup.md`.

Monorepo layout (branches `main`, `dev` already exist):

```text
apps/mobile        Flutter app
apps/api           NestJS REST + WebSocket
apps/worker        NestJS standalone context running pg-boss jobs
apps/moderation    Python service (LiveKit rtc + onnxruntime)
apps/admin         React admin
packages/contracts OpenAPI spec and generated clients (Dart, TypeScript)
infra/             Terraform (added after launch), SQL migrations, runbooks
docs/              PRD.md, design.md, launch_phase.md, architecture.md
```

---

## 5. Layer 1: Client (Flutter)

One Flutter app for Android and iOS. Host Mode and User view live in the same binary (PRD §7.1). Pin exact package versions in `pubspec.lock` and re-check each package at scaffold time.

### 5.1 Stack

| Concern | Package / tool | Notes |
|---|---|---|
| Framework | Flutter (stable), Dart 3 | Flavors: `dev`, `staging`, `prod` |
| State | `flutter_riverpod` | `AsyncNotifier` per feature; no global singletons |
| Navigation | `go_router` | Redirect guards driven by session/account status |
| HTTP | `dio` + generated client (`openapi-generator`, `dart-dio`) | Contract from `packages/contracts` |
| Models | `freezed`, `json_serializable` | |
| WebSocket | `web_socket_channel` | Custom reconnect and resume (see §12) |
| Calls | `livekit_client` | LiveKit Cloud SDK for Flutter |
| Audio session / device | `audio_session`, `wakelock_plus`, `proximity_sensor` | Speaker, headset, proximity screen-off |
| Push | `firebase_messaging` | Android and normal iOS notifications |
| Incoming calls | `flutter_callkit_incoming` | CallKit (iOS, PushKit VoIP token) and full-screen intent (Android) |
| Attestation | `firebase_app_check` | Play Integrity (Android), App Attest (iOS) |
| In-app purchase | `in_app_purchase` | Play Billing and StoreKit |
| Secure storage | `flutter_secure_storage` | Refresh token, device key |
| Local DB / cache | `drift` (SQLite) | Feed cache, chat cache, drafts |
| Prefs | `shared_preferences` | Non-sensitive flags |
| Media pick/crop | `image_picker`, `image_cropper` | 1:1 crop for avatar |
| Compress | `flutter_image_compress` | ≤ 500 KB, max 1080 px, EXIF stripped |
| Camera / video | `camera` | Front camera, 720p/30 fps, 15 s verification |
| On-device face checks | `google_mlkit_face_detection` | Single face, centered, face-lost detection (Screen 08) |
| Audio record/play | `record`, `just_audio` | Voice verification (Q2), intro audio snippet |
| Phone sign-in (Firebase mode) | `firebase_auth` | `verifyPhoneNumber`: Android auto-retrieval, iOS APNs verification with reCAPTCHA fallback; fictional test numbers in dev and staging |
| OTP UI / autofill | `pinput`, `sms_autofill` (server-OTP mode) | Android SMS Retriever, iOS `oneTimeCode` |
| Phone input | `phone_numbers_parser`, `country_picker` | E.164 validation and picker |
| Images | `cached_network_image`, `flutter_blurhash` | Lazy load with blurhash |
| Animation | `lottie` | Splash, Q2 gifts |
| Permissions | `permission_handler` | Camera, mic, notifications |
| Deep links | `app_links` | HTTPS app links and `app://` scheme |
| Device info | `device_info_plus`, `package_info_plus` | Headers, device record |
| Root/jailbreak | `safe_device` | PRD §13 requirement |
| i18n | `flutter_localizations`, `intl` (ARB) | `app_en.arb`, `app_hi.arb` |
| Crash / analytics | `firebase_crashlytics`, `firebase_analytics` | Client events, BigQuery export |

### 5.2 Structure

```text
lib/
  core/        config (flavors), theme (design.md tokens), l10n, network (dio, ws), storage, errors, utils
  shared/      widgets reused everywhere: PrimaryButton, InputField, Avatar, HostCard, StatusBadge,
               DiamondPill, BottomSheet, Dialog, TopBar, Banner, Skeleton, EmptyState (design.md §13)
  features/
    auth/ onboarding/ host_verification/ feed/ match/ call/ wallet/ chat/ safety/ settings/
    host_dashboard/ system/            each: data/ (api, repo, models) · domain/ · presentation/
```

Rules: one canonical widget per component (design.md consistency rules); tokens come from `AppColors`, `AppSpacing`, `AppRadius`, `AppTypography`, never raw values.

### 5.3 Behavior by concern

| Concern | Design |
|---|---|
| Session and routing | On launch: read refresh token → `GET /auth/session` → route by account status (`USER`/`HOST`, `BANNED`/`SUSPENDED` → 56, `DELETING` → 03A, legal bump → 68, maintenance/force-update/offline → 64) |
| Onboarding resume | Server stores `onboarding_step`; app routes to the next incomplete step |
| Auth in HTTP | Interceptor attaches access token, `X-Device-Id`, `X-App-Version`, `X-App-Check`, `Accept-Language`. On 401 a single-flight refresh runs; failure → logout |
| Idempotency | Interceptor adds `Idempotency-Key` (UUID) on money and call-creation POSTs; retries reuse the same key |
| Offline | Connectivity banner; cached feed; chat messages queue with Failed/retry state (PRD 28, 64) |
| WebSocket | Connect on foreground after auth; close ~30 s after background (calls use LiveKit; wake-ups use push); reconnect with exponential backoff and jitter; resume from last `seq` |
| Calls | `CallController` state machine: `ringing → connecting → connected → reconnecting → ended`. Joins room with server-minted token. Android foreground service during a call; iOS background modes `audio` and `voip` |
| Incoming calls | Push payload → `flutter_callkit_incoming` shows native UI → accept opens app, calls `POST /calls/{id}/accept`, joins room |
| Purchases | Bundles from `GET /wallet/bundles` (store product IDs). Buy → send receipt to `POST /wallet/purchase/verify` → complete purchase only after server credit. On launch, re-check unfinished purchases |
| Media upload | `POST /uploads/sign` → direct PUT (or resumable) to storage → `POST /uploads/{id}/complete` → poll status or receive `media.status` event (see §11) |
| Theming | Light theme from design.md tokens. Dark theme blocked on D5 decision. Indic font pairing blocked on design issue (PRD §16.3) |
| Permissions | Primer (Screen 12), then contextual re-prompts with Settings deep link; app never crashes on denial |
| Build | Flavors via `--dart-define-from-file`; Android app bundle with ABI splits; `--obfuscate --split-debug-info`; target app size < 60 MB |
| Security | No secrets in the app. Tokens in secure storage. Certificate pinning (PRD §13) is deferred: Cloudflare rotates certificates, so pin only after a decision (see §14) |

---

## 6. Layer 2: Edge (Cloudflare)

| Item | Setting |
|---|---|
| DNS zone | `frndu.app` (placeholder; domain not purchased yet) |
| `api.frndu.app` | Proxied → Cloud Run `frndu-api`. REST and `wss://api.frndu.app/ws` |
| `cdn.frndu.app` | Cloudflare R2 public bucket via custom domain (avatars, host media, banners, Lottie) |
| `admin.frndu.app` | Firebase Hosting (`frndu-admin`) |
| `links.frndu.app` | Serves `/.well-known/assetlinks.json` and `apple-app-site-association` for app links |
| TLS | Full (strict), TLS 1.2+, HSTS |
| WAF / bots | Managed rules, Bot Fight Mode, rate-limit rule on `/v1/auth/*` |
| WebSockets | Allowed. App heartbeat (15 s) keeps connections alive through the proxy |
| Origin protection | Cloudflare adds secret header `X-Edge-Secret`; API rejects requests without it (except health checks) |
| Webhook paths | `/v1/webhooks/*` skip bot challenges; each handler verifies provider signatures |
| CORS | Only `https://admin.frndu.app` for browser calls |
| Cloud Run mapping | Use Cloud Run custom domain mapping if available in `asia-south1`; otherwise a global external load balancer or a Cloudflare Worker proxy to the `run.app` URL (verify in a spike) |

---

## 7. Layer 3: API

### 7.1 Conventions

| Item | Rule |
|---|---|
| Base URLs | REST `https://api.frndu.app/v1`; Admin `https://api.frndu.app/admin/v1`; WS `wss://api.frndu.app/ws` |
| Auth | `Authorization: Bearer <access JWT>`; admin tokens use a different audience |
| Headers | `X-Device-Id`, `X-App-Version`, `X-App-Check`, `Accept-Language` (`en`/`hi`), `Idempotency-Key` on money/call POSTs |
| IDs and time | UUIDv7 ids; ISO 8601 UTC timestamps |
| Money | Integer diamonds; fiat as integer paise with currency code |
| Pagination | Cursor-based: `?cursor=&limit=` (default 20) |
| Errors | `{ "error": { "code": "AUTH_OTP_LOCKED", "message": "...", "retry_after": 900 } }` with localized `message` |
| Contract | OpenAPI 3.1 generated by `@nestjs/swagger`; Dart and TypeScript clients generated in CI; breaking-change check |
| Validation | `class-validator` DTOs; unknown fields rejected |

### 7.2 Rate limits and idempotency

| Limit | Value | Enforced by |
|---|---|---|
| OTP send | 5/hour/phone; 10/hour/IP+device | Redis, API (server-OTP mode only; Firebase mode uses Firebase's own limits) |
| OTP verify | 5 invalid attempts → 15 min lockout per phone | Redis, API (server-OTP mode only) |
| Default API | 120 requests/min/user (tunable) | `@nestjs/throttler` with Redis store |
| Upload sign | 20/hour/user | API |
| Reports | Per-user daily cap (configurable) | API |
| Tickets | 5/day (Q3) | API |
| Coarse | Auth route burst limit | Cloudflare |

Idempotency: `Idempotency-Key` stored in `idempotency_keys(key, user_id, route, request_hash, response, expires_at)`; same key and same hash replays the stored response for 24 h. Webhooks dedupe by provider event ID.

### 7.3 REST map (Q1 build)

| Area | Endpoints | PRD screens |
|---|---|---|
| Auth | `POST /auth/phone/exchange` (Firebase mode), `POST /auth/otp/send` and `POST /auth/otp/verify` (server-OTP mode), `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/session` | 01–03 |
| Account | `POST /users/gender`, `POST /users/profile`, `GET/PATCH /users/me`, `POST /account/delete`, `POST /account/restore`, `GET/POST/DELETE /blocks` | 03A, 04–06, 40–42 |
| Devices | `POST /devices` (FCM + VoIP tokens), `DELETE /devices/{id}` | push |
| Uploads | `POST /uploads/sign`, `POST /uploads/{id}/complete`, `GET /uploads/{id}` | 06, 08, 26 |
| Host onboarding | `POST /host/verification`, `GET /host/verification/status`, `POST /host/languages`, `POST /host/terms/accept` | 07–11A |
| Host ops | `GET/PUT /host/profile`, `GET/POST /host/availability`, `GET /host/stats`, `GET /host/calls` | 24–26 |
| Discovery | `GET /hosts`, `GET /hosts/{id}`, `POST /hosts/{id}/favorite`, `POST /hosts/{id}/friend` | 13, 14, 16 |
| Matching | `POST /match/start`, `POST /match/cancel` | 13.1, 15 |
| Calls | `POST /calls`, `POST /calls/{id}/accept`, `/decline`, `/end`, `POST /calls/{id}/rating` | 17–23 |
| Wallet | `GET /wallet`, `GET /wallet/ledger`, `GET /wallet/bundles`, `POST /wallet/purchase/verify`, `GET /wallet/orders/{id}` | 22, 30, 31, 48 |
| Host payouts | `POST /host/payout-method`, `GET/POST /host/kyc`, `POST /host/withdrawals`, `GET /host/withdrawals` | 32–35, 51 |
| Chat | `GET /chats`, `GET /chats/{id}/messages`, `POST /chats/{id}/messages`, `PATCH /chats/{id}` (mute), `GET /host/chat-requests`, `POST /host/chat-requests/{id}/accept\|decline` | 27, 28 |
| Safety | `POST /reports`, `GET /strikes/pending`, `POST /strikes/{id}/ack` | 38, 39, 41, 56, 57 |
| System | `GET /config`, `GET /legal/{type}`, `POST /legal/accept`, `GET/PUT /notification-preferences`, `GET /help/articles` | 60, 63–65, 68 |
| Webhooks | `POST /webhooks/livekit`, `/webhooks/apple`, `/webhooks/google-play`, `/webhooks/sms`, `/webhooks/gateway` (flagged) | server |
| Admin | `/admin/v1/*`: auth, dashboard, verifications, users, reports, strikes and bans, wallet adjustments, withdrawals, config, audit log, legal documents | PRD §9 |

Q2 and Q3 endpoints (PRD §15) are added by module without changing existing ones.

### 7.4 WebSocket protocol

- Connect `wss://api.frndu.app/ws`; first frame `{ "type": "auth", "token": "<access JWT>" }`; server replies `auth.ok` or closes.
- Envelope: `{ "id": "uuid", "type": "string", "seq": 123, "ts": "ISO8601", "payload": {} }`.
- Heartbeat: client `ping` every 15 s; the gateway tracks liveness in process (see §12).
- Server events (Q1): `presence.update`, `call.incoming`, `call.accepted`, `call.ended`, `billing.tick`, `balance.update`, `message.new`, `message.delivered`, `message.read`, `chat.typing`, `verification.result`, `moderation.warning`, `match.found`, `media.status`, `account.restricted`. (`call.upgrade_request` arrives with Q2.)
- Client messages: `auth`, `ping`, `host.presence.set`, `feed.subscribe` (`host_ids` currently visible, for presence deltas), `chat.send`, `chat.typing`.
- Reliability: each user's events carry an increasing `seq`; the server keeps the last events in Redis for a short window. On reconnect the client sends `last_seq`; if the gap is too old the server answers `resync` and the client refetches via REST. **Sockets are hints; REST is the source of truth.** Critical signals (incoming call, verification result, payout status) are also sent as push.

### 7.5 Guards (NestJS)

| Guard | Purpose |
|---|---|
| `AppCheckGuard` | Verifies Firebase App Check token on auth and sensitive routes |
| `JwtAuthGuard` | Verifies access token and device binding |
| `RolesGuard` | `USER` vs `HOST` vs admin roles |
| `AccountStatusGuard` | Blocks `BANNED`/`SUSPENDED`/`DELETING`/`UNDERAGE_BLOCKED` accounts except routes needed to see status and appeal |
| `FeatureFlagGuard` | Kill switches and phase gating (e.g. gateway payments) |
| `IdempotencyInterceptor` | Replays stored responses |

Admin API: separate JWT audience `frndu-admin`, Google SSO + TOTP 2FA, IP allow-list, role-based access per PRD §9.1, and a maker-checker table `approvals` for wallet adjustments, payout approvals and gender overrides.

---

## 8. Layer 4: Business logic (NestJS modules)

One codebase (`apps/api`, `apps/worker`). Rules:
- Request path is controller → service → repository. No module reads another module's tables; it calls that module's service.
- **All money moves only through `LedgerService`.** No other code writes ledger or wallet rows.
- **Account status changes only through `AccountStatusService`.**
- Side effects go through domain events (in-process) and, when slow or retryable, `pg-boss` jobs.

| Module | Responsibilities | Key rules (PRD) | Main tables |
|---|---|---|---|
| `AuthModule` | Phone verification through `OtpProvider` (Firebase token exchange or server OTP), tokens, sessions, devices, App Check | Rate limits, 5-attempt lockout (server-OTP mode), rotating refresh | `users`, `sessions`, `devices`, `auth_events` |
| `UsersModule` | Profile, gender, DOB age gate, languages, blocks, deletion | Gender immutable; DOB ≥ 18; Under-18 hash block | `users`, `user_profiles`, `blocks`, `underage_blocks` |
| `MediaModule` | Upload signing, completion, processing, publishing | Purpose limits, moderation before publish | `media_assets` |
| `HostVerificationModule` | Verification submissions, SLA timers, decisions, host terms | Video 2 h SLA, 5 attempts/day, 3 rejections/30 d | `host_verifications`, `host_terms_acceptances` |
| `HostModule` | Host profile, rates, availability flags, stats | Rate bands, 1 change/hour | `host_profiles` |
| `PresenceModule` | Online state, channel flags, liveness, auto-offline | 15 s heartbeat / 45 s timeout, 3-miss auto-offline | Redis (+ `host_profiles.last_online_at`) |
| `FeedModule` | Ranking, feed, filters, search | Ranking score, exploration quota, visibility rule | Redis ZSETs, `host_profiles` |
| `MatchModule` | Quick Match | Atomic host lock, 60 s rematch cooldown | `match_requests` |
| `CallModule` | Call state machine, RTC tokens, webhooks, ratings | One active call per host and per user | `call_sessions`, `ratings`, `favorites` |
| `BillingModule` | Per-minute ticks, `LedgerService`, wallets | Server-authoritative, idempotent, double-entry | `billing_ticks`, `wallets`, `ledger_accounts`, `ledger_entries` |
| `WalletModule` | Bundles, store verification, orders, refunds | Idempotent credit, pending states | `bundles`, `payment_orders` |
| `ChatModule` | Threads, requests, quota, masking, delivery | Free quota, paid messages, masking | `chat_threads`, `chat_messages`, `chat_requests`, `chat_daily_counters` |
| `SafetyModule` | Reports, in-call moderation events, strikes, suspension | Strike ladder, P0 for underage | `reports`, `strikes`, `moderation_events` |
| `NotificationModule` | Templates, preferences, FCM/APNs/SMS routing | Collapse keys, critical categories always sent | `device_tokens`, `notification_preferences`, `notifications` |
| `PayoutModule` | Payout method, KYC data, withdrawals | KYC gate, minimum, manual approval | `withdrawal_methods`, `kyc_records`, `withdrawals` |
| `ConfigModule` | Remote config, flags, legal documents, app version gate | Maintenance flag effective < 60 s | `remote_config`, `feature_flags`, `legal_documents`, `legal_acceptances` |
| `AdminModule` | Admin auth, RBAC, maker-checker, audit | PRD §9 | `admin_users`, `approvals`, `audit_log` |
| `WebhooksModule` | LiveKit, Apple, Google Play, SMS, gateway | Signature verification, dedupe by event id | `webhook_events` |

Q2/Q3 modules plug into the same layers: `GiftModule`, `NotificationCenter`, `ReferralModule`, `LevelModule`, `DisputeModule`, `SupportModule`, `PromoModule`.

---

## 9. End-to-end flows

### 9.1 Phone verification and login (Screens 01–06)

Phone verification sits behind an `OtpProvider` interface selected by config `otp.provider` (`firebase` or `sms`). Both modes end with a verified phone number and continue at step 7.

**Mode A: Firebase Phone Auth (dev and staging; production choice due Nov 15)**
1. App gets an App Check token and validates the number locally (E.164). Flutter `firebase_auth` `verifyPhoneNumber` runs: Android auto-retrieval, iOS APNs verification with reCAPTCHA fallback. In dev and staging, Firebase fictional test numbers skip the SMS entirely.
2. Firebase sends the SMS and checks the code. The app receives a Firebase ID token.
3. `POST /auth/phone/exchange {id_token, device}`. The API verifies the token with `firebase-admin` (signature, audience, fresh `auth_time`, App Check) and reads `phone_number`.
4. Required Firebase settings: Blaze plan, SMS region policy allowing `+91` only (new projects block all regions by default), App Check enforced for Phone Auth, reCAPTCHA SMS defense on, quota and spend alerts.
5. Our API still rate-limits the exchange endpoint and owns account status, device binding and sessions (steps 7–10).
6. Gaps against PRD Screens 02–03: the 5 sends/hour/phone limit and 15-minute lockout are Firebase's defaults, not ours; there is no secondary SMS provider; Google processes the phone numbers (disclose in the Privacy Policy). See §19.4.

**Mode B: server-managed OTP (steps 1–6 below, MSG91 + secondary)**

1. App obtains a Firebase App Check token and validates the number locally (E.164).
2. `POST /auth/otp/send {phone}`:
   - `AppCheckGuard`; Redis counters `rl:otp:send:phone:{hash}` (5/h) and `rl:otp:send:ip|device:{id}` (10/h); `otp:cooldown:{phone}` (60 s).
   - Banned/blocked numbers return a distinct error (Screen 02).
3. Generate a 6-digit code with `crypto.randomInt`. Store `otp:{phoneHash}` = `{hmac, attempts:0}` with TTL 300 s, where `hmac = HMAC-SHA256(pepper, phone + code)`. A new code replaces the old one.
4. Send through `SmsProvider` (MSG91 primary, secondary provider on failure) using a DLT-approved template. The message starts with `<#>` and ends with the 11-character app hash so Android SMS Retriever can auto-read it. iOS uses the `oneTimeCode` autofill. Delivery reports arrive at `/webhooks/sms`.
5. Response: `{resend_after: 60, expires_in: 300}`.
6. `POST /auth/otp/verify {phone, code, device}`:
   - If `otp:lock:{phone}` exists, return `AUTH_OTP_LOCKED` with remaining seconds.
   - Compare HMACs in constant time. On failure increment attempts; at 5 set the lock for 15 minutes. On success delete the key (single use).
7. Find or create the user by `phone_e164`. Route by status:
   - `BANNED`/`SUSPENDED` → limited-scope token and status payload for Screen 56.
   - `DELETING` → limited token for Screen 03A.
   - `UNDERAGE_BLOCKED` → Under-18 state.
   - New user → `onboarding_step = GENDER`.
8. Upsert `devices`. Create a `sessions` row: refresh token = 256-bit random, stored as SHA-256 hash with a `family_id`. Access JWT (ES256, `kid`, 15 min) carries `sub`, `role`, `status`, `device_id`, `aud`.
9. `POST /auth/refresh` rotates the refresh token. Reuse of an old token revokes the whole family and kicks the WebSocket. Logout revokes the session. Signing keys live in Secret Manager; the previous key stays published for 30 days.
10. `POST /users/gender` is idempotent and immutable. `POST /users/profile` validates nickname rules, languages (1–5) and DOB on the server (UTC). Age < 18 sets `UNDERAGE_BLOCKED` and stores a salted hash of phone + device + DOB in `underage_blocks` for 12 months. Referral code (optional) is validated but does not block.

### 9.2 Profile photo upload (Screen 06, and host cover in Screen 26)

1. App: `image_picker` → `image_cropper` (1:1) → `flutter_image_compress` (≤ 500 KB, max 1080 px, EXIF stripped).
2. `POST /uploads/sign {purpose:"avatar", content_type, size}`. API checks the purpose table in §11, rate limit, then creates `media_assets` (`PENDING_UPLOAD`, quarantine key) and returns a GCS V4 signed PUT URL (10 min) bound to content type and size range.
3. App PUTs the bytes straight to `frndu-{env}-quarantine` (progress via `dio`).
4. `POST /uploads/{id}/complete`: API confirms the object exists and its size/type match, sets `UPLOADED`, enqueues `media.process`.
5. Worker `media.process`:
   - Verify magic bytes. Decode and re-encode with `sharp` (strips metadata, caps 1080 px, outputs WebP, a 320 px thumbnail and a blurhash).
   - Moderation with Cloud Vision SafeSearch. Result `APPROVED`, `REJECTED`, or `NEEDS_REVIEW` (borderline goes to the admin queue A5).
6. `APPROVED`: copy to R2 `frndu-{env}-public` at `avatars/{user_id}/{asset_id}.webp`, set `users.avatar_url` (`cdn.frndu.app`) and blurhash, delete the quarantine object, send WS `media.status`. `REJECTED`: delete the object, keep default avatar, app prompts re-upload (Screen 06).
7. Others never see an avatar before approval; the owner sees a local preview.

### 9.3 Host verification video (Screens 07–11)

1. Screen 08: front camera 720p/30 fps; on-device ML Kit checks (single face, centered, light); randomized prompts; auto-stop at 15.00 s. File size limit 15 MB.
2. `POST /uploads/sign {purpose:"host_verification_video", resumable:true}`. The API initiates a **GCS resumable session** with its own service account and returns the session URI.
3. App uploads in chunks with `Content-Range` and resumes after failures by querying the session status.
4. `POST /host/verification {asset_id, method:"VIDEO", liveness_meta}` creates `host_verifications` `PENDING`, sets `sla_due_at` (2 h), enforces 5 attempts/day and 3 rejections/30 days.
5. Worker `verification.process`: `ffprobe` checks duration, codec and resolution; creates a private poster frame; schedules SLA alerts at 75%.
6. Admin A2: API issues a 5-minute signed GET URL for the object in `frndu-{env}-private`; every view is written to `audit_log`. Decision via `POST /admin/v1/verifications/{id}/decision`.
7. Approve: create/update `host_profiles`, `role = HOST`, WS `verification.result` plus push. Reject: reason code mapped to Screen 11 copy; permanent reject blocks re-apply.
8. Job `media.purge` deletes verification media 90 days after the decision. A bucket lifecycle rule at 120 days is the backstop.
9. Q1 duplicate-face/voice checks are manual review (A2). Automated checks come later.

### 9.4 Other uploads

| Upload | Pipeline |
|---|---|
| Host cover photo | Same as 9.2, purpose `host_cover`, published to R2 after approval |
| Host intro audio (snippet) | Uploaded to private bucket, human review in A5 before publish (PRD: all media moderated). Published to R2 when approved |
| KYC documents (Q1 manual review) | Purpose `kyc_document` to `frndu-{env}-private` under `kyc/`; Finance role views via signed URL; PAN and bank numbers encrypted with envelope encryption using Cloud KMS key `frndu-pii`, masked in UI |
| Chat images, voice notes, appeal and ticket evidence, data exports (Q3) | Same sign → upload → process → publish pipeline with new purposes |

### 9.5 Presence and feed (Screens 13, 14, 24)

1. Host taps Online (24). API checks: verified, terms accepted, languages set, permissions granted, at least Voice or Video enabled.
2. `PresenceModule` writes `presence:host:{id}` (status, channel flags, `gw` = gateway instance id) and adds the host to `online:mode:voice` / `online:mode:video`. It publishes `presence.update` on Redis channel `ch:presence`.
3. **Liveness is tracked in process.** The gateway instance counts pings per socket and marks the host offline after 45 s of silence (PRD). Each instance refreshes its own `gw:{instance}` key every 10 s (TTL 30 s). A reaper job every 15 s marks hosts whose gateway key has expired as offline. Redis is written on state change only, never per heartbeat.
4. Missed-call streak counter `host:{id}:missed_streak`; 3 in a row → auto-offline plus push.
5. Worker `ranking.refresh` (every 60 s) computes each host's score from ratings, online time, retention, net revenue, answer rate, language and violations. It writes ZSETs `rank:feed:{category}`. Weights come from `remote_config`.
6. `GET /hosts` reads a ZSET page, applies the caller's filters (mode, languages, price, rating), excludes blocked users, mixes in the new-host exploration quota, and attaches live status from Redis. The app calls `feed.subscribe` with visible host ids to receive `presence.update` deltas.

### 9.6 Direct call and Quick Match (Screens 13.1, 15–18)

**Direct call** (`POST /calls {host_id, mode}` with `Idempotency-Key`)
1. Checks: caller `ACTIVE`, not blocked either way; host online, channel enabled, not busy; caller balance ≥ 1 minute at the host's current rate.
2. In one transaction create `call_sessions` `RINGING` with a **snapshot** of `rate_per_min` and `commission_pct`. Two partial unique indexes guarantee at most one active call per host and per caller: `UNIQUE (host_id) WHERE status IN ('RINGING','CONNECTED')`, and the same on `caller_id`.
3. Notify the host: WS `call.incoming`, plus push sent inline for latency (Android FCM high priority; iOS APNs VoIP). Retry via job if the push fails.
4. Delayed job `call.ring_timeout` at +30 s → `MISSED`, release locks, increment the host's streak, notify the caller (no charge).
5. Host accepts (`POST /calls/{id}/accept`) or declines. On accept the API mints LiveKit tokens for both sides (room `call_{id}`) and sends them over REST and WS `call.accepted`.
6. Both join. When both participants are present (LiveKit webhook `participant_joined`, confirmed by client), status becomes `CONNECTED` and billing starts (§9.7). If media is not established within 15 s, status `FAILED` with no charge.

**Quick Match** (`POST /match/start {mode, prefer_languages}`)
1. Candidates are `online:mode:{mode}` hosts minus busy, blocked and cooldown, ordered by rank score with a language boost and the exploration quota.
2. Take the top host; `SET lock:host:{id} NX PX 35000`. On success create the call as above with `source = QUICK_MATCH`. The unique index in Postgres remains the final authority.
3. Wait for accept, decline or timeout. Invite timeout is a config value (PRD default 30 s; a shorter value such as 10 s is needed to meet the "route within 10 s" target). Then try the next candidate.
4. Hard stop at 30 s: respond "No hosts available". `POST /match/cancel` releases the lock. Same-host rematch cooldown `cooldown:match:{user}:{host}` for 60 s. Success emits WS `match.found`.

### 9.7 Call lifecycle and billing

State machine: `RINGING → CONNECTED → ENDED`, or `MISSED`, `DECLINED`, `FAILED`.

1. **Connect (minute 1).** In one DB transaction: lock the caller's `SPEND` wallet `FOR UPDATE`; confirm balance ≥ rate; insert `billing_ticks(session_id, minute_index=1)`; `LedgerService.post` (double entry, below); set `connected_at` and `next_tick_at = connected_at + 60 s`. Because the charge happens when media is established, the PRD rule "minute 1 refunded if no media" is satisfied by never charging.
2. **Ledger entry for each minute.** Host share `floor(rate × (1 − commission_pct))`, commission is the remainder:
   - debit `USER_SPEND(caller)` for `rate`
   - credit `HOST_EARNINGS(host)` for host share
   - credit `PLATFORM_COMMISSION` for the remainder
3. **Tick worker** (`frndu-worker`, loop every second): `SELECT ... FROM call_sessions WHERE status='CONNECTED' AND next_tick_at <= now() FOR UPDATE SKIP LOCKED LIMIT 50`. For each call:
   - Enough balance: insert the next tick (unique `(session_id, minute_index)` makes retries harmless), post to the ledger, advance `next_tick_at` by 60 s, emit WS `billing.tick` and `balance.update`.
   - After the tick, if `floor(balance / rate) < 2`, emit `balance.low` once (drives Screen 22).
   - Not enough balance: set `grace_until = now() + 15 s` and keep retrying each second. A top-up clears the grace by letting the tick succeed.
   - Grace expired: end the call with `end_reason = BALANCE_EXHAUSTED` by calling LiveKit `deleteRoom`.
4. **End paths.** Either side ends via `POST /calls/{id}/end`; or LiveKit `participant_left` starts a 10 s reconnect window (delayed job, cancelled if the participant rejoins); or the safety module terminates. The final state stores `billed_minutes`, `gross_diamonds`, `net_diamonds`.
5. **Reaper** (every 30 s): calls marked `CONNECTED` whose LiveKit room is gone, and calls exceeding a maximum duration, are ended safely.
6. **Crash safety.** Billing state lives in Postgres rows, so a worker restart resumes without loss or double charge. A daily job checks that each ledger transaction nets to zero and that `call gross = sum of ticks`.

### 9.8 In-call moderation (Screen 38)

1. When a video call becomes `CONNECTED`, the API enqueues `moderation.attach`. `frndu-moderation` (Python) joins the room as a **hidden subscriber** (`identity = mod-{call_id}`, `canSubscribe` only, no publish) and subscribes to the lowest-resolution video layer.
2. Every N seconds (remote config, default within the PRD's 5–10 s), it grabs a frame, resizes it, and scores it with an ONNX NSFW classifier on CPU. Scores above the high threshold are violations; middle scores go to Vision SafeSearch or the review queue.
3. Flagged frames are stored privately for evidence (`frndu-{env}-private/moderation/{call_id}/`) with a retention period.
4. The service posts to `POST /internal/moderation/events` (Cloud Run service-to-service OIDC auth). `SafetyModule` then:
   - 1st detection: WS `moderation.warning` to the violator (`role:"violator"`) and to the viewer (`role:"viewer"`, `action:"blur"`) so the viewer's client blurs the remote video.
   - Repeat in the same session: end the call (LiveKit `removeParticipant`/`deleteRoom`) and create an automatic strike.
   - Billing continues unless the call is ended for a host violation, in which case the last minute is refunded (`REFUND` ledger entry, PRD recommended).
   - Borderline cases create a `moderation_events` row for human review in A5.
5. Feature flag `moderation.sampling_enabled` and the sampling interval are kill switches for cost control. Audio-only calls are not frame-scanned in Q1; they rely on reports.

### 9.9 In-app purchase (Screens 30, 48)

1. `GET /wallet/bundles` returns bundles with store product ids.
2. App buys with `in_app_purchase`. On a purchase update it calls `POST /wallet/purchase/verify {platform, product_id, purchase_token | transaction_id}` with an `Idempotency-Key`. The purchase is tagged with an obfuscated account id (hash of the user id).
3. API creates or loads `payment_orders` keyed uniquely by `(platform, store_transaction_id)`:
   - Google Play: Play Developer API `purchases.products.get` (purchase state, consumption state, order id, account tag).
   - Apple: App Store Server API transaction lookup, verify the signed payload, bundle id, product id and environment (sandbox vs production).
4. If valid and not yet credited, in one transaction mark the order `SUCCESS` and post: debit `STORE_CLEARING`, credit `USER_SPEND` for diamonds, and bonus diamonds from `PROMO`. Send WS `balance.update`.
5. Pending purchases (Play pending, delayed UPI) stay `PENDING`; the app polls `GET /wallet/orders/{id}`; completion arrives via store notifications and a push. Pending > 30 minutes raises an admin alert.
6. After crediting, acknowledge/consume on Android (server acknowledge as a safety net before the 3-day deadline) and finish the transaction on iOS.
7. Refunds and chargebacks: Google Play voided-purchase notifications via Pub/Sub topic `frndu-play-rtdn` pushing to `/webhooks/google-play`; Apple `REFUND`/`REVOKE` notifications to `/webhooks/apple`. The ledger reverses the credit; a negative balance blocks calls until cleared (PRD Screen 30).
8. UPI/card gateway (if enabled): the same order states; signature-verified webhook at `/webhooks/gateway`. iOS never uses it. Off by default until store policy review.
9. A daily job compares store records with `payment_orders`. Velocity and device-linkage checks run on new-account purchases.

### 9.10 Chat (Screens 27, 28)

1. `POST /chats/{id}/messages` (or WS `chat.send`) carries a `client_msg_id` for dedupe. If no thread exists, a thread and a `chat_requests` row (`PENDING`, expires in 7 days) are created. The host is notified by push (batched, max 1 per 10 minutes) and sees Requests.
2. Host chat mode must be on. Blocked pairs are rejected.
3. Quota: `INSERT ... ON CONFLICT DO UPDATE ... RETURNING count` on `chat_daily_counters(user_id, host_id, day_utc)`. Messages 1–10 are free; from 11 the user is charged (price and host share from `remote_config`, integer diamonds with remainder accrual; PRD §16 #2, #4–#6 pending). Balance is checked before send.
4. **Paid messages while a request is pending** are charged to the user into `CHAT_ESCROW`. Accept releases the host share; decline or expiry refunds (PRD §16 #19 proposed default).
5. **Masking** (`ContactMasker`) runs before persist and deliver: normalize case, spelled-out digits and separators; redact phone numbers, emails, URLs and social handles to `XXXXXXXX`; set `masked = true`.
6. Persist, then deliver: the API looks up `conn:{id}` and publishes to `ch:gw:{instance}`, and the gateway holding the socket emits `message.new`; if the recipient is offline or backgrounded send a push (collapsed per thread). `Delivered` and `Read` come from client acks; typing is ephemeral. Read receipts honor privacy settings (Q3).

### 9.11 Safety: reports, strikes, bans

1. `POST /reports {target_id, reason, evidence_asset_ids, comment, context}` creates the report with a severity (Underage Suspect = P0), auto-blocks the target, and queues it in A5.
2. Moderators act in the admin panel. Warn, strike, suspend and ban all go through `AccountStatusService`, the only writer of `users.status`. On ban or suspension it revokes sessions, kicks the WebSocket (`account.restricted`) and returns Screen 56 data.
3. The strike ladder (Warning → Strike 1–3 → suspension; severe cases skip ahead) and expiry (default 90 days) come from `remote_config`. Job `strike.expire` runs daily.
4. Pending strikes: `GET /strikes/pending`; until `POST /strikes/{id}/ack` the `AccountStatusGuard` returns `STRIKE_ACK_REQUIRED` for feed and dashboard routes (Screen 57).
5. Appeals in Q1 go through a linked contact form or email, handled in A5.

### 9.12 Withdrawal (manual in Q1; Screens 32–35, 51)

1. `POST /host/payout-method`: account and PAN fields are encrypted (envelope encryption with Cloud KMS `frndu-pii`) and shown masked. A 7-day edit cooldown applies before withdrawal.
2. `POST /host/kyc` with document assets in the private bucket. Admin A7 reviews, then `VERIFIED` or `REJECTED` with a reason (max 3 retries).
3. `POST /host/withdrawals {amount_diamonds}` with OTP re-auth. Requires KYC `VERIFIED`, balance ≥ minimum, and the payout hold if configured. One transaction posts debit `HOST_EARNINGS`, credit `PAYOUT_CLEARING`, stores a snapshot of fiat amount, fee and net, and sets `PENDING`.
4. A7 approves with maker-checker (second admin) → `PROCESSING`. Finance exports a CSV batch and transfers manually, then marks `COMPLETED` with the bank reference. `FAILED` reverses the ledger entry.
5. Each state sends a push and a System Notice. The same states are reused when Q3 payout automation arrives.

### 9.13 Account deletion and restore (Screens 42, 03A)

1. `POST /account/delete` with OTP re-auth: set `DELETING`, store `deletion_requested_at`, revoke sessions, take hosts offline, hide the profile.
2. Reminders on days 7 and 13 (push or SMS).
3. Login during the grace period returns the `DELETING` status → Screen 03A. `POST /account/restore` (max 3 per rolling 12 months) sets `ACTIVE`.
4. Job `account.hard_delete` at day 14: anonymize PII, delete media in R2 and GCS, keep financial records anonymized per regulation.

### 9.14 Push and notifications

| Channel | Used for | Details |
|---|---|---|
| WebSocket | Live events while the app is open | `seq` and replay (see §7.4) |
| FCM (via `firebase-admin`) | All Android notifications, iOS standard notifications | Android channels: `calls` (high), `chat`, `payments`, `safety`. Collapse keys per chat thread. Invalid tokens are removed |
| APNs VoIP (`apns2`, direct) | iOS incoming calls | Push type `voip`, topic `<bundle>.voip`, priority 10. The app must report the call to CallKit immediately |
| SMS (`SmsProvider`) | OTP, critical fallbacks (verification, KYC, deletion reminders) | DLT templates |

`NotificationModule.notify(userId, type, data)` checks preferences, picks channels, renders `en`/`hi` templates and logs delivery. Critical categories (verification, payouts, safety) cannot be disabled (PRD §10.2).

---

## 10. Layer 5: Data

### 10.1 PostgreSQL (`frndu-pg`, Cloud SQL, PostgreSQL 16, `asia-south1`)

| Item | Decision |
|---|---|
| Start size | 1 vCPU / ~3.75 GB, single zone, automated daily backups + point-in-time recovery. Turn on HA by month 3 (`launch_phase.md` Q2) |
| Access | Cloud Run Cloud SQL connection (unix socket), private IP later. Pool max ~10 connections per instance. Add PgBouncer if instances exceed ~5 |
| ORM and migrations | Drizzle ORM + `drizzle-kit` SQL migrations (reviewable). Needed for partial unique indexes, CHECK constraints, deferred triggers and `FOR UPDATE SKIP LOCKED` |
| Time | `timestamptz` UTC everywhere. Day boundaries (UTC for chat quota, IST for leaderboard/analytics) are computed in code from stored UTC |
| IDs | UUIDv7 generated in the app |
| Money | `bigint` diamonds; fiat as integer paise with currency |
| PII | PAN and bank numbers: envelope-encrypted columns (Cloud KMS `frndu-pii`); phone stored as E.164 plus an HMAC hash for lookups and logs |

### 10.2 Tables and key constraints (Q1)

| Group | Tables | Key constraints and indexes |
|---|---|---|
| Identity | `users`, `user_profiles`, `sessions`, `devices`, `device_tokens`, `auth_events`, `blocks`, `underage_blocks` | `users.phone_e164` unique; `sessions.refresh_hash` unique; `blocks` unique `(blocker_id, blocked_id)`; `underage_blocks` unique salted hash, `expires_at` |
| Media | `media_assets` | `status` enum `PENDING_UPLOAD, UPLOADED, SCANNING, APPROVED, REJECTED, NEEDS_REVIEW, DELETED`; index `(owner_id, purpose)` |
| Hosts | `host_profiles`, `host_verifications`, `host_terms_acceptances`, `favorites` | `host_profiles.host_id` unique; `favorites` unique `(user_id, host_id, type)`; index `(status, sla_due_at)` on verifications |
| Calls | `call_sessions`, `match_requests`, `ratings`, `billing_ticks` | Partial unique `(host_id) WHERE status IN ('RINGING','CONNECTED')` and same on `caller_id`; `billing_ticks` unique `(session_id, minute_index)`; index `(status, next_tick_at)` for the tick worker |
| Ledger | `ledger_accounts`, `ledger_txns`, `ledger_entries`, `wallets` | See §10.3 |
| Payments | `bundles`, `payment_orders`, `webhook_events`, `idempotency_keys` | `payment_orders` unique `(platform, store_transaction_id)`; `webhook_events` unique `(provider, event_id)` |
| Chat | `chat_threads`, `chat_messages`, `chat_requests`, `chat_daily_counters` | `chat_daily_counters` PK `(user_id, host_id, day_utc)`; `chat_messages` unique `(thread_id, client_msg_id)`; index `(thread_id, created_at)` |
| Safety | `reports`, `strikes`, `moderation_events` | Index `(status, severity, created_at)` on reports |
| Payouts | `withdrawal_methods`, `kyc_records`, `withdrawals` | Index `(status, created_at)` on withdrawals |
| Config | `remote_config`, `feature_flags`, `legal_documents`, `legal_acceptances`, `notification_preferences`, `notifications` | `legal_acceptances` unique `(user_id, doc_type, version)` |
| Admin | `admin_users`, `approvals`, `audit_log` | `audit_log` append-only (no UPDATE/DELETE grants) |
| Jobs | schema `pgboss` | Managed by `pg-boss` |

### 10.3 Ledger design

- `ledger_accounts(id, kind, owner_user_id, UNIQUE(kind, owner_user_id))`. Kinds: `USER_SPEND`, `HOST_EARNINGS`, `CHAT_ESCROW` (liabilities: credit increases balance); `PLATFORM_COMMISSION` (revenue); `STORE_CLEARING` (asset: debit increases); `PROMO` (expense); `REFUND`; `PAYOUT_CLEARING`.
- `ledger_txns(id, type, ref_type, ref_id, idempotency_key UNIQUE)`. Types follow PRD: `RECHARGE, CALL, GIFT, CHAT, EARNING, PAYOUT, REFUND, ADJUST`, plus `REFERRAL` (added for Screen 47, PRD §16 D7).
- `ledger_entries(id, txn_id, account_id, direction, amount > 0, balance_after)` with a **deferred constraint trigger** so each transaction's debits equal its credits.
- `wallets(account_id PK, balance, version)` is a cached balance updated in the same transaction (row lock `FOR UPDATE`). A nightly job recomputes balances from entries and alerts on drift.
- Spending cannot go below zero (checked in `LedgerService` under the row lock). Chargeback reversals may drive the balance negative, which blocks calls until cleared.
- Worked examples:

| Event | Debit | Credit |
|---|---|---|
| Recharge 550 💎 (500 + 50 bonus) | `STORE_CLEARING` 500; `PROMO` 50 | `USER_SPEND` 550 |
| Call minute at 80 💎, commission 30% | `USER_SPEND` 80 | `HOST_EARNINGS` 56; `PLATFORM_COMMISSION` 24 |
| Paid chat message while request pending | `USER_SPEND` | `CHAT_ESCROW` |
| Request accepted | `CHAT_ESCROW` | `HOST_EARNINGS` + `PLATFORM_COMMISSION` |
| Withdrawal requested | `HOST_EARNINGS` | `PAYOUT_CLEARING` |
| Billing refund | `HOST_EARNINGS`, `PLATFORM_COMMISSION` | `USER_SPEND` |

### 10.4 Redis (Upstash)

Used only for ephemeral and coordination data. Postgres remains the system of record.

| Key / channel | Type | TTL | Purpose |
|---|---|---|---|
| `otp:{phoneHash}` | hash | 300 s | OTP HMAC and attempts |
| `otp:lock:{phoneHash}`, `otp:cooldown:{phoneHash}` | string | 900 s / 60 s | Lockout and resend cooldown |
| `rl:{scope}:{id}` | counter | window | Rate limits |
| `presence:host:{id}` | hash | none (reaper cleans) | Status, channel flags, gateway instance |
| `online:mode:voice`, `online:mode:video` | set | none | Candidates for Quick Match |
| `gw:{instance}` | string | 30 s | Gateway liveness |
| `conn:{userId}` | set | none (reaper cleans) | Which gateway instances hold this user's sockets |
| `rank:feed:{category}` | zset | refreshed every 60 s | Ranked hosts |
| `lock:host:{id}` | string | 35 s | Quick Match / ring lock |
| `cooldown:match:{user}:{host}` | string | 60 s | Rematch cooldown |
| `host:{id}:missed_streak` | counter | none | Auto-offline after 3 |
| `seq:{userId}`, `events:{userId}` | counter, capped list | 5 min | WebSocket replay |
| `cfg:*` | string | 60 s | Config and flag cache |
| `ch:presence`, `ch:gw:{instance}` | pub/sub | n/a | Fan-out |

Cost control: heartbeats are tracked in process and never written to Redis. Writes happen on state changes only.

### 10.5 Retention

| Data | Retention | Source |
|---|---|---|
| Verification media | Deleted 90 days after decision (lifecycle backstop 120 d) | PRD §13 |
| In-call moderation evidence frames | 90 days (proposed) | Needs T&S/Legal confirmation |
| User call history | 12 months | PRD Screen 45 |
| Notifications | 30 days | PRD Screen 44 |
| Reports and outcomes | 12 months | PRD Screen 58 |
| Deleted accounts | PII removed after 14-day grace; financial records anonymized | PRD Screen 42 |
| Chat messages | Not specified. Needs a decision | PRD gap |
| Underage block hashes | 12 months | PRD Screen 06 |

---

## 11. Storage and media

### 11.1 Buckets

| Bucket | Provider and location | Access | Contents | Lifecycle |
|---|---|---|---|---|
| `frndu-{env}-quarantine` | GCS, `asia-south1` | Private. Clients write only through short-lived signed URLs; worker reads | Raw uploads awaiting processing | Delete after 1 day |
| `frndu-{env}-private` | GCS, `asia-south1` | Private, uniform access, public access prevention on. API and worker only; admin views via signed GET (5 min) | Verification video/audio, KYC documents, moderation frames, report evidence, exports | Per prefix: `verification/` 120 d, `moderation/` 90 d, `exports/` 7 d; `kyc/` per Legal |
| `frndu-{env}-public` | Cloudflare R2 (APAC hint), served at `cdn.frndu.app` | Public read via CDN; worker writes with S3 API keys | Approved avatars, host media, banners, Lottie | Immutable random keys, `Cache-Control: public, max-age=31536000, immutable` |

Why this split: sensitive media stays in India under Google-managed AES-256 encryption at rest and strict IAM. Public images are served from R2 behind Cloudflare so image traffic has no egress cost. Free tiers: R2 has a free monthly allowance (about 10 GB) and no egress fees; GCS "Always Free" storage applies only to US regions, so Mumbai storage costs a few rupees at this scale; Firebase Storage default buckets now need the Blaze plan, so we use GCS directly. Verify limits at setup.

### 11.2 Upload purposes

Server limits are enforced by the signed URL (content type and size range) and re-checked on `complete`. Clients also compress before upload.

| Purpose | Max size | Types | Final bucket | Processing | Moderation | Visible when |
|---|---|---|---|---|---|---|
| `avatar` | 2 MB (client sends ≤ 500 KB) | jpeg, png, webp | public | `sharp`: WebP 1080 + 320 thumb + blurhash, EXIF stripped | Vision SafeSearch | After approval |
| `host_cover` | 2 MB | jpeg, png, webp | public | Same | Vision SafeSearch | After approval |
| `host_verification_video` | 15 MB | mp4 (H.264/AAC) | private | `ffprobe`, poster frame | Human (A2) | Never public |
| `host_intro_audio` | 1 MB, ≤ 30 s (config) | m4a | private → public after approval | `ffprobe` | Human (A5) | After approval |
| `kyc_document` | 5 MB | jpeg, png | private | Re-encode | Human (A7) | Never public |
| `report_evidence` | 5 MB, max 3 | jpeg, png | private | Re-encode | Moderator | Never public |
| `host_verification_audio` (Q2) | 2 MB | m4a | private | `ffprobe` | Human (A2) | Never public |
| `chat_image` (Q3) | 1 MB | jpeg, webp | private (delivered by signed URL) | EXIF stripped | Vision SafeSearch | Recipient after scan |
| `chat_voice_note` (Q3) | ~1 MB, ≤ 60 s | m4a | private | `ffprobe` | Reports | Recipient |
| `ticket_attachment`, `appeal_evidence` (Q3) | 10 MB each, max 3 | jpeg, png, pdf | private | Re-encode images | Agent | Never public |
| `data_export` (Q3) | n/a | zip | private | n/a | n/a | Owner via signed URL |
| `banner`, `gift_lottie` (admin) | 1 MB | webp, json | public | Admin upload | Admin | On publish |

### 11.3 Access and hygiene
- No service account keys. Cloud Run services use attached service accounts: `sa-api`, `sa-worker`, `sa-moderation`. Signed URLs use IAM `signBlob` (token creator role on itself).
- Least privilege: `sa-api` creates sessions and signed URLs; `sa-worker` reads quarantine and writes private/public; `sa-moderation` writes only `moderation/` frames.
- Stale `PENDING_UPLOAD` rows and quarantine objects are removed by `media.gc` hourly, with the bucket lifecycle as backstop.
- Every admin read of private media is audit-logged.
- Public URLs are random and unguessable; nothing sensitive is ever stored in the public bucket.
- Code reaches storage through an `ObjectStorage` interface with `gcs` (private buckets) and `s3` (R2 public bucket, MinIO locally) drivers. KMS (`gcp`/`local`) and moderation (`vision`/`stub`) use the same driver pattern; see `env_setup.md` §7.

---

## 12. Realtime and calls

### 12.1 WebSocket gateway (inside `frndu-api`)

| Item | Setting |
|---|---|
| Library | NestJS `@nestjs/platform-ws` (raw WebSocket, JSON envelope) |
| Cloud Run | 1 vCPU / 1 GiB, concurrency 250, request timeout 3600 s, CPU always allocated, min 1, max 10 instances (cost cap) |
| Auth | First frame carries the access token; unauthenticated sockets close after 5 s |
| Limits | 64 KB max payload; per-socket message rate limit; slow-consumer disconnect |
| Registry | In-process map `userId → sockets`. `conn:{userId}` in Redis lists instances holding sockets |
| Fan-out | To one user: `SMEMBERS conn:{id}` → `PUBLISH ch:gw:{instance}`. Presence is broadcast on `ch:presence` and filtered by each socket's `feed.subscribe` list |
| Connection lifetime | Cloud Run ends connections at about 60 minutes. Clients proactively reconnect at 50–55 minutes with jitter to avoid a reconnect storm |
| Shutdown | On SIGTERM close with a "restarting" code; clients reconnect with backoff |
| Scale path | Move the gateway to VMs or GKE at about 5k concurrent sockets |
| Replay | `seq:{user}` and `events:{user}` (last 100 events, 5 min). Beyond that, the server sends `resync` and the client refetches via REST |

### 12.2 LiveKit Cloud

| Item | Setting |
|---|---|
| Project | `frndu-prod` and `frndu-stg` (separate API keys in Secret Manager) |
| Room | `call_{call_id}`, created on accept, deleted on end |
| Token | `livekit-server-sdk` `AccessToken`: identity = user id; grants `roomJoin`, `room`, `canSubscribe`; `canPublish` limited to microphone for voice calls (camera added server-side on Q2 upgrade acceptance); no data publishing; TTL 10 min to join |
| Media | Opus with DTX; video simulcast, adaptive stream, dynacast; capped at 720p/30 fps, about 1.5 Mbps; automatic audio-only degradation (Screen 19) |
| Encryption | Transport encryption only. No end-to-end encryption, because server-side frame sampling (Screen 38) needs access to frames. Disclose in Privacy Policy |
| Webhooks | `room_started`, `room_finished`, `participant_joined`, `participant_left`, track events → `/webhooks/livekit`, verified with `WebhookReceiver`, deduped by event id |
| Moderation | Hidden subscriber participant (`hidden` grant) |
| TURN | Included in LiveKit Cloud |
| Region | Confirm India edge presence and latency in a spike |
| Abstraction | `RtcProvider` interface: `createRoom`, `mintToken`, `endRoom`, `listParticipants`, `handleWebhook`. Lets us switch to Agora or self-hosted LiveKit |
| Recording | None stored. Only sampled frames, per §9.8 |

---

## 13. Background jobs (`frndu-worker`)

`pg-boss` on Postgres (schema `pgboss`). At launch these loops run inside `frndu-api` (`ROLE=all`) to save one always-on service. When load requires, deploy `frndu-worker` separately on Cloud Run with CPU always allocated, min 1 instance, and a `/healthz` endpoint. Multiple worker instances are safe because claims use `SKIP LOCKED` and schedules are singletons.

| Job | Trigger | Notes |
|---|---|---|
| `billing.tick` loop | Every 1 s (dedicated loop, not a queued job) | Claims due calls with `FOR UPDATE SKIP LOCKED`; see §9.7 |
| `call.ring_timeout` | Delayed 30 s from ring start | Marks `MISSED` |
| `call.reconnect_timeout` | Delayed 10 s from `participant_left` | Ends call unless participant rejoined |
| `call.reaper` | Every 30 s | Ends orphaned or over-long calls |
| `presence.reaper` | Every 15 s | Offlines hosts of expired gateways |
| `ranking.refresh` | Every 60 s | Rebuilds `rank:feed:*` |
| `media.process` | On `complete` | Re-encode, moderate, publish |
| `verification.process` | On submit | Probe, poster |
| `verification.sla_alert` | Every 5 min | Alerts at 75% of SLA; escalate on breach |
| `moderation.attach` | On video call connect | Starts the hidden subscriber |
| `push.send`, `sms.send` | On demand | Retries with backoff; SMS provider fallback |
| `media.gc` | Hourly | Orphan cleanup |
| `media.purge` | Daily | Verification media 90 days after decision |
| `strike.expire` | Daily | Expires strikes |
| `account.deletion_reminder` | Day 7 and 13 | Push or SMS |
| `account.hard_delete` | Day 14 | Anonymize and delete media |
| `ledger.reconcile` | Daily | Entries balance, wallets equal sums, call gross equals ticks |
| `payments.reconcile` | Daily; pending check every 10 min | Alert if an order stays pending > 30 min |
| `withdrawal.export` | Admin-triggered | CSV batch for Finance |

Jobs use idempotent handlers and a retry policy with a dead-letter queue visible in the admin dashboard.

---

## 14. Security

| Area | Controls |
|---|---|
| Transport | TLS 1.2+ at Cloudflare (Full strict), HSTS; service-to-service calls use Cloud Run IAM and OIDC identity tokens |
| Identity | OTP rules from §9.1; ES256 JWT, 15-minute access; rotating refresh with reuse detection; device binding; App Check on auth and sensitive routes; ban/suspend revokes sessions and kicks sockets within 10 s |
| Authorization | RBAC (`USER`, `HOST`, admin roles); ownership checks on every resource; admin API uses a separate audience |
| Data at rest | Cloud SQL and GCS encrypted by default; PAN and bank details also envelope-encrypted with KMS `frndu-pii`; phone numbers hashed (HMAC) for lookups and logs |
| Secrets | Secret Manager only. No secrets in the repo or the app. No service account key files |
| Input | DTO validation, parameterized queries, upload magic-byte checks and re-encoding, escaped output in the admin UI |
| Abuse | Rate limits (Redis + Cloudflare), WAF, device/IP linkage records, root/jailbreak and emulator signals (`safe_device`), App Check (Play Integrity, App Attest) |
| **SMS pumping** | OTP endpoints are a cost attack surface. Restrict to `+91`, App Check required, per-phone/IP/device limits (server-OTP mode), a daily SMS spend cap with an alert, and block abnormal prefixes. With Firebase Phone Auth: explicit SMS region policy (`IN` only), App Check enforcement and reCAPTCHA SMS defense |
| Payments | Server-side verification only; idempotent credit; signature-verified webhooks; no card data stored; daily reconciliation |
| Webhooks | Signature check per provider, dedupe by event id, Cloudflare bot rules skipped on `/v1/webhooks/*` |
| Admin | Google SSO + TOTP, IP allow-list, 30-minute session timeout, maker-checker, append-only audit log, PII masked with logged reveal |
| Privacy (DPDP) | Consent via `legal_acceptances`; retention per §10.5; deletion flow; export in Q3; Grievance Officer; 18+ gate. Legal review required |
| Supply chain | Lockfiles, Dependabot, Artifact Registry vulnerability scanning, minimal non-root container images |
| Certificate pinning | PRD §13 asks for it. Cloudflare rotates certificates, so pinning needs a decision: pin an issuing-CA chain, move to a Google-managed certificate on a load balancer, or accept App Check as the control |
| Testing | Basic penetration test before store submission; threat-model review of OTP, billing, uploads and webhooks |

---

## 15. Observability and disaster recovery

**Logs and traces**
- Structured JSON logs to Cloud Logging with request id and hashed user id; PII redaction; 30-day retention.
- OpenTelemetry traces (sampled) to Cloud Trace.
- Errors: Sentry for `api`, `worker`, `moderation`, `admin`; Crashlytics for the mobile app.

**Metrics and alerts** (Cloud Monitoring custom metrics)

| Metric | Alert |
|---|---|
| Billing tick lag (now minus oldest due `next_tick_at`) | > 5 s |
| 5xx rate, p95 latency | Above SLO (API p95 < 300 ms) |
| Active sockets, concurrent calls | Capacity thresholds from §1 |
| Job queue depth and oldest job age | Growing |
| OTP send success rate; SMS spend per day | Drop or cap breach |
| Store verification failures; orders pending > 30 min | Any |
| Verification SLA | 75% of window and breach |
| DB CPU, connections, replication/backup status | Thresholds |
| Moderation frames per day and cost | Over budget |
| LiveKit minutes and cost | Over budget |
| GCP budget | 50%, 80%, 100% |

Uptime checks: `/healthz` for `api` and `worker`, `GET /config` through Cloudflare. Notification channels: email, Slack or Google Chat, and the Cloud Console mobile app.

**Dashboards:** operations in Cloud Monitoring; business metrics (PRD §11) in Looker Studio over BigQuery export of Firebase Analytics, plus SQL views on Postgres for money.

**Backups and recovery**
- Cloud SQL: daily automated backups plus point-in-time recovery (7 days). Target RPO of minutes, RTO of 1–2 hours (restore to a new instance, repoint). Restore drill every month.
- GCS: object soft-delete enabled. R2 public assets: weekly sync to a Nearline GCS bucket `frndu-{env}-public-backup`, because originals are deleted after processing.
- Config and code: in Git; secrets recreated from Secret Manager.

**Kill switches (feature flags):** `signups.enabled`, `calls.enabled`, `chat.enabled`, `moderation.sampling_enabled`, `payments.gateway_enabled`, `maintenance.mode`.

**Runbooks to write before launch:** stuck billing ticks; LiveKit outage; payments stuck pending; SMS provider failure and switch; DB restore; abuse or signup spike; moderation false positives; leaked key rotation.

**Load testing:** k6 for REST and WebSocket at 2× the §1 targets, and the LiveKit CLI load test for rooms, before launch and before each scale step.

---

## 16. CI/CD and environments

| Item | Design |
|---|---|
| Source | GitHub monorepo (§4). `dev` deploys to staging automatically; `main` deploys to prod with manual approval |
| Backend pipeline | Lint → unit and integration tests → Docker build (multi-stage) → push to Artifact Registry `asia-south1-docker.pkg.dev/frndu-{env}/frndu` → run migrations (Cloud Run Job `frndu-migrate`) → deploy `frndu-api` and `frndu-worker` with a gradual traffic shift |
| Auth to GCP | GitHub Actions with Workload Identity Federation (`sa-deploy`). No keys |
| Moderation service | Python image with the ONNX model baked in and versioned |
| Admin | Build → Firebase Hosting deploy; preview channel per pull request |
| Mobile | Fastlane (`match` for iOS signing, `supply` for Play). Builds on a macOS runner or Codemagic. Staging builds to TestFlight, Play internal/closed testing and Firebase App Distribution; symbol upload to Crashlytics |
| Contracts | OpenAPI generated on every API change; Dart and TypeScript clients regenerated; breaking-change check |
| DB migrations | Forward-only, expand/contract so old and new code can run together; destructive changes need review |
| Tests that must exist | Ledger balance (every transaction nets to zero), tick idempotency, host-lock concurrency, OTP lockout, upload purpose limits, IAP replay |
| Config | Env vars from Secret Manager per project; `.env.example` in repo; staging uses sandbox keys for IAP and SMS |
| Infrastructure as code | `gcloud` scripts in `infra/` for launch; Terraform after launch |

---

## 17. Cost (Q1 estimates)

Planning estimates only. Re-check prices when provisioning.

### 17.1 Spend by period

| Period | Where | Cost |
|---|---|---|
| Oct 7 – about Nov 22 | Local Docker, Firebase dev project (Spark), local `livekit-server` | ₹0 (plus store accounts and domain) |
| About Nov 23 – Dec 6 | `frndu-stg` on the GCP trial: API scales to zero, small Cloud SQL, Upstash and LiveKit free tiers, Firebase test numbers | About $15–30/month, paid from trial credit |
| About Dec 7 onward | `frndu-prod` (consolidated, §17.2), created before the Dec 14 store submission, plus staging | About $115–150/month for prod plus $15–30 for staging, from credit |
| After the trial | Paid billing account | About ₹10–13K/month fixed |

The [$300 credit lasts 90 days](https://cloud.google.com/signup-faqs?hl=en) (to about Feb 21 if started Nov 23). At roughly $130–180/month for both environments, the credit runs out around early February, about five weeks after launch, before the 90 days end. Plan to upgrade to a paid account by late January so nothing is suspended. Calendar reminders: Jan 15 and Jan 25. Not covered by the credit: LiveKit, Upstash, SMS (if not Firebase), Apple and Google fees, domain.

### 17.2 Consolidated prod, fixed monthly

| Item | Monthly (₹) | Notes |
|---|---|---|
| `frndu-api` with worker loops (1 vCPU / 1 GiB, always on) | 4–5K | `ROLE=all` at launch |
| `frndu-moderation` | 0–3K | Min 0; pre-warm when a call starts ringing so cold start overlaps call setup. Min 1 once video calls are common |
| Cloud SQL (1 vCPU, ~3.75 GB, backups) | 4–6K | HA roughly doubles it, from month 3 |
| Upstash Redis | 0.5–2K | Presence writes on change only |
| GCS, R2, Secret Manager, KMS, logging | 0.5–1.5K | |
| Cloudflare, Firebase (excluding SMS), Sentry, GitHub | 0 | Free tiers |
| **Fixed subtotal** | **about ₹9–17K, typically ₹10–13K** | Against a placeholder cap of ₹25K |

### 17.3 Variable costs

| Item | Cost | Notes |
|---|---|---|
| Calls (LiveKit Cloud) | About ₹0.1–0.7 per call-minute depending on plan and video | Free tier about 5,000 minutes; paid plans from about $50/month (check allotments) |
| OTP SMS, Firebase mode | Per SMS beyond the first 10 per day | Requires the Blaze plan. India rate to be confirmed on Google's pricing table |
| OTP SMS, MSG91 mode | Per SMS from a quote | DLT registration required |
| Vision API (avatars and borderline frames) | Free first 1,000 per month, then about $1.5 per 1,000 (verify) | |
| One-time and annual | Apple Developer $99/yr, Google Play $25 once, domain about ₹1K/yr | |

OTP decision by Nov 15: estimate monthly SMS volume (signups plus re-logins), get the India price from Firebase and an MSG91 quote, and pick the cheaper provider that meets delivery quality.

### 17.4 Cost levers
- API and worker in one service at launch; split only when load needs it.
- Moderation at min 0 with pre-warm; raise the sampling interval; sample video calls only.
- Smallest production-grade Cloud SQL; staging scales to zero and is stopped or deleted when idle.
- Cap Cloud Run max instances; use a fixed Redis plan if command-based billing grows.
- Long-lived refresh tokens and the `+91` restriction reduce OTP sends.
- Self-host LiveKit when the call bill passes about ₹8–10K/month, using a provider with cheap included bandwidth (verify current transfer allowances). A VM-only deployment was considered and rejected for the main stack because of the ops burden.
- Budget alerts: GCP at $50, $150 and $250 during the trial, then 50%, 80% and 100% of the monthly cap.

### 17.5 Scale triggers

| Signal | Action |
|---|---|
| Sockets above ~1.5k per API instance group | Add instances; plan gateway split |
| Sockets ~5k | Move the WebSocket gateway to VMs or GKE |
| DB CPU above 60% sustained | Larger instance, HA, then read replica for feed and history |
| Billing tick lag above 3 s | Split out `frndu-worker` and add instances |
| Calls become a top-two cost line | Volume pricing, or self-host LiveKit on a host with cheap bandwidth |
| Moderation cost rising | Tune the self-hosted classifier; reduce vendor calls |

---

## 18. Q2 and Q3 extension points

| Feature (phase) | Where it plugs in |
|---|---|
| Presence push, Favorites list (Q2) | `favorites` data stored from Q1; new job `presence.push` with caps (1/6 h/host/user, 5/day, quiet hours); `NotificationModule` |
| Notification Center (Q2) | `notifications` table already written; add `GET /notifications` and read state |
| Call history (Q2) | Read API over `call_sessions` and `ledger_txns` |
| Gifts (Q2) | `GiftModule`, ledger type `GIFT`, Lottie in R2, catalog in admin A9 |
| Voice → video upgrade (Q2) | `call.upgrade_request` event; on host accept the server updates the participant's LiveKit publish permission and switches the tick rate at the next boundary (PRD #12 default) |
| Voice verification, reviews page, female conversion (Q2) | New upload purpose; read APIs; reuse verification pipeline |
| Infra stage 2 (Q2) | HA Postgres, API and worker split, Redis fan-out load test, possible self-hosted classifier changes |
| Disputes (Q3) | `DisputeModule`; auto-resolve from `billing_ticks` and LiveKit events; `REFUND` ledger entries |
| Promo, first-recharge, referrals (Q3) | `PromoModule`, `ReferralModule`; `PROMO` account; ledger type `REFERRAL`; fraud checks on device and payment linkage |
| Levels, leaderboard, followers, schedule/DND (Q3) | Daily jobs on ledger aggregates; `availability_schedules` with delayed jobs |
| Chat media (Q3) | Existing upload pipeline with new purposes |
| Male host program, reversion (Q3) | Admin A3; `host_status` transitions through `AccountStatusService` |
| Privacy and devices, data export, change phone (Q3) | `sessions` listing; export job to private bucket; OTP change flow |
| Tickets and appeals (Q3) | Helpdesk integration or `SupportModule`; A6, A11 |
| Automated KYC and payouts (Q3) | `KycProvider` and `PayoutProvider` interfaces replace the manual steps in §9.12 |
| CMS and analytics dashboards (Q3) | Admin A10, A12 |

---

## 19. Risks, spikes and open decisions

### 19.1 Spikes (first two weeks, 2–3 days each)

| # | Spike | Decides |
|---|---|---|
| 1 | In-call frame capture on LiveKit with hidden subscriber, plus classifier cost | RTC vendor and moderation design |
| 2 | Flutter incoming call from killed state: iOS PushKit/CallKit and Android full-screen intent | Schedule risk for calls |
| 3 | Consumable purchases and refunds in both store sandboxes | IAP design |
| 4 | About 1k WebSocket connections on Cloud Run including 60-minute reconnects | Gateway sizing |
| 5 | OTP provider and DLT turnaround | Launch timeline |
| 6 | Cloud Run custom domain mapping in `asia-south1` behind Cloudflare | Edge design |
| 7 | LiveKit India latency and Cloud Vision accuracy on sample frames | Quality gates |

### 19.2 Top risks

| Risk | Mitigation |
|---|---|
| iOS CallKit and VoIP push integration slips | Spike 2 first; keep a push-notification fallback ring |
| Moderation cost or accuracy | Self-hosted classifier, thresholds in config, human review path, kill switch |
| Store review (UGC, calling, payments) | Submit by Dec 14, review notes, demo accounts |
| SMS pumping cost | §14 controls and daily SMS cap |
| Single Postgres instance | PITR, tested restores, HA by month 3 |
| Call cost growth | Per-minute cost tracking from day one |
| Small team | Consolidate services at launch; apply cut rules in `launch_phase.md` |

### 19.3 Decisions needed

| Decision | Default |
|---|---|
| Domain name | `frndu.app` is a placeholder |
| OTP provider for production | Decide by Nov 15: Firebase Phone Auth vs MSG91 + secondary, after comparing India per-SMS prices. Dev and staging use Firebase either way |
| GCP trial start | About Nov 23 for staging; prod project about Dec 7 |
| Upgrade to paid billing | By late January, when the credit is expected to run out (the 90-day limit is about Feb 21) |
| RTC vendor | LiveKit Cloud after spike 1 (Agora plan B) |
| Certificate pinning approach | Decide with the edge design |
| Chat message retention | Not set in PRD |
| Payout hold period before withdrawal | 0 days until Finance decides |
| UPI/card gateway at launch | Off; store billing only |
| Quick Match invite timeout | PRD 30 s; shorter needed for the 10 s target |

### 19.4 PRD conflicts that affect architecture
- PRD §13 "50k concurrent connections at launch" vs traffic plan (see §1).
- Chat price in fractional rupees vs integer diamonds (PRD §16 #2, #4–#6).
- Two wallet kinds (spend vs earnings) are an implementation reading of the PRD's separate user and host wallets.
- Light/Dark theme (PRD D5) only affects the client.
- If Firebase Phone Auth is the production provider, PRD Screens 02–03 rules (5 sends/hour/phone and a 15-minute lockout enforced by our server, and a secondary SMS provider on gateway failure) cannot be fully enforced; Firebase's own limits apply. Needs a PRD decision.

---

## 20. Resource inventory

Naming: `frndu-{env}-{resource}`, region `asia-south1` unless stated. `{env}` = `stg` or `prod`.

| Provider | Resource | Name | Purpose |
|---|---|---|---|
| GCP | Projects | `frndu-stg`, `frndu-prod` | Isolation of environments |
| GCP | Billing account and budgets | one account for both projects | $300 / 90-day trial, then paid; alerts at $50, $150, $250 |
| GCP | Cloud Run services | `frndu-api` (with worker loops at launch), `frndu-worker` (later), `frndu-moderation` | REST + WebSocket; jobs and ticks; frame moderation |
| GCP | Cloud Run job | `frndu-migrate` | Database migrations |
| GCP | Cloud SQL | `frndu-pg` (PostgreSQL 16) | System of record |
| GCP | Artifact Registry | `frndu` | Container images |
| GCP | Cloud Storage | `frndu-{env}-quarantine`, `frndu-{env}-private`, `frndu-{env}-public-backup` | Uploads, sensitive media, backup of public assets |
| GCP | Secret Manager | `db-url`, `jwt-signing-key`, `otp-pepper`, `sms-api-key`, `livekit-key`, `livekit-secret`, `apns-key`, `r2-keys`, `edge-secret` | Secrets |
| GCP | Cloud KMS | key ring `frndu`, key `frndu-pii` | Field-level encryption |
| GCP | Pub/Sub | topic `frndu-play-rtdn`, push subscription to `/webhooks/google-play` | Play purchase notifications |
| GCP | Service accounts | `sa-api`, `sa-worker`, `sa-moderation`, `sa-deploy` | Least-privilege identities |
| GCP | APIs | Cloud Vision, IAM Credentials, Cloud Logging/Monitoring/Trace | Moderation, signed URLs, observability |
| Firebase | Project (on the GCP project) | `frndu-{env}` (plus `frndu-dev` on Spark for local work) | FCM, App Check, Phone Auth (Blaze needed for SMS), Crashlytics, Analytics (BigQuery export), App Distribution |
| Firebase | Hosting site | `frndu-admin` | Admin web app |
| Cloudflare | Zone, R2 bucket | `frndu.app`, `frndu-{env}-public` | DNS, WAF, CDN, public assets |
| LiveKit | Cloud projects | `frndu-stg`, `frndu-prod` | SFU, TURN |
| Upstash | Redis databases | `frndu-{env}-redis` (Mumbai if offered) | Presence, locks, fan-out |
| MSG91 + second SMS provider (only if chosen for production) | Accounts, DLT entity and templates | n/a | OTP and critical SMS |
| Local | Docker Compose services | see `env_setup.md` | Postgres, Redis, MinIO, `livekit-server` |
| Apple | Developer org, App ID, auth key (`.p8`) for APNs standard and VoIP, IAP products, App Store Server API key | n/a | iOS distribution, push, purchases |
| Google Play | Developer org account, app, API access linked to `sa-api`, IAP products, Data safety form | n/a | Android distribution and purchase verification |
| Sentry | Organization | `frndu` | Backend and admin errors |
| GitHub | Repository and Actions | `frndu` | Source, CI/CD |
| Google Workspace | Domain | `frndu.app` | Admin SSO, support mailbox |
| Registrar | Domain | `frndu.app` (TBD) | Domain |
| Tools | Fastlane, k6, LiveKit CLI | n/a | Release, load tests |

---

## 21. Q1 screen-to-service traceability

Every Q1 screen (`launch_phase.md` §5) and the services behind it.

| Screens | Modules | Resources and notes |
|---|---|---|
| 01 | Config, Auth | `GET /config`, `GET /auth/session`, secure token storage |
| 02, 03 | Auth | App Check; `OtpProvider`: Firebase Phone Auth (token exchange) or server OTP (Redis keys, MSG91 + secondary, DLT template, SMS Retriever) |
| 03A, 42 | Users | `/account/delete`, `/account/restore`, `account.hard_delete` job |
| 04, 05, 06 | Users, Media | `/users/gender`, `/users/profile`, `intended_role`, avatar pipeline (§9.2), DOB gate, `underage_blocks`. Screen 05 is a client choice stored as `intended_role` |
| 07, 08, 09A, 10, 11, 11A | HostVerification, Media, Admin A2 | GCS resumable upload (§9.3), `/host/verification`, `/host/languages`, `/host/terms/accept`, SLA timers, WS `verification.result` |
| 12 | Client only | `permission_handler`, no backend |
| 13, 13.1, 14, 15, 16, 17 | Feed, Match, Presence, Call | `rank:feed:*`, `online:mode:*`, `lock:host:*`, `call_sessions`, LiveKit tokens |
| 18, 19, 20, 22, 23 | Call, Billing, Safety, Notification | LiveKit rooms and webhooks, tick worker, APNs VoIP and FCM, `moderation` service, ratings and favorites |
| 24, 25, 26 | Host, Presence, Media | `/host/availability`, `/host/calls`, `/host/profile`, `host_cover` upload, intro audio review |
| 27, 28 | Chat, Notification | Chat tables, quota counter, `ContactMasker`, `CHAT_ESCROW`, WS `message.*` |
| 30, 31, 48 | Wallet, Billing | Play Developer API, App Store Server API, Pub/Sub `frndu-play-rtdn`, ledger, `payment_orders` |
| 32, 33, 34, 35, 51 | Payout, Admin A7 | `withdrawal_methods`, `kyc_records`, `withdrawals`, KMS `frndu-pii`, maker-checker, CSV export |
| 38, 39, 41, 56, 57, 59 | Safety, Users, Admin A5 | `frndu-moderation`, `reports`, `strikes`, `AccountStatusService`, static Safety Center content |
| 40, 60, 63, 64, 65, 68 | Users, Config, Notification | `/notification-preferences`, `/legal/*`, `/config`, `/help/articles` (static FAQ) |
| Admin (A1, A2, A4, A5, A7, A9, A13) | AdminModule | `/admin/v1/*`, Google SSO + TOTP, `approvals`, `audit_log` |

Q2/Q3 REST endpoints from PRD §15 not listed in §7.3 (`/gifts/send`, `/host/apply-male`, `/host/eligibility`, `/host/leaderboard`, `/host/revert` and the "additional" group) belong to their phases (§18).
