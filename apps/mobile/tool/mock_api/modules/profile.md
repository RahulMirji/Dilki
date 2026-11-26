# Basic profile (mock module `profile.mjs`)

Development-only stand-in for screen 06 Basic Profile: the reference data and limits the form
needs, the nickname check, and `POST /v1/users/profile`. The avatar upload itself is in
`uploads.md`.

`GET /v1/profile/options` is implemented by the backend for Appendix B items 1 and 2, with the same required fields, localized stable choices and authentication as this mock. Production options omit avatar/referral rules until those services exist. Nickname checks and profile saving are also implemented. Profile Setup collects spoken languages in inline pills for Kannada, Hindi, Telugu and Tamil and submits the confirmed selection. Older clients may omit `languages` to preserve any existing selection. The 06 Nickname-Error frame shows the filter's verdict while the form is incomplete, so the app checks the nickname when the field is left, not only on save.

## Endpoints

All three need `Authorization: Bearer <token>` (no header: 401 `AUTH_UNAUTHENTICATED`).

| # | Method and path | Request | Success |
|---|---|---|---|
| 1 | `GET /v1/profile/options` | none | `200`, below |
| 2 | `POST /v1/users/nickname/check` | `{"nickname":"Aarav_22"}` | `204`, no body |
| 3 | `POST /v1/users/profile` | below | `200 {"session":{...}}` (the next session, as `GET /v1/auth/session` returns it) |

### 1. Options

```json
{
  "nickname": {"max_length": 20},
  "date_of_birth": {"min_age": 18, "max_age": 100},
  "languages": {"min": 1, "max": 5, "options": [{"code": "hi", "name": "Hindi"}, {"code": "en", "name": "English"}]},
  "states": [{"code": "AN", "name": "Andaman & Nicobar Islands"}, {"code": "KA", "name": "Karnataka"}],
  "referral": {"min_length": 6, "max_length": 10},
  "avatar": {"max_dimension": 1080, "max_bytes": 512000}
}
```

(The mock sends 12 languages and the 36 states and union territories, ISO 3166-2:IN codes. The real
API localizes `name` with `Accept-Language`; so does the mock for `hi`, `kn`, `ta` and `te`, each name
written in that language, e.g. `kn`: `{"code": "KA", "name": "ಕರ್ನಾಟಕ"}`. Codes never change. Error
messages stay English: the app shows its own text for each error code.)

| Field | App use | Missing |
|---|---|---|
| `nickname.max_length` | Counter "8/20" and the input limit (grapheme clusters) | Contract error: Error banner |
| `date_of_birth.min_age` | Helper "You must be 18 or older…" | Contract error |
| `date_of_birth.max_age` | Oldest year of the date picker | Contract error |
| `languages.min`, `max`, `options` | Compact summary field and searchable picker, with server-driven selection limits | Contract error |
| `states` | State picker | Contract error |
| `referral.min_length`, `max_length` | Referral input limit and the format check when the field is left | Optional: the referral row is hidden |
| `avatar.max_dimension`, `max_bytes` | Size of the cropped JPEG (square, at most this many px, re-encoded until it fits) | Optional: the photo controls are hidden |

The age shown next to the date ("Age 28") is worked out by the app from the date and today's date.
Whether the person is old enough is decided by the server on save (PRD §06: DOB checked server-side).

### 2. Nickname check

`204` when the nickname passes. `400 PROFILE_NICKNAME_INVALID` for length or characters (letters,
digits, spaces, underscore, Devanagari; at most 20), `400 PROFILE_NICKNAME_REJECTED` for the content
filter (the mock: 5 digits in a row, or a word from a small sample list).

### 3. Save

```json
{"nickname": "Aarav_22", "date_of_birth": "1998-03-12", "state": "KA", "languages": ["hi", "en"],
 "avatar_upload_id": "upl_0123456789abcdef", "referral_code": "FRN123"}
```

`avatar_upload_id` (a `READY` `AVATAR` upload) and `referral_code` are optional. The app sends the
referral code only while the referral row is open and the code has the length from 1; a code the
app or the server marked invalid is left out of the next save ("You can still continue").

Responses: `200 {"session": ...}`. Under 18 on today's UTC date: `status` `UNDERAGE_BLOCKED` (the app
opens 06.1). Otherwise `onboarding_step` `PERMISSIONS` (12) for a user, `HOST_VERIFICATION` (07) for a
host. The mock knows the role from 05 (`POST /v1/users/role` in this server run, cleared by a reset), as the
real server does; `profile_save=host` forces the host answer.

### Errors

| HTTP | `error.code` | When | 06 shows |
|---|---|---|---|
| 400 | `PROFILE_NICKNAME_REJECTED` | Contact info or blocked words (check or save) | Nickname-Error: "Please keep phone numbers and bad words out of your nickname." |
| 400 | `PROFILE_NICKNAME_INVALID` | Length or characters | Nickname error state with the helper copy in red |
| 400 | `PROFILE_REFERRAL_INVALID` | `profile_save=referral_invalid` and a code was sent | Referral-Error (non-blocking: the next tap saves without the code) |
| 400 | `PROFILE_DOB_INVALID` | Not a past `YYYY-MM-DD` date | Error banner |
| 400 | `PROFILE_STATE_INVALID` | Unknown state code | Error banner |
| 400 | `PROFILE_LANGUAGES_INVALID` | Not 1 to 5 known, distinct codes | Error banner |
| 400 | `PROFILE_AVATAR_INVALID` | `avatar_upload_id` unknown or not `READY` | Error banner |
| 400 | `BAD_REQUEST` | `referral_code` not a string, malformed JSON | Error banner |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token | Error banner (after the refresh fails) |
| 500 | `SERVER_ERROR` | `server_error` scenarios | Error banner |

## Scenario keys

### `profile_options` (`GET /v1/profile/options`)

| Value | Result | 06 shows |
|---|---|---|
| `ok` | 200 with everything above | The form (Empty, or Host-Empty for a host session) |
| `incomplete` | 200 without `languages` | Error banner; Complete Setup retries the load |
| `slow` | 3 s, then `ok` | The form without counters, chips and limit copy for 3 s (no frame draws this) |
| `drop` | No response | Error banner; Complete Setup retries |
| `server_error` | 500 | Error banner; Complete Setup retries |

### `nickname_check` (`POST /v1/users/nickname/check`, when the nickname field is left)

| Value | Result | 06 shows |
|---|---|---|
| `auto` | The rules above. Try `Aarav 98765` | Nickname-Error for `Aarav 98765`, nothing for `Aarav_22` |
| `rejected` | Every nickname is refused | Nickname-Error |
| `slow` | 3 s, then `auto` | The verdict 3 s later |
| `drop` | No response | Nothing (the save checks again) |
| `server_error` | 500 | Nothing (the save checks again) |

### `profile_save` (`POST /v1/users/profile`, Complete Setup / Continue)

| Value | Result | 06 shows, then |
|---|---|---|
| `auto` | Validation, age gate; a host session when 05 saved `HOST`, else a user session | Saving, then 12 Permissions Primer (user) or 07 Verification Method (host); Date-Under-18 → 06.1 |
| `host` | Like `auto`, always a host session | Saving, then 07 Verification Method |
| `nickname_rejected` | 400 `PROFILE_NICKNAME_REJECTED` | Nickname-Error |
| `referral_invalid` | 400 `PROFILE_REFERRAL_INVALID` with a code | Referral-Error; the next tap saves without the code |
| `slow` | 3 s, then `auto` | Saving for 3 s |
| `drop` | No response | Error |
| `server_error` | 500 | Error |

Offline (the device has no network) is not a scenario: the app shows the Offline banner and turns
the button off by itself.

## Open questions for the backend

1. Accept `state` in `POST /users/profile` and serve the lists: this module's `GET /v1/profile/options`
   is one answer to Appendix B items 1 and 2 (a `GET /config` block would work as well).
2. A nickname check endpoint (or `GET /users/nickname/validate`) is not in the REST map either.
3. Should the referral code be validated on blur (`GET /referrals/validate`, PRD §06) once 47 ships?
   At Launch the app only checks the length from `referral`.
4. Nickname length: the app counts grapheme clusters (a Devanagari conjunct is one); the mock
   counts code points.
