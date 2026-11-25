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

For local development without SMS, select `OTP_PROVIDER=fake`. The fake provider exposes sent codes only to the in-process test harness. Developers can explicitly list their local test numbers in `OTP_TEST_NUMBERS` to use code `000000`. Production rejects that configuration.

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

Authenticated requests read live session and account state from PostgreSQL. This makes logout and family revocation independent of a cache entry. Both rotation and revocation serialize on the session row. The worker retains refresh history until the absolute session lifetime ends.

Run the separate worker process for expired-session cleanup.

```sh
pnpm --filter @dilki/backend worker
```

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

App Check is off for loopback development. The Flutter HTTP client accepts its token provider through `appCheckTokenProvider`. Configure the Firebase project and initialize the platform's App Check SDK before enabling enforcement for a public deployment. Sensitive backend routes enforce attestation when `APP_CHECK_MODE=enforce`.
