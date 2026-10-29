# Settings (40 Profile & Settings, 40.1 Edit Profile, 42 Account Deletion)

> Development only. `settings.mjs` serves sample data by design and must never be imported by the app.

Draft contract. `GET /users/me`, `PATCH /users/me` and `POST /account/delete` ("OTP re-auth, sets
DELETING") are in the REST map (`docs/architecture.md` §7.3). `POST /account/delete/otp` (the step-up code)
is a proposal for `docs/ui_implementation_phases.md` Appendix B item 10: it could instead be
`POST /auth/otp/send` with a `purpose`. The 42 deletion details (balance, pending payout) come from
`GET /v1/account/deletion` of `account.md`.

`GET /v1/users/me` is routed by `onboarding.mjs` (04 reads `gender`); its answer merges the profile fields
below, so the scenario `settings_profile` and `users_me` (gender) both act on it.

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/users/me` | Bearer | none | `200` with the profile object below |
| `PATCH /v1/users/me` | Bearer | Any of `nickname`, `state`, `languages`, `avatar_upload_id` (string or `null` to remove the photo) | `200` with the profile object as saved |
| `POST /v1/account/delete/otp` | Bearer | none | `200 {"phone_display":"+91 98765 43210","resend_after":42,"length":6}` |
| `POST /v1/account/delete` | Bearer | `{"code":"482913"}` | `200 {"delete_at":"2026-11-12T12:00:00.000Z"}`: the account is `DELETING`; the app signs out |

### Profile object

```json
{
  "nickname": "Aarav",
  "public_id": "4821930",
  "avatar_url": null,
  "date_of_birth": "1998-03-12",
  "state": "KA",
  "languages": ["hi", "en"],
  "gender": "MALE"
}
```

| Field | Required | Values |
|---|---|---|
| `nickname` | yes | Non-empty string (40 card, 40.1 field) |
| `public_id` | yes | The ID shown and copied on 40 ("ID: 4821930") |
| `avatar_url` | yes, may be `null` | Photo URL; `null` shows the initial |
| `date_of_birth` | yes | `YYYY-MM-DD`; 40.1 shows it locked with the age |
| `state` | yes, may be `null` | A code of `GET /v1/profile/options` `states` |
| `languages` | yes | Codes of `GET /v1/profile/options` `languages.options` |
| `gender` | yes, may be `null` | `FEMALE` / `MALE` (owned by `onboarding.mjs`); 40.1 shows it locked, hidden when `null` |

`date_of_birth` and `gender` are read-only: `PATCH` with them is `400 BAD_REQUEST`.

### Errors

| HTTP | `error.code` | When |
|---|---|---|
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 400 | `BAD_REQUEST` | `PATCH` with no field, an unknown field or a read-only one |
| 400 | `PROFILE_NICKNAME_INVALID` | Fewer than 3 or more than 20 characters, or other than letters, numbers, spaces, underscore |
| 400 | `PROFILE_NICKNAME_REJECTED` | Five digits in a row, or `settings_profile_update=nickname_rejected` |
| 400 | `PROFILE_STATE_INVALID` / `PROFILE_LANGUAGES_INVALID` / `PROFILE_AVATAR_INVALID` | Bad state code, language list, or upload ID |
| 400 | `AUTH_OTP_INVALID` | Code not 6 digits, or `111111` (with `attempts_left`) |
| 410 | `AUTH_OTP_EXPIRED` | Code `222222` |
| 429 | `AUTH_OTP_LOCKED` | Code `333333` (`retry_after` 899) |
| 429 | `AUTH_OTP_RATE_LIMITED` | `settings_delete_otp=rate_limited` (`retry_after` 299) |
| 503 | `AUTH_OTP_SEND_FAILED` | `settings_delete_otp=failed` |
| 409 | `ACCOUNT_PAYOUT_PENDING` | `settings_delete=payout_pending` |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

## Scenarios

### `settings_profile` (`GET /v1/users/me`)

| Value | Result | Frames |
|---|---|---|
| `ok` | Aarav, no photo, plus any `PATCH` of this server run | 40 Default, 40.1 Default |
| `host` | Priya with a photo (`/__mock/calls/photo/priya`); set `session=host` too | 40 Host-Account |
| `contract_error` | No `nickname` | 40 card error ("Couldn't load your profile." + Try again), 40.1 Error |

Transport (`slow`, `drop`, `server_error`) for this endpoint is the `users_me` scenario of `onboarding.md`.

### `settings_profile_update` (`PATCH /v1/users/me`)

| Value | Result | 40.1 shows |
|---|---|---|
| `ok` | 200, the saved profile | Saving, then "Profile updated" and back to 40 |
| `nickname_rejected` | 400 `PROFILE_NICKNAME_REJECTED` | Nickname-Error |
| `slow` | 3 s, then `ok` | Saving |
| `drop` | No response | Error toast, edits kept |
| `server_error` | 500 | The same |

### `settings_delete_otp` (`POST /v1/account/delete/otp`)

| Value | Result | 42 shows |
|---|---|---|
| `ok` | 200 with the phone | OTP-Reauth sheet |
| `rate_limited` | 429 `AUTH_OTP_RATE_LIMITED` | Error toast, stays on 42 |
| `failed` | 503 `AUTH_OTP_SEND_FAILED` | The same |
| `slow` | 3 s, then `ok` | Button loading |
| `drop` | No response | Error toast |
| `server_error` | 500 | Error toast |

### `settings_delete` (`POST /v1/account/delete`)

| Value | Result | 42 shows |
|---|---|---|
| `ok` | 200 `delete_at` 14 days ahead; the magic codes `111111`, `222222`, `333333` still give their OTP errors | Deleting, then Deleted |
| `payout_pending` | 409 `ACCOUNT_PAYOUT_PENDING` | Pending-Payout banner, delete off |
| `slow` | 3 s, then `ok` | Deleting |
| `drop` | No response | Error under the code |
| `server_error` | 500 | The same |

## Walkthrough

1. 40: tap Edit profile (40.1); change the nickname and Save. Back on 40 the card shows the new name.
2. 40: Delete account (42). Tick the box, Permanently Delete Account, enter any 6 digits but the magic codes.
   42 Deleted shows the date; OK signs out and opens 01.
3. A pending payout: `account_deletion=host` shows the banner from the details; `settings_delete=payout_pending`
   answers 409 if the details did not say so.

## Open questions

1. Step-up OTP: a separate `POST /account/delete/otp`, or `POST /auth/otp/send` with `purpose: "ACCOUNT_DELETE"`
   (Appendix B item 10)? The app only needs the masked phone, `resend_after` and the code length back.
2. Is `public_id` a field of `GET /users/me`, or only of the shell summary?
3. Does `POST /account/delete` revoke the session itself, or does the app call `POST /auth/logout`?
