# Uploads (mock module `uploads.mjs`)

Development-only stand-in for the upload pipeline of `architecture.md` §9.2 and §11: the app asks
for a signed URL, PUTs the bytes straight to storage, tells the API the upload is complete and
polls until the moderation scan has a verdict. Two callers in UI Phase 1:

| Screen | `purpose` | App client |
|---|---|---|
| 06 Basic Profile (avatar) | `AVATAR` | `lib/shared/data/uploads_api.dart` (`Uploader.upload`) |
| 06A Live Photo | `LIVE_PHOTO` | the same client |
| 39 Report Sheet (evidence screenshot) | `REPORT_EVIDENCE` | the same client |
| 51 KYC Status (re-upload after an unclear document) | `KYC_DOCUMENT` | the same client, then `POST /v1/host/kyc/documents` (payouts.md) |

## Endpoints

All API calls need `Authorization: Bearer <token>` (no header: 401 `AUTH_UNAUTHENTICATED`). The
signed URL does not: it is a storage URL, so the app sends no API token or API headers to it.

| # | Method and path | Request | Success |
|---|---|---|---|
| 1 | `POST /v1/uploads/sign` | `{"purpose":"AVATAR"\|"LIVE_PHOTO"\|"REPORT_EVIDENCE"\|"KYC_DOCUMENT","content_type":"image/jpeg","size":<bytes>}` | `200 {"upload_id":"upl_<16 hex>","url":"http://<host>/mock-storage/uploads/<id>?expires=<unix>&signature=<hex>","method":"PUT","headers":{"Content-Type":"image/jpeg"},"expires_in":600}` |
| 2 | `PUT <url>` = `PUT /mock-storage/uploads/:id` | the raw bytes, with the `headers` from 1. Up to 10 MB. The route is `raw: true`, the module reads the stream itself | `204`, no body |
| 3 | `POST /v1/uploads/:id/complete` | none | `200 {"upload_id","status":"PROCESSING"}` (the scan starts) |
| 4 | `GET /v1/uploads/:id` | none | `200 {"upload_id","status":"PROCESSING"\|"READY"\|"REJECTED","url"?,"reject_reason"?}`: `PROCESSING` for 1.2 s after 3, then `READY` with `url`, or `REJECTED` with `reject_reason` |
| 5 | `GET /mock-storage/uploads/:id` | none | `200` with the stored bytes (the `url` of a `READY` upload) |

`url` appears only when `READY`, `reject_reason` only when `REJECTED`: `MODERATION` (the scan), or
`CONTENT_MISMATCH` when the bytes are not the signed `content_type` (the mock checks the JPEG magic
bytes `FF D8 FF`, as a server must, `architecture.md` §14).
3 called again returns the same status object as 4. The mock keeps the last 50 uploads in memory.

### Errors

Envelope `{"error":{"code","message"}}` as everywhere.

| HTTP | `error.code` | When |
|---|---|---|
| 400 | `UPLOAD_PURPOSE_INVALID` | `purpose` is not `AVATAR`, `LIVE_PHOTO`, `REPORT_EVIDENCE` or `KYC_DOCUMENT` |
| 400 | `UPLOAD_TYPE_UNSUPPORTED` | `content_type` is not `image/jpeg` |
| 400 | `BAD_REQUEST` | `size` is not a positive integer |
| 413 | `UPLOAD_TOO_LARGE` | `size` over 10 MB |
| 400 | `UPLOAD_TYPE_MISMATCH` | PUT with another `Content-Type` than the signed one |
| 400 | `UPLOAD_SIZE_MISMATCH` | PUT body length differs from the signed `size` |
| 413 | `PAYLOAD_TOO_LARGE` | PUT body over 10 MB |
| 404 | `UPLOAD_NOT_FOUND` | Unknown `upload_id` (also after a server restart) |
| 409 | `UPLOAD_NOT_RECEIVED` | complete before the PUT |
| 409 | `UPLOAD_NOT_COMPLETED` | GET status before complete |
| 401 | `AUTH_UNAUTHENTICATED` | API call without a bearer token |
| 500 | `SERVER_ERROR` | `uploads=server_error` |

## Scenario key `uploads`

It applies to 1 to 4 (the stored-file GET is not affected).

| Value | Result | 06 Basic Profile shows | 06A Live Photo shows |
|---|---|---|---|
| `ok` | Signs, stores, `PROCESSING` for 1.2 s, then `READY` | Avatar-Uploading (ring over the cropped photo), then the photo with "Change photo" (Ready-Top) | Uploading, then 12 |
| `rejected` | Like `ok`, but the scan ends `REJECTED`, `reject_reason` `MODERATION` | Avatar-Rejected: default avatar and "This photo can't be used. Try another one." | Upload-Failed |
| `slow` | Every call waits 3 s first | Avatar-Uploading for about 12 s (four calls) | Uploading for longer |
| `drop` | Every call closes the connection | The photo is dropped and the Error banner shows ("We couldn't connect right now…") | Upload-Failed |
| `server_error` | Every call answers 500 `SERVER_ERROR` | Same as `drop` | Upload-Failed |

## How the app uses it

`Uploader.upload(purpose, bytes, contentType)` in `lib/shared/data/uploads_api.dart` runs 1 to 4:
sign, PUT with exactly the signed `headers` and `Content-Length` through a plain HTTP client
(never the API client, so the bearer token cannot leak to storage), complete, then GET every
1 to 3 s while the status is `PROCESSING` (about 60 s at most). It returns the final status;
`READY` and `REJECTED` are results, every transport or server problem is an `AppFailure`.

## Open questions for the backend

1. Polling interval: the status object has no hint, so the client backs off on its own. A
   `poll_after` (seconds) next to `PROCESSING`, or the `media.status` WebSocket event of §9.2,
   would replace that.
2. `reject_reason` values: the mock sends `MODERATION` and `CONTENT_MISMATCH`. 06 shows the same
   drawn copy for every reason.
3. `content_type`: the app always sends `image/jpeg` (06 re-encodes the crop, 39 re-encodes the screenshot: the
   picker returns PNG screenshots as PNG). PRD §06 also lists
   PNG and WebP; the mock refuses them.

The generated client now sends `size_bytes` and `sha256`. This mock accepts that shape and verifies the digest while keeping legacy `size` requests for the older mock scenarios. Production implements AVATAR with a 5,000,000-byte cap, five-minute ticket expiry and APPROVED/SCANNING states; other purposes remain mock-only future slices.
