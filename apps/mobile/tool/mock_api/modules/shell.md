# App shell (00 bottom bar, 00.1 side drawer)
> Development only. `shell.mjs` serves sample data by design and must never be imported by the app.

Draft contract for what the shell shows about the signed-in account: the drawer header, the diamond balance, the
host switch and the Messages tab badge. Not named in `architecture.md` §7.3 yet (backend question): it could be
part of `GET /users/me` or `GET /wallet`, but the shell loads it on every start and after the drawer closes, so
one small answer is cheaper.

## Endpoints
| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/shell/summary` | `Authorization: Bearer <any token>` | none | `200` the summary below |

```json
{
  "nickname": "Aarav",
  "public_id": "4821930",
  "avatar_url": null,
  "diamond_balance": 1250,
  "available_earnings": null,
  "is_approved_host": false,
  "unread_chats": 2
}
```
| Field | Required | Values |
|---|---|---|
| `nickname`, `public_id` | yes | Shown in the drawer; the public ID is the one the person can copy |
| `avatar_url` | yes, may be `null` | No photo: the drawer shows the initial |
| `diamond_balance` | yes | Whole diamonds. Follows the Store scenario (`wallet_store`) |
| `available_earnings` | yes, `null` for a user | The host's withdrawable diamonds |
| `is_approved_host` | yes | A verified host, who can switch between the user view and host mode |
| `unread_chats` | yes, 0 or more | Chats with unread messages: the Messages tab badge |

The account is the host (Priya, 12,400 earnings, 1 unread chat) when the Session scenario is `host` or
`suspended_host`, or the Settings scenario is `host`; otherwise the user (Aarav, 2 unread chats).

### Errors
| Status | Code | When |
|---|---|---|
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 500 | `SERVER_ERROR` | `server_error` scenario |

## Scenarios
| Key | Value | Effect | Frames |
|---|---|---|---|
| `shell_summary` | `ok` (default) | The user or the host, as above | 00 and 00.1 Open-User, Open-Host |
| `shell_summary` | `approved_host_user` | A user who is an approved host | 00.1 Approved-Host-User-Drawer |
| `shell_summary` | `long_nickname` | A 20-character nickname | 00.1 Long-Nickname |
| `shell_summary` | `no_unread` | `unread_chats: 0` | 00 without a badge |
| `shell_summary` | `many_unread` | `unread_chats: 120` | 00 badge overflow |
| `shell_summary` | `contract_error` | `public_id` missing | 00.1 without an account |
| `shell_summary` | `slow` | 3 s, then like `ok` | 00.1 loading |
| `shell_summary` | `drop` | Connection closed | 00.1 error |
| `shell_summary` | `server_error` | 500 | 00.1 error |
