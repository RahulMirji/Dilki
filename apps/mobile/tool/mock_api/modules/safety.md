# Safety (41 Blocked Users, 59 Safety Center)

> Development only. `safety.mjs` serves sample data by design and must never be imported by the app.

Draft contract for `GET /blocks`, `DELETE /blocks/{id}` (`architecture.md` §7.3) and `GET /safety`.
`GET /safety` is not named in `architecture.md`; it is the app's proposal for the Safety Center's
emergency resources (`ui_implementation_phases.md` Appendix B item 11). This module also serves `POST /blocks` for 28 Chat
Conversation, so a block made there shows in 41 and Unblock in 28 uses the same `DELETE`.

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/blocks` | `Authorization: Bearer <any token>` | query `cursor` (optional) | `200 {"items": [block, ...], "next_cursor": string or null}`, newest first; the mock answers one page |
| `POST /v1/blocks` | `Authorization: Bearer <any token>` | `{"user_id": string}` | `201 {"block": {"user_id": string}}`; the person joins the top of the list (follows `blocks_delete`) |
| `DELETE /v1/blocks/:id` | `Authorization: Bearer <any token>` | none | `204`: the block on user `:id` is lifted |
| `GET /v1/safety` | `Authorization: Bearer <any token>` | none | `200` with the emergency resources of the account country |

### `block` object

```json
{"user_id": "USR-2041", "display_name": "Rohan_K", "avatar_url": null, "blocked_at": "2026-10-02T09:30:00.000Z"}
```

| Field | Required | Values |
|---|---|---|
| `user_id` | yes | Non-empty string, the `:id` of `DELETE /v1/blocks/:id` |
| `display_name` | yes | Non-empty string |
| `blocked_at` | yes | ISO 8601 UTC; the app shows the local day ("Blocked 2 Oct 2026") |
| `avatar_url` | no | URL of the photo; `null` or missing shows the first letter of the name |

### `GET /v1/safety` body

```json
{
  "region": "India",
  "helplines": [
    {"kind": "EMERGENCY", "label": "Emergency", "number": "112"},
    {"kind": "HELPLINE", "label": "Cyber crime helpline", "number": "1930"}
  ],
  "note": "Numbers to be confirmed by Legal before launch."
}
```

| Field | Required | Values |
|---|---|---|
| `region` | yes | Country name in the request language, shown as "Emergency help (India)" |
| `helplines` | yes | List, shown in this order; may be empty |
| `helplines[].kind` | yes | `EMERGENCY` (the number the emergency dialog offers to call) or `HELPLINE` |
| `helplines[].label` | yes | Non-empty string in the request language |
| `helplines[].number` | yes | Digits, optional leading `+`, spaces or dashes; the app dials it through a `tel:` link |
| `note` | no | A disclaimer shown after "Frndu is for adults 18+ only." |

The app treats a missing required field or an unknown `kind` as a contract error. The tips and the
protections of 59 are app copy (ARB); the support page behind "Report to Frndu" and the Community
Guidelines are `GET /v1/config` links (`support`, `legal_community_guidelines`).

### Errors

The shared envelope `{"error":{"code","message"}}` of `../README.md`.

| HTTP | `error.code` | When |
|---|---|---|
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 404 | `BLOCK_NOT_FOUND` | `DELETE /v1/blocks/:id` for someone who is not blocked (the app treats it as done) |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

## Scenarios

`slow` waits 3 s and then answers like the normal case; `drop` destroys the socket without a response.
The blocked list is kept in memory: an unblock removes the person until `blocks_list` changes value,
which seeds the list again.

### `blocks_list` (`GET /v1/blocks`)

| Value | Result | 41 state |
|---|---|---|
| `three` | Rohan_K (3 days ago), Vikram (17), Kabir_07 (34). Default | Default |
| `empty` | `{"items": [], "next_cursor": null}` | Empty |
| `contract_error` | The first item without `display_name` | Error |
| `slow` | 3 s, then like `three` | Loading |
| `drop` | no response | Error (offline copy) |
| `server_error` | 500 `SERVER_ERROR` | Error |

### `blocks_delete` (`DELETE /v1/blocks/:id`)

| Value | Result | 41 state |
|---|---|---|
| `ok` | 204, the person leaves the list. Default | Unblocked-Toast |
| `slow` | 3 s, then `ok` | Spinner in the row's pill |
| `drop` | no response | Offline toast, the row stays |
| `server_error` | 500 `SERVER_ERROR` | Failure toast, the row stays |

### `safety_resources` (`GET /v1/safety`)

| Value | Result | 59 state |
|---|---|---|
| `india` | The body above. Default | Default, Scrolled-Emergency, Emergency-Dialog |
| `no_note` | Like `india` without `note` | Only the 18+ line under the helplines |
| `contract_error` | The second helpline without `number` | Error line with Try again in place of the helplines |
| `slow` | 3 s, then `india` | Placeholder bars in place of the helplines |
| `drop` | no response | Offline line with Try again |
| `server_error` | 500 `SERVER_ERROR` | Error line with Try again |
