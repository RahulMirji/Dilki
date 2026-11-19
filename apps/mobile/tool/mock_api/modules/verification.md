# Host verification (07, 08, 09A, 10 and 11)
> Development only. `verification.mjs` serves sample data by design and must never be imported by the app.

Draft contract for becoming a host: the application check of 07, the languages of 09A, the script-reading video of 08
and the decision that 10 (waiting) and 11 (approved or rejected) read (`architecture.md` §7.3 names
`POST /host/verification` and `GET /host/verification/status`; the rest is proposed by the UI). Paths are relative
to the API base URL, which already ends in `/v1`.

Walkthrough on the mock: sign in as a new woman, pick Host on 05 (the mock remembers it, so 06 goes on to 07), then 07
(`verif_application` `none`), 08 (choose the script language, read the script, record any clip), 09A,
10 (`verif_status` `pending`). Set `verif_status` to `approves_soon`, `approved` or one of the `rejected_*` values
to see 11. The mock keeps no video: it counts the bytes of the clip and drops them.

## Endpoints
| Method and path | Auth | Request | Success response |
|---|---|---|---|
| `GET /v1/verification/application` | Bearer | none | `200 {"status": "NONE" or "PENDING" or "APPROVED" or "REJECTED"}`. A clip sent in this run makes it `PENDING` |
| `GET /v1/verification/languages` | Bearer | none | `200 {"options": [{"code", "name"}], "max_selected": 5, "selected": ["hi", "en"]}` |
| `PUT /v1/verification/languages` | Bearer | `{"codes": ["hi", "en"]}`, 1 to 5 different codes of the list | `204` |
| `GET /v1/verification/script-languages` | Bearer | none | `200 {"options": [{"code", "name", "native_name"}], "default": "hi"}` |
| `GET /v1/verification/video/challenge?language=hi` | Bearer | `language`, a code of the script languages | `200 {"challenge_id", "language", "sentences": ["…", "…", "…"], "duration_seconds": 15, "attempts_left"}` |
| `POST /v1/verification/video/upload-url` | Bearer | `{"content_type": "video/mp4", "size": 123}` | `200 {"upload_id", "url", "method": "PUT", "headers", "expires_in": 600}` |
| `PUT /mock-storage/verification/:id` | none (the signed URL) | the raw clip, `Content-Type` and size as signed | `204` |
| `POST /v1/verification/video` | Bearer | `{"challenge_id", "upload_id"}` | `202 {"status": "PENDING"}`. One of the 3 tries of the day is used |
| `GET /v1/host/verification/status` | Bearer | none | `200` one of the status objects below |

`sentences` is the script the host reads aloud on camera: 3 sentences of the chosen language, picked and ordered
anew for each challenge (anti-replay). The reviewer compares the clip with the script of its `challenge_id`
(`SCRIPT_MISMATCH` on 11 when it does not match). `attempts_left` is 3 minus the clips sent today; at 0 08 shows
Daily-Limit.

### Status (`GET /v1/host/verification/status`)
| Object | Meaning |
|---|---|
| `{"status": "PENDING", "taking_longer": false}` | 10 Waiting. `true` past the usual review time (10 Taking-Longer) |
| `{"status": "APPROVED", "tutorial_done": false}` | 11 opens 11A before 24. `true`: 11 opens 24 |
| `{"status": "REJECTED", "permanent": false, "reason": "POOR_LIGHTING"}` | 11 Rejected. Reasons: `POOR_LIGHTING`, `SCRIPT_MISMATCH`, `LIVENESS_FAILED`, `FACE_NOT_VISIBLE`, `SUSPECTED_MINOR`, `DUPLICATE_ACCOUNT` |
| `{"status": "REJECTED", "permanent": true}` | 11 Rejected-Permanently, no new try |

### Errors
| Status | Code | When |
|---|---|---|
| 400 | `BAD_REQUEST` | A challenge without a known `language`; languages that are empty, repeated, unknown or more than 5; a `content_type` that is not a video; a `size` that is not 1 byte to 100 MB |
| 400 | `UPLOAD_TYPE_MISMATCH`, `UPLOAD_SIZE_MISMATCH` | The `PUT` does not match what was signed |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 404 | `CHALLENGE_NOT_FOUND`, `UPLOAD_NOT_FOUND` | The submit names a challenge or an upload the server does not know |
| 409 | `UPLOAD_NOT_READY` | The submit comes before the clip was stored |
| 409 | `VERIFICATION_DAILY_LIMIT` | The three tries of the day are used (08 Daily-Limit) |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

## Scenarios
| Key | Value | Effect | Frames |
|---|---|---|---|
| `verif_application` | `none` (default) | `NONE` | 07 Unselected |
| `verif_application` | `pending` | `PENDING`: 07 goes to 10 | 10 |
| `verif_application` | `approved` | `APPROVED`: 07 goes to 24 | 24 |
| `verif_application` | `rejected` | `REJECTED`: 07 offers the method again | 07 |
| `verif_application` | `contract_error` | An unknown status | 07 error |
| `verif_application` | `slow` | 3 s, then like `none` | 07 Loading |
| `verif_application` | `drop` | Connection closed | 07 error |
| `verif_application` | `server_error` | 500 | 07 error |
| `verif_languages` | `ok` (default) | 12 languages, at most 5, Hindi and English chosen | 09A Prefilled |
| `verif_languages` | `none_selected` | `selected: []` | 09A None-Selected |
| `verif_languages` | `contract_error` | `max_selected` missing | 09A Load-Failed |
| `verif_languages` | `slow` | 3 s, then like `ok` | 09A Loading |
| `verif_languages` | `drop` | Connection closed | 09A Load-Failed |
| `verif_languages` | `server_error` | 500, on the save too | 09A Load-Failed |
| `verif_script_languages` | `ok` (default) | Hindi, English, Kannada, Tamil and Telugu, default `hi` | 08 Language sheet |
| `verif_script_languages` | `single` | English only: 08 skips the sheet | 08 Ready |
| `verif_script_languages` | `contract_error` | `options: []` | 08 error |
| `verif_script_languages` | `slow` | 3 s, then like `ok` | 08 loading |
| `verif_script_languages` | `drop` | Connection closed | 08 error |
| `verif_script_languages` | `server_error` | 500 | 08 error |
| `verif_challenge` | `ok` (default) | 3 sentences of the language, 15 s, the tries left | 08 Ready |
| `verif_challenge` | `daily_limit` | `attempts_left: 0` | 08 Daily-Limit |
| `verif_challenge` | `contract_error` | `sentences: []` | 08 error |
| `verif_challenge` | `slow` | 3 s, then like `ok` | 08 loading |
| `verif_challenge` | `drop` | Connection closed | 08 error |
| `verif_challenge` | `server_error` | 500 | 08 error |
| `verif_submit` | `ok` (default) | Signs, stores and accepts the clip | 08 Uploading |
| `verif_submit` | `daily_limit` | The submit answers 409 `VERIFICATION_DAILY_LIMIT` | 08 Daily-Limit |
| `verif_submit` | `slow` | 3 s on each request, then like `ok` | 08 Uploading |
| `verif_submit` | `drop` | Connection closed | 08 Upload-Failed |
| `verif_submit` | `server_error` | 500 | 08 Upload-Failed |
| `verif_status` | `pending` (default) | `PENDING`, not taking longer | 10 Waiting |
| `verif_status` | `taking_longer` | `PENDING`, `taking_longer: true` | 10 Taking-Longer |
| `verif_status` | `approves_soon` | `PENDING` for 20 s after the first read, then `APPROVED` with the tutorial to do | 10, then 11, then 11A |
| `verif_status` | `approved` | `APPROVED`, tutorial not done | 11 Approved, then 11A |
| `verif_status` | `approved_done` | `APPROVED`, tutorial done | 11 Approved, then 24 |
| `verif_status` | `rejected_poor_lighting` | `REJECTED`, `POOR_LIGHTING` | 11 Rejected |
| `verif_status` | `rejected_script_mismatch` | `REJECTED`, `SCRIPT_MISMATCH` | 11 Rejected |
| `verif_status` | `rejected_liveness_failed` | `REJECTED`, `LIVENESS_FAILED` | 11 Rejected |
| `verif_status` | `rejected_face_not_visible` | `REJECTED`, `FACE_NOT_VISIBLE` | 11 Rejected |
| `verif_status` | `rejected_suspected_minor` | `REJECTED`, `SUSPECTED_MINOR` | 11 Rejected |
| `verif_status` | `rejected_duplicate_account` | `REJECTED`, `DUPLICATE_ACCOUNT` | 11 Rejected |
| `verif_status` | `rejected_permanent` | `REJECTED`, `permanent: true` | 11 Rejected-Permanently |
| `verif_status` | `contract_error` | An unknown status | 10 keeps its last answer |
| `verif_status` | `slow` | 3 s, then like `pending` | 10 |
| `verif_status` | `drop` | Connection closed | 10 keeps its last answer |
| `verif_status` | `server_error` | 500 | 10 keeps its last answer |

## Open questions for the backend
1. Is a clip's review result pushed (`verification.result` over the WebSocket, `architecture.md` §7.4) or only
   polled? 10 polls every 30 s until it lands.
2. The tries per day (3) and the clip length (15 s) come from the server here; the PRD does not fix the tries.
4. Which languages can a script be read in at launch? The mock offers Hindi and English.
3. Does a rejection with `SUSPECTED_MINOR` or `DUPLICATE_ACCOUNT` always end the application (`permanent`)?
