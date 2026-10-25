# Account deletion and restore (03A Account Restore)

> Development only. `account.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the deletion grace period (PRD §8 "03A Account Restore", §14 `deletion_requested_at`).
`POST /account/restore` is named in `architecture.md` §7.3; `GET /account/deletion` is a proposal: the
03A details (deletion date, days left, diamond balance, host status, pending withdrawals, whether a
restore is still possible) are in no endpoint yet. They could move into `GET /auth/session` instead;
the app reads them with its own mapper either way.

The app opens 03A when the session says `"status": "DELETING"` (`session=deleting` or `user_kind=deleting`,
see `../README.md`).

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/account/deletion` | `Authorization: Bearer <any token>` | none | `200` with the deletion object below |
| `POST /v1/account/restore` | `Authorization: Bearer <any token>` | none | `200 {"session": {...}}`: the account is `ACTIVE` again and the next session comes back (same shape as `GET /v1/auth/session`). Idempotent (PRD: "Restore idempotent; other sessions stay valid") |

### Deletion object

```json
{
  "delete_at": "2026-10-21T12:00:00.000Z",
  "days_left": 12,
  "diamond_balance": 1250,
  "approved_host": false,
  "pending_withdrawals": null,
  "can_restore": true
}
```

A host with money on its way out:

```json
{"approved_host": true, "pending_withdrawals": {"amount": 1400, "currency": "INR", "display": "₹ 1,400"}}
```

| Field | Required | Values |
|---|---|---|
| `delete_at` | yes | ISO 8601 UTC: when the account is permanently deleted. The app shows its date in the app language ("21 Oct 2026") |
| `days_left` | yes | Integer of at least 1, the days left counting today: 1 on the last day ("Last day"), else "N days left" and the number on the calendar |
| `diamond_balance` | yes | Integer, formatted by the app for its language ("1,250") |
| `approved_host` | yes | `true`: "Approved host", `false`: "Not a host" |
| `pending_withdrawals` | yes (may be `null`) | `null`: "None". Otherwise an object with a required `display` string that the app shows as it is (the server formats the amount with its currency; the app has no currency symbols). `amount` and `currency` are informational |
| `can_restore` | yes | `false` once the account has used its restores (3 in 12 months, PRD §8): Restore is off and "You've reached the restore limit. Contact support." shows |

A missing required field is a contract error: 03A shows its Error banner without the details (Restore and
Continue with Deletion still work).

### Errors

The shared envelope `{"error":{"code","message"}}` of `../README.md`.

| HTTP | `error.code` | When |
|---|---|---|
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 403 | `ACCOUNT_RESTORE_LIMIT` | `POST /v1/account/restore` when no restore is left (`account_restore=limit_reached`, or `account_deletion=limit_reached`) |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

## Scenarios

`slow` waits 3 s and then answers like the normal case; `drop` destroys the socket without a response.

### `account_deletion` (`GET /v1/account/deletion`)

| Value | Result | 03A state |
|---|---|---|
| `ok` | 12 days left, 1,250 diamonds, not a host, nothing pending, `can_restore` true. Default | Default (scroll for Default-Scrolled) |
| `host` | `approved_host` true, `pending_withdrawals` "₹ 1,400" | Host-Account |
| `last_day` | `days_left` 1 | Last-Day |
| `limit_reached` | `can_restore` false | Restore-Limit-Reached |
| `contract_error` | `ok` without `days_left` | Error banner, no details |
| `server_error` | 500 `SERVER_ERROR` | Error banner, no details |
| `slow` | 3 s, then `ok` | Loading (spinner in the content area) |
| `drop` | no response | Error banner, no details; the details load again when the device comes back online |

### `account_restore` (`POST /v1/account/restore`)

| Value | Result | 03A state |
|---|---|---|
| `ok` | 200, session `ACTIVE` (role `HOST` when `account_deletion=host`). Default | Leaves for 13 (24 for a host), the home stubs in UI Phase 1 |
| `limit_reached` | 403 `ACCOUNT_RESTORE_LIMIT` | Restore-Limit-Reached |
| `server_error` | 500 `SERVER_ERROR` | Error |
| `slow` | 3 s, then `ok` | Restoring |
| `drop` | no response | Error |

Offline (03A Offline) is the device state, not a scenario: turn the network off on the emulator.
Continue with Deletion signs out on the device (no request) and opens 01; Contact Support opens the
`support` link of `GET /v1/config`.

`delete_at` follows the clock: midday UTC, `days_left` days from now.
