# Wallet (48 Payment Result)

> Development only. `wallet.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the payment result. The response shapes below are the app's proposal; the backend team
confirms or changes them.

## Endpoints

All need `Authorization: Bearer <any token>` (`401 AUTH_UNAUTHENTICATED` without it).

| Method and path | Request | Success response |
|---|---|---|
| `GET /v1/wallet/orders/:id` | none | `200` `{"order": order}`; `404 NOT_FOUND` for an unknown id |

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

Key `wallet_order` (default `succeeded`): `succeeded`, `succeeded_no_bonus`, `pending`, `pending_then_succeeded`,
`failed_declined`, `failed_funds`, `failed_store`, `failed_timeout`, `contract_error`, `slow`, `drop`,
`server_error`. Descriptions are in `wallet.mjs`.
