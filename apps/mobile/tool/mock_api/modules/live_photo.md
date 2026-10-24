# Live photo (06A Live Photo)

> Development only. `live_photo.mjs` serves sample data by design and must never be imported by the app.

Draft contract for the 06A live photo (UI plan Appendix B item 3: new, not in the PRD or
`architecture.md` §7.3; keep or cut is open, UD-5). The app opens 06A when the session says
`"onboarding_step": "LIVE_PHOTO"` (after 06 Basic Profile). The step is behind `features.live_photo`
of `GET /v1/config`: the server leaves the step out when the flag is off, and the app skips it at once
if it lands on 06A with the flag off.

The photo goes through the shared uploads endpoints (`uploads.md`) with purpose `LIVE_PHOTO`: sign,
`PUT` the JPEG to the signed URL (the app shows its byte progress, "Saving… 60%"), complete, poll
`GET /v1/uploads/:id` while `PROCESSING`. A `REJECTED` upload shows Upload-Failed. A `READY` one is
attached with the endpoint below.

## Endpoints

| Method and path | Auth | Request body | Success response |
|---|---|---|---|
| `POST /v1/users/live-photo` | `Authorization: Bearer <any token>` | `{"upload_id": "upl_0123456789abcdef"}` (a `READY` upload with purpose `LIVE_PHOTO`) | `200 {"session": {...}}`: the photo is the account's live photo and the next session comes back (same shape as `GET /v1/auth/session`; here `onboarding_step` `PERMISSIONS`, so 12 opens) |
| `POST /v1/users/live-photo/skip` | `Authorization: Bearer <any token>` | none | `200 {"session": {...}}`: no live photo for now, the next session comes back |

The mock checks only that `upload_id` is a non-empty string (it does not look the upload up, so this
module works without `uploads.mjs`). The real API should check that the upload exists, belongs to the
user, has purpose `LIVE_PHOTO` and is `READY`.

### Errors

The shared envelope `{"error":{"code","message"}}` of `../README.md`.

| HTTP | `error.code` | When |
|---|---|---|
| 400 | `BAD_REQUEST` | `upload_id` missing or empty |
| 401 | `AUTH_UNAUTHENTICATED` | No bearer token |
| 422 | `LIVE_PHOTO_REJECTED` | The photo cannot be used (`live_photo=rejected`) |
| 500 | `SERVER_ERROR` | `live_photo=server_error` |

## Scenarios

`slow` waits 3 s and then answers like the normal case; `drop` destroys the socket without a response.

### `live_photo` (`POST /v1/users/live-photo`, `POST /v1/users/live-photo/skip`)

| Value | Result | 06A state |
|---|---|---|
| `ok` | 200 with the next session. Default | Use photo and Skip for now go on to 12 |
| `rejected` | 422 `LIVE_PHOTO_REJECTED` on `POST /v1/users/live-photo`; skip answers 200 | Upload-Failed (Try again, Retake) |
| `server_error` | 500 `SERVER_ERROR` on both | Upload-Failed; Skip for now stays on the Intro |
| `slow` | 3 s, then `ok` | Uploading stays at 100% for 3 s |
| `drop` | no response | Upload-Failed |

The upload side of 06A comes from `uploads.md`: `uploads=rejected` (moderation) and
`uploads=server_error` or `drop` also end in Upload-Failed, `uploads=slow` stretches Uploading.

## UI states without a scenario

| 06A state | How it is reached |
|---|---|
| Intro | `session` with `onboarding_step` `LIVE_PHOTO` (the `onboarding` module's profile save leads there) |
| Camera | Take live photo with the camera allowed. "Face found" needs on-device face detection, which is not built yet (ML Kit, UI plan §8.3): until then the camera shows without the hint and the shutter is on |
| No-Face | The face detector reports no face: shutter off until a face is found. Needs the detector, like Camera's hint |
| Review | Take a photo |
| Permission-Denied | Deny the camera for good (Android: deny twice, or "Don't ask again"; iOS: deny once), then Take live photo |
