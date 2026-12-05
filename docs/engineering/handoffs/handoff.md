# Dilki implementation handoff

As of **29 Nov 2026**, branch `feature/profile`, latest pushed implementation commit `45994c8`. This replaces the old UI-only handoff.
**Status:** real sign-in → onboarding → host video review → activation → online host discovery; real account editing/logout. Calling and money movement remain unimplemented.
**Legend:** **Real** = connected implementation with persisted server/device state; **Partial** = working subset; **UI** = screens/controllers exist, backing service or SDK missing. These labels do not certify production deployment.

## Every mobile screen

All **58 registered design IDs** are listed below, including sheets/overlays. Layouts share responsive sizing, safe areas, keyboard handling and five UI languages: English, Hindi, Kannada, Tamil, Telugu.

| IDs and screens | Implemented behavior / remaining gap |
|---|---|
| 00 Shell; 00.1 Drawer | **Partial:** real account identity, role navigation, edit entry, logout; continuous background across drawer/page. Wallet/unread totals remain placeholders. |
| 01 Welcome/startup; 01.1 Language; 02 Phone; 03 OTP | **Real:** config/session routing, saved locale, India +91 OTP, resend/rate limits, secure tokens, refresh and logout. |
| 03A Account restore | **UI:** deletion lookup and restore APIs missing. |
| 04 Gender; 05 Role; 06 Basic profile | **Real:** permanent gender, intended role, nickname validation, DOB/age/state/languages; shared personal-photo picker and 20 gender-matched preset avatars; upload/moderation and profile save. |
| 06.1 Underage; 12 Permissions | **Real:** age enforcement, native permission requests/settings recovery, persisted onboarding progress. |
| 07 Verification method; 08 Verification video; 09A Host languages | **Real:** challenge/script, native recording/review, bounded MP4 preparation, private signed upload, processing polling/retry, saved languages. |
| 10 Pending review; 11 Approved/rejected; 11A Tutorial/terms | **Real:** application status, rejection/retry/lock states, tutorial playback, versioned host terms and activation. |
| 13 Home; 16 Public host profile | **Real discovery:** approved host identity/photo/languages, paginated feed, presence polling and profile opening. Calls, chat, favorites, ratings/followers and balances remain unavailable/placeholders. |
| 14 Filter/search | **Partial:** real language/mode feed filters; name search, recent searches and age filtering lack backend support. |
| 13.1 Quick Match; 15 Matching radar | **UI:** matching/quote/cancel backend missing. |
| 17 Outgoing; 18 Incoming; 19 Video; 20 Voice; 22 Low balance; 23 Call ended; 38 Moderation | **UI:** call lifecycle/billing backend missing; media uses `NoCallMedia`, with no RTC connection or real face detection. |
| 24 Host dashboard | **Real:** identity, readiness requirements, persisted Voice/Video switches, Online/Offline, 15-second foreground heartbeats, device-owned leases, reconnect/resume/expiry reconciliation. Today metrics show `—`, not measured zeroes. |
| 25 Call history; 69 Leaderboard | **UI:** history, ranking and measured analytics services missing. |
| 26 Host account settings; 40 User account settings; 40.1 Edit profile | **Partial:** real identity/details/editing, avatar processing, name/state/language saves, skeleton/retry, shared logout; unavailable values show `—`. Other settings destinations depend on the services below. No account IDs or Switch to User. |
| 27 Chat list; 28 Conversation | **UI:** repositories/socket client and interaction states exist; real chat/WebSocket backend and push missing. |
| 30 Diamond store; 31 Purchase history; 48 Payment result | **UI:** purchase/order/ledger services and store billing SDK missing. |
| 32 Host wallet; 33 Payout setup; 34 Withdrawal; 34.1 Step-up; 35 Withdrawal history; 51 Financial KYC | **UI:** payout, bank/UPI, step-up and financial KYC services missing. Screen 51 is separate from implemented host video verification. |
| 39 Report; 41 Blocked users; 59 Safety center | **UI:** report/block/safety APIs missing; no completed moderation enforcement pipeline. |
| 42 Delete account; 60 Notification preferences; 63 About; 65 Help | **UI:** corresponding account deletion, preferences, app-info and help APIs missing. App language selection already works locally; Theme remains locked in settings. |
| 56 Restricted; 57 Strike notice | **Partial:** session-based gates render; appeal and strike acknowledgment APIs missing. |
| 64 System states; 68 Legal viewer | **Real:** startup maintenance/version/connectivity handling; versioned legal reads, locale fallback and consent. Local seeded legal documents are samples. |

## Real API surface

Paths below use `/v1`, except admin paths use `/admin/v1`. Source: mounted controllers in [AppModule](../../../apps/backend/src/app.module.ts); current schemas: [OpenAPI](../../../packages/contracts/openapi.yaml). Empty files in the planned API catalogue are not implementations.

| Area | Implemented operations |
|---|---|
| Platform/auth | `GET /health/live`, `/health/ready`, `/config`; `POST /auth/otp/send`, `/auth/otp/verify`, `/auth/refresh`, `/auth/logout`; `GET /auth/session`; `POST /devices`. PostgreSQL sessions/audit, rotating JWT refresh families, Valkey limits, 2Factor SMS adapter; local fake/test mode available. |
| Legal/profile | `GET /legal/{type}`; `POST /legal/accept`; `GET /profile/options`; `POST /users/gender`, `/users/role`, `/users/nickname/check`, `/users/profile`, `/users/permissions`; `GET/PATCH /users/me`; `GET /shell/summary`. Profile changes synchronize discovery identity/languages. |
| Media | `POST /uploads/sign`, `/uploads/{id}/complete`; `GET /uploads/{id}`, `/uploads/{id}/image`; public `GET /media/{namespace}/{filename}` for shared presets; local-only `PUT /uploads/{id}/content`. Personal avatars stay authenticated/private with PostgreSQL RLS. |
| Host onboarding | `GET /verification/script-languages`, `/verification/challenge`; `POST /host/verification`; `GET /host/verification/status`; `GET/POST /host/languages`; `GET /host/tutorial`; `POST /host/terms/accept`. Human approval plus languages/terms controls activation. |
| Dashboard/discovery | `GET/POST /host/availability`; `GET /host/stats`, `/home`, `/hosts`, `/hosts/presence`, `/hosts/filters`, `/hosts/{id}`, `/hosts/{id}/photo`. Presence expiry is evaluated on reads; no expiry queue required. |
| Bootstrap placeholders | `/host/stats` returns `available:false` with fixed zeroes; shell/home/viewer balances and unread counts are fixed zeroes; earnings/rates/review stats are null; `GET /wallet/offer` returns null. No real ledger, earnings, billing or purchase implementation. |
| Admin | `POST /auth/login`, `/auth/otp/resend`, `/auth/otp/verify`, `/auth/logout`; `GET /me`, `/dashboard`, `/verifications`, `/verifications/{id}`, `/verifications/{id}/video`; `POST /verifications/{id}/decision`. Next.js login/email OTP, overview, review queue/detail/video, approve/reject and audit; separate restricted DB login/session, Resend adapter. |

## Workers, queues and storage

- **Queue:** PostgreSQL `media_assets` states, `FOR UPDATE SKIP LOCKED`, ownership leases, retry limits and expired-lease recovery. Valkey serves auth limits/OTP state; **no BullMQ/RabbitMQ queue, outbox dispatcher or real-time gateway is implemented**.
- **Worker process:** [WorkerModule](../../../apps/backend/src/worker.module.ts) registers five real jobs; the API process alone cannot finish uploads.
- **Avatar processing — every second:** checksum/size validation, malware scan, bounded decode, metadata stripping, WebP output, content moderation, private publication; five attempts with backoff and manual-review fallback.
- **Verification processing — every second:** checksum/malware checks, bounded FFmpeg/ffprobe normalization to H.264/AAC, orientation/metadata handling, 2 MB published cap, rescanning and private video publication; five-attempt retry/manual-review fallback.
- **Orphan cleanup — hourly:** expired/unused avatar quarantine cleanup and expired underage blocks. **Verification maintenance — every minute:** review SLA warnings/breaches and media purge after seven elapsed days from decision; unsubmitted videos expire after 24 hours.
- **Session cleanup — hourly:** bounded removal of dead refresh-token families after a safety period. **Separate retention CLI:** auth audit 180 days/SMS deliveries 30 days; deployment scheduler must invoke it.
- **Storage/providers:** local disk and deterministic scanner/moderation fakes work in local/test; R2 private quarantine/avatar/verification storage, public presets, ClamAV and Google Vision adapters exist. External credentials, provisioning and live delivery require deployment verification.
- **Reserved only:** call billing/reconciliation, matching, chat, ledger, payouts, purchases, notifications, reviews, analytics/ranking, reports/blocks, account deletion, outbox and generic queue modules contain empty scaffolding; their filenames do not indicate working services.

## Run, evidence and next work

- **Run:** `make stack-up`; `pnpm --filter @dilki/backend migrate`; `pnpm backend:dev` starts API + worker; `pnpm admin:dev` starts admin. Mobile: from `apps/mobile`, `flutter run --flavor dev --dart-define-from-file=env/dev.json`. Backend and mock both use port 8080; run one. Details: [backend](../../../apps/backend/README.md), [mobile](../../../apps/mobile/README.md), [admin](../../../apps/admin/README.md).
- **Last recorded validation of completed work:** full mobile 1,279 passed / 440 missing-reference skips; backend 140 passed; latest drawer/shell/logout checks 95 passed, analyzer/content gate clean. Android APK installed with login preserved. Redesigned screens supersede old SVG references; skipped references are not visual proof.
- **Delivery:** GitHub Actions cover repository checks, mobile and backend/admin builds/tests. Android emulator verified; iOS native code exists but no completed iOS build/device validation is recorded. Production app attestation, push, RTC, store billing and external-service rollout remain open.
- **Working tree:** unrelated admin/upload formatting and unfinished mobile test/mock edits remain uncommitted; excluded from `45994c8` and completed-work validation. This document does not certify those edits.
- **Next product slice:** real call session/signaling + RTC, then authoritative per-minute ledger/billing and measured history/earnings. Before release, validate two-device discovery/lease expiry, real provider configuration, approved legal content and iOS behavior.
