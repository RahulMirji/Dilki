# Withdrawals (34 Withdrawal Confirm, 34.1 step-up, 35 Withdrawal History)

> Development only. `withdrawals.mjs` serves sample data by design and must never be imported by the app.

Draft contract. The paths and response shapes below are the app's proposal; the backend team confirms or changes them.

## Endpoints

All need `Authorization: Bearer <any token>` (`401 AUTH_UNAUTHENTICATED` without it).

| Method and path | Request | Success response |
|---|---|---|
| `GET /v1/host/kyc` | none | `200` `{"kyc_status": "NOT_STARTED" \| "IN_REVIEW" \| "MANUAL_REVIEW" \| "REJECTED" \| "VERIFIED"}` |
| `GET /v1/host/withdrawals/options` | none | `200` `{"available_diamonds": int, "minimum_diamonds": int, "destination": destination}` |
| `GET /v1/host/withdrawals/quote` | query `amount_diamonds` (integer > 0) | `200` `{"quote": {"amount_diamonds", "fiat_amount", "fee", "net"}}` (money objects); `400 BAD_REQUEST` |
| `POST /v1/host/withdrawals` | headers `X-Step-Up-Token`, `Idempotency-Key`; body `{"amount_diamonds": int}` | `201` `{"withdrawal": {"id", "net", "destination"}}` |
| `GET /v1/host/withdrawals` | query `cursor` (optional) | `200` `{"items": [withdrawal], "next_cursor": string or null}`; `400 BAD_REQUEST` for an unknown cursor |
| `POST /v1/auth/step-up/send` | body `{"purpose": "WITHDRAWAL" \| "ACCOUNT_DELETION"}` | `200` `{"challenge": {"challenge_id", "masked_destination", "code_length", "resend_after_seconds"}}` |
| `POST /v1/auth/step-up/verify` | body `{"purpose", "challenge_id", "code"}` | `200` `{"step_up_token": string}` |

Only `VERIFIED` opens 34; the app checks it on every entry, including deep links, and the create call answers
`403 KYC_NOT_VERIFIED` as the server-side guard.

### Create errors

| Status and code | When | App |
|---|---|---|
| `403 STEP_UP_INVALID` | the step-up token is missing, expired or for another purpose | "We couldn't request the withdrawal" |
| `403 KYC_NOT_VERIFIED` | KYC is not Verified | 34 KYC-Blocked |
| `409 INSUFFICIENT_BALANCE` | more than available | reloads the limits |
| `422 WITHDRAWAL_BELOW_MINIMUM` | less than the minimum | reloads the limits |
| `400 BAD_REQUEST` | no `Idempotency-Key`, or a bad amount | not expected |

The same `Idempotency-Key` is answered with the withdrawal it first created, so a retry after a lost answer is not
paid twice. `STEP_UP_INVALID` is a 403, not a 401, so it never looks like an expired session.

### Step-up errors

`400 AUTH_OTP_INVALID` with `attempts_left`, `410 AUTH_OTP_EXPIRED`, `429 AUTH_OTP_LOCKED` with `retry_after`
(seconds), the same codes as the sign-in OTP. The mock accepts the code `482915`.

### Destination object

```json
{"method_type": "UPI", "masked_account": "••• 1234"}
```

`method_type` is `UPI` or `BANK`; `masked_account` is masked by the server and shown as it is.

### Withdrawal object (history)

```json
{"id": "W-3", "reference": "WD-29711", "amount_diamonds": 6000, "created_at": "2026-09-02T06:30:00Z",
 "status": "FAILED", "payout": {"amount_minor": 4100, "currency": "USD"},
 "destination": {"method_type": "UPI", "masked_account": "••• 1234"}, "failure_reason": "The bank rejected this payout."}
```

| Field | Required | Values |
|---|---|---|
| `id`, `reference`, `amount_diamonds`, `created_at`, `status`, `payout`, `destination` | yes | `status` is `PENDING`, `PROCESSING`, `COMPLETED` or `FAILED` |
| `failure_reason` | `FAILED` | Shown as it is, before "Your N diamonds are back in your wallet." |
| `receipt_url` | optional, `COMPLETED` | https link; "Download receipt" shows only when it is present |

## Scenarios

| Key | Value | Behaviour |
|---|---|---|
| `wd_kyc` | `verified` (default) | 200 VERIFIED |
| | `not_started`, `in_review`, `rejected` | 200 with that status (34 KYC-Blocked) |
| | `contract_error` | 200 with an unknown status |
| | `slow`, `drop`, `server_error` | transport scenarios |
| `wd_options` | `ok` (default) | 12,400 available, 5,000 minimum, UPI ••• 1234; quote 0.7 US cent per diamond minus $1.00 |
| | `bank` | a bank account ••• 4521 |
| | `low_balance` | 3,200 available |
| | `quote_error` | options like `ok`; the quote answers 500 |
| | `contract_error` | a negative available balance |
| | `slow`, `drop`, `server_error` | transport scenarios on both |
| `wd_create` | `ok` (default) | 201 WD-30215 |
| | `kyc_not_verified`, `insufficient`, `below_minimum`, `step_up_invalid` | the error of the table above |
| | `drop`, `server_error` | transport scenarios |
| `wd_step_up` | `ok` (default) | a 6-digit challenge to +91 98765 43210, resend after 42 s; `482915` passes |
| | `wrong` | verify 400 with `attempts_left` 2 |
| | `expired` | verify 410 |
| | `locked` | send and verify 429 |
| | `send_error` | send 500 |
| | `slow`, `drop` | transport scenarios |
| `wd_history` | `list` (default) | six withdrawals in pages of four (Pending, Processing, Completed, Failed; two more Completed) |
| | `empty` | no withdrawals |
| | `contract_error` | a row of an unknown status |
| | `slow`, `drop`, `server_error` | transport scenarios |
