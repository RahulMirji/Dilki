# Payouts (32 Host Earnings Wallet, 33 Withdrawal Method Setup, 51 KYC Status)

> Development only. `payouts.mjs` serves sample data by design and must never be imported by the app.

Draft contract. The response shapes below are the app's proposal; the backend team confirms or changes them.
Amounts are diamonds unless they are a money object.

## Endpoints

All need `Authorization: Bearer <any token>` (`401 AUTH_UNAUTHENTICATED` without it).

| Method and path | Request | Success response |
|---|---|---|
| `GET /v1/host/wallet` | none | `200` wallet object |
| `GET /v1/host/payout-method` | none | `200` `{"method": method or null, "cooldown": cooldown or null}` |
| `POST /v1/host/payout-method` | `{"type": "UPI" or "BANK", "holder_name", "pan", "upi_id"}` or `{..., "account_number", "ifsc"}` | `200` `{"method": method, "kyc_status": "IN_REVIEW"}` |
| `GET /v1/host/kyc` | none | `200` KYC object |
| `POST /v1/host/kyc` | `{"action": "START" or "RESUBMIT"}` | `200` `{"next": "PAYOUT_METHOD"}`: the app opens 33 |
| `POST /v1/host/kyc/documents` | `{"upload_id": string}`, a `READY` upload of purpose `KYC_DOCUMENT` | `200` KYC object, now `IN_REVIEW`; `404 UPLOAD_NOT_FOUND`, `409 UPLOAD_NOT_READY` (still scanning), `409 KYC_NOT_REJECTED` (no document was asked for) |

### Wallet object

```json
{"available": 12400, "lifetime_earned": 86950, "pending": 5000, "commission_percent": 30, "min_withdrawal": 5000,
 "fiat_estimate": {"amount_minor": 8680, "currency": "USD"}, "kyc_status": "VERIFIED",
 "payout_method": {"type": "UPI", "last4": "1234"}}
```

| Field | Required | Values |
|---|---|---|
| `available`, `lifetime_earned`, `pending` | yes | Integers >= 0 |
| `commission_percent` | yes | 0 to 100 |
| `min_withdrawal` | yes | Integer > 0 (server config) |
| `fiat_estimate` | no | Money object (minor units, ISO 4217); absent or null hides the estimate line |
| `kyc_status` | yes | `VERIFIED`, `PENDING`, `ACTION_NEEDED` |
| `payout_method` | yes, may be null | Method object; null shows "Add payout method" |

Cash Out (to 34) is enabled only with a payout method, `VERIFIED` KYC and `available >= min_withdrawal`.

### Method object

`{"type": "UPI" | "BANK" | "PAYPAL" | "LOCAL_WALLET", "last4": "1234"}`: the server never sends the full UPI ID or
account number. `cooldown` is `{"changed_at", "withdraw_after"}` (ISO 8601): payout details changed in the last 7
days, withdrawals open at `withdraw_after`.

### Payout method errors (shown inline on 33)

| Status | Code | Field |
|---|---|---|
| 422 | `PAYOUT_NAME_INVALID` | Account holder name |
| 422 | `PAYOUT_PAN_INVALID` | PAN (`^[A-Z]{5}[0-9]{4}[A-Z]$`) |
| 422 | `PAYOUT_UPI_INVALID` | UPI ID (`name@bank`) |
| 422 | `PAYOUT_ACCOUNT_INVALID` | Account number (9 to 18 digits) |
| 422 | `PAYOUT_IFSC_INVALID` | IFSC (`^[A-Z]{4}0[A-Z0-9]{6}$`) |
| 409 | `PAYOUT_EDIT_COOLDOWN` | Whole form (carries `changed_at`, `withdraw_after`) |

### KYC object

```json
{"status": "IN_REVIEW", "reason": null,
 "steps": {"identity": "DONE", "payout": "DONE", "review": "CURRENT"},
 "details": {"pan_masked": "XXXXX1234X", "name": "Priya Sharma", "payout_method": {"type": "UPI", "last4": "1234"}},
 "timeline": [{"kind": "SUBMITTED", "state": "DONE", "at": "2026-10-08T10:40:00Z"}]}
```

| Field | Required | Values |
|---|---|---|
| `status` | yes | `NOT_STARTED`, `IN_REVIEW`, `VERIFIED`, `REJECTED`, `MANUAL_REVIEW` (after 3 failed automatic checks) |
| `reason` | with `REJECTED` | `NAME_MISMATCH`, `INVALID_PAN`, `PENNY_DROP_FAILED`, `DOCUMENT_UNCLEAR`, `UNDER_18` |
| `steps.identity`, `steps.payout`, `steps.review` | yes | `TODO`, `CURRENT`, `DONE`, `FAILED` |
| `details.pan_masked`, `details.name`, `details.payout_method` | each may be null | Masked by the server; a null row is hidden |
| `timeline[]` | yes (may be empty) | `kind`: `SUBMITTED`, `PAN_VERIFIED`, `BANK_CHECK`, `APPROVED`, `IN_REVIEW`; `state`: `DONE`, `CURRENT`, `FAILED`; `at`: ISO 8601 or null ("Now") |

`POST /v1/host/kyc` answers `409 KYC_ALREADY_STARTED` for `START` after submission and `409 KYC_NOT_REJECTED`
for `RESUBMIT` when nothing was rejected; `400 BAD_REQUEST` for another action.

## Scenarios

| Key | Value | Effect |
|---|---|---|
| `payout_wallet` | `ok` (default) | 12400 available, KYC VERIFIED, UPI ending 1234 (32 Default) |
| | `below_minimum` | 3200 available, under the 5000 minimum (32 Below-Minimum) |
| | `kyc_pending` | KYC PENDING (32 KYC-Pending) |
| | `kyc_action_needed` | KYC ACTION_NEEDED (32 KYC-Action-Needed) |
| | `no_method` | ACTION_NEEDED and no payout method (32 No-Payout-Method) |
| | `no_rate` | No `fiat_estimate` (the estimate line is hidden) |
| | `contract_error` | No `kyc_status` (32 error state) |
| | `slow` | Waits 3 s, then like `ok` (32 Loading) |
| | `drop` | Closes the connection (32 error state) |
| | `server_error` | 500 SERVER_ERROR (32 error state) |
| `payout_method` | `none` (default) | GET: no method; POST validates and saves (33 Select-Method, UPI-Empty, Submitting) |
| | `saved` | GET: UPI ending 1234 (33 Method-Selected) |
| | `cooldown` | GET: cooldown until 15 Oct; POST 409 PAYOUT_EDIT_COOLDOWN (33 Edit-Cooldown) |
| | `pan_invalid` | POST 422 PAYOUT_PAN_INVALID (33 PAN-Error) |
| | `account_invalid` | POST 422 PAYOUT_ACCOUNT_INVALID |
| | `slow` | Waits 3 s, then like `none` (33 Submitting) |
| | `drop` | Closes the connection (33 error toast) |
| | `server_error` | 500 SERVER_ERROR (33 error toast) |
| `payout_kyc` | `in_review` (default) | IN_REVIEW with the timeline (51 In-Review) |
| | `not_started` | NOT_STARTED, empty details and timeline (51 Not-Started) |
| | `verified` | VERIFIED (51 Verified) |
| | `rejected_name` | REJECTED, NAME_MISMATCH (51 Rejected-Name-Mismatch) |
| | `rejected_pan` | REJECTED, INVALID_PAN (51 Rejected-Invalid-PAN) |
| | `manual_review` | MANUAL_REVIEW (51 Manual-Review) |
| | `rejected_document` | REJECTED, DOCUMENT_UNCLEAR (no frame; the 51 rejected layout with the document copy). Re-upload sends a `KYC_DOCUMENT` upload to `POST /v1/host/kyc/documents`, then the status is IN_REVIEW until `/__mock/reset` |
| | `contract_error` | Unknown status (51 error state) |
| | `slow` | Waits 3 s, then like `in_review` (51 loading) |
| | `drop` | Closes the connection (51 error state) |
| | `server_error` | 500 SERVER_ERROR (51 error state) |
