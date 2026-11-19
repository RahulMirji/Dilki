# Notification preferences, app info and Help Center (60, 63, 65)

> Development only. `notif_help.mjs` serves sample data by design and must never be imported by the app.

Draft contract for 60 Notification Preferences, 63 About & App Info and 65 Help Center. Every
endpoint needs `Authorization: Bearer <any token>` (401 `AUTH_UNAUTHENTICATED` without one) and
uses the shared error envelope `{"error":{"code","message"}}` of `../README.md`.

## Endpoints

| Method and path | Request body | Success response |
|---|---|---|
| `GET /v1/notification-preferences` | none | `200` preferences object (below) |
| `PATCH /v1/notification-preferences` | the fields to change, merged into what is saved: `{"categories": {"offers": true}}`, `{"presence_frequency": "MAX_ONE_PER_DAY"}` or `{"quiet_hours": {"from": "22:00", "to": "08:00"}}` (or `null` to turn them off) | `200` preferences object after the change |
| `GET /v1/app-info` | none | `200` app info object (below) |
| `GET /v1/help/articles` | none; `?q=` searches, `?category=<id>` lists one category; neither: the top questions | `200 {"categories": [...], "articles": [...]}` |
| `POST /v1/help/articles/:id/feedback` | `{"helpful": true}` | `204` |

A `PATCH`, not a `PUT` (`architecture.md` §7.3 lists `PUT`): a build sends only what changed and
leaves alone the categories it does not know yet, which a `PUT` of the whole object would drop. The app
sends one change at a time and waits for each answer, so answers never arrive out of order. The mock
keeps the changes of the run (a `GET` shows them) until `POST /__mock/reset`.

### Preferences object

```json
{
  "groups": [
    {"kind": "FAVOURITE_HOSTS", "categories": [{"key": "presence", "enabled": true, "lock": null}]},
    {"kind": "OTHER", "categories": [
      {"key": "chat_messages", "enabled": true, "lock": null},
      {"key": "offers", "enabled": false, "lock": null},
      {"key": "payments", "enabled": true, "lock": null},
      {"key": "account_safety", "enabled": true, "lock": "SECURITY"}
    ]}
  ],
  "presence_frequency": "ALL",
  "quiet_hours": {"from": "22:00", "to": "08:00"}
}
```

| Field | Required | Values |
|---|---|---|
| `groups[].kind` | yes | `FAVOURITE_HOSTS`, `HOST_ALERTS`, `OTHER` (cards in this order). Unknown kinds are skipped by the app |
| `groups[].categories[].key` | yes | `presence`, `incoming_calls`, `chat_messages`, `chat_requests`, `payouts_kyc`, `offers`, `payments`, `account_safety`. Unknown keys are skipped |
| `groups[].categories[].enabled` | yes | boolean |
| `groups[].categories[].lock` | no | `null`, `ONLINE` (host online: incoming calls stay on), `SECURITY` (always on) |
| `presence_frequency` | no | `ALL`, `MAX_ONE_PER_DAY`; `null` hides the tabs (hosts) |
| `quiet_hours` | no | `{"from","to"}` as 24 h `HH:MM` (may cross midnight), or `null` (off) |

A missing required field or an unknown `lock` / `presence_frequency` value is a contract error (60
error state).

### App info object (63)

```json
{
  "latest_version": "1.1.0",
  "company": {"name": "Frndu Technologies Pvt Ltd"},
  "grievance_officer": {"email": "grievance@frndu.app"},
  "support": {"email": "support@frndu.app"},
  "legal": [{"type": "terms", "title": "Terms of Service"}, {"type": "refund", "title": "Refund Policy"}],
  "licences_url": "https://frndu.app/legal/open-source"
}
```

`company.name` and `legal` are required; `latest_version`, `grievance_officer`, `support` and
`licences_url` are optional (absent hides the row or the update check). `legal[].type` is the type 68
opens with `GET /v1/legal/:type`. The store links for "Update" and "Rate Frndu" come from
`GET /v1/config` (`links.store_android`, `links.store_ios`), the support link of 65 from `links.support`.

### Help articles (65)

```json
{
  "categories": [{"id": "calls", "title": "Calls & Billing", "icon": "phone"}],
  "articles": [{"id": "HA-101", "category": "calls", "question": "How am I charged for a call?", "answer": "..."}]
}
```

Every field is required. `icon` is one of `user`, `phone`, `wallet`, `badge-check`, `shield-check`,
`message-circle`, `help` (the app shows a help icon for any other value). Search answers matches in
the question first, then in the answer. An unknown `?category=` answers 404 `HELP_CATEGORY_NOT_FOUND`;
feedback for an unknown article 404 `HELP_ARTICLE_NOT_FOUND`.

## Scenarios

`slow` waits 3 s and then answers like the default; `drop` destroys the socket without a response;
`server_error` answers 500 `SERVER_ERROR`.

### `nh_prefs` (`GET /v1/notification-preferences`, also the base of `PATCH`)

| Value | Result | 60 state |
|---|---|---|
| `user` | Default (above) | Default |
| `user_presence_off` | presence alerts off | Presence-Off |
| `host` | host alerts, `presence_frequency` null | Host |
| `contract_error` | without `groups` | Error state |
| `slow` | 3 s, then `user` | Loading |
| `drop` | no response | Error state (offline variant) |
| `server_error` | 500 | Error state |

### `nh_prefs_save` (`PATCH /v1/notification-preferences`)

| Value | Result | 60 state |
|---|---|---|
| `ok` | 200 with the change applied. A locked category answers 409 `NOTIFICATION_LOCKED`; an invalid body 400 `BAD_REQUEST` | the switch stays |
| `locked` | 409 `NOTIFICATION_LOCKED` for any change | Save-Failed-Toast (the switch moves back) |
| `slow` | 3 s, then `ok` | the saving spinner next to the switch |
| `drop` | no response | Save-Failed-Toast |
| `server_error` | 500 | Save-Failed-Toast |

### `nh_app_info` (`GET /v1/app-info`)

| Value | Result | 63 state |
|---|---|---|
| `ok` | `latest_version` 1.0.0 | Default, then Up-To-Date after "Check for update" |
| `update_available` | `latest_version` 1.1.0 | Update-Available after "Check for update" |
| `contract_error` | without `company` | Error state |
| `slow` | 3 s, then `ok` | Loading, and Checking-Update |
| `drop` | no response | Error state |
| `server_error` | 500 | Error state |

### `nh_help` (`GET /v1/help/articles`)

| Value | Result | 65 state |
|---|---|---|
| `ok` | categories and articles (`?q=refund` gives 2 results, `?q=xyz` none) | Default, Category, Article-Open, Search-Results, No-Results |
| `empty` | categories, no articles | No-Results (also on the home: the top questions are hidden) |
| `contract_error` | articles without `answer` | Error state |
| `slow` | 3 s, then `ok` | Loading |
| `drop` | no response | Offline-Cached when the device has a saved copy, else the error state |
| `server_error` | 500 | Error state (or the saved copy) |

### `nh_help_feedback` (`POST /v1/help/articles/:id/feedback`)

| Value | Result | 65 state |
|---|---|---|
| `ok` | 204 | Helpful-Thanks |
| `slow` | 3 s, then `ok` | the chip stays selected while it is sent |
| `drop` | no response | the chip goes back, no toast |
| `server_error` | 500 | the chip goes back, no toast |

## Open questions for the backend

1. `architecture.md` §7.3 lists `PUT /notification-preferences`; the app proposes `PATCH` with merge
   semantics (see Endpoints), so a build never drops a category it does not know.
2. Quiet hours are "local" times (PRD §10.2), but no time zone is sent. Should `quiet_hours` carry an IANA
   zone (`"time_zone": "Asia/Kolkata"`), or should `POST /devices` send it once per device?
