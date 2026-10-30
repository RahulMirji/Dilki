# Chat messages (28 Chat Conversation)

> Development only. `chat_messages.mjs` serves sample data by design and must never be imported by the app.

Draft contract (`architecture.md` §9.10). The response shapes below are the app's proposal; the backend team
confirms or changes them.

## Endpoints

All need `Authorization: Bearer <any token>` (`401 AUTH_UNAUTHENTICATED` without it).

| Method and path | Request | Success response |
|---|---|---|
| `GET /v1/chats/:id/messages` | query `cursor` (optional: pages back in time) | `200` `{"chat": chat, "items": [message], "next_cursor": string or null}`, items oldest first; `400 BAD_REQUEST` for an unknown cursor |
| `POST /v1/chats/:id/messages` | `{"client_msg_id": string, "text": string}` (1 to 1000 characters) | `201` `{"message": message, "chat": chat}`; the same `client_msg_id` answers the stored message, never a second one |
| `PATCH /v1/chats/:id` | `{"mute": "1h" \| "8h" \| "1w" \| "always" \| "off"}` or `{"clear": true}` | `200` `{"chat": chat}`; clear hides the messages for this viewer only |
| `POST /v1/blocks` | `{"user_id": string}` (the peer's id) | `201`; served by `safety.mjs` (see `safety.md`) |
| `DELETE /v1/blocks/:user_id` | none | `204`, the same call as 41 Blocked Users; served by `safety.mjs` |

`:id` of the chat routes is the thread id or, before the first message, the host id (16 opens 28 with the host);
the first message creates the thread and a pending request (7 days).

Send errors: `402 CHAT_INSUFFICIENT_BALANCE` (the free messages are used and the balance does not cover one),
`409 CHAT_HOST_NOT_ACCEPTING` (Chat Mode off), `403 CHAT_BLOCKED`.

### Chat object

```json
{"id": "C-1", "peer": {"id": "H-1", "name": "Priya", "online": true, "photo_url": null},
 "viewer_role": "USER", "state": "OPEN", "muted": false,
 "quota": {"free_limit": 10, "free_used": 3, "price_per_message": 3}, "balance": 120}
```

| Field | Required | Values |
|---|---|---|
| `viewer_role` | yes | `USER` or `HOST` |
| `state` | yes | `OPEN`, `REQUEST_PENDING`, `HOST_NOT_ACCEPTING`, `BLOCKED` |
| `quota`, `balance` | for `USER` | Free messages today with this host, the price of each message after them, the diamond balance |

### Message object

```json
{"id": "M-1", "client_msg_id": null, "from_me": false, "text": "Hi!", "created_at": "2026-10-20T09:01:00Z",
 "status": "READ", "masked": false}
```

`status` is `SENT`, `DELIVERED` or `READ`. `text` is shown exactly as sent: contact details are already
replaced by `XXXXXXXX` and `masked` is `true`.

## Scenarios

Key `msg_thread` (default `default`): `default`, `empty`, `masked`, `long`, `hindi`, `quota_used`, `balance_low`,
`request_pending`, `host_not_accepting`, `blocked`, `host_view`, `paged`, `contract_error`, `slow`, `drop`,
`server_error`.

Key `msg_send` (default `ok`): `ok`, `masked`, `insufficient_balance`, `host_not_accepting`, `blocked`, `slow`,
`drop`, `server_error`.

Key `msg_live` (default `on`): `on` pushes the socket events below after each new message; `off` sends none.

Block and unblock follow `blocks_delete` in `safety.md` (`ok`, `slow`, `drop`, `server_error`).

## WebSocket

`ws://<host>/ws` (`architecture.md` §7.4, served by `../ws.mjs`). The first frame is
`{"type": "auth", "token": "<any token>", "last_seq": 41}` (`last_seq`, the highest `seq` the app has
seen, only on a reconnect); the mock answers `auth.ok`, or closes when the first frame is anything
else. `{"type": "ping"}` answers `pong`. Every event comes in the envelope
`{"id", "type", "seq", "ts", "payload"}` with `seq` increasing.

What the app does with the socket (`chat_socket.dart`):

- Only `auth.ok` counts as connected. It resets the reconnect backoff (1 s doubling to 30 s, with
  jitter) and every open 28 reloads its thread over REST, since events sent while the socket was down
  are not replayed by the mock. A `{"type": "resync"}` frame (the server's answer when the gap is too
  long to replay) does the same.
- A socket closed after it opened but before `auth.ok` was refused: the app renews the access token
  through the REST client (a `GET /v1/auth/session`, whose 401 runs the one shared refresh) before
  it tries again. Proposed for the gateway: close a refused socket with code `4401`.
- When nothing (not even `pong`) arrives for 35 s, the socket is treated as dead and replaced.

| Event | Payload | When (`msg_live=on`, after a send) |
|---|---|---|
| `message.delivered` | `{"chat_id", "message_id"}` | 0.6 s |
| `chat.typing` | `{"chat_id", "typing": true \| false}` | 1 s (true), 2.5 s (false) |
| `message.new` | `{"chat_id", "message": message}` | 2.5 s: the peer's reply, also stored for REST |
| `message.read` | `{"chat_id", "message_id"}` | 3 s |

Sockets are hints and REST is the source of truth: the app drops frames it cannot read.
`POST /__mock/reset` closes every socket and cancels events still to come.

Descriptions are in `chat_messages.mjs`.
