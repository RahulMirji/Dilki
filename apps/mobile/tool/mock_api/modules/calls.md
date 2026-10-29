# Calls (17 Outbound Ringing, 18 Incoming Call, 19/20 In Call, 23 Call Ended)

> Development only. `calls.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the call lifecycle (`architecture.md` §7). The realtime events (`call.incoming`,
`call.accepted`, `call.ended`, `moderation.warning`, `call.billing`) come over the socket in Phase 6; until then
17 polls `GET /v1/calls/:id`. Start the incoming side in development with `/18?call=CALL-IN-1`.

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `POST /v1/calls` | Bearer | `{"host_id": "...", "mode": "video"\|"voice"}`, header `Idempotency-Key` | `200 {"call": {...}}` in `RINGING` (or `ENDED` at once for busy/unavailable) |
| `GET /v1/calls/:id` | Bearer | none | `200 {"call": {...}}` as it is now |
| `POST /v1/calls/:id/accept` | Bearer | `{"mode": "voice"}` optional: answer a video call audio only | `200 {"call": {...}}` in `CONNECTING` |
| `POST /v1/calls/:id/decline` | Bearer | `{"reason": "DECLINED"\|"NO_ANSWER"}` | `204` |
| `POST /v1/calls/:id/end` | Bearer | `{"reason": "CANCELLED"\|"HUNG_UP"}` | `200 {"call": {...}}` in `ENDED` |
| `GET /__mock/calls/photo/:name` | none | none | `200` JPEG peer photo (`priya`, `rohan`). Mock only |

### `call` object

```json
{
  "id": "CALL-1000",
  "mode": "video",
  "status": "RINGING",
  "peer": {
    "id": "HST-1", "name": "Priya", "photo_url": "http://10.0.2.2:8080/__mock/calls/photo/priya",
    "verified": true, "rating": 4.8, "review_count": 120, "languages": ["Hindi", "English"]
  },
  "rate_per_minute": 80,
  "ring_timeout_s": 30
}
```

| Field | Required | Values |
|---|---|---|
| `id` | yes | Non-empty string |
| `mode` | yes | `video`, `voice` |
| `status` | yes | `RINGING`, `CONNECTING`, `ACTIVE`, `ENDED` |
| `peer.id`, `peer.name` | yes | Non-empty strings |
| `ring_timeout_s` | yes | Positive integer (18's countdown) |
| `end_reason` | with `ENDED` | `CANCELLED`, `DECLINED`, `NO_ANSWER`, `BUSY`, `UNAVAILABLE`, `DROPPED`, `HUNG_UP`, `BALANCE_EXHAUSTED`, `MODERATION` (unknown values are treated as other) |
| `rate_per_minute` | no | Diamonds per minute for the caller; absent hides 17's rate line |
| `started_at` | no | ISO 8601 UTC, set from `ACTIVE` |
| `peer.photo_url`, `peer.verified`, `peer.rating`, `peer.review_count`, `peer.languages`, `peer.recharged_badge` | no | Absent hides the element |

A missing required field is a contract error in the app.

### Errors

| HTTP | `error.code` | When |
|---|---|---|
| 400 | `VALIDATION_FAILED` | `POST /v1/calls` without `host_id` or with a bad `mode` |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 402 | `CALL_INSUFFICIENT_BALANCE` | `call_start=insufficient_balance` |
| 404 | `CALL_NOT_FOUND` | An id the mock does not know |
| 409 | `CALL_ALREADY_ENDED` | `call_action=already_ended` |
| 409 | `CALL_NOT_INCOMING` | Accepting an outbound call |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

## Scenarios

`slow` waits 3 s and then answers like the normal case; `drop` destroys the socket without a response.

### `call_start` (`POST /v1/calls`)

| Value | Result | 17 state |
|---|---|---|
| `ok` | 200 `RINGING`. Default | Ringing-Video / Ringing-Voice |
| `insufficient_balance` | 402 `CALL_INSUFFICIENT_BALANCE` | Connection-Dropped (billing flow later) |
| `contract_error` | 200 without `peer` | Connection-Dropped |
| `slow` | 3 s, then `ok` | Ringing (spinner-less) |
| `drop` | no response | Connection-Dropped |
| `server_error` | 500 | Connection-Dropped |

### `call_outcome` (`GET /v1/calls/:id`, outbound calls; read when the call starts)

| Value | Result | 17 state |
|---|---|---|
| `answer` | `RINGING` 4 s, `CONNECTING` 2 s, then `ACTIVE`. Default | Ringing, Connecting, then 19/20 |
| `ringing` | `RINGING` for 30 s, then `ENDED NO_ANSWER` | Ringing, then Host-Unavailable |
| `busy` | `ENDED BUSY` | Host-Busy |
| `unavailable` | `ENDED UNAVAILABLE` | Host-Unavailable |
| `dropped` | `RINGING` 3 s, then `ENDED DROPPED` | Connection-Dropped |

### `call_incoming` (`GET /v1/calls/CALL-IN-1`)

| Value | Result | 18 state |
|---|---|---|
| `video` | Rohan_K calls in video. Default | Video-30s |
| `voice` | Rohan_K calls in voice | Voice-30s |
| `ended` | `ENDED CANCELLED` | 18 closes |

### `call_action` (`POST /v1/calls/:id/accept`, `/decline`, `/end`)

| Value | Result | Screen |
|---|---|---|
| `ok` | 200 / 204. Default | 18 goes to 19/20, 17 cancels |
| `already_ended` | 409 `CALL_ALREADY_ENDED` | 18 Auto-Declined |
| `slow` | 3 s, then `ok` | 18 Accepting |
| `drop` | no response | Error toast |
| `server_error` | 500 | Error toast |

## 23 Call Ended

| Method and path | Request | Success response |
|---|---|---|
| `GET /v1/calls/:id/summary` | none | `200` `{"summary": summary}` |
| `POST /v1/calls/:id/rating` | `{"stars": 1-5, "tags": [tag], "comment"?: string, "add_friend": bool, "add_favorite": bool}` | `204`; `400 VALIDATION_FAILED` when `stars` is outside 1-5 |

### `summary` object

```json
{"call_id": "CALL-1000", "role": "USER", "counterpart": {"name": "Priya", "photo_url": "..."},
 "duration_seconds": 760, "diamonds_spent": 480, "rateable": true}
```

| Field | Required | Values |
|---|---|---|
| `call_id` | yes | Non-empty string |
| `role` | yes | `USER` or `HOST` (who is reading the summary) |
| `counterpart.name` | yes | Non-empty string; `counterpart.photo_url` optional |
| `duration_seconds` | yes | Integer >= 0 |
| `rateable` | yes | `false` for calls under 30 s: no rating UI |
| `diamonds_spent` | when `USER` | Integer >= 0 |
| `gross_diamonds`, `commission_percent`, `commission_diamonds`, `net_diamonds` | when `HOST` | Integers; `commission_diamonds` is the positive amount taken |

Tags: `FRIENDLY`, `GREAT_VOICE`, `POLITE`. A missing required field or an unknown `role` is a contract error.

Scenario keys: `call_ended_summary` (`user`, `user_short`, `host`, `server_error`) and `call_rating` (`ok`,
`server_error`, `drop`). Descriptions are in `calls.mjs`.

## 19 Video Call, 20 Voice Call, 22 Low Balance

The running call reads `GET /v1/calls/:id` once (timer from `started_at`), then follows the realtime
events. `call.billing` drives 22:

```json
{"type": "call.billing", "call_id": "CALL-1000", "balance": 60, "minutes_left": 1, "grace_seconds": 12}
```

| Field | Required | Values |
|---|---|---|
| `balance` | yes | The caller's diamonds now |
| `minutes_left` | yes | Whole minutes left at the call's rate; the low-balance banner shows from 2 |
| `grace_seconds` | no | Once the balance is 0: seconds before the server ends the call (the countdown banner) |

Sent when the balance changes and once a minute. Hosts do not receive it. The in-call top-up sheet lists
`GET /v1/wallet/store?context=in_call` (see `wallet.md`); End Call is `POST /v1/calls/:id/end`.

