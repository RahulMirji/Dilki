# Host tutorial and terms (11A Host Tutorial & Terms)

> Development only. `host_terms.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the content of 11A and `POST /host/terms/accept` (`architecture.md` §7.3, PRD
11A). 11 Approved opens 11A the first time (`tutorial_done: false`); the backend may also send a
host back to 11A when the Host Terms version changes.

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `GET /v1/host/tutorial` | `Authorization: Bearer <any token>` | none | `200` with the tutorial object below. Not named in `architecture.md` §7.3 yet (backend question) |
| `POST /v1/host/terms/accept` | `Authorization: Bearer <any token>` | `{"version": "2.1"}` | `204`: acceptance recorded; the session becomes a HOST at `DONE` (what `GET /v1/auth/session` returns next), the app opens 24 |

### Tutorial object

```json
{
  "sections": [
    {"id": "host_guidelines", "topic": "HOST_GUIDELINES", "title": "Host guidelines", "body": "..."},
    {"id": "payout", "topic": "PAYOUT", "title": "Payout structure", "body": "..."},
    {"id": "conduct", "topic": "CONDUCT", "title": "Code of conduct", "body": "..."},
    {"id": "call_handling", "topic": "CALL_HANDLING", "title": "Call handling", "body": "..."}
  ],
  "terms": {"type": "terms", "version": "2.1", "updated": false},
  "video": {"url": "https://cdn.example.com/host-tutorial.mp4", "unlock_at": 0.9}
}
```

| Field | Required | Values |
|---|---|---|
| `sections` | yes, non-empty | Cards in display order. `topic` is `HOST_GUIDELINES`, `PAYOUT`, `CONDUCT` or `CALL_HANDLING` (picks the icon); `title` and `body` are client content in the user's language |
| `terms.type` | yes | Legal document type that 68 opens for the "Host Terms & Conditions" link (`GET /v1/legal/{type}`) |
| `terms.version` | yes | Sent back in `POST /v1/host/terms/accept` |
| `terms.updated` | yes | `true` when the host accepted an older version: 11A shows "Our Host Terms have been updated" |
| `video` | no (`null`) | Only when the client supplies a tutorial video. `unlock_at` in (0, 1]: watched fraction that unlocks the checkbox |

Without a video the checkbox unlocks when the host scrolls to the end of the guidelines (design
proposal, `01-imtiyaz.md` open question 4).

### Errors

| Status | Code | When |
|---|---|---|
| 400 | `BAD_REQUEST` | `version` missing or empty |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 409 | `TERMS_VERSION_OUTDATED` | `version` is not the current one (the app reloads 11A) |
| 500 | `SERVER_ERROR` | `server_error` scenario |

## Scenarios

| Key | Value | Effect | Frames |
|---|---|---|---|
| `terms_tutorial` | `static` (default) | Four cards, no video | 11A Static-Top, Static-End-Unchecked, Static-End-Checked |
| `terms_tutorial` | `video` | With a video, unlock at 90% | 11A Video-Locked, Video-Locked-End, Video-Unlocked, Video-Checked (only once the app has a player) |
| `terms_tutorial` | `updated` | `terms.updated: true` | 11A Terms-Updated |
| `terms_tutorial` | `contract_error` | `terms.version` missing | 11A load error |
| `terms_tutorial` | `slow` | 3 s, then like `static` | 11A loading |
| `terms_tutorial` | `drop` | Connection closed | 11A load error |
| `terms_tutorial` | `server_error` | 500 | 11A load error |
| `terms_accept` | `ok` (default) | 204 | 11A → 24 |
| `terms_accept` | `slow` | 3 s, then 204 | 11A Saving |
| `terms_accept` | `drop` | Connection closed | 11A Error |
| `terms_accept` | `server_error` | 500 | 11A Error |
