# Strikes (57 Strike Notice)

> Development only. `strikes.mjs` serves sample data by design and must never be imported by the app.

Draft contract for `GET /strikes/pending` and `POST /strikes/{id}/ack` (`architecture.md` §7.3,
PRD §8.6). The app opens 57 when the session says `"strike_pending": true` (set `session=strike`,
see `../README.md`).

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/strikes/pending` | `Authorization: Bearer <any token>` | none | `200 {"strike": {...}}` with the oldest notice the user has not acknowledged, or `200 {"strike": null}` when there is none |
| `POST /v1/strikes/:id/ack` | `Authorization: Bearer <any token>` | none | `200 {"session": {...}}`: the acknowledgement is logged and the next session comes back (same shape as `GET /v1/auth/session`) |
| `GET /__mock/strikes/thumbnail.png` | none | none | `200` PNG: the flagged-content picture of `strike_2_thumbnail`. Mock only; the real thumbnails come from the CDN |

### `strike` object

```json
{
  "id": "STR-1002",
  "level": "STRIKE",
  "strike_number": 2,
  "strike_limit": 3,
  "violation": "INAPPROPRIATE_CONTENT",
  "call_at": "2026-10-09T16:11:00.000Z",
  "expires_at": "2027-01-07T16:11:00.000Z",
  "thumbnail_url": "http://10.0.2.2:8080/__mock/strikes/thumbnail.png",
  "consequence": {"code": "VISIBILITY_REDUCED", "days": 7}
}
```

| Field | Required | Values |
|---|---|---|
| `id` | yes | Non-empty string, used in `POST /v1/strikes/:id/ack` |
| `level` | yes | `WARNING`, `STRIKE`, `FINAL_WARNING` (the severity tag) |
| `strike_number`, `strike_limit` | with `STRIKE` | Integers of at least 1: "Strike 2 of 3" |
| `violation` | yes | `INAPPROPRIATE_CONTENT`, `HARASSMENT`, `FRAUD`, `IMPERSONATION` (labels in the app's ARB files) |
| `call_at` | yes | ISO 8601 UTC, the call with the violation ("Call on") |
| `expires_at` | yes | ISO 8601 UTC, when the strike stops counting ("Expires"; 90 days by default, PRD OPEN #24) |
| `consequence.code` | yes | `NONE`, `SEARCH_REDUCED`, `VISIBILITY_REDUCED`, `SUSPENSION_NEXT` |
| `consequence.days` | with `SEARCH_REDUCED` and `VISIBILITY_REDUCED` | Integer of at least 1 |
| `thumbnail_url` | no | URL of the flagged content; `null` or missing shows the shield hero instead |

The app treats a missing required field or an unknown code as a contract error (57 error state).
The reporter is never part of the response.

### Errors

The shared envelope `{"error":{"code","message"}}` of `../README.md`.

| HTTP | `error.code` | When |
|---|---|---|
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 404 | `STRIKE_NOT_FOUND` | `POST /v1/strikes/:id/ack` with an id the mock does not know (`STR-1000` to `STR-1003` are known) |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

Acknowledging a notice twice is not an error: the mock answers 200 with the session each time.

## Scenarios

`slow` waits 3 s and then answers like the normal case; `drop` destroys the socket without a response.

### `strikes_pending` (`GET /v1/strikes/pending`)

| Value | Result | 57 state |
|---|---|---|
| `warning` | `WARNING`, consequence `NONE` | Warning |
| `strike_1` | `STRIKE` 1 of 3, `SEARCH_REDUCED` 3 days. Default | Strike-1 |
| `strike_2_thumbnail` | `STRIKE` 2 of 3, `VISIBILITY_REDUCED` 7 days, `thumbnail_url` set | Strike-2-Thumbnail |
| `final_warning` | `FINAL_WARNING`, `SUSPENSION_NEXT` | Final-Warning |
| `none` | `{"strike": null}` | The app reads `GET /v1/auth/session` again and moves on (set `session=user` to see it leave 57) |
| `contract_error` | `strike_1` without `violation` | Error state (Try again) |
| `slow` | 3 s, then `strike_1` | Loading (spinner) |
| `drop` | no response | Error state |
| `server_error` | 500 `SERVER_ERROR` | Error state |

### `strikes_ack` (`POST /v1/strikes/:id/ack`)

| Value | Result | 57 state |
|---|---|---|
| `ok` | 200, session with `strike_pending` false. Default | The app opens the next screen (home stub in UI Phase 1) |
| `slow` | 3 s, then `ok` | Acknowledging |
| `drop` | no response | The notice stays with an error line under it |
| `server_error` | 500 `SERVER_ERROR` | The notice stays with an error line under it |

The call date follows the clock (2 hours before the request) and `expires_at` is 90 days after it.
