# Wallet (30 Recharge Store, 31 Transaction History, 48 Payment Result)

> Development only. `wallet.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the payment result. The response shapes below are the app's proposal; the backend team
confirms or changes them.

## Endpoints

All need `Authorization: Bearer <any token>` (`401 AUTH_UNAUTHENTICATED` without it).

| Method and path | Request | Success response |
|---|---|---|
| `GET /v1/wallet/store` | query `context=in_call` (optional: 22's micro-bundles) | `200` `{"balance": int, "bundles": [bundle]}`; `400 BAD_REQUEST` for another `context` |
| `GET /v1/wallet/transactions` | query `tab` (`all` or `purchases`), `type` (`recharge`, `call`, `chat`; All tab), `status` (`SUCCEEDED`, `PENDING`, `FAILED`; Purchases tab), `cursor` | `200` `{"items": [transaction], "next_cursor": string or null}` |
| `GET /v1/wallet/transactions/:id` | none | `200` `{"transaction": transaction + details}`; `404 NOT_FOUND` |
| `POST /v1/wallet/receipts/export` | none | `202` `{}`: the receipts are emailed to the account address |
| `GET /v1/wallet/orders/:id` | none | `200` `{"order": order}`; `404 NOT_FOUND` for an unknown id |

### Bundle object

```json
{"id": "B550", "diamonds": 550, "bonus_percent": 10, "price": {"amount_minor": 49900, "currency": "INR"}, "vip": false}
```

| Field | Required | Values |
|---|---|---|
| `id` | yes | The store product to buy |
| `diamonds` | yes | Integer > 0 |
| `bonus_percent` | yes | Integer >= 0; `0` shows "Starter" |
| `price.amount_minor`, `price.currency` | yes | Minor units (paise) and an ISO 4217 code |
| `vip` | yes | The highlighted bundle (Coral outline and ribbon) |

`balance` is an integer and may be negative after a refund or chargeback reversal (30 shows a warning).
A purchase runs through the App Store or Google Play; the store's confirmation creates the order that
48 reads.

### Transaction object

```json
{"id": "TX-2", "kind": "CALL", "created_at": "2026-10-08T16:11:00Z", "diamonds": -480,
 "counterpart_name": "Priya", "call_mode": "VIDEO", "duration_seconds": 760}
```

| Field | Required | Values |
|---|---|---|
| `id`, `kind`, `created_at`, `diamonds` | yes | `kind` is `RECHARGE`, `CALL` or `CHAT`; `created_at` ISO 8601 UTC; `diamonds` signed (credit +, debit -) |
| `status`, `receipt_id` | `RECHARGE` | `SUCCEEDED`, `PENDING` or `FAILED`; the receipt number |
| `counterpart_name` | `CALL`, `CHAT` | Name of the host |
| `call_mode`, `duration_seconds` | `CALL` | `VIDEO` or `VOICE`; integer |
| `message_count` | `CHAT` | Integer |

Details (`GET .../:id` only): recharges add `bundle_diamonds`, `bonus_diamonds` (optional), `amount_paid`
(money object), `payment_method`, `order_id` and `invoice_id` (absent until issued); calls add `rate_per_minute`.
An unknown `kind`, `status` or `call_mode`, or a missing required field, is a contract error.

### Order object

```json
{"id": "ORD-88415", "status": "SUCCEEDED", "diamonds": 550, "bonus_diamonds": 50, "new_balance": 1800}
```

| Field | Required | Values |
|---|---|---|
| `id` | yes | The store order id shown on 48 |
| `status` | yes | `SUCCEEDED`, `PENDING` or `FAILED`. Any other value is a contract error |
| `diamonds` | yes | Integer >= 0, the bundle size |
| `bonus_diamonds` | no | Integer; absent, `null` or `0` hides the bonus line |
| `new_balance` | when `SUCCEEDED` | Integer, the balance after the credit |
| `failure_reason` | when `FAILED` | `DECLINED`, `INSUFFICIENT_FUNDS`, `STORE_ERROR` or `TIMEOUT` |

While the order is `PENDING`, 48 reads it again every 5 s for up to 2 minutes, and on "Check status".

## Scenarios

Key `wallet_store` (default `ok`): `ok`, `balance_zero`, `balance_five_digit`, `negative_balance`,
`contract_error`, `slow`, `drop`, `server_error`.

Key `wallet_transactions` (default `list`): `list`, `empty`, `contract_error`, `slow`, `drop`, `server_error`.

Key `wallet_order` (default `succeeded`): `succeeded`, `succeeded_no_bonus`, `pending`, `pending_then_succeeded`,
`failed_declined`, `failed_funds`, `failed_store`, `failed_timeout`, `contract_error`, `slow`, `drop`,
`server_error`. Descriptions are in `wallet.mjs`.
