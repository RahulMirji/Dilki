# Legal documents (screen 68)

> Development only. The document texts in `legal.mjs` are sample text; the real ones come from
> the CMS behind the backend (`ConfigModule`, `legal_documents`, `architecture.md` §7.3).

The backend implements this single-document contract for `GET /legal/{type}` and `POST /legal/accept`. Base path `/v1`, JSON, error
envelope `{"error":{"code","message"}}` as in `../README.md`.

Production supports `en`, `hi`, `kn`, `ta` and `te`, negotiates weighted `Accept-Language` values and serves ETags with `Cache-Control: public, no-cache`. The mock below keeps its two-language shortcut for UI fixtures. Production acceptance of privacy/community documents never clears a forced terms-consent flag.

## Endpoints

| # | Method and path | Auth | Request | Success response |
|---|---|---|---|---|
| 1 | `GET /v1/legal/:type?lang=en` | none (public: 01 and 02 open it before sign-in) | `type`: `terms`, `privacy` or `community_guidelines`. `lang` (`en` or `hi`) picks the document language; without it (or with another value) the first language of `Accept-Language` decides; English when neither is `hi` | `200` document, below |
| 2 | `POST /v1/legal/accept` | `Authorization: Bearer <token>` | `{"type":"terms","version":"3.2"}`: the version that was on screen | `200 {"session":{...}}`, the next session (`legal_acceptance_required` false); the app routes by it |

Document (every field required; a missing one is a contract error and 68 shows its error state):

```json
{
  "type": "terms",
  "title": "Terms of Service",
  "version": "3.2",
  "effective_date": "2026-10-01",
  "blocks": [
    {"type": "heading", "text": "1. Who can use Dilki"},
    {"type": "paragraph", "text": "You must be 18 or older to use Dilki. ..."},
    {"type": "list", "items": ["Nudity or sexual content", "Fraud or scams"]}
  ]
}
```

- `title`, `blocks` are in the requested language; `version` and `effective_date` are the same in
  every language (one version is accepted, whatever language it was read in).
- `effective_date` is a calendar day `YYYY-MM-DD` (no time, no zone): shown as "Effective 1 Oct 2026".
- `blocks` is a non-empty list. Block types: `heading` (`text`), `paragraph` (`text`), `list`
  (`items`, a non-empty list of strings, shown as bullets). An unknown block type is a contract
  error: legal text is never shown with a part left out.

The real backend also returns `locale` (actual document language) and `published_at`. It can fall back to English within the latest version when a translation is missing; Flutter displays that actual language. It uses strict 422 validation, app/device headers on acceptance, ETags/304 for reads, immutable published versions, and persistent first-acceptance evidence. Only current terms consent clears the mandatory gate. This mock retains its stateless scenario behavior for UI fixtures.

The app keeps the last successful body per type and language on the device and shows it when the
request fails for lack of network (68 Offline-Cached). The web page of each document ("Open in
browser") is in `GET /config` `links`: `legal_terms`, `legal_privacy`, `legal_community_guidelines`.

### Errors

| HTTP | `error.code` | When |
|---|---|---|
| 400 | `BAD_REQUEST` | `POST /v1/legal/accept` without a `version` string |
| 401 | `AUTH_UNAUTHENTICATED` | `POST /v1/legal/accept` without a bearer token |
| 404 | `LEGAL_NOT_FOUND` | Unknown `type` (both endpoints) |
| 409 | `LEGAL_VERSION_MISMATCH` | The `version` is not the one in effect (a newer version went live while the old one was open). The app loads the document again and the box must be ticked again |
| 500 | `SERVER_ERROR` | `server_error` scenarios |

Precedence: `drop`, `server_error` and `slow` first, then the bearer check, then validation, then
the scenario outcome.

## Scenarios

### `legal_doc` (`GET /v1/legal/:type`)

| Value | Result |
|---|---|
| `ok` | 200 with the document in the chosen language |
| `slow` | 3 s delay, then `ok` |
| `drop` | connection destroyed, no response |
| `server_error` | 500 `SERVER_ERROR` |
| `broken` | 200 without `version` (breaks the contract) |

### `legal_accept` (`POST /v1/legal/accept`)

| Value | Result |
|---|---|
| `ok` | 200 with the next session |
| `slow` | 3 s delay, then `ok` |
| `drop` | connection destroyed, no response |
| `server_error` | 500 `SERVER_ERROR` |
| `version_mismatch` | 409 `LEGAL_VERSION_MISMATCH` |

The mock does not remember an acceptance: with `session=legal_update` a relaunch opens the
blocking variant again (the real API clears `legal_acceptance_required` once the version is
accepted).

## Scenarios and the UI states they trigger (68 Legal Viewer)

| UI state | How to trigger it |
|---|---|
| Default | Terms link on 01 or 02 (`reason=Default`), `legal_doc=ok` |
| Privacy-Policy | Privacy link on 01 or 02 (`reason=Privacy-Policy`) |
| Community guidelines | Link on 56 or 57 (`type=community_guidelines`) |
| Scrolled | Scroll the document (the line under the top bar shows the share read) |
| Large-Text | The large A, or a system text size above 100% (the viewer starts at Large) |
| Hindi | The हिन्दी tab (`?lang=hi`), or the app in Hindi (`Accept-Language: hi`) |
| Loading | `legal_doc=slow` |
| Offline-Cached | Open a document once with `legal_doc=ok`, then `legal_doc=drop`: the saved copy with the offline banner |
| Load error (not drawn) | `legal_doc=server_error` or `broken`; `drop` with no saved copy shows the offline variant. Try again loads it again |
| Blocking-Unchecked, Blocking-Checked | Sign in or launch with `session=legal_update`: 68 opens without parameters, no back |
| Accepting (button spinner) | `legal_accept=slow`, tick the box, Accept & Continue |
| Accepted, on to the next screen | `legal_accept=ok` (the returned session decides, home with `session=legal_update`) |
| Accept failed (toast) | `legal_accept=server_error` (generic error) or `drop` (offline) |
| Newer version | `legal_accept=version_mismatch`: the document loads again, the box is cleared |
