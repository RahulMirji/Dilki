# Chats (27 Chat List)

> Development only. `chats.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the conversation list, the host's message requests and the system notices
(`architecture.md` §7.3). The messages of one conversation (28) are not part of this module.

## Endpoints

| Method and path | Auth | Request | Success response |
|---|---|---|---|
| `GET /v1/chats` | `Authorization: Bearer <any token>` | query `q` (optional, matches the peer's name or the last message), `cursor` (optional) | `200 {"items": [chat...], "next_cursor": string or null}`, newest first, 6 per page |
| `PATCH /v1/chats/:id` | Bearer | `{"mute": "always" or "off"}` | `200 {"chat": ...}`: the 28 contract (`chat_messages.md`), served by `chat_messages.mjs` under `msg_thread` |
| `DELETE /v1/chats/:id` | Bearer | none | `204`: the conversation leaves this account's list |
| `GET /v1/host/chat-requests` | Bearer (host) | none | `200 {"items": [request...], "expiry_days": 7}` |
| `POST /v1/host/chat-requests/:id/accept` | Bearer (host) | none | `200 {"chat_id": "..."}`: the conversation it opened |
| `POST /v1/host/chat-requests/:id/decline` | Bearer (host) | none | `204`; the sender is not told |
| `GET /v1/notices` | Bearer | query `cursor` (optional) | `200 {"items": [notice...], "next_cursor": string or null}`, newest first |

The app saves the body of the last unfiltered first page of `GET /v1/chats` per account and shows it
(27 Offline) when the network is unreachable.

### `chat` object

```json
{
  "id": "chat_1",
  "peer": {"id": "p_chat_1", "name": "Priya", "photo_url": null, "verified": true},
  "last_message": {"text": "See you tonight at 9?", "at": "2026-10-28T04:09:00.000Z"},
  "unread_count": 2,
  "typing": false,
  "muted": false
}
```

| Field | Required | Values |
|---|---|---|
| `id` | yes | Non-empty string |
| `peer.id`, `peer.name` | yes | Strings; the name must not be empty |
| `peer.photo_url` | no | URL or `null` (initials or placeholder then) |
| `peer.verified` | yes | Boolean: the verified badge after the name |
| `last_message` | no | `null` for a conversation without messages (no preview, no time) |
| `last_message.text` | with `last_message` | Already masked by the server (numbers, links) |
| `last_message.at` | with `last_message` | ISO 8601 UTC |
| `unread_count` | yes | Integer of at least 0 |
| `typing`, `muted` | yes | Booleans |

### `request` object

| Field | Required | Values |
|---|---|---|
| `id` | yes | Used in the accept and decline paths |
| `user` | yes | Same shape as `peer` |
| `recharged_tier` | no | Positive integer in diamonds ("Recharged 5,000+") or `null` |
| `new_user` | yes | Boolean ("New user", shown only without a tier) |
| `preview` | yes | The first message, masked by the server |
| `created_at` | yes | ISO 8601 UTC |

`expiry_days` (required, at least 1) is the footer "Requests expire after N days".

### `notice` object

| Field | Required | Values |
|---|---|---|
| `id`, `title`, `body` | yes | Strings |
| `kind` | yes | `RECHARGE`, `VERIFICATION`, `SAFETY`, `ANNOUNCEMENT` (picks the icon) |
| `created_at` | yes | ISO 8601 UTC |

The app treats a missing required field or an unknown value as a contract error (error state of that tab).

### Errors

The shared envelope `{"error":{"code","message"}}` of `../README.md`.

| HTTP | `error.code` | When |
|---|---|---|
| 400 | `BAD_REQUEST` | Unknown `cursor`; `muted` not a boolean |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 404 | `CHAT_NOT_FOUND` | `PATCH` or `DELETE` of an unknown conversation (`chat_1` to `chat_8`, `chat_h1` to `chat_h4` are known) |
| 404 | `CHAT_REQUEST_NOT_FOUND` | Accept or decline of an unknown request (`req_1` to `req_3` are known), or `gone` |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

## Scenarios

`slow` waits 3 s and then answers like the normal case; `drop` destroys the socket without a response.

### `chat_list` (`GET /v1/chats`)

| Value | Result | 27 state |
|---|---|---|
| `list` | 8 conversations with hosts in two pages. Default | Chats |
| `host` | 4 conversations with users (set `session=host`) | Host-Chats |
| `empty` | No conversations | Chats-Empty, or Search-No-Results with `q` |
| `contract_error` | One conversation without `peer` | Error state |
| `slow` | 3 s, then `list` | Loading |
| `drop` | No response | Offline with the saved copy, else the error state |
| `server_error` | 500 | Error state |

### `chat_update` (`DELETE /v1/chats/:id`)

| Value | Result |
|---|---|
| `ok` | 204. Default |
| `slow` | 3 s, then `ok` |
| `drop` | No response: the row goes back and a toast shows |
| `server_error` | 500: the row goes back and a toast shows |

### `chat_requests` (`GET /v1/host/chat-requests`)

| Value | Result | 27 state |
|---|---|---|
| `list` | 3 requests. Default | Host-Requests |
| `empty` | No requests | Requests-Empty |
| `contract_error` | Without `expiry_days` | Requests error state |
| `slow` | 3 s, then `list` | Requests loading |
| `drop` | No response | Requests error state |
| `server_error` | 500 | Requests error state |

### `chat_request_action` (`POST .../accept`, `POST .../decline`)

| Value | Result |
|---|---|
| `ok` | Accept 200 `{"chat_id"}` (28 opens), decline 204. Default |
| `gone` | 404 `CHAT_REQUEST_NOT_FOUND` (toast) |
| `slow` | 3 s, then `ok` (the card's buttons stay disabled) |
| `drop` | No response (toast) |
| `server_error` | 500 (toast) |

### `chat_notices` (`GET /v1/notices`)

| Value | Result | 27 state |
|---|---|---|
| `list` | 3 notices in two pages. Default | System-Notices |
| `empty` | No notices | Notices-Empty |
| `contract_error` | A notice of kind `PROMO` | Notices error state |
| `slow` | 3 s, then `list` | Notices loading |
| `drop` | No response | Notices error state |
| `server_error` | 500 | Notices error state |

Dates follow the clock (minutes to days before the request).
