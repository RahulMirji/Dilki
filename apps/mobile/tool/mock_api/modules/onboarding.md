# Onboarding choices (mock module `onboarding.mjs`)

Development-only stand-in for screens 04 Gender, 05 Role Select and 12 Permissions Primer: save the
gender and read it back, save the role, report the permissions. Every save answers with the next
session, and the app opens the screen that session belongs on (`screenForSession`).

The backend now implements gender save and the initial account read. It enforces current legal consent, strict 422 input validation, same-value idempotency, 409 `USER_GENDER_LOCKED`, permanent runtime storage and atomic onboarding advancement. A new legal requirement returns 403 `LEGAL_ACCEPTANCE_REQUIRED`; Flutter reloads the session and opens terms. The real account response includes available account fields and an explicit nullable gender; full profile fields arrive with the profile feature. The mock keeps its single-user, replaceable-gender behavior below for scenario testing. Role and permissions saves remain proposals for subsequent backend slices.

`POST /v1/users/gender` and `GET /v1/users/me` are in the REST map (`docs/architecture/architecture.md` §7.3).
`POST /v1/users/role` and `POST /v1/users/permissions` are proposals: the map has no call for the 05
choice (stored as `intended_role`, §21) and none that closes the `PERMISSIONS` step (§21 calls 12
"client only", but the server's `onboarding_step` has to move on).

## Endpoints

All four need `Authorization: Bearer <token>` (no header: 401 `AUTH_UNAUTHENTICATED`). A session in
a response has the shape of `GET /v1/auth/session`.

| # | Method and path | Request | Success |
|---|---|---|---|
| 1 | `POST /v1/users/gender` | `{"gender":"FEMALE"}` or `"MALE"` | `200 {"session":{...}}`: `onboarding_step` `ROLE` for `FEMALE` (05), `PROFILE` for `MALE` (06) |
| 2 | `GET /v1/users/me` | none | `200 {"gender":"FEMALE", ...}`; `gender` is `"FEMALE"`, `"MALE"` or `null` while none is saved. The other fields of the answer (nickname, public ID, photo, date of birth, state, languages) are the 40 / 40.1 profile of `settings.md` (scenario `settings_profile`) |
| 3 | `POST /v1/users/role` | `{"role":"USER"}` or `"HOST"` | `200 {"session":{...}}`: `onboarding_step` `PROFILE` (06, the host variant for `HOST`), `role` as sent |
| 4 | `POST /v1/users/permissions` | `{"camera":true,"microphone":false,"notifications":true}` | `200 {"session":{...}}`: `onboarding_step` `DONE` (13, a Phase 2 stub) |

Notes:

- 1: the gender is permanent. The real server is idempotent for the same value and refuses another
  one; the mock has a single user, so a later POST simply replaces the saved value (handy for
  testing both cards).
- 2: `gender` is a required field that may be `null`. A missing `gender`, or a value other than the
  two, is a contract error for the app. The mock returns the gender saved by endpoint 1 in this
  server run (a restart clears it; `POST /__mock/reset` does not), unless `users_me` forces one.
- 3: the mock puts the choice in the session's `role` so 06 can show its host variant, and remembers it so the
  06 save sends a host on to 07 (see `profile.md`); see question 2.
- 4: one boolean per permission, true when the user granted it. Grant Permissions sends the answers
  of the system prompts; Not now sends what was already granted without asking.

### Errors

| HTTP | `error.code` | When | The screen shows |
|---|---|---|---|
| 400 | `BAD_REQUEST` | `gender` not `FEMALE`/`MALE`, `role` not `USER`/`HOST`, a permission flag missing or not a boolean, malformed JSON | 04/05 Error banner; 12 the error toast |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token | The same, after the token refresh fails |
| 500 | `SERVER_ERROR` | `server_error` scenarios | The same |

## Scenario keys

`slow` waits 3 s and then answers like `ok`; `drop` closes the connection without a response.

### `gender_save` (`POST /v1/users/gender`, Confirm in the 04 dialog)

| Value | Result | 04 shows, then |
|---|---|---|
| `ok` | 200, next session | Saving, then 05 (Female) or 06 (Male) |
| `slow` | 3 s, then `ok` | Saving for 3 s |
| `drop` | No response | Error (selection kept; Continue opens the confirm dialog again) |
| `server_error` | 500 | Error |

### `users_me` (`GET /v1/users/me`, when 04 opens on a step after `GENDER`, for example Back from 05)

| Value | Result | 04 shows |
|---|---|---|
| `ok` | The saved gender, `null` before endpoint 1 ran | Locked-Re-entry with that card; `null` opens the cards |
| `female` | `gender` `FEMALE` | Locked-Re-entry, Female selected, Male disabled |
| `male` | `gender` `MALE` | Locked-Re-entry, Male selected, Female disabled |
| `slow` | 3 s, then `ok` | Both cards disabled, "Your gender is locked.", Continue loading (no frame draws this) |
| `drop` | No response | Error banner over the locked layout; Continue still goes on |
| `server_error` | 500 | The same |

In Locked-Re-entry, Continue does not save again: it reads `GET /v1/auth/session` (scenario
`session`) and opens that session's screen. With `session=onboarding_profile` (or the default
`user`) that is 06 or home, so set `session` to match the flow you test.

### `role_save` (`POST /v1/users/role`, Continue on 05)

| Value | Result | 05 shows, then |
|---|---|---|
| `ok` | 200, next session | Loading, then 06 |
| `slow` | 3 s, then `ok` | Loading for 3 s |
| `drop` | No response | Error (choice kept) |
| `server_error` | 500 | Error |

### `permissions_save` (`POST /v1/users/permissions`, after Grant Permissions or Not now on 12)

| Value | Result | 12 shows, then |
|---|---|---|
| `ok` | 200, next session | The button's spinner, then 13 (stub) |
| `slow` | 3 s, then `ok` | The spinner for 3 s |
| `drop` | No response | Toast "You're offline. Check your connection and try again." (no frame draws an error on 12) |
| `server_error` | 500 | Toast "We couldn't connect right now. Try again in a moment." |

The Dialog-Camera-Off, Dialog-Microphone-Off and Dialog-Notifications-Off frames come from the
device, not from the API: they show when the system reports a permission as permanently denied
(deny it twice on Android, once on iOS, then tap Grant Permissions again). Offline is not a
scenario either: 04 shows its Offline banner and turns Continue off by itself.

## Walkthrough with the mock

1. `user_kind=new`, sign in: 04 Nothing-Selected.
2. Pick Female, Continue, Confirm: Saving, then 05.
3. Back on 05: 04 Locked-Re-entry (from `GET /v1/users/me`). Continue: the screen of
   `GET /v1/auth/session` (set `session=onboarding_profile` to land on 06).
4. On 05 pick a role, Continue: Loading, then 06.

## Open questions for the backend

1. Gender conflict: the code for a second, different gender (proposal `409 USER_GENDER_LOCKED`).
   The app shows its Error state for any failure, so only the contract changes.
2. 05: is the choice a field of the session (`intended_role`, or `role` as the mock does), or only
   of `GET /users/me`? 06 needs it to show the host variant.
3. 12: confirm `POST /users/permissions` (or a `PATCH /users/me` with the flags) as the call that
   closes the `PERMISSIONS` step.
