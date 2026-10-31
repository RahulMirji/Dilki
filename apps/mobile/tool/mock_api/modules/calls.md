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
| `POST /v1/calls/:id/accept` | Bearer | none: the call is answered in its own mode | `200 {"call": {...}}` in `CONNECTING`; a `mode` other than the call's is `409 CALL_NO_DOWNGRADE` |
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


## 20.1 and 18.1 Switching a voice call to video

The caller of a voice call asks the host to switch to video (20 Request Video, then the 20.1 card). The host
gets 18.1 over their voice call and has 15 s to answer; no answer is a decline. Voice billing goes on until the
host accepts; video billing starts at the next billing boundary. The server allows 3 requests per call and 60 s
between a decline (or a timeout) and the next request. A host whose Video Mode is off declines at once and never
sees 18.1.

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `POST /v1/calls/:id/upgrade-video` | Bearer | none, header `Idempotency-Key` | `200 {"upgrade": {...}}`, normally `PENDING`; asking while one is pending answers that one |
| `POST /v1/calls/:id/upgrade-video/cancel` | Bearer | none | `204`; the host's 18.1 closes |
| `POST /v1/calls/:id/upgrade-video/accept` | Bearer | none | `200 {"call": {...}}` with `mode: "video"` |
| `POST /v1/calls/:id/upgrade-video/decline` | Bearer | `{"reason": "DECLINED"\|"TIMEOUT"}` | `204` |
| `POST /__mock/calls/:id/advance` | none | `{"ms": 4000}` | `204`: moves the call's clock (its start and video requests) forward. Mock only |

The caller's side of a voice call carries `video_rate_per_minute` (absent hides Request Video), and both sides
carry the latest request as `upgrade` once there is one. `GET /v1/calls/:id` is polled every 2 s while someone
waits for an answer, until the socket delivers the events below.

### `upgrade` object

```json
{"id": "UPG-1", "status": "PENDING", "video_rate_per_minute": 80, "expires_in_s": 15, "requests_left": 2}
```

| Field | Required | Values |
|---|---|---|
| `id` | yes | Non-empty string |
| `status` | yes | `PENDING`, `ACCEPTED`, `DECLINED`, `TIMEOUT`, `CANCELLED` (unknown values are treated as `DECLINED`) |
| `video_rate_per_minute` | yes | Diamonds per minute of video |
| `expires_in_s` | with `PENDING` | Seconds left to answer |
| `host_net_per_minute` | no | Host side only: estimated net earnings per minute of video (18.1) |
| `requests_left` | no | Caller side: requests left on this call |

### Errors

| HTTP | `error.code` | When |
|---|---|---|
| 402 | `CALL_INSUFFICIENT_BALANCE` | Under a minute of video in the balance (22 opens) |
| 409 | `CALL_NOT_VOICE` | The call is already video |
| 409 | `CALL_NOT_CALLER` | The host asked |
| 409 | `CALL_UPGRADE_LIMIT` | 3 requests on this call already |
| 409 | `CALL_UPGRADE_GONE` | Accepting a request that was cancelled or expired |
| 429 | `CALL_UPGRADE_COOLDOWN` | Within 60 s of a decline or a timeout; `retry_after` in seconds |

### Socket events

```json
{"type": "call.upgrade_request", "payload": {"call_id": "CALL-1000", "upgrade": {...}}}
{"type": "call.upgrade_answered", "payload": {"call_id": "CALL-1000", "upgrade": {...}}}
```

`call.upgrade_request` goes to the host when the caller asks (`PENDING`) or cancels (`CANCELLED`);
`call.upgrade_answered` goes to the caller with the host's answer. Analytics: `video_upgrade_requested`,
`video_upgrade_accepted`, `video_upgrade_declined`.

### `call_upgrade` (`POST /v1/calls/:id/upgrade-video`, the caller's side)

| Value | Result | Screen |
|---|---|---|
| `accept` | 200 `PENDING`; the host accepts after 4 s. Default | 20.1, then 19 |
| `decline` | 200 `PENDING`; the host declines after 3 s | 20.1, then "Host prefers voice only" and 60 s cooldown |
| `timeout` | 200 `PENDING`; nobody answers for 15 s, then `TIMEOUT` | 20.1, then a toast and 60 s cooldown |
| `video_off` | 200 `DECLINED` at once: the host's Video Mode is off | "Host prefers voice only" |
| `insufficient_balance` | 402 `CALL_INSUFFICIENT_BALANCE` | 22 opens |
| `cooldown` | 429 `CALL_UPGRADE_COOLDOWN`, `retry_after` 60 | Toast, Request Video waits |
| `limit` | 409 `CALL_UPGRADE_LIMIT` | Toast, Request Video disabled |
| `slow` | 3 s, then `accept` | 20.1 spinner |
| `drop` | no response | Error toast |
| `server_error` | 500 | Error toast |

### `call_upgrade_incoming` (`GET /v1/calls/CALL-IN-1`, the host's side of a voice call)

Start it with `call_incoming=voice`, then accept 18. The timer starts at the first `GET` after the accept.

| Value | Result | Screen |
|---|---|---|
| `none` | The caller never asks. Default | 20 |
| `request` | The caller asks 4 s into the call; unanswered for 15 s it times out | 18.1 |
| `request_cancel` | The caller asks, then cancels 5 s later | 18.1, then closes with a toast |

## One way only: voice to video

A voice call can switch to video (`POST /v1/calls/:id/upgrade-video`, then the host accepts).
A video call never switches to voice: there is no audio-only answer and no downgrade endpoint.
