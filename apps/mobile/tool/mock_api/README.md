# Frndu mock API

> **This server holds sample data by design. It is development-only and must never be imported by the app.**
> The app contains no hardcoded data: every value comes from an API. This server stands in for that API until the
> real NestJS backend exists. Nothing under `lib/` may import, reference or bundle anything from `tool/`, and the
> server must never be deployed. When the real API is ready, only the app's base URL changes.

No npm install, no dependencies: Node 22 built-ins only (`node:http`, `node:fs`, `node:crypto`).

## Run

From `apps/mobile`:

```sh
node tool/mock_api/server.mjs
```

| Variable | Default | Meaning |
|---|---|---|
| `PORT` | `8080` | Listen port. `0` picks a free port (the startup line shows which). |
| `HOST` | `0.0.0.0` | Bind address. Use `127.0.0.1` to keep the server off your network. |
| `MOCK_STATE_FILE` | `tool/mock_api/scenario.json` | Where the scenario choice is saved (git-ignored). |

Base URLs for the app:

| Where the app runs | Base URL |
|---|---|
| Android emulator | `http://10.0.2.2:8080/v1` |
| Desktop browser, iOS simulator, `curl` | `http://localhost:8080/v1` |
| Physical device on the same Wi-Fi | `http://<your-computer-ip>:8080/v1` |

**Security note.** The server has no authentication, including the `/__mock` control endpoints, and it binds to
`0.0.0.0` by default (the contract asks for that so devices on the LAN can reach it). Anyone on your network can flip
scenarios. Start it with `HOST=127.0.0.1` on a network you do not trust (the emulator still works, it reaches the host
loopback through `10.0.2.2`).

## Switching scenarios while the app runs

Open **http://localhost:8080/__mock** in a desktop browser (it also works on a phone). One drop-down per scenario key,
plus a **Reset to defaults** button. Every change calls `PUT /__mock/state` and is saved to `scenario.json`, so a server
restart keeps your choice. The same thing from a terminal:

```sh
curl localhost:8080/__mock/state                                   # current state + allowed values
curl -X PUT localhost:8080/__mock/state -d '{"config":"maintenance","otp_send":"rate_limited"}'
curl -X POST localhost:8080/__mock/reset                           # defaults + clears OTP attempt counters
```

| Endpoint | Purpose |
|---|---|
| `GET /__mock` | The HTML switcher page (no external assets). |
| `GET /__mock/state` | `{"state":{...},"allowed":{"config":["ok",...],...}}` |
| `PUT /__mock/state` | Merges a partial JSON such as `{"session":"banned"}`. All-or-nothing: one bad value rejects the whole request with 400 `BAD_REQUEST`. Returns the same shape as GET. |
| `POST /__mock/reset` | Restores the defaults, clears per-phone OTP counters and lockouts. Returns the same shape as GET. |

Defaults: `config=ok`, `session=user`, `otp_send=ok`, `otp_verify=auto`, `user_kind=new`.

## Contract (draft v0)

Base path `/v1`. JSON only. Timestamps are ISO 8601 UTC. Request headers such as `X-Device-Id`, `X-App-Version`,
`Accept-Language`, `Idempotency-Key` and `Authorization` are accepted and ignored (except the bearer token on
`/auth/session`). The real OpenAPI spec will replace this draft.

| # | Method and path | Auth | Request body | Success response |
|---|---|---|---|---|
| 1 | `GET /v1/config` | none | none | `200 {"min_supported_version":"1.0.0","maintenance":{"active":false,"message":null,"eta":null},"features":{"live_photo":true,"nearby":true},"otp":{"length":6},"links":{"support":"https://frndu.app/support","age_verification":"https://frndu.app/support/age-verification","store_android":"...","store_ios":"...","legal_terms":"...","legal_privacy":"...","legal_community_guidelines":"..."},"soft_update":{"recommended_version":"1.0.0","remind_after":259200},"region_available":true}`. There is no `phone` object: sign-in is India only (+91), so 02 has no country to preselect or list. `links` is optional: a link that is missing hides the button that opens it (`legal_*`: "Open in browser" on 68). While `maintenance.active` is true, `maintenance.retry_after` (seconds between the app's automatic checks) is required; `message` (the 64 heading) and `eta` are optional. `soft_update` is optional (none: no update sheet): below `recommended_version` the app offers the update, again after `remind_after` seconds. `region_available` is optional; `false` opens 64 Region-Unavailable |
| 2 | `GET /v1/auth/session` | `Authorization: Bearer <any token>` | none | `200 {"status":"ACTIVE","role":"USER","onboarding_step":"DONE","legal_acceptance_required":false,"strike_pending":false}` (shaped by the `session` scenario). A SUSPENDED or BANNED session adds `restriction` (below). No bearer header: `401 AUTH_UNAUTHENTICATED`. |
| 3 | `POST /v1/auth/otp/send` | none | `{"phone":"+919876543210"}` (E.164, `^\+[1-9]\d{6,14}$`) | `200 {"resend_after":60,"expires_in":300}`. Bad phone: `400 AUTH_PHONE_INVALID`. |
| 4 | `POST /v1/auth/otp/verify` | none | `{"phone":"+919876543210","code":"482913"}` | `200 {"access_token":"mock-access-<random>","refresh_token":"mock-refresh-<random>","expires_in":900,"is_new_user":true,"session":{...}}` (shaped by `user_kind`, outcome by the magic codes below) |
| 5 | `POST /v1/auth/refresh` | none | `{"refresh_token":"..."}` | `200 {"access_token":"mock-access-<random>","refresh_token":"mock-refresh-<random>","expires_in":900}`. Missing token: `401 AUTH_UNAUTHENTICATED`. |
| 6 | `POST /v1/auth/logout` | none | ignored | `204`, no body |
| 7 | anything else | | | Unknown route `404 NOT_FOUND`, wrong method `405 METHOD_NOT_ALLOWED` (with an `Allow` header), malformed JSON `400 BAD_REQUEST` |

Allowed `status` values: `ACTIVE`, `SUSPENDED`, `BANNED`, `DELETING`, `UNDERAGE_BLOCKED`.
Allowed `onboarding_step` values: `GENDER`, `ROLE`, `PROFILE`, `LIVE_PHOTO`, `PERMISSIONS`, `HOST_VERIFICATION`, `DONE`.

A SUSPENDED or BANNED session (in `GET /v1/auth/session` and in the verify response) also carries the details 56
shows (Appendix B item 12 of the UI plan; draft, to confirm with the backend):

```json
"restriction": {"reason":"INAPPROPRIATE_CONTENT","reference_id":"MOD-55120","restricted_at":"2026-10-10T04:11:00.000Z","suspended_until":"2026-10-17T04:11:00.000Z"}
```

`reason` is one of `INAPPROPRIATE_CONTENT`, `HARASSMENT`, `FRAUD`, `IMPERSONATION` (labels in the app's ARB files).
`reference_id` and `restricted_at` (the Date row) are required, `suspended_until` is required for SUSPENDED and `null`
for BANNED. The app shows the 56 error state when one of them is missing. The mock builds the dates per response:
restricted 9 hours 30 minutes ago, a 7-day suspension.

### Errors

Every error has the same envelope. `retry_after` (integer seconds) appears only when it matters. The wrong-code error
adds `attempts_left` inside the same `error` object.

```json
{"error":{"code":"AUTH_OTP_LOCKED","message":"Too many wrong codes. Please try again later.","retry_after":900}}
{"error":{"code":"AUTH_OTP_INVALID","message":"That code is not correct.","attempts_left":3}}
```

| HTTP | `error.code` | When |
|---|---|---|
| 400 | `BAD_REQUEST` | Malformed JSON, or an invalid `PUT /__mock/state` |
| 400 | `AUTH_PHONE_INVALID` | `phone` missing or not E.164 (send and verify) |
| 400 | `AUTH_OTP_INVALID` | Code is not exactly 6 digits, or the wrong code `111111` (with `attempts_left`) |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token on `/auth/session`, or no `refresh_token` on `/auth/refresh` |
| 401 | `AUTH_TOKEN_EXPIRED` | `session=expired` |
| 403 | `AUTH_PHONE_BLOCKED` | `otp_send=blocked` |
| 404 | `NOT_FOUND` | Unknown route |
| 405 | `METHOD_NOT_ALLOWED` | Known route, wrong method |
| 410 | `AUTH_OTP_EXPIRED` | Code `222222` |
| 413 | `PAYLOAD_TOO_LARGE` | Request body over 1 MiB (extra, not in the contract) |
| 429 | `AUTH_OTP_RATE_LIMITED` | `otp_send=rate_limited`, `retry_after` 299 |
| 429 | `AUTH_OTP_LOCKED` | 5th wrong code or code `333333`, `retry_after` 900 or 899 |
| 500 | `SERVER_ERROR` | `server_error` scenarios |
| 503 | `AUTH_OTP_SEND_FAILED` | `otp_send=failed` |

## Scenario keys and values

Each key controls one endpoint. `slow` always waits 3 s and then answers like the normal case. `drop` destroys the
socket without any response, so the client sees a connection failure like a real network loss.

### `config` (`GET /v1/config`)

| Value | Result |
|---|---|
| `ok` | 200 normal config |
| `maintenance` | 200 with `maintenance.active=true`, message "We're making Frndu better", `eta` = now + 25 minutes, `retry_after` 30 |
| `force_update` | 200 with `min_supported_version` `99.0.0` |
| `soft_update` | 200 with `soft_update.recommended_version` `99.0.0` (`remind_after` 259200 s = 3 days) |
| `region_unavailable` | 200 with `region_available` false |
| `server_error` | 500 `SERVER_ERROR` |
| `slow` | 3 s delay, then `ok` |
| `drop` | connection destroyed, no response |

### `session` (`GET /v1/auth/session`, needs any bearer token)

| Value | Result |
|---|---|
| `user` | The session the last sign-in or onboarding save returned in this server run; before any, ACTIVE, USER, onboarding `DONE` |
| `host` | role `HOST` |
| `onboarding_gender` | `onboarding_step` `GENDER` |
| `onboarding_profile` | `onboarding_step` `PROFILE` |
| `banned` | status `BANNED` with `restriction` (`suspended_until` null) |
| `suspended` | status `SUSPENDED` with `restriction` (6 days 14 hours left) |
| `suspended_host` | status `SUSPENDED`, role `HOST`, with `restriction` |
| `deleting` | status `DELETING` |
| `underage` | status `UNDERAGE_BLOCKED` |
| `legal_update` | `legal_acceptance_required` true |
| `strike` | `strike_pending` true |
| `expired` | always 401 `AUTH_TOKEN_EXPIRED` |
| `server_error` | 500 `SERVER_ERROR` |
| `slow` | 3 s delay, then `user` |
| `drop` | connection destroyed, no response |

### `otp_send` (`POST /v1/auth/otp/send`)

| Value | Result |
|---|---|
| `ok` | 200 `resend_after` 60, `expires_in` 300 |
| `rate_limited` | 429 `AUTH_OTP_RATE_LIMITED`, `retry_after` 299 |
| `blocked` | 403 `AUTH_PHONE_BLOCKED` |
| `failed` | 503 `AUTH_OTP_SEND_FAILED` |
| `slow` | 3 s delay, then `ok` |
| `drop` | connection destroyed, no response |

### `otp_verify` (`POST /v1/auth/otp/verify`)

| Value | Result |
|---|---|
| `auto` | Magic codes decide the outcome (next section). Default. |
| `slow` | 3 s delay, then behaves as `auto` |
| `drop` | connection destroyed, no response |
| `server_error` | 500 `SERVER_ERROR` |

### `user_kind` (what a successful verify returns)

| Value | `is_new_user` | `session` |
|---|---|---|
| `new` | true | ACTIVE, USER, `onboarding_step` `GENDER` |
| `returning_user` | false | ACTIVE, USER, `DONE` |
| `returning_host` | false | ACTIVE, role `HOST`, `DONE` |
| `banned` | false | status `BANNED` with `restriction` |
| `suspended` | false | status `SUSPENDED` with `restriction` |
| `deleting` | false | status `DELETING` |
| `underage` | false | status `UNDERAGE_BLOCKED` |

`session` and `user_kind` are independent. If the app re-reads `/auth/session` right after signing in, set `session` to
match what you want to see.

## Magic OTP codes (`otp_verify=auto`)

The phone must be valid E.164 and the code must be exactly 6 digits, otherwise 400 (`AUTH_PHONE_INVALID` or
`AUTH_OTP_INVALID`). A malformed code is a validation error and does not use up an attempt.

| Code | Result |
|---|---|
| `111111` | Wrong code: 400 `AUTH_OTP_INVALID` with `attempts_left`. Per phone it counts 4, 3, 2, 1. The 5th wrong try returns 429 `AUTH_OTP_LOCKED` (`retry_after` 900), and so does every later request for that phone (even a good code) until `POST /__mock/reset`. |
| `222222` | 410 `AUTH_OTP_EXPIRED`. Does not use up an attempt. |
| `333333` | 429 `AUTH_OTP_LOCKED`, `retry_after` 899. Stateless: it does not lock the phone, so it is the quick way to see Lockout. |
| any other 6 digits | Success, shaped by `user_kind`. Clears that phone's wrong-attempt counter. |

## Scenarios and the UI states they trigger

"Frames" are the names in `docs/planning/ui_implementation_phases.md`. Frames not listed (Empty, Focused, Keyboard-Open,
Low-Power and similar) are pure UI and need no scenario. 02 Country-Picker is not built: sign-in is India only.

### 01 Splash & Welcome

| UI state | How to trigger it |
|---|---|
| Loading | `config=slow`: the splash stays in Loading for 3 s while `GET /v1/config` is in flight. With a stored login, `session=slow` extends it by another 3 s. |
| Ready | `config=ok` (and no stored login, or `session=user` with one): the welcome content is shown. |
| No internet (screen 64) | `config=drop` |

### 02 Phone Input

| UI state | How to trigger it |
|---|---|
| Sending | `otp_send=slow`, tap Continue: the button shows Sending for 3 s. |
| Rate-Limited | `otp_send=rate_limited`: 429 with `retry_after` 299 for the countdown. |
| Send-Failed | `otp_send=failed`: 503. |
| Blocked-Number | `otp_send=blocked`: 403. |
| Offline | `otp_send=drop`: the request dies with a connection error. |
| Invalid-Number | Normally caught by the app before sending. If a bad number reaches the server it answers 400 `AUTH_PHONE_INVALID`. |
| Success, move on to 03 | `otp_send=ok` (200, `resend_after` 60, `expires_in` 300). |

### 03 SMS OTP

| UI state | How to trigger it |
|---|---|
| Verifying | `otp_verify=slow`, enter any good code: 3 s of Verifying. |
| Wrong-Code | Enter `111111`. Shows `attempts_left` 4, 3, 2, 1. |
| Lockout | Enter `111111` five times, or `333333` right away (`retry_after` 899). The countdown comes from `retry_after`. |
| Code-Expired | Enter `222222` (410). |
| Resend-Available | Wait for `resend_after` (60 s) from the send response, then Resend turns on. |
| Resend-Sending | `otp_send=slow` and tap Resend (it calls send again): 3 s of Resend-Sending. |
| Code-Sent-Toast | `otp_send=ok` and tap Resend. |
| Resend rate-limited | `otp_send=rate_limited` and tap Resend: 429 with `retry_after`. |
| Offline | `otp_verify=drop` (or `otp_send=drop` for Resend). |
| Generic error | `otp_verify=server_error`: 500. |

### Account gates (after OTP, and on launch with a stored login)

After a successful verify the `session` in the response is routed by `user_kind`. On launch the app calls
`GET /v1/auth/session` and is routed by the `session` scenario. Routing follows `docs/architecture/architecture.md` section 7.

| UI state | After sign-in (`user_kind`) | On launch (`session`) |
|---|---|---|
| 04 Gender, start of onboarding | `new` | `onboarding_gender` |
| 06 Basic Profile, resume onboarding | not available | `onboarding_profile` |
| Home (stub in phase 1) | `returning_user` | `user` |
| Host home (stub in phase 1) | `returning_host` | `host` |
| 56 Account Restricted (Banned-Permanent) | `banned` | `banned` |
| 56 Account Restricted (Suspended-Temporary) | `suspended` | `suspended` |
| 56 Account Restricted (Suspended-Host) | not available | `suspended_host` |
| 03A Account Restore | `deleting` | `deleting` |
| 06.1 Under-18 Blocked | `underage` | `underage` |
| 68 Legal Viewer (blocking variant) | not available | `legal_update`; the terms come from `GET /v1/legal/terms` (`legal_doc`: `ok`, `slow`, `drop`, `server_error`, `broken`) and Accept & Continue calls `POST /v1/legal/accept` (`legal_accept`: `ok`, `slow`, `drop`, `server_error`, `version_mismatch`), see `modules/legal.md` |
| 57 Strike Notice | not available | `strike`; the notice comes from `GET /v1/strikes/pending` (`strikes_pending`: `warning`, `strike_1`, `strike_2_thumbnail`, `final_warning`, `none`, `contract_error`, `slow`, `drop`, `server_error`) and I Understand calls `POST /v1/strikes/:id/ack` (`strikes_ack`: `ok`, `slow`, `drop`, `server_error`), see `modules/strikes.md` |
| Session expired, refresh fails, back to 02 Phone | not applicable | `expired` (401 `AUTH_TOKEN_EXPIRED` even after `POST /v1/auth/refresh`) |
| 64 Server-Error | `otp_verify=server_error` | `session=server_error` or `config=server_error` |
| 64 Maintenance (with message and ETA) | not applicable | `config=maintenance`; it checks again every `retry_after` (30 s), switch back to `config=ok` to leave |
| 64 Force-Update | not applicable | `config=force_update` |
| 64 Soft-Update-Sheet (over the next screen) | not applicable | `config=soft_update`; shown once, then again after `remind_after` (clear the app data to see it sooner) |
| 64 Region-Unavailable | not applicable | `config=region_unavailable` |
| 64 No-Internet and Retrying | `otp_verify=drop` | `session=drop` or `config=drop` |

Not covered by v0 (no contract field or endpoint for them yet):
03A Host-Account, Last-Day and Restore-Limit-Reached (needs
`POST /account/restore`), 01 Low-Power (device state, not API).

## Request log

One line per request on stdout: `time method path status duration scenario`.

```text
2026-10-21T11:04:35.059Z GET /v1/config 200 4ms config=ok
2026-10-21T11:04:35.074Z POST /v1/auth/otp/verify 400 0ms otp_verify=auto user_kind=new
2026-10-21T11:04:35.080Z POST /v1/auth/logout 204 0ms -
2026-10-21T11:05:02.411Z GET /v1/config drop 0ms config=drop
```

The scenario column lists the keys that influence that route (`-` when none do). The status is `drop` when the mock
killed the connection on purpose and `aborted` when the client hung up first (for example its own timeout during `slow`).

## Smoke test

```sh
node tool/mock_api/smoke.mjs        # from apps/mobile, about 6 s, exits 1 if any check fails
```

It starts `server.mjs` on a random free port with a temporary scenario file (your own `scenario.json` is never touched),
calls every endpoint and every scenario value with `fetch`, and prints `PASS` or `FAIL` per check. The `slow` checks
really wait 3 s, in parallel. It also checks that this README mentions every endpoint, scenario value and magic code,
and that every API call in the app's `lib/` has a route here (`coverage.mjs`, see "Coverage of the app" below).

## Modules (every API area after sign-in)

The sign-in endpoints above live in `server.mjs`. Every other API area is one module in
`tool/mock_api/modules/`: `<area>.mjs` with its endpoints and scenarios, and `<area>.md` with its
draft contract, scenario table and the UI states each scenario triggers. The server loads every
module at startup, the switcher page lists their scenarios, and `smoke.mjs` runs each module's
`smoke(t)` checks and checks that `<area>.md` names every endpoint, scenario key and value.

Import `../server.mjs` lazily, inside the handlers. A static import at the top of a module is a
circular top-level-await import and makes `node server.mjs` exit with code 13.

A module may export `reset()`; `POST /__mock/reset` calls it to forget in-memory state and cancel
timers. The app WebSocket is `ws://<host>/ws` (`ws.mjs`, `architecture.md` §7.4); a module pushes an
event to every authenticated socket with `publish(type, payload)` from `../ws.mjs`. 28 Chat Conversation
uses it for `message.new`, `message.delivered`, `message.read` and `chat.typing` (`chat_messages.md`).

`test/unit/mock_contract_test.dart` starts this server and runs the Phase 4 repositories of the app
against it, so a parser and its mock cannot drift apart. It needs `node` on the PATH or `FRNDU_NODE`.

```js
// modules/<area>.mjs
let lib; // helpers of server.mjs: json, errors, ApiError, applyTransportScenario, sessionWith, ...
const ready = async () => (lib ??= await import('../server.mjs'));
export const scenarios = {
  restore: { endpoint: 'POST /v1/account/restore', default: 'ok', values: { ok: '200, the account is active again', slow: '3 s, then ok', drop: 'no response', server_error: '500' } },
};
export const routes = [
  { method: 'POST', path: '/v1/account/restore', keys: ['restore'], handler: async (ctx) => {
    const { json, applyTransportScenario, sessionWith } = await ready();
    await applyTransportScenario(ctx, ctx.app.store.get().restore);
    return json(200, { session: sessionWith() });
  } },
];
export async function smoke(t) {
  await t.check('POST /v1/account/restore -> 200 with the session', async () => {
    const res = await t.call('POST', '/v1/account/restore');
    t.assert.equal(res.status, 200);
  });
}
```

A scenario key may not repeat across modules. `sessionWith(overrides)` returns the active user's
session with the given fields changed, for endpoints that answer with the next session.

## Coverage of the app

A screen whose endpoint the mock does not serve never loads, and the golden tests cannot tell, because they never
touch the network. That is how Explore (13) shipped without a mock in Phase 2. So

```sh
node tool/mock_api/coverage.mjs     # from apps/mobile; exits 1 and lists the calls that have no route
```

reads the real route table, scans `lib/**/*.dart` for the calls `dio` makes (`_dio.get('/hosts')`, a `final path = ...`
used by two methods, a helper such as `_chat(id)`), and reports every method and path no route answers. `smoke.mjs`
runs it, so a new endpoint in the app needs its route in the same change. Calls made through a variable are matched
by path only. It cannot see a path built at run time from several parts; keep a path in one string literal.

## Adding an endpoint

For a new API area, add a module (above). For the sign-in endpoints, append an entry to the
`routes` table in `server.mjs`, and a scenario to `SCENARIOS` if it needs one:

```js
{ method: 'GET', path: '/v1/legal/:type', keys: [], handler: async (ctx) => json(200, { type: ctx.params.type }) },
```

A handler gets `ctx = { app, req, res, method, pathname, query, params, body }`, returns `json(status, body)`,
`noContent()` or `html(...)`, and throws `ApiError` for errors. Call `applyTransportScenario(ctx, value)` to get the
shared `slow`, `drop` and `server_error` behaviour. Add the new endpoint to the contract table above and to
`smoke.mjs`.

## Where the draft contract was ambiguous

These are decisions made while building the mock. Change them here and in the tests if the real API differs.

1. **`attempts_left` placement.** Inside the `error` object, next to `retry_after`.
2. **When the lock starts.** The 5th wrong `111111` is itself the 429 `AUTH_OTP_LOCKED` response, so `attempts_left` is
   4, 3, 2, 1 and never 0. This matches `docs/architecture/architecture.md` ("at 5 set the lock").
3. **Lock duration.** `retry_after` stays 900 on every later request (no countdown); only `POST /__mock/reset` or a
   server restart clears it.
4. **Verify also validates the phone** (E.164) and returns `AUTH_PHONE_INVALID`, as send does.
5. **Precedence on `/auth/session`:** `drop`, `server_error` and `slow` (network and server behaviour) come first, then
   the bearer check (no header: `AUTH_UNAUTHENTICATED`), then `expired`, then the session shape.
6. **Precedence on send and verify:** `drop`, `server_error` and `slow` come first, then input validation (400), then the
   scenario outcome. So `otp_send=blocked` with a malformed phone answers `AUTH_PHONE_INVALID`.
7. **Non-active accounts.** `banned`, `suspended`, `deleting` and `underage` return a normal 200 sign-in with tokens,
   `is_new_user` false, role `USER` and `onboarding_step` `DONE`.
8. **`GET /__mock/state` shape** is `{"state":{...},"allowed":{...}}`, and `PUT` and `reset` return the same.
9. **Bodies** are parsed as JSON whatever the `Content-Type` is; malformed JSON is 400 `BAD_REQUEST` on every POST and PUT.
10. **`/auth/refresh`** accepts any non-empty string and does not track token reuse.
