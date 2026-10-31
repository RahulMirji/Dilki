# Host operations (24 Host Dashboard, 25 Host Call History)

> Development only. `host_ops.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the host dashboard and call history (`architecture.md` §7.3: `GET /host/stats`,
`GET` and `POST /host/availability`, `GET /host/calls`). The response shapes below are the app's
proposal; the backend team confirms or changes them.

## Endpoints

All four need `Authorization: Bearer <any token>` (`401 AUTH_UNAUTHENTICATED` without it).

| Method and path | Request | Success response |
|---|---|---|
| `GET /v1/host/availability` | none | `200` with the availability object |
| `POST /v1/host/availability` | `{"online"?: bool, "channels"?: {"voice"?: bool, "video"?: bool, "chat"?: bool}}`, at least one field | `200` with the availability object the server now has |
| `GET /v1/host/stats` | none | `200` `{"today": {"diamonds", "calls_completed", "talk_seconds", "missed_calls"}}`, all integers >= 0 |
| `GET /v1/host/calls` | query `status` (`ANSWERED`, `MISSED`, `REJECTED`), `from` and `to` (`YYYY-MM-DD`, both inclusive, the host's time zone), `cursor` | `200` `{"items": [call], "next_cursor": string or null}` |

### Availability object

```json
{
  "online": false,
  "on_call": false,
  "channels": {"voice": true, "video": true, "chat": false},
  "requirements": {"languages": ["Hindi", "English", "Kannada"], "terms_accepted": true},
  "auto_offline": null
}
```

| Field | Required | Values |
|---|---|---|
| `online`, `on_call` | yes | `on_call` is true only while `online` is true; 24 disables the master switch during a call |
| `channels` | yes | The channels the host takes calls on. Going online needs `voice` or `video` |
| `requirements.languages` | yes | The languages the host speaks, as names in the user's language. Empty: none chosen |
| `requirements.terms_accepted` | yes | The host accepted the latest Host Terms |
| `auto_offline` | no (`null` or absent) | `{"missed_calls": 3}` once, after the server set the host Offline because of missed calls. The app keeps it until the host goes online |

`POST` errors: `400 BAD_REQUEST` (no field, wrong type, unknown channel, going online with Voice and
Video off), `409 HOST_NOT_READY` (no language or terms not accepted; the app shows the "Before you go
online" sheet and reads the object again), `409 HOST_ON_CALL`. Camera, microphone and notification
permissions are checked on the device.

### Call object

```json
{
  "id": "call_01",
  "caller": {"name": "Rohan_K", "photo_url": "https://cdn.example.com/rohan.jpg"},
  "started_at": "2026-10-09T10:42:00.000Z",
  "kind": "VIDEO",
  "status": "ANSWERED",
  "duration_seconds": 750,
  "earned": 360,
  "gross": 360,
  "commission_percent": 30,
  "commission": 108,
  "net": 252
}
```

`kind` is `VOICE` or `VIDEO`. `duration_seconds`, `earned`, `gross`, `commission_percent`,
`commission` and `net` are present only when `status` is `ANSWERED`; a `MISSED` or `REJECTED` call has
none of them. `commission_percent` is the rate of that call (the app never assumes 30). `photo_url`
may be `null`. Calls come newest first; `next_cursor` is passed back as `cursor`.

### Profile (26 Host Profile)

`GET /v1/host/profile` answers `200` with the profile. `PATCH /v1/host/profile` takes
`{"greeting": string (at most 120 characters)}` and answers `200` with the profile the server now has.

```json
{
  "cover": {"url": "https://cdn.example.com/cover.jpg", "status": "APPROVED"},
  "greeting": "Hi! I love talking about music, movies and life. Say hello anytime.",
  "languages": ["Hindi", "English", "Kannada"]
}
```

| Field | Required | Values |
|---|---|---|
| `cover` | yes | `status` is `NONE`, `APPROVED`, `UNDER_REVIEW` or `REJECTED`. `url` is `null` or absent when there is no file |
| `greeting` | yes, may be `null` | At most 120 characters |
| `languages` | yes | Names in the user's language |

Hosts do not set their per-minute rates: the platform sets them, and the profile neither returns nor
accepts them. There is no intro audio on the host profile.

`PATCH` errors: `400 BAD_REQUEST` (greeting missing, too long or not text), `500 SERVER_ERROR`.

## Scenarios

| Key | Value | Effect (frame) |
|---|---|---|
| `hostops_availability` | `offline` (default) | Offline, Voice and Video on, ready to go online (24 Offline-Master-Off) |
| | `online` | Online (24 Online-Master-On, Online-Scrolled) |
| | `on_call` | Online and in a call (24 On-A-Call) |
| | `no_channels` | Offline with Voice and Video off (24 Voice-Video-Off) |
| | `not_ready` | No language, terms not accepted; going online is `409 HOST_NOT_READY` (24 Before-Online-Sheet) |
| | `auto_offline` | `auto_offline` on the first read only (24 Auto-Offline-Notice) |
| | `contract_error` | `200` without `requirements` (24 Error) |
| | `slow` | Waits 3 s (24 Loading) |
| | `drop` | Closes the connection (24 Error) |
| | `server_error` | `500 SERVER_ERROR` (24 Error, or the save error banner on a POST) |
| `hostops_stats` | `ok` (default) | 480 diamonds, 12 calls, 4800 s, 1 missed |
| | `contract_error` | `200` without `today.diamonds` (24 Error) |
| | `slow` | Waits 3 s (24 Loading) |
| | `drop` | Closes the connection (24 Error) |
| | `server_error` | `500 SERVER_ERROR` (24 Error) |
| `hostops_calls` | `list` (default) | 7 calls on the first page with a `next_cursor`, 3 more after it (25 Default, Filter-*, Loading-More) |
| | `empty` | No calls (25 Empty; with a filter 25 Empty-Filtered) |
| | `contract_error` | A call without `started_at` (25 Error) |
| | `page_error` | The first page works, the page after the cursor is `500 SERVER_ERROR` |
| | `slow` | Waits 3 s (25 Loading, Loading-More) |
| | `drop` | Closes the connection (25 Error, or Offline-Cached once a first page was saved) |
| | `server_error` | `500 SERVER_ERROR` (25 Error) |
| `hostops_profile` | `view` (default) | Saved profile with a photo, the greeting, three languages (26 View, Edited, Saved-Toast) |
| | `empty` | No cover, no greeting (26 Cover-Empty) |
| | `under_review` | Cover `UNDER_REVIEW` (26 Cover-Under-Review) |
| | `contract_error` | `200` without `cover` (26 Error) |
| | `slow` | Waits 3 s (26 Loading) |
| | `drop` | Closes the connection (26 Error) |
| | `server_error` | `500 SERVER_ERROR` (26 Error; a PATCH shows the save error banner) |

A change made by `POST /v1/host/availability` stays until the `hostops_availability` value changes. A
change made by `PATCH /v1/host/profile` stays until the `hostops_profile` value changes.

## Backend questions

- Is the shape of `GET /host/availability` and `GET /host/calls` above acceptable, in particular
  `requirements` (so 24 can list what is missing) and `auto_offline` (once, or until the host goes online)?
- Does `from`/`to` use the host's time zone or UTC?
- `HOST_NOT_READY` and `HOST_ON_CALL` are new error codes.
