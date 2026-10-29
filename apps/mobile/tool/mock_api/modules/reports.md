# Reports (39 Report Sheet)

> Development only. `reports.mjs` serves sample data by design and must never be imported by the app.

Draft contract for reporting a person (`architecture.md` §7.3, PRD safety). A report always blocks
the person as well: the server creates the block, the app does not call a separate block endpoint.
The optional screenshot is uploaded first through `uploads.md` with purpose `REPORT_SCREENSHOT`;
its `upload_id` goes into `evidence_asset_ids`.

39 opens from 16 (profile overflow: Report and Block), 19/20 (in-call shield), 23 (call ended),
27 and 28 (chat). The app only knows an ID there, so it asks who the report is about first.

## Endpoints

| Method and path | Auth | Request | Success response |
|---|---|---|---|
| `GET /v1/reports/target` | `Authorization: Bearer <any token>` | query `context` (`PROFILE`, `CALL`, `CHAT`) and `id` (host or user ID, call ID, conversation ID) | `200 {"target": {"id": "h_priya", "name": "Priya"}}`: the other person; `name` is the title "Report Priya" |
| `POST /v1/reports` | Bearer, `Idempotency-Key: <uuid>` | see below | `201 {"case_id": "RPT-20481"}`: filed, and the target is blocked |

### `POST /v1/reports` body

```json
{
  "target_id": "h_priya",
  "reason": "HARASSMENT",
  "evidence_asset_ids": ["upl_0123456789abcdef"],
  "comment": "Rude on the call",
  "context": {"kind": "CALL", "id": "call_42"}
}
```

| Field | Required | Values |
|---|---|---|
| `target_id` | yes | The `target.id` of `GET /v1/reports/target` |
| `reason` | yes | `NUDITY`, `HARASSMENT`, `UNDERAGE`, `FRAUD`, `IMPERSONATION` |
| `evidence_asset_ids` | yes | List of at most 3 `upload_id`s of READY uploads (empty: no screenshot) |
| `comment` | yes | `null` or at most 500 characters |
| `context.kind`, `context.id` | yes | Where it was reported from, as in the query of `GET /v1/reports/target` |

The same `Idempotency-Key` answers the same `case_id` again (a retry after a lost answer never files
twice). The reporter's identity is never shown to the target.

### Errors

The shared envelope `{"error":{"code","message"}}` of `../README.md`.

| HTTP | `error.code` | When |
|---|---|---|
| 400 | `BAD_REQUEST` | A missing or invalid field or query parameter |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 404 | `REPORT_TARGET_NOT_FOUND` | `not_found`: nobody behind the ID |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

## Scenarios

`slow` waits 3 s and then answers like the normal case; `drop` destroys the socket without a response.

### `report_target` (`GET /v1/reports/target`)

| Value | Result | 39 state |
|---|---|---|
| `ok` | Priya. Default | The form (No-Reason) |
| `not_found` | 404 `REPORT_TARGET_NOT_FOUND` | Load error banner with Try again |
| `contract_error` | `target` without `name` | Load error banner |
| `slow` | 3 s, then `ok` | Title skeleton |
| `drop` | No response | Load error banner |
| `server_error` | 500 | Load error banner |

### `report_submit` (`POST /v1/reports`)

| Value | Result | 39 state |
|---|---|---|
| `ok` | 201 with the next `RPT-<n>`. Default | Success |
| `slow` | 3 s, then `ok` | Submitting |
| `drop` | No response | Error banner; Submit tries again with the same key |
| `server_error` | 500 | Error banner |
