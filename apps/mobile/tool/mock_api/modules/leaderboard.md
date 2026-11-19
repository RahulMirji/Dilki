# Host leaderboard (69 Host Leaderboard)

> Development only. `leaderboard.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the Leaderboard tab of the host bar (69): the hosts who earned the most
diamonds today, and where the signed-in host stands. Not named in `architecture.md` §7.3 yet
(backend question: the day boundary, IST midnight, and whether hosts may opt out of the board).

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/host/leaderboard` | `Authorization: Bearer <any token>` | none | `200` with the leaderboard object below |

### Leaderboard object

```json
{
  "period": "TODAY",
  "entries": [
    {"rank": 1, "host_id": "HST-1042", "name": "Priya", "photo_url": "http://10.0.2.2:8080/__mock/calls/photo/priya", "diamonds": 2340}
  ],
  "me": {"rank": 14, "diamonds": 380, "to_next": 120}
}
```

| Field | Required | Values |
|---|---|---|
| `period` | yes | `TODAY` |
| `entries` | yes, up to 10 | Ranked 1, 2, 3 … in order, most diamonds first. Empty when nobody has earned today |
| `entries[].rank` | yes | Positive integer |
| `entries[].host_id` | yes | Host ID |
| `entries[].name` | yes | Display name |
| `entries[].photo_url` | no (`null`) | Profile photo; without one the app shows the initial |
| `entries[].diamonds` | yes | Diamonds earned today, not negative |
| `me.rank` | no (`null`) | The signed-in host's rank today; `null` before it earns anything |
| `me.diamonds` | yes | The signed-in host's diamonds today, not negative |
| `me.to_next` | no (`null`) | Diamonds still needed to reach #10 when outside the top 10, otherwise to pass the host one place up; `null` at #1 or without a rank |

### Errors

| Status | Code | When |
|---|---|---|
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 500 | `SERVER_ERROR` | `server_error` scenario |

## Scenarios

| Key | Value | Effect | 69 state |
|---|---|---|---|
| `host_leaderboard` | `ok` (default) | Top 10; the host is #14 with 380, `to_next` 120 | Default (You row with "Earn 120 more to reach #10") |
| `host_leaderboard` | `in_top` | The host is #2 in the list | In top 10 (You row without a nudge) |
| `host_leaderboard` | `empty` | `entries: []`, `me.rank: null` | Empty |
| `host_leaderboard` | `server_error` | 500 | Error with Try again |
