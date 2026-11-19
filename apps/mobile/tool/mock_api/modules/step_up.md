# Step-up (34.1 Withdrawal Re-auth, 42 Account Deletion)

> Development only. `step_up.mjs` serves sample data by design and must never be imported by the app.

Draft contract (`architecture.md` §9.12 step 3 and §9.13 step 1: "with OTP re-auth"). One contract for every
action that needs the person to prove it is them again; the paths and shapes below are the app's proposal and
the backend team confirms or changes them.

## Endpoints

All need `Authorization: Bearer <any token>` (`401 AUTH_UNAUTHENTICATED` without it).

| Method and path | Request | Success response |
|---|---|---|
| `POST /v1/auth/step-up/send` | `{"purpose": "WITHDRAWAL" \| "ACCOUNT_DELETION"}` | `200` `{"challenge": {"challenge_id", "masked_destination", "code_length", "resend_after_seconds"}}` |
| `POST /v1/auth/step-up/verify` | `{"purpose", "challenge_id", "code"}` | `200` `{"step_up_token": string}` |

The token is scoped to its purpose and goes as the `X-Step-Up-Token` header of the protected call:
`POST /v1/host/withdrawals` (`withdrawals.md`) and `POST /v1/account/delete` (`settings.md`). A missing or
expired token, or one of another purpose, is `403 STEP_UP_INVALID` there (a 403, not a 401, so it never looks
like an expired session). The mock's tokens are `mock-step-up-withdrawal` and `mock-step-up-account_deletion`.

`masked_destination` is shown as it is ("Enter the 6-digit code sent to +91 ••••• 43210").

### Errors

`400 AUTH_OTP_INVALID` with `attempts_left`, `410 AUTH_OTP_EXPIRED`, `429 AUTH_OTP_LOCKED` with `retry_after`
(seconds), the same codes as the sign-in OTP; `400 BAD_REQUEST` for an unknown purpose; `404 NOT_FOUND` for an
unknown `challenge_id`. The mock accepts the code `482915`.

## Scenarios

| Key | Value | Behaviour |
|---|---|---|
| `step_up` | `ok` (default) | a 6-digit challenge to +91 ••••• 43210, resend after 42 s; `482915` passes |
| | `wrong` | verify 400 with `attempts_left` 2 |
| | `expired` | verify 410 |
| | `locked` | send and verify 429 with `retry_after` 900 |
| | `send_error` | send 500 |
| | `slow`, `drop` | transport scenarios on both |

## Open questions for the backend

1. Should the token be single-use and short-lived (the app asks again for every protected request)?
2. Should the code message name the action ("to confirm a withdrawal of ₹5,800")?
