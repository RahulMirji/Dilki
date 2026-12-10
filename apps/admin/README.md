# Dilki admin

Next.js App Router workspace for host verification, financial KYC, withdrawals, Users and wallet payments. The overview follows the supplied App1 dashboard layout, with separate stat cards, real review activity, queue links and recent decisions. Navigation and every protected route/action enforce live administrator capabilities. Host video verification keeps its existing `/kyc` URLs and remains separate from financial KYC.

See the [admin operations runbook](../../docs/engineering/admin-operations.md) for permissions, account lifecycle, financial review, reconciliation and rollout. Live payments and tax deductions remain disabled.

The browser talks to Next.js Server Actions and authenticated route handlers. Next.js talks to the existing NestJS API at `/admin/v1`. Database credentials, the Resend key, pending challenge tokens, and admin session tokens stay on the server. Admin sessions are separate from mobile JWTs.

## Setup

Use the repository's Node version and pnpm. From the repository root:

```sh
pnpm install
pnpm backend:build
pnpm --filter @dilki/backend migrate
cp apps/admin/.env.example apps/admin/.env.local
```

The migrations are additive. They preserve existing users, reviews, videos and financial records, and add scoped Users capabilities, lifecycle metadata, immutable operation receipts and reconciliation commands. Admin routes return an unavailable response until the restricted database connection is configured.

### Separate database login

Ask the PostgreSQL operator to create a dedicated login named `dilki_admin` with a unique password. It must be `NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS`, own no tables or schemas, and have no membership in privileged roles. Use the operator's password prompt or secret-management tooling; do not put the password in shell history.

Set these values in the ignored `apps/backend/.env`:

```dotenv
ADMIN_DATABASE_URL=postgresql://dilki_admin:<encoded-password>@127.0.0.1:5432/<database>
RESEND_API_KEY=<resend-sending-key>
ADMIN_EMAIL_FROM=Dilki Security <security@your-verified-domain>
```

Run the grant command with the existing migration connection configured:

```sh
pnpm --filter @dilki/backend admin:manage grant
pnpm --filter @dilki/backend admin:manage save reviewer@example.com "Admin Name"
```

The second command prompts for a hidden password of 15–256 characters. An optional third argument accepts an HTTPS avatar image URL. Running `save` again resets the password, increments the authentication version, and revokes existing sessions and pending codes. There is no public signup or password-reset page.

The grant command gives the reviewer only the required reads, review-column updates, session operations, and append-only event writes. A video-only row policy keeps personal avatar records outside the admin connection. The mobile application role retains its existing restrictions. Never put the migration connection in `ADMIN_DATABASE_URL` or in the Next.js app.

### Start locally

In separate terminals:

```sh
pnpm backend:dev
pnpm admin:dev
```

Open:

```text
http://127.0.0.1:3000/paper-moon-6d81c47f9a234e0bb57a02c1398de645/login
```

Set `ADMIN_API_URL` in `apps/admin/.env.local` if the backend has another origin. The browser never calls that origin directly. Configure trusted reverse proxies deliberately if forwarding client IPs; the backend must not trust arbitrary forwarded headers.

## Authentication

Password verification uses Argon2id. A correct password clears password strikes and triggers a six-digit email code delivered by Resend. Codes expire after five minutes, are single-use, and are bound to a pending login. Resends have a 60-second cooldown, invalidate the previous code, and preserve failed OTP attempts. Five wrong codes lock the account for 15 minutes. Missing email configuration consumes no delivery quota; explicit provider validation or credential rejections release the reservation. Timeouts, rate limits, and ambiguous provider failures retain send limits because delivery may still have occurred. Send and verification requests also have IP limits. Neither codes nor passwords enter logs or database event payloads.

Opaque session tokens are hashed in PostgreSQL and last eight hours. Cookies are HttpOnly, host-only, SameSite Strict, and Secure in production. Logout revokes the server session. Every protected backend request checks the session, account state, and authentication version. Server Actions retain Next.js origin checks. Email OTP is the initial second step; passkeys or authenticator codes can replace it later.

Admin name and optional photo come from the admin record. A Gmail address alone cannot provide an authorized Google profile photo. Initials appear when no photo exists or an image fails. Automatic Google-photo updates require a later Google account-linking flow.

## Verification behavior

The queue defaults to pending applications, oldest first, with cursor pagination. Approve and reject actions require confirmation; rejection requires an existing reason code. Decisions are immutable through this UI. Identical retries return the existing result; conflicting decisions return 409. Opening or reloading a review and making a decision are audited. Local byte-range requests recheck authentication and retention without recording duplicate review views. Failed decision audit writes roll back the decision.

Approval preserves the mobile onboarding flow: it approves verification without immediately setting the user role to HOST. Existing language and host-terms requirements still control activation.

Production playback uses the existing five-minute private signed URLs. Local playback uses authenticated streaming through Next.js and supports byte ranges. Filesystem paths and storage keys never enter frontend responses. Reload video requests fresh playback access.

Recordings become inaccessible seven elapsed days after a decision. The existing worker owns physical deletion and retry behavior. Reviewed application metadata remains visible after video expiry. See [ADR-0004](../../docs/adr/0004-verification-video-retention.md).

The bell displays current pending and overdue counts, refreshed every 30 seconds while visible. It is a queue indicator, with no separate notification database. Today’s counts use Asia/Kolkata.

## Production

Generate a fresh route suffix and set `ADMIN_BASE_PATH` before building:

```sh
node -e 'console.log("/paper-moon-" + require("node:crypto").randomBytes(16).toString("hex"))'
pnpm admin:build
pnpm --filter @dilki/admin start
```

The path is compiled into assets and links. It reduces obvious scanning but is not an authentication boundary. Changing it requires a rebuild. Pages have `noindex` headers and metadata. Do not add the route to public navigation or list it in robots.txt.

Run behind HTTPS. Keep the NestJS admin API on a trusted private connection when possible. Reverse-proxy the configured base path and its Next.js assets to this app. The build produces Next.js standalone output; when packaging it, include `apps/admin/.next/static` at the corresponding standalone path. Serve the app as a Node service, not a static export. Fonts are bundled from the existing mobile assets and require no Google Fonts request.

Resend requires a verified sending domain and appropriate sending credentials. Live delivery is not exercised by automated tests. No production admin account or external service is provisioned by the build.

## Checks

```sh
pnpm admin:build
pnpm backend:test
tools/test-admin-browser.sh
```

The backend tests use disposable databases. In CI, the test operator creates and removes an isolated restricted role. Locally, set `ADMIN_TEST_DATABASE_URL` to an existing dedicated test reviewer login before running `backend:test`; the integration suite grants it access only to its disposable database. Without that variable, local admin integration tests are skipped, while the existing backend suite still runs. The migration owner needs permission to create disposable databases. Test emails are intercepted in memory; they are never sent through Resend.

Focused integration coverage includes password and OTP separation, resend limits, replay and concurrent verification, account/version revocation, logout, session expiry, database privileges, cursor pagination, audit rollback, concurrent review decisions, host onboarding preservation, local range playback, and expired-video metadata.

Browser acceptance uses a production Next.js build, real HTTP APIs, synthetic identities/media and a randomly named disposable PostgreSQL database. Run it from a clean checkout because Next.js generates type files. It intercepts email OTPs and never sends real email, SMS or provider payments. Chromium is installed by the runner; PostgreSQL, Valkey and ffmpeg must be available. Cleanup stops only runner-owned processes and removes its database and media. CI runs the same bounded workflow.
