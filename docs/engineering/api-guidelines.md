# Dilki: API guidelines

| Field | Value |
|---|---|
| Status | v0.2 catalogue, 25 Nov 2026. Non-payout route contracts updated 8 December 2026. Rows marked **Implemented** describe registered behavior; the remaining catalogue includes proposed future work |
| Purpose | Two things. A list of every endpoint the backend serves or is expected to serve (section 2), and the rules that say how each one is built (sections 3 to 5). Phone login by OTP sent through 2Factor is written out in full (section 6) because it is the first slice |
| Scope | The REST API (`/v1`), the admin API (`/admin/v1`), provider webhooks, one internal route and the WebSocket (`/ws`) of `apps/backend`. Not the Flutter app and not the admin panel |
| Built from | [`architecture.md`](../architecture/architecture.md) §5, §6, §7, §9, §10, §11 and §14; [`backend-and-portability.md`](../architecture/backend-and-portability.md) §2 and §5; [`PRD.md`](../product/PRD.md) §5, §9, §14, §15 and §16; [`launch_phase.md`](../planning/launch_phase.md); [`tasks.md`](../planning/tasks.md) (the T-numbers); [`ui_implementation_phases.md`](../planning/ui_implementation_phases.md) Appendix B |
| Related | [`repo-structure.md`](./repo-structure.md) (where backend code goes), [`glossary.md`](../product/glossary.md) (vocabulary), [`0002-product-name-and-currency.md`](../adr/0002-product-name-and-currency.md), [non-payout completion runbook](./non-payout-api-completion.md) |

---

## 1. How to read this guide

### 1.1 What it decides and what it does not

This guide decides three things: which endpoints exist, the rules every endpoint follows, and how login is built from the first request to the refresh token.

This guide does not fix every field of every request and response. Those are written once, as DTO classes in code. The OpenAPI file generated from them is the contract (`architecture.md` §7.1). The "Shape and notes" column in section 2 is a design sketch: the field names and rules the PRD and the architecture already decide or imply. When an endpoint is built and the generated file disagrees with a sketch, the generated file wins and this guide is corrected in the same pull request.

The mock API inside the Flutter app is not a source. It shows what the screens need. It does not set the contract.

Vocabulary follows `glossary.md`: Dilki, diamonds, host, user. The old currency name is retired (ADR-0002).

### 1.2 Labels used in the tables

**Status.** A row is *documented* when `architecture.md` §7.3 or §9, or `PRD.md` §15, names it. A row whose note starts with **Proposed.** is not named there. It is needed by a screen or a flow, and this guide suggests it. Proposed rows need a yes or no from the team before they are built.

**Phase** is the PRD phase of the screens that need the endpoint: Launch, Retain or Grow (`launch_phase.md`: 51, 9 and 16 screens). Later phases are listed so the shape stays stable. They are not built first. "Dev" means development only.

**Pat** is the pattern the endpoint follows. Section 4 gives a template for each.

| Pat | Name | Meaning |
|---|---|---|
| R | Read | Returns one resource. No side effects |
| L | List | Returns a page of resources with a cursor |
| C | Command | Changes state. No money moves |
| M | Money or call | Moves diamonds or money, or creates a call. Needs `Idempotency-Key`, and posts a ledger journal when diamonds move |
| A | Async | Accepts work and answers 202. A worker finishes it and the result is read from a status resource |
| W | Webhook | Called by a provider or an internal service. Signature checked, event deduplicated |
| S | Socket | A WebSocket message. Down is server to client, up is client to server |

**Who** says what the caller must hold.

| Who | Meaning |
|---|---|
| public | No token |
| user | Signed in with role USER, account ACTIVE |
| host | Signed in with role HOST, account ACTIVE |
| user+host | Signed in with either role, account ACTIVE |
| any status | Signed in with either role. Also allowed while the account is BANNED, SUSPENDED, DELETING or UNDERAGE_BLOCKED, for the statuses that section 3.7 lists for that route (a limited token reaches only those routes) |
| service | A machine caller (provider webhook or an internal service). No JWT |
| admin | An admin token (audience `dilki-admin`) with the role the PRD gives that module |

**Screens** are PRD screen numbers (`PRD.md` §5).

**UI-B1 to UI-B14** point to the 14 rows of Appendix B in `ui_implementation_phases.md`: UI needs that `architecture.md` §7.3 does not name. Appendix A at the end of this guide answers each one.

A **Proposed** field inside a documented row is a field a screen needs that no document names.

All paths in section 2 are relative to `https://api.dilki.in/v1`. Admin paths are relative to `https://api.dilki.in/admin/v1`. The socket is `wss://api.dilki.in/ws`. Local and staging hosts come from the environment, never from code (`backend-and-portability.md` §2 rule 1).

### 1.3 Build order

The order starts from `backend-and-portability.md` §9: one feature at a time, contract first, then code, then the Flutter app switches from the mock to the generated client. The order of steps 2 to 10 is this guide's own. It follows the first-run path of the app (section 6.14). `backend-and-portability.md` §9 starts the ledger and wallet earlier, right after the login slice. The endpoints are the same either way, so the team can reorder the steps.

| Step | Build | Endpoints (section 2) | Screens |
|---|---|---|---|
| 0 | Platform: error format, validation, OpenAPI, health, idempotency, rate limit, request id | 2.2 health | none |
| 1 | Login: send code, verify, refresh, logout, session. Devices | 2.1, 2.4 | 01 to 03 |
| 2 | Account and onboarding: gender, profile, me, legal, config | 2.2, 2.3 | 03A to 06, 40 to 42, 68 |
| 3 | Uploads, then host verification | 2.5, 2.6 | 06, 07 to 11A |
| 4 | Discovery and presence (feed, host profile, favorites, socket) | 2.8, 2.7, 2.20 | 13, 14, 16, 24 |
| 5 | Wallet: bundles, purchase verification, ledger. Heaviest tests | 2.11, 2.18 | 22, 30, 31, 48 |
| 6 | Calls, matching and billing | 2.9, 2.10 | 13.1, 15 to 23 |
| 7 | Chat | 2.13 | 27, 28 |
| 8 | Host payouts | 2.12 | 32 to 35, 51 |
| 9 | Safety, notifications, help, support | 2.14 to 2.17 | 38, 39, 56 to 60, 65 |
| 10 | Admin API (Launch subset) | 2.19 | PRD §9 |

---

## 2. Endpoint catalogue

The [endpoint file index](./api-endpoint-files.md) maps implemented rows to their primary controller/service and proposed rows to their reserved skeleton files.

Every endpoint is grouped by module in build order. The counts below retain the 25 November 2026 planning snapshot: 202 HTTP endpoints and 30 WebSocket messages. Of those HTTP endpoints, 123 are named in the original documents and 79 are guide extensions (45 are admin routes, which the documents only name as groups). These totals describe the historical proposed catalogue, not the current registered route count. The fourteen implemented non-payout completion operations are documented in the relevant tables below; use generated OpenAPI for the current registered surface.

| Section | Module | Launch | Retain | Grow | Total | Proposed |
|---|---|---|---|---|---|---|
| 2.1 | Auth | 7 | 0 | 0 | 8 | 2 |
| 2.2 | Platform and system | 8 | 0 | 0 | 8 | 2 |
| 2.3 | Account and profile | 10 | 0 | 7 | 17 | 2 |
| 2.4 | Devices | 2 | 0 | 0 | 2 | 0 |
| 2.5 | Uploads | 3 | 0 | 0 | 3 | 0 |
| 2.6 | Host onboarding | 6 | 0 | 3 | 9 | 2 |
| 2.7 | Host operations | 7 | 2 | 9 | 18 | 2 |
| 2.8 | Discovery | 6 | 4 | 0 | 10 | 1 |
| 2.9 | Matching | 4 | 0 | 0 | 4 | 2 |
| 2.10 | Calls, gifts and disputes | 6 | 8 | 2 | 16 | 5 |
| 2.11 | Wallet | 6 | 0 | 3 | 9 | 2 |
| 2.12 | Host payouts | 8 | 0 | 1 | 9 | 3 |
| 2.13 | Chat | 10 | 0 | 2 | 12 | 3 |
| 2.14 | Safety | 3 | 0 | 5 | 8 | 2 |
| 2.15 | Notifications | 3 | 2 | 0 | 5 | 1 |
| 2.16 | Support | 0 | 0 | 6 | 6 | 2 |
| 2.17 | Growth | 0 | 0 | 4 | 4 | 1 |
| 2.18 | Webhooks and service routes | 6 | 0 | 2 | 8 | 2 |
| 2.19 | Admin API | 46 | 0 | 0 | 46 | 45 |
| | **HTTP total** | **141** | **16** | **44** | **202** | **79** |
| 2.20 | WebSocket messages | 26 | 4 | 0 | 30 | 5 |

The Auth total includes one development-only route (`POST /auth/phone/exchange`, not planned), so its phases add up to 7 and its total is 8. The 141 Launch HTTP endpoints are 95 app routes and 46 admin routes. A smaller first release is possible, because the admin panel is built after the app API (section 1.3). The Proposed column tracks extensions beyond the original documents, including extensions already implemented.

Reading the tables: `{id}` is a path parameter (a UUIDv7 unless stated). JSON fields are `snake_case`. Enum values are `UPPER_SNAKE_CASE` (section 3.9). A note lists error codes only when they belong to that endpoint. The generic errors in section 3.6 apply everywhere. Money fields end in `_diamonds` or `_paise`.

### 2.1 Auth

Full specifications of the first five are in section 6.

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /auth/otp/send` | C | public | Launch | 02 | Body `{ "phone": "+919876543210" }`. Sends a 6-digit code by SMS through 2Factor. 200 `{ "resend_after": 60, "expires_in": 300, "resend_at": "...", "expires_at": "..." }`. The two timestamps let the app count down from server time (PRD screen 03). The same answer for new, existing and banned numbers. App Check required |
| `POST /auth/otp/verify` | C | public | Launch | 03 | Body `{ phone, code, device }`. Checks the code, finds or creates the user, creates the session. 200 returns the token pair, `is_new_user` and `session`. App Check required |
| `POST /auth/refresh` | C | public | Launch | 01 | Body `{ "refresh_token": "..." }`. Rotates the refresh token. 200 `{ access_token, refresh_token, expires_in }`. The direct predecessor of the current refresh token may receive one retry under §6.9. Other reuse of a rotated token revokes the session. App Check required |
| `POST /auth/logout` | C | any status | Launch | 03A, 40, 56 | Body `{ "refresh_token": "…" }` with matching device header revokes the family and clears push tokens, including after access expiry. Idempotent 204. Empty body remains compatible with valid bearer auth. Socket closure belongs to the later socket slice |
| `GET /auth/session` | R | any status | Launch | 01, 03A, 56 | Called on every launch after refresh. Returns `{ user, session }`. `session` holds `status`, `role`, `onboarding_step`, `legal_acceptance_required`, `strike_pending`, `restriction` (reason category, reference id, until date: UI-B12) and `deletion` (`scheduled_for`, `restores_left` and a `summary` of balance, host status and pending withdrawals for screen 03A, only while DELETING). The app routes on it (`architecture.md` §5.3) |
| `POST /auth/step-up/send` | C | user+host | Launch | 34, 42 (55, 62 in Grow) | **Proposed.** Body `{ "purpose": "WITHDRAWAL" }`. Purposes: `ACCOUNT_DELETE`, `WITHDRAWAL`, `HOST_REVERT`, `PHONE_CHANGE`. Sends a code to the phone on the session and never to a phone in the body. 200 `{ resend_after, expires_in }` |
| `POST /auth/step-up/verify` | C | user+host | Launch | 34, 42 (55, 62 in Grow) | **Proposed.** Body `{ purpose, code }`. 200 `{ "step_up_token": "...", "expires_in": 300 }`. The sensitive route then takes the token in `X-Step-Up-Token`. Single use |
| `POST /auth/phone/exchange` | C | public | Dev | 02, 03 | Firebase ID token to session (`architecture.md` §9.1 Mode A). **Not planned.** Production uses the server OTP, and local work uses `FakeOtpProvider`, so no Firebase project is needed. Listed so nobody rebuilds it by mistake |

### 2.2 Platform and system

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /health/live` | R | public | Launch | none | Process is up. 200 `{ "status": "ok" }`. Checks nothing else. No App Check, and the edge secret is not required. Replaces `/healthz` (section 8) |
| `GET /health/ready` | R | public | Launch | none | Checks PostgreSQL and Valkey with a 1 s timeout each. 200 `{ "status": "ok", "checks": { "postgres": "ok", "valkey": "ok" } }`, or 503 naming the failing check. Used by Compose health checks and the deploy script |
| `GET /config` | R | public | Launch | 01, 36, 63, 64 | Startup minimum app version, maintenance, feature flags and `server_time` are implemented. Profile lists for UI-B1/UI-B2 are served by `GET /profile/options`. Future extensions include commission/rate/free-message values, `ETag` and 60-second caching, `update_required`, and initial screen 13 banners until `GET /banners` exists (UI-B4) |
| `GET /legal/{type}` | R | public | Launch | 68, links on 01 and 06 | Implemented resource codes: `terms`, `privacy`, `community_guidelines`. Query `lang` (`en`, `hi`, `kn`, `ta`, `te`), else weighted supported `Accept-Language` entries. Returns `{ type, version, locale, title, blocks, effective_date, published_at }`, with a string version and actual response locale. Missing translations fall back to English within the current version. Drafts and future versions stay hidden. Newest publication wins among eligible versions, including after a scheduled version becomes effective. Published translations are immutable and all blocks are checked before publication. `ETag`, 304 and `Cache-Control: public, no-cache` require revalidation before reuse |
| `POST /legal/accept` | C | user+host | Launch | 68 | Implemented body `{ "type": "terms", "version": "3.2" }`, matching the existing Flutter reader. Records first acceptance time, device and hashed IP. Idempotent per user and document version. 200 `{ "session": ... }` routes the app onward. Stale versions return 409 `LEGAL_VERSION_MISMATCH`. Current terms consent clears `legal_acceptance_required`; privacy/community acknowledgment alone does not |
| `GET /help/articles` | L | any status | Launch | 56, 65 | **Implemented.** 200 `{ categories, articles, content_version, content_language }`. Categories contain `{ id, title, icon }`; articles contain `{ id, category, question, answer }`. Optional `category` or `q` (mutually exclusive), bounded at 60/120 characters. Weighted `Accept-Language` selects en/hi/kn/ta/te with English fallback. Unknown categories return 404. The mobile app caches home/category pages by language and content version; search is not cached |
| `POST /help/articles/{id}/feedback` | C | signed-in USER or HOST | Launch | 65 | **Implemented.** Body `{ "helpful": true }`; 204. Upserts one current vote per account/article, including supported restricted accounts. DELETING/DELETED accounts cannot write feedback. Unknown articles return 404 |
| `GET /safety` | R | any status | Launch | 59 | **Implemented.** 200 `{ region, helplines: [{ kind, label, number }], note, content_version }`. India resources for registered +91 accounts; unsupported countries return 404 `SAFETY_COUNTRY_UNSUPPORTED`. en/hi/kn/ta/te labels use `Accept-Language`; current emergency/cybercrime source metadata and offline behavior are in the non-payout runbook |
| `GET /app-info` | R | any status | Launch | 63 | **Implemented.** 200 `{ company: { name }, legal: [{ type, title }], support?, grievance_officer?, latest_version?, licences_url? }`. Operator identity/contacts/version/licence URL come from validated configuration. Missing operator identity returns 503 outside local/test. A missing local/test identity uses an explicitly labelled test environment with `test_content: true`. Legal titles support en/hi/kn/ta/te |
| `GET /content/{key}` | R | public | Launch | 59, 63 | **Proposed historical catalogue entry; not registered.** Current Safety and About screens use the implemented `/safety` and `/app-info` routes above. A generic content service remains future work |

### 2.3 Account and profile

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /users/nickname/check` | C | user+host | Launch | 06 | Implemented `{ nickname }`; 204 without saving. Unicode/grapheme, format and contact/profanity policy; structured 422 PROFILE_NICKNAME_INVALID/PROFILE_NICKNAME_REJECTED. Names are non-unique |
| `POST /users/role` | C | user | Launch | 05 | Implemented female onboarding intention `{ role: USER or HOST }`; 200 `{ session }`, advances to PROFILE. Changes intended_role only, never grants HOST privileges |
| `POST /users/gender` | C | user | Launch | 04 | Implemented body `{ "gender": "MALE" }` (`MALE` or `FEMALE`). First save requires ACTIVE, current legal acceptance and step GENDER. 200 `{ "session": ... }`: FEMALE advances to ROLE (05); MALE advances to PROFILE (06) as USER, matching PRD screen 04. Same-value retries return current progress without resetting it. A different confirmed value returns 409 `USER_GENDER_LOCKED`. Missing terms returns 403 `LEGAL_ACCEPTANCE_REQUIRED`; inconsistent onboarding state returns 409 `USER_ONBOARDING_STATE_INVALID` |
| `GET /profile/options` | R | user+host | Launch | 06 | **UI-B1/UI-B2 extension, implemented.** Returns nickname length, DOB age range, spoken-language limits/options and state/UT choices. Weighted `Accept-Language` negotiation selects en/hi/kn/ta/te labels; codes remain stable. `Content-Language` reports the selected language. Active signed-in accounts only, no account changes. Avatar/referral rules are omitted until their services exist. This supplies form metadata; nickname validation and profile saving are separate endpoints |
| `POST /users/profile` | C | user+host | Launch | 06 | Implemented `{ nickname, date_of_birth, languages?, state, avatar_upload_id?, avatar_preset_id?, referral_code? }`. At most one avatar choice; uploads must be owned and APPROVED. Profile Setup collects languages in inline language pills; older clients may omit the field to preserve existing selections. When supplied, validates 1–5 distinct known languages. Also validates state, nickname and UTC age. Under 18 commits UNDERAGE_BLOCKED without profile/DOB storage and returns 200 `{ session }` for routing. Adult success also returns `{ session }`; retries preserve progress. Referral does not block or grant rewards in this slice |
| `GET /users/me` | R | user+host | Launch | 04, 13, 36, 40 | Implemented account read for gender re-entry: `id`, `phone_masked`, nullable `nickname` and `avatar_url`, nullable `gender`, `role`, `status`, `onboarding_step`, `created_at`. Full profile fields (`birth_date`, `languages`, `state`, `last_mode`, `host_status`, `revert_cooldown_until`) belong to later slices and are not fabricated. The full phone number is never returned |
| `PATCH /users/me` | C | user+host | Launch | 05, 36, 40 | JSON Merge Patch: only the fields sent change. Allowed: `nickname`, `avatar_asset_id`, `languages`, `state`, `ui_language`, `intended_role` (screen 05, **Proposed** field), `last_mode` (`USER` or `HOST`, screen 40, **Proposed** field). Gender, phone and birth date are rejected as unknown fields |
| `POST /account/delete` | C | user+host | Launch | 42 | Needs `X-Step-Up-Token` (purpose `ACCOUNT_DELETE`). Sets DELETING, revokes every session, takes a host offline and hides the profile. 200 `{ status, hard_delete_at }`. Hard delete runs after 14 days (`architecture.md` §9.13) |
| `POST /account/restore` | C | any status | Launch | 03A | Only while DELETING. At most 3 per rolling 12 months, else 409 `ACCOUNT_RESTORE_LIMIT`. Sets ACTIVE. 200 `{ session }` |
| `GET /blocks` | L | user+host | Launch | 41 | Blocked users: `{ user_id, nickname, avatar_url, blocked_at }` |
| `POST /blocks` | C | user+host | Launch | 39, 41 | Body `{ "user_id": "..." }`. Idempotent. Blocks both ways for feed, calls and chat. 200 `{ user_id, blocked_at }` |
| `DELETE /blocks/{user_id}` | C | user+host | Launch | 41 | Unblock. 204, also when already unblocked. The documented path has no id (section 8) |
| `GET /sessions` | L | user+host | Grow | 61 | Active devices: `{ id, device_name, platform, last_used_at, current }` |
| `DELETE /sessions/{id}` | C | user+host | Grow | 61 | Log out one device. 204 |
| `POST /sessions/revoke-others` | C | user+host | Grow | 61 | Log out every device except this one. 204 |
| `POST /account/phone/change/start` | C | user+host | Grow | 62 | Body `{ "new_phone": "+91..." }`. Needs `X-Step-Up-Token` (purpose `PHONE_CHANGE`, proves the old number). Sends a code to the new number. 200 `{ resend_after, expires_in }` |
| `POST /account/phone/change/verify` | C | user+host | Grow | 62 | Body `{ "code": "123456" }`. Swaps the number and revokes the other sessions. 204 |
| `POST /account/data-export` | A | user+host | Grow | 61 | Requests an export by email. 202 `{ id, status }`. The file lands in the private bucket (`DATA_EXPORT` purpose) and the user gets a signed link |
| `PUT /users/me/privacy` | C | user+host | Grow | 61 | **Proposed.** Toggles: appear in follower lists, last seen, read receipts. The current toggles come back in `GET /users/me` under `privacy`. Covers a screen 61 need no endpoint names |

### 2.4 Devices

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /devices` | C | user+host | Launch | 12 (push) | Body `{ device_id, platform, push_token, voip_token, app_version, os_version, locale }`. `platform` is `ANDROID` or `IOS`. `voip_token` is iOS only. Upsert on `(user_id, device_id)`. 200 `{ id }`. Sent after login and whenever a token changes |
| `DELETE /devices/{id}` | C | user+host | Launch | none | Removes the push tokens of one device. 204 |

### 2.5 Uploads

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /uploads/sign` | C | user+host | Launch | 06, 08, 26, 33, 39, 51 | Body `{ purpose, content_type, size_bytes, resumable }`. Purposes at Launch: `AVATAR`, `HOST_COVER`, `HOST_VERIFICATION_VIDEO`, `HOST_INTRO_AUDIO`, `KYC_DOCUMENT`, and `REPORT_EVIDENCE` (`LIVE_PHOTO` removed). Later: `HOST_VERIFICATION_AUDIO`, `CHAT_IMAGE`, `CHAT_VOICE_NOTE`, `TICKET_ATTACHMENT`, `APPEAL_EVIDENCE`, `DATA_EXPORT`, and `DISPUTE_EVIDENCE` (**Proposed**, screen 49). Admin only: `BANNER`, `GIFT_LOTTIE`. Size and type limits per purpose are in `architecture.md` §11.2. Returns `{ upload_id, method, url, headers, expires_at }`, or `{ upload_id, session_uri }` when resumable. 20 per hour per user. Errors: `UPLOAD_PURPOSE_INVALID`, `UPLOAD_TOO_LARGE`, `UPLOAD_TYPE_NOT_ALLOWED` |
| `POST /uploads/{id}/complete` | A | user+host | Launch | 06, 08, 26 | The API checks the object exists and matches the declared size and type, then queues `media.process`. 202 `{ id, status: "UPLOADED" }`. Error: `UPLOAD_INCOMPLETE` (409) |
| `GET /uploads/{id}` | R | user+host | Launch | 06, 08, 26 | `{ id, purpose, status, url, reason_code }`. `status` is `PENDING_UPLOAD`, `UPLOADED`, `SCANNING`, `APPROVED`, `REJECTED`, `NEEDS_REVIEW` or `DELETED`. `url` is set only for the owner and only when approved. Poll it when the `media.status` event was missed |
| `GET /uploads/{id}/image` | R | owner only | Implemented | 06, 40 | Approved personal avatar bytes (`image/webp`) through a permanent authenticated URL. PostgreSQL RLS enforces ownership. `Cache-Control: private, no-store`; no expiring delivery signature and no public avatar route. Shared catalogue presets remain public and reused |

### 2.6 Host onboarding

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /host/verification` | C | female host applicant | Launch | 07, 08 | Implemented `{ asset_id, method: "VIDEO", challenge_id }`. Requires an owned, technically validated video and an unexpired owned challenge. Creates PENDING with a two-hour SLA. Limits: five submissions per India calendar day and three rejection decisions in 30 days; 429 `HOST_VERIFICATION_LIMIT` with `retry_after`. Same challenge/asset retries reuse the application. 201 `{ id, status, sla_due_at, session }`; intent grants no host privileges |
| `GET /host/verification/status` | R | applicant+host | Launch | 07, 10, 11 | Implemented `{ id, status, submitted_at, sla_due_at, reason, permanent, can_reapply, attempts_left_today, retry_after, taking_longer, tutorial_done, session }`. Status includes NONE. Status and session progress are read consistently. Current mobile delivery uses foreground polling and refresh on resume |
| `GET /host/languages` | R | applicant+host | Launch | 09A | Implemented `{ options, max_selected, selected }`; localized names, stable codes and profile-language prefill |
| `POST /host/languages` | C | applicant+host | Launch | 09A | Implemented `{ "languages": ["hi", "ta"] }`. One to eight distinct codes from GET /host/languages. Requires a submitted application. Saves separate host languages and returns `{ session }` |
| `GET /host/tutorial` | R | approved applicant+host | Launch | 11A | Implemented static tutorial derived from the current published host_terms document. `{ sections, terms: { type, version, updated }, video: null }`; English translation fallback |
| `POST /host/terms/accept` | C | approved applicant+host | Launch | 11A | Implemented `{ "version": "1.0" }`, using string legal versions. Requires approved review and confirmed host languages. Stores current consent evidence and atomically activates HOST/DONE, initially offline; returns `{ session }`. Stale versions return 409 LEGAL_VERSION_MISMATCH |
| `GET /verification/script-languages` | R | applicant | Launch | 08 | Implemented options for en/hi/kn/ta/te with code, name and native_name, plus a negotiated default |
| `GET /verification/challenge` | R | applicant | Launch | 08 | Implemented query language. Returns three sentences including a randomized code, challenge_id, language, expires_at, duration_seconds and attempts_left. Challenges expire in 30 minutes; reading a script or retaking locally does not consume a submission |
| `GET /host/eligibility` | R | user | Grow | 37 | Progress against the male-host criteria |
| `POST /host/apply-male` | C | user | Grow | 37 | Applies for male-host review (admin module A3) |
| `POST /host/revert` | C | host | Grow | 55 | Needs `X-Step-Up-Token` (purpose `HOST_REVERT`). Turns the host back into a user. 30-day cooldown before converting again |

### 2.7 Host operations

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /host/profile` | R | host | Launch | 26 | Own host profile: cover, greeting, intro audio, languages, `rate_voice`, `rate_video`, `rate_bands` and audio limits (UI-B8) |
| `PUT /host/profile` | C | host | Launch | 26, 11B | Replaces the editable fields, including `leaderboard_visible` (the screen 11B opt-out, a **Proposed** field). Rates must sit inside the bands (422 `HOST_RATE_OUT_OF_BAND`). One rate change per hour (429 `HOST_RATE_CHANGE_LIMIT`). A new rate applies to new calls only, because a call keeps the rate it was created with |
| `GET /host/availability` | R | activated host | Launch | 24 | Implemented `{ online, on_call, channels: { voice, video, chat }, requirements: { languages, terms_accepted }, auto_offline }`. Also returns `owned_by_this_device`, `lease_id`, `expires_at`, `server_time`, and readiness `languages_confirmed`/`missing`. Online is derived from the shared discovery eligibility view and a 45-second server lease; call integration is a later slice |
| `POST /host/availability` | C | activated host | Launch | 24 | Implemented optional `{ online, channels: { voice, video, chat } }`; returns current availability. Going online requires approval, current terms, host languages, reported camera/microphone/notification permissions and Voice or Video enabled. Flutter synchronizes permissions through POST /users/permissions. Missing requirements return 409 HOST_NOT_READY with details.missing. Clients attach the returned `lease_id` to writes. Heartbeats add `renew: true` and require a matching active lease; they never acquire after expiry. Channel-only changes do not renew presence. Offline and channel changes also enforce the owning device. Stale tokens return 409 `HOST_AVAILABILITY_CHANGED`; expired renewal returns `HOST_LEASE_EXPIRED`. Foreground renewal every 15 seconds; one owning device per live lease. Socket presence is a later integration |
| `GET /host/stats` | R | activated host | Launch | 24 | Implemented `{ available: false, today: { diamonds, calls_completed, talk_seconds, missed_calls } }` with placeholder zeroes. Clients show activity and earnings as unavailable; historical call/ledger aggregation is a later slice |
| `GET /host/calls` | L | host | Launch | 25 | Host call history. Query `status`, `mode`, `from`, `to` |
| `GET /host/calls/{id}` | R | host | Launch | 25 | **Proposed.** One call with duration, gross, commission, net and gifts |
| `GET /host/reviews` | L | host | Retain | 52 | Reviews, rating distribution, tag counts |
| `POST /host/reviews/{id}/report` | C | host | Retain | 52 | Reports an abusive review |
| `GET /host/leaderboard` | L | host | Grow | 11B | Query `period` (`DAILY`, `WEEKLY`, `MONTHLY`). Includes the caller's own rank |
| `GET /host/level` | R | host | Grow | 53 | Level, progress and history |
| `GET /host/followers` | L | host | Grow | 54 | Follower list |
| `GET /host/schedule` | R | host | Grow | 24.1 | Weekly schedule |
| `PUT /host/schedule` | C | host | Grow | 24.1 | Saves the weekly schedule |
| `POST /host/dnd` | C | host | Grow | 24.1 | Body `{ "duration_minutes": 60 }`. Starts Do Not Disturb |
| `GET /host/analytics` | R | host | Grow | 50 | Query `period`. Earnings analytics |
| `POST /host/analytics/export` | A | host | Grow | 50 | **Proposed.** Emails an export of the analytics (screen 50 shows an export action). 202 |
| `GET /host/gifts` | L | host | Grow | 50 | Gifts received |

### 2.8 Discovery

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /hosts` | L | user+host | Launch | 13, 14 | Implemented database feed of eligible approved, fully activated hosts. Query `category` (`POPULAR`, `NEW`, `VIDEO`, `AUDIO`), `mode` (`VOICE`, `VIDEO`), comma-separated `languages` (match any), and `cursor`. Fixed 20-host pages ordered by activation time and UUID descending; cursor is bound to filters. Localized names for languages/states, authenticated photo URLs, and database-lease presence. Unavailable prices/statistics are null; `chat_enabled` defaults to false until chat is supported. Popular/New share stable ordering until ranking exists; Nearby is unavailable |
| `GET /hosts/presence` | R | user+host | Launch | 13, 16 | Implemented. Query comma-separated `ids`, maximum 50 UUIDs. Returns `{ presence: { id: ONLINE-or-OFFLINE } }`; missing/ineligible hosts are OFFLINE. Live availability uses the existing 45-second database lease |
| `GET /hosts/filters` | R | user+host | Launch | 14 | Implemented localized language options with stable codes. `recent_searches: []`, `age_groups: null`; search/history are separate integrations |
| `GET /hosts/{id}` | R | user+host | Launch | 16 | Implemented eligible-host public profile with `public_id`, nickname, age, localized languages/state, photo URLs, and presence. `favorite` and `favorite_enabled` reflect the viewer's relationship and eligibility. Ratings/review counts derive from persisted call ratings; unavailable optional activity statistics remain null. Prices and chat availability retain their existing server-side admission rules |
| `GET /hosts/{id}/photo` | R | authenticated accounts | Launch | 13, 16 | Implemented WebP delivery of the eligible host's selected approved avatar, including while offline. Read-only viewer RLS; owner upload APIs and verification media stay private. Requires bearer/device/app headers and returns `private, no-store`. Separate bounded photo request budget; mobile uses a bounded five-minute in-memory session cache |
| `GET /hosts/{id}/reviews` | L | user | Launch | 16 | **Proposed.** Paginated reviews (UI-B7) |
| `PUT /hosts/{id}/favorite` | C | user+host | Launch | 16, 23 | **Implemented.** Idempotent 204; the registered method is PUT, not POST. Requires completed onboarding/current consent and an eligible, unblocked host; self-favorites are rejected. The stored relationship appears on profile reload. Blocks remove relationships without recreating them on unblock |
| `DELETE /hosts/{id}/favorite` | C | user+host | Launch | 16, 43 | **Implemented.** Idempotent 204 even when already absent or the former host is now blocked/unpublished. Removes only the authenticated account's relationship. Dedicated favorites screens and presence alerts remain deferred |
| `POST /hosts/{id}/friend` | C | user | Launch | 23 | Same behavior as favorite: a one-way follow (PRD §16 #17). 204 |
| `DELETE /hosts/{id}/friend` | C | user | Retain | 43 | 204 |
| `GET /users/me/favorites` | L | user | Retain | 13, 43 | Favorites with live status |
| `GET /users/me/friends` | L | user | Retain | 43 | Friends with live status |
| `PATCH /users/me/favorites/{host_id}` | C | user | Retain | 43 | Body `{ "notify_when_online": true }` |

### 2.9 Matching (Quick Match)

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /match/options` | R | user | Launch | 13.1 | **Proposed.** Per mode: lowest rate (`from_rate`), a `hosts_online_band` (`FEW` or `MANY`), and how many minutes the caller's balance covers. UI-B6 |
| `POST /match/start` | M | user | Launch | 13.1, 15 | Body `{ mode, prefer_languages }`. Needs `Idempotency-Key` because it creates a call. 202 `{ match_id, status: "SEARCHING", expires_at }`. Hard stop at 30 s. The result arrives as `match.found` or `match.failed`. Errors: `CALL_INSUFFICIENT_BALANCE`, `MATCH_ALREADY_SEARCHING` |
| `GET /match/{id}` | R | user | Launch | 15 | **Proposed.** `{ id, status, call_id }`. `status` is `SEARCHING`, `FOUND`, `NO_HOSTS` or `CANCELLED`. The fallback when a socket event was missed |
| `POST /match/cancel` | C | user | Launch | 15 | Body `{ "match_id": "..." }`. Releases the host lock. Idempotent. 204 |

### 2.10 Calls, gifts and disputes

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /calls` | M | user | Launch | 16, 17 | Body `{ host_id, mode }` (`VOICE` or `VIDEO`). `Idempotency-Key` required. Checks in `architecture.md` §9.6. 201 `{ id, status: "RINGING", mode, rate_per_min, ring_timeout_s, balance_diamonds }`. Nothing is charged until media is up. Errors: `CALL_HOST_OFFLINE`, `CALL_HOST_BUSY`, `CALL_CHANNEL_OFF`, `CALL_INSUFFICIENT_BALANCE`, `CALL_BLOCKED`, `CALL_ALREADY_ACTIVE` |
| `POST /calls/{id}/accept` | C | host | Launch | 18 | Mints LiveKit tokens for both sides. 200 `{ id, livekit: { url, room, token } }`. The caller gets the same through `call.accepted`. The status becomes CONNECTED only when both sides are in the room |
| `POST /calls/{id}/decline` | C | host | Launch | 18 | 204. No charge |
| `POST /calls/{id}/end` | C | user+host | Launch | 17, 19, 20 | Either side may end it. Returns the final state. Ending an ended call returns the same state (idempotent) |
| `POST /calls/{id}/rating` | C | user | Launch | 23 | **Implemented.** 204 for the USER caller of an ended paid test call with at least 30 seconds of server-confirmed consumed media. Body `{ stars, tags?, comment?, add_favorite?, add_friend? }`: integer stars 1–5, tags FRIENDLY/GREAT_VOICE/POLITE, comment at most 500 characters. One immutable rating per call/rater; an identical retry succeeds, a changed submission returns 409 `CALL_RATING_CONFLICT`. Optional favorite commits in the same transaction and is never replayed after a later unfavorite. `add_friend: true` returns 409 `FRIENDS_UNAVAILABLE`. Non-billable/short calls remain ineligible. The older 24-hour editable-review proposal is future work |
| `GET /calls/{id}` | R | user+host | Launch | 17, 23 | **Proposed.** State and summary after a reconnect. The user sees duration and spend. The host sees gross, commission and net. REST is the source of truth for the call |
| `POST /calls/{id}/upgrade-video` | C | user | Retain | 20, 20.1 | Asks to move a voice call to video. Billing changes at the next minute boundary (PRD §16 #12) |
| `POST /calls/{id}/upgrade-video/accept` | C | host | Retain | 18.1 | **Proposed.** Host agrees. The server changes the LiveKit publish permission |
| `POST /calls/{id}/upgrade-video/decline` | C | host | Retain | 18.1 | **Proposed.** 204 |
| `POST /calls/{id}/upgrade-video/cancel` | C | user | Retain | 20.1 | **Proposed.** The user withdraws the request. 204 |
| `GET /gifts` | R | user | Retain | 21 | **Proposed.** Gift catalog: `id`, `name`, `price_diamonds`, `lottie_url` |
| `POST /gifts/send` | M | user | Retain | 21 | Body `{ call_id, gift_id }`. `Idempotency-Key` required. Posts a GIFT ledger entry |
| `GET /users/me/calls` | L | user | Retain | 45 | User call history |
| `GET /users/me/calls/{id}` | R | user | Retain | 45 | One call with its bill |
| `POST /calls/{id}/dispute` | C | user | Grow | 49 | Files a billing dispute |
| `GET /disputes/{id}` | R | user | Grow | 49 | Status and outcome |

### 2.11 Wallet

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /wallet` | R | user+host | Launch | 13, 30 | `{ balance_diamonds }` of the spending wallet. A host's earnings are on `GET /host/wallet` so the two balances never mix |
| `GET /wallet/ledger` | L | user+host | Launch | 31 | Items `{ id, type, amount_diamonds, balance_after_diamonds, ref_type, ref_id, created_at }`. Query `wallet` (`SPEND` or `EARNINGS`, default by role), `type`, `from`, `to`. Newest first |
| `GET /wallet/bundles` | R | user | Launch | 22, 30 | Diamond bundles: `{ id, diamonds, bonus_diamonds, android_product_id, ios_product_id, badge }`. The price text comes from the store SDK, never from this API (UI-B14). In Grow it also carries first-recharge eligibility and bonus fields (screen 30) |
| `POST /wallet/purchase/verify` | M | user | Launch | 30, 48 | Body `{ platform, product_id, purchase_token, transaction_id, promo_code }`: `purchase_token` for Android, `transaction_id` for iOS, `promo_code` optional (Grow, one code per purchase). `Idempotency-Key` required. The server checks the receipt with the store, then credits once (unique store transaction). 200 `{ order_id, status, balance_diamonds }`. `status` is `SUCCESS` or `PENDING`. Posting the same receipt again returns the same order |
| `GET /wallet/orders/{id}` | R | user | Launch | 48 | Order status for the app to poll while a purchase is PENDING |
| `POST /wallet/ledger/export` | A | user+host | Launch | 31 | **Proposed historical path; not registered.** The implemented receipt flow uses `/wallet/receipts/export` and the supporting operations below |
| `POST /wallet/receipts/email-challenges` | C | user | Launch | 31 | **Implemented.** Body `{ email }`; 200 `{ challenge_id, masked_destination, resend_after_seconds, expires_in_seconds }`. Sends a 10-minute code with account/device/destination budgets and a 60-second resend limit. Explicit local/test capture is labelled; unavailable sender configuration returns 503 |
| `POST /wallet/receipts/email-challenges/{id}/verify` | C | user | Launch | 31 | **Implemented.** Body `{ code }`; 200 `{ destination_grant, expires_in_seconds: 300 }`. Five attempts maximum; challenge/grant belong to the account, session and device. A verified grant is single-use |
| `POST /wallet/receipts/export` | A | user | Launch | 31 | **Implemented.** Body `{ destination_grant, from?, to? }` and UUID `Idempotency-Key` required; a bodyless request returns 422. 202 returns `{ export_id, status, masked_destination, failure_code, captured }`. Snapshots only the caller's successful recharge receipts in a bounded date range, delivered as CSV. Identical retries return the original job; changed bodies return 409. EMPTY means no matching purchases and no email. QUEUED/ACCEPTED never claim inbox delivery |
| `GET /wallet/receipts/exports/{id}` | R | user | Launch | 31 | **Implemented.** 200 with the export status shape above; another account's job returns 404. Status distinguishes QUEUED, PROCESSING, ACCEPTED, FAILED, CANCELLED, EMPTY and REVIEW. Temporary contact/snapshot retention and provider activation requirements are in the non-payout runbook |
| `GET /wallet/orders` | L | user | Grow | 31 | Purchases tab |
| `GET /wallet/orders/{id}/receipt` | R | user | Grow | 31, 48 | **Proposed.** Receipt as PDF or by email |
| `POST /wallet/promo/validate` | C | user | Grow | 30 | Body `{ "code": "..." }`. Returns the bonus or an error. Does not credit |

### 2.12 Host payouts

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /host/wallet` | R | host | Launch | 32 | **Proposed.** `{ available_diamonds, lifetime_earned_diamonds, fiat_estimate_paise, commission_pct, min_withdrawal_diamonds }`. UI-B9 |
| `GET /host/payout-method` | R | host | Launch | 33, 34 | **Proposed.** Masked method: `{ type, account_masked, ifsc, pan_masked, editable_from }` |
| `POST /host/payout-method` | C | host | Launch | 33 | Bank or UPI details and PAN. Stored with envelope encryption and shown masked. 7-day edit cooldown, else 409 `PAYOUT_METHOD_COOLDOWN` |
| `GET /host/kyc` | R | host | Launch | 32, 51 | KYC status per item and per document |
| `POST /host/kyc` | C | host | Launch | 33, 51 | Body `{ documents: [ { type, asset_id } ] }`. Reviewed by hand at Launch. At most 3 retries |
| `GET /host/withdrawals/quote` | R | host | Launch | 34 | **Proposed.** Query `amount_diamonds`. Returns `{ gross_paise, fee_paise, net_paise }` so screen 34 can preview before the host confirms |
| `POST /host/withdrawals` | M | host | Launch | 34 | Body `{ amount_diamonds }`. Needs `Idempotency-Key` and `X-Step-Up-Token` (purpose `WITHDRAWAL`). Needs KYC VERIFIED and a balance of at least the minimum. Posts the ledger entry and stores a snapshot of amount, fee and net. 201 `{ id, status: "PENDING", net_paise }`. Errors: `PAYOUT_KYC_REQUIRED`, `PAYOUT_BELOW_MINIMUM`, `PAYOUT_METHOD_MISSING` |
| `GET /host/withdrawals` | L | host | Launch | 35 | History with status: `PENDING`, `PROCESSING`, `COMPLETED`, `FAILED` |
| `GET /host/documents` | L | host | Grow | 35 | Query `fy`. Statements, receipts and TDS documents by financial year |

#### 2.12.1 Withdrawal transitions

At Launch, admins record the outcome of a manual transfer. In Grow, a verified provider callback can also report an outcome. Both call `TransitionWithdrawalService` in the payouts module. A reconciliation job uses the same service when the bank or provider confirms an outcome. An unknown result stays in `PROCESSING` for follow-up.

| Current status | Accepted action and evidence | Result |
|---|---|---|
| New | Host requests a withdrawal and passes the checks in §2.12 | Create `PENDING` and reserve the funds through `LedgerService` in one transaction |
| `PENDING` | First admin approves | Record the approval. The withdrawal stays `PENDING` |
| `PENDING` | A different admin approves the same withdrawal | Move to `PROCESSING`. The transfer can now be made |
| `PENDING` | Admin rejects before transfer | Move to `FAILED`, store the rejection reason and reverse the original reservation |
| `PROCESSING` | Bank reference or verified provider evidence confirms settlement | Move to `COMPLETED` and record the reference |
| `PROCESSING` | The transfer is confirmed unsuccessful | Move to `FAILED`, store the reason and reverse the original reservation |

Each transition locks the withdrawal row and checks its current state. Any ledger reversal, state change, audit entry and outbox event commit together. Give the reversal journal a unique business key derived from the withdrawal ID and reversal operation. This protects the balance even when two sources report the same failure with different event IDs.

A repeat reporting the same recorded outcome returns that outcome without another financial effect. A conflicting terminal outcome leaves the recorded result intact and opens a reconciliation exception. Admin commands receive 409 for the conflict. Verified callbacks follow §3.12 for acknowledgement and provider-event deduplication. A reconciliation exception requires evidence before any separate financial adjustment.

Acceptance cases for this slice include a repeated approval by the same admin, concurrent failure reports from an admin and a provider, conflicting terminal outcomes, and a worker retry after commit. Verify one transition, one reversal when due, and consistent ledger, audit and outbox records.

### 2.13 Chat

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /chats` | L | user+host | Launch | 27 | Threads: `id`, `peer`, `last_message`, `unread_count`, `muted_until`, `request_status`, `updated_at`. The page also carries `unread_total` for the tab badge (UI-B13), one of two places where a list adds a top-level field |
| `POST /chats` | C | user | Launch | 28 | **Proposed.** Body `{ "peer_id": "..." }`, the host to write to. Opens the thread, or returns the existing one. Needed because the first message has no thread id to put in the path. Only users start chats. Hosts reply inside existing threads (PRD §16 #27). The first message in a new thread creates the chat request |
| `GET /chats/{id}/messages` | L | user+host | Launch | 28 | Newest first. Items `{ id, sender_id, text, masked, status, created_at }`. The first page also carries `quota { free_limit, used_today, resets_at }` for the banner "X of N free messages today" (the second place a list adds a top-level field) |
| `POST /chats/{id}/messages` | M | user+host | Launch | 28 | Body `{ client_msg_id, text }`. `client_msg_id` is the dedupe key, so no `Idempotency-Key` header: a repeat returns the stored message. Quota and charge: the first messages of the day are free, then the user pays (`architecture.md` §9.10). Contact details are masked before saving. Returns `{ message, charged_diamonds, balance_diamonds }`. Errors: `CHAT_BLOCKED`, `CHAT_OFF`, `CHAT_INSUFFICIENT_BALANCE` |
| `PATCH /chats/{id}` | C | user+host | Launch | 27, 28 | Body `{ "mute": "ONE_HOUR" }`. Values: `OFF`, `ONE_HOUR`, `EIGHT_HOURS`, `ONE_WEEK`, `ALWAYS` (PRD screen 28). The thread then shows `muted_until` |
| `DELETE /chats/{id}` | C | user+host | Launch | 27, 28 | **Proposed.** Removes the conversation for the caller only. The other side keeps theirs. 204 |
| `POST /chats/{id}/read` | C | user+host | Launch | 28 | **Proposed.** Body `{ "up_to_message_id": "..." }`. REST twin of the socket message `message.ack`. 204 |
| `GET /host/chat-requests` | L | host | Launch | 27 | Pending requests. A request expires after 7 days |
| `POST /host/chat-requests/{id}/accept` | C | host | Launch | 27 | Releases the escrowed share of paid messages to the host. 204 |
| `POST /host/chat-requests/{id}/decline` | C | host | Launch | 27 | Refunds the user's paid messages. 204 |
| `POST /chats/{id}/media` | C | user+host | Grow | 28, 29 | Body `{ client_msg_id, asset_id }`. Image, free in the first version (PRD §16 #18) |
| `POST /chats/{id}/voice-note` | M | user+host | Grow | 28, 29 | Body `{ client_msg_id, asset_id }`. Counts as one message for quota and price (PRD §16 #20) |

### 2.14 Safety

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /reports` | C | user+host | Launch | 39 (from 16, 19, 28) | Body `{ target_id, reason, comment, evidence_asset_ids, context }`. `context` names the call or chat. Sets a severity (Underage Suspect is P0) and blocks the target automatically. Per-user daily cap, else 429 `REPORT_DAILY_LIMIT`. 201 `{ id, status }` |
| `GET /strikes/pending` | R | any status | Launch | 57 | **Implemented.** 200 `{ strike: null }` or the oldest unacknowledged, unexpired, unreversed notice: `{ id, level: "WARNING", violation, call_at, expires_at, consequence: { code: "NONE" }, thumbnail_url: null }`. The controlled owner CLI issues audited warnings against real ended calls with explicit expiry. Numbered strikes and penalties remain disabled pending policy |
| `POST /strikes/{id}/ack` | C | any status | Launch | 57 | **Implemented.** Idempotent 200 `{ session }`; ownership checked, remaining pending notices recomputed transactionally. Acknowledgement does not lift a ban/suspension. New feature admission returns 403 `STRIKE_ACK_REQUIRED` while a current notice is pending; explicit session/logout, Help/Safety/legal, account recovery, existing call cleanup and payment reconciliation paths remain reachable. Expired/reversed notices cease blocking |
| `GET /reports/mine` | L | user+host | Grow | 58 | Own reports and their status |
| `GET /reports/{id}` | R | user+host | Grow | 58 | **Proposed.** One report, including a "more info needed" request |
| `POST /reports/{id}/info` | C | user+host | Grow | 58 | **Proposed.** Adds information or evidence to a report |
| `POST /appeals` | C | any status | Grow | 56, 57 | Appeal a ban or a strike. At Launch appeals go through a contact form or email (`architecture.md` §9.11) |
| `GET /appeals/{id}` | R | any status | Grow | 56 | Appeal status |

### 2.15 Notifications

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /notices` | L | user+host | Launch | 27 | **Implemented.** 200 `{ items, next_cursor }`; items contain `{ id, kind, title, body, created_at }`. Account-scoped keyset pagination returns up to 30 newest notices in `(created_at, id)` order. `cursor` belongs to that account; invalid cursors return 422. en/hi/kn/ta/te templates cover real recharge, verification, warning and receipt events with unique source keys. Inbox records are independent of push preferences; no broadcast or unread-count API is implied |
| `GET /notification-preferences` | R | user+host | Launch | 60 | Per category on or off, quiet hours. Critical categories (verification, payouts, safety) come back with `locked: true` |
| `PUT /notification-preferences` | C | user+host | Launch | 60 | Replaces the preferences. A request to turn off a locked category is ignored and the response shows `locked: true` |
| `GET /notifications` | L | user+host | Launch | 27, 44 | **Proposed future inbox; not registered.** The existing System Notices tab now uses implemented `GET /notices`. The broader notification center and `unread_count` remain deferred; the older Launch phase decision is retained in section 8, row 15 |
| `POST /notifications/read` | C | user+host | Retain | 44 | Body `{ "ids": ["..."] }` or `{ "all": true }`. 204 |
| `DELETE /notifications/{id}` | C | user+host | Retain | 44 | **Proposed.** Dismiss one item. 204 |

### 2.16 Support

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /tickets` | C | user+host | Grow | 66 | Creates a ticket. 5 per day. Types include BILLING, APPEAL, STRIKE_APPEAL |
| `GET /tickets` | L | user+host | Grow | 67 | Own tickets |
| `GET /tickets/{id}` | R | user+host | Grow | 67 | **Proposed.** Ticket with its messages |
| `POST /tickets/{id}/messages` | C | user+host | Grow | 67 | Reply on a ticket |
| `POST /tickets/{id}/csat` | C | user+host | Grow | 67 | Rates a resolved ticket |
| `POST /tickets/{id}/reopen` | C | user+host | Grow | 67 | **Proposed.** Reopens a resolved ticket |

### 2.17 Growth

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `GET /banners` | L | user | Grow | 46 | Targeted banners. Screen 13 shows a carousel at Launch, but the banner admin module A10 is not in Launch, so Launch serves banners inside `GET /config` (section 9) |
| `GET /banners/{id}` | R | user | Grow | 46 | **Proposed.** Banner detail |
| `GET /referrals/me` | R | user | Grow | 47 | Own code, stats and referral list |
| `GET /referrals/validate` | R | user | Grow | 06, 47 | Query `code`. Validates a referral code |

### 2.18 Webhooks and service routes

Rules for all of them are in section 3.12. They are called by providers, not by the app.

| Endpoint | Pat | Who | Phase | Screens | Shape and notes |
|---|---|---|---|---|---|
| `POST /webhooks/livekit` | W | service | Launch | 17 to 20 | Room and participant events. Drives CONNECTED, the reconnect window and call end. Ignores events for identities that start with `mod-` (the hidden moderator) |
| `POST /webhooks/apple` | W | service | Launch | 30, 48 | App Store server notifications (signed payload). Refunds and revokes reverse the credit |
| `POST /webhooks/google-play` | W | service | Launch | 30, 48 | Play real-time notifications through a Pub/Sub push. Voided purchases reverse the credit |
| `POST /webhooks/sms` | W | service | Launch | 02, 03 | SMS delivery reports. Unconfirmed for 2Factor: if 2Factor offers no callback, this becomes a polling job (section 6.3) |
| `POST /webhooks/gateway` | W | service | Launch (flag off) | 30, 48 | UPI and card events. Off until the store-policy review (`architecture.md` §9.9). While off it answers 404 |
| `POST /webhooks/kyc` | W | service | Grow | 33, 51 | **Proposed.** KYC provider callback. PRD screens 33 and 51 describe a provider check, but KYC is manual at Launch (`architecture.md` §9.12) |
| `POST /webhooks/payout` | W | service | Grow | 35 | **Proposed.** Payout provider callback. Dispatch the verified event through the withdrawal transitions in §2.12.1. |
| `POST /internal/moderation/events` | W | service | Launch | 38 | The moderation service posts frame verdicts. Not under `/v1` and not routed from the public edge. The caller is authenticated by a service credential. How depends on where the moderation service runs (T-35) |

### 2.19 Admin API

Paths here are relative to `https://api.dilki.in/admin/v1`. Email/password authentication followed by Resend email OTP, the overview, and host video verification review are implemented for the minimal Next.js workspace in `apps/admin`. Other rows marked **Proposed** reserve later modules described in `architecture.md` §7.3 and `PRD.md` §9.

The initial admin API uses opaque eight-hour sessions stored separately from mobile JWT sessions. Accounts are provisioned through an owner-only CLI; passwords use Argon2id, followed by a single-use six-digit email code. Codes expire after five minutes, resend after 60 seconds, and retain failed attempts across resends. Five wrong codes lock the account for 15 minutes. Send/password/verification limits also apply by account and IP. Next.js holds tokens in HttpOnly cookies and forwards them server-to-server. Every protected API call verifies live account/session state. Authentication events go to `admin_auth_events`; private-video views and decisions go to append-only `host_verification_events`. A restricted admin database login owns no schema and cannot edit users or audit history. The existing application login retains its restrictions. Google/TOTP, broader role administration, and the general `audit_log` interface remain later work. Wallet adjustments, withdrawal approvals and gender overrides still require the future second-admin approval flow. Lists add `total` only where needed; this queue gets its counts from `/dashboard`.

The Module column holds the PRD admin module (A1 to A13), or Access for sign-in and roles (`launch_phase.md` §2.4).

| Endpoint | Pat | Who | Phase | Module | Shape and notes |
|---|---|---|---|---|---|
| `POST /auth/login` | C | public | Launch | Access | Body `{ email, password }`. Valid credentials send an email code and return a pending `challenge_token`, masked email, and expiry/resend timestamps. No full session is issued |
| `POST /auth/otp/resend` | C | public | Launch | Access | Body `{ challenge_token }`. Invalidates the previous code, preserves failed attempts, and enforces send limits |
| `POST /auth/otp/verify` | C | public | Launch | Access | Body `{ challenge_token, code }`. Atomically consumes a valid code and returns `session_token` and `expires_at` |
| `POST /auth/logout` | C | admin | Launch | Access | Revokes the current admin session and records logout |
| `GET /me` | R | admin | Launch | Access | Returns `id`, `email`, `name`, and optional `avatar_url`. Credentials and session internals are omitted |
| `GET /admins` | L | admin | Launch | Access | **Proposed.** Admin accounts |
| `POST /admins` | C | admin | Launch | Access | **Proposed.** Invites an admin with a role |
| `PATCH /admins/{id}` | C | admin | Launch | Access | **Proposed.** Changes the role or disables the account |
| `GET /dashboard` | R | admin | Launch | A1 | Pending and overdue counts, approved/rejected today in Asia/Kolkata, and the five oldest pending applications |
| `GET /verifications` | L | admin | Launch | A2 | Review queue. Query `status`, `cursor`, `limit` (1–25). Pending applications sort oldest first; reviewed filters sort newest submitted first |
| `GET /verifications/{id}` | R | admin | Launch | A2 | Application, exact recording script, and private playback metadata. R2 URLs last at most five minutes and cannot outlive retention. Expired videos retain readable review metadata. Views are audited |
| `GET /verifications/{id}/video` | R | admin | Launch | A2 | Local development only. Authenticated MP4 streaming with range requests; filesystem locations never enter browser responses |
| `POST /verifications/{id}/decision` | C | admin | Launch | A2 | Body `{ decision: APPROVED|REJECTED, reason_code? }`. Rejection requires an existing reason. No notes or permanent rejection control in this UI. Approval preserves language/terms gates and does not immediately change the user role. Identical retries return the existing result; conflicting decisions return 409. Decision and reviewer event commit together. Existing mobile status reads observe the result; push/WebSocket delivery remains later work |
| `GET /users` | L | admin | Launch | A4 | **Proposed.** Search by id, nickname or phone. The server hashes the phone before looking it up |
| `GET /users/{id}` | R | admin | Launch | A4 | **Proposed.** Account, status history, wallet summary, recent reports |
| `POST /users/{id}/force-logout` | C | admin | Launch | A4 | **Proposed.** Revokes every session and closes the socket |
| `POST /users/{id}/gender-override` | C | admin | Launch | A4 | **Proposed.** Creates an approval. Takes effect when a second admin approves |
| `POST /users/{id}/actions` | C | admin | Launch | A5 | **Proposed.** Body `{ type, reason_code, note, until }`. `type` is `WARN`, `STRIKE`, `SUSPEND`, `BAN` or `UNBAN`. Goes through `AccountStatusService`, the only writer of `users.status`. A suspend or ban revokes sessions and sends `account.restricted` |
| `GET /users/{id}/strikes` | L | admin | Launch | A5 | **Proposed.** Strike history |
| `GET /reports` | L | admin | Launch | A5 | **Proposed.** Report queue by severity |
| `GET /reports/{id}` | R | admin | Launch | A5 | **Proposed.** Report with evidence as signed URLs |
| `POST /reports/{id}/resolve` | C | admin | Launch | A5 | **Proposed.** Body `{ outcome, note }` |
| `POST /wallet-adjustments` | M | admin | Launch | A4 | **Proposed.** Body `{ user_id, amount_diamonds, reason_code, note }`. `Idempotency-Key` required. Creates an approval. No diamonds move yet |
| `GET /approvals` | L | admin | Launch | A4 | **Proposed.** Query `type`, `status` |
| `POST /approvals/{id}/approve` | M | admin | Launch | A4, A7 | **Proposed.** Must be a different admin from the maker (403 `APPROVAL_SAME_ADMIN`). Runs the approved action: ledger entry, payout step or gender change |
| `POST /approvals/{id}/reject` | C | admin | Launch | A4, A7 | **Proposed.** Body `{ note }` |
| `GET /withdrawals` | L | admin | Launch | A7 | **Proposed.** Query `status`, `from`, `to` |
| `GET /withdrawals/{id}` | R | admin | Launch | A7 | **Proposed.** Withdrawal with the host's masked payout method and KYC state |
| `POST /withdrawals/{id}/approve` | C | admin | Launch | A7 | **Proposed.** First approval. The second approval comes through `/approvals` and moves the status to PROCESSING |
| `POST /withdrawals/{id}/reject` | C | admin | Launch | A7 | **Proposed.** Body `{ reason_code }`. Reverses the ledger entry |
| `POST /withdrawals/export` | A | admin | Launch | A7 | **Proposed.** Builds a CSV batch of PROCESSING withdrawals for the manual bank transfer. 202 with a signed URL when ready |
| `POST /withdrawals/{id}/complete` | C | admin | Launch | A7 | **Proposed.** Body `{ bank_reference }`. Status becomes COMPLETED |
| `POST /withdrawals/{id}/fail` | C | admin | Launch | A7 | **Proposed.** Status becomes FAILED and the ledger entry is reversed |
| `GET /kyc` | L | admin | Launch | A7 | **Proposed.** KYC review queue |
| `GET /kyc/{id}` | R | admin | Launch | A7 | **Proposed.** Documents as signed URLs. The view is audited |
| `POST /kyc/{id}/decision` | C | admin | Launch | A7 | **Proposed.** Body `{ decision, reason_code }`. Hosts get at most 3 retries |
| `GET /config` | R | admin | Launch | A9 | **Proposed.** All remote config values with their current version |
| `PUT /config/{key}` | C | admin | Launch | A9 | **Proposed.** Writes a new value. The old value stays in `audit_log` |
| `GET /bundles` | L | admin | Launch | A9 | **Proposed.** Diamond bundles and their store product ids |
| `POST /bundles` | C | admin | Launch | A9 | **Proposed.** Adds a bundle |
| `PATCH /bundles/{id}` | C | admin | Launch | A9 | **Proposed.** Edits or retires a bundle |
| `GET /flags` | L | admin | Launch | A9 | **Proposed.** Feature flags and kill switches |
| `PUT /flags/{key}` | C | admin | Launch | A9 | **Proposed.** Turns a flag on or off |
| `GET /audit-log` | L | admin | Launch | A13 | **Proposed.** Query `actor_id`, `entity_type`, `entity_id`, `action`, `from`, `to`. Read only. The table is append only |
| `GET /legal-documents` | L | admin | Launch | A10 | **Proposed.** Versions of each legal document. The launch plan needs versioned legal documents at Launch, although the PRD puts the CMS module in Grow |
| `POST /legal-documents` | C | admin | Launch | A10 | **Proposed.** Creates a draft of a new version |
| `POST /legal-documents/{id}/publish` | C | admin | Launch | A10 | **Proposed.** Publishes a version. Users who have not accepted it get `legal_acceptance_required` |

Grow modules whose routes are not designed yet. They are not counted in the totals.

| Module | Area | Likely routes |
|---|---|---|
| A3 | Male-host review | Queue, application, decision |
| A6 | Appeals | Queue, appeal, decision |
| A8 | Finance and disputes | Dispute queue, resolve, refunds |
| A10 | Content (banners, FAQs, Safety Center, templates) | Create, edit, publish, upload with the admin-only upload purposes |
| A11 | Support | Ticket queue, reply, close |
| A12 | Analytics | Read-only reports |

### 2.20 WebSocket

Connect to `wss://api.dilki.in/ws`. The first frame must be `{ "type": "auth", "token": "<access JWT>" }`, or the server closes the socket. Every message uses one envelope: `{ "id": "uuid", "type": "string", "seq": 123, "ts": "ISO 8601", "payload": {} }`. Reliability rules are in section 3.13.

Dir: down is server to client, up is client to server.

| Message | Dir | Who | Phase | Screens | Payload and notes |
|---|---|---|---|---|---|
| `auth.ok` | down | user+host | Launch | none | Reply to `auth`: `{ user_id, server_time, last_seq }` |
| `resync` | down | user+host | Launch | none | The client's `last_seq` is too old to replay. The client refetches by REST: session, wallet, chats, the active call |
| `presence.update` | down | user+host | Launch | 13, 14, 16 | `{ host_id, status, channels }`. Only for hosts named in the last `feed.subscribe` |
| `call.incoming` | down | host | Launch | 18 | `{ call_id, caller, mode, rate_per_min, expires_at }`. Also sent as a push |
| `call.accepted` | down | user | Launch | 17 | `{ call_id, livekit: { url, room, token } }` |
| `call.ended` | down | user+host | Launch | 19, 20, 23 | `{ call_id, reason, billed_minutes }`. Reasons: `ENDED_BY_USER`, `ENDED_BY_HOST`, `BALANCE_EXHAUSTED`, `MISSED`, `DECLINED`, `FAILED`, `MODERATION` |
| `billing.tick` | down | user+host | Launch | 19, 20 | `{ call_id, minute_index, charged_diamonds, balance_diamonds }`. The host's copy shows what the host earned |
| `balance.update` | down | user+host | Launch | 13, 19, 20, 22, 48 | `{ balance_diamonds, reason }` |
| `balance.low` | down | user | Launch | 22 | `{ call_id, minutes_left }`. Sent once when fewer than 2 minutes remain. `architecture.md` §7.4 omits it and §9.7 uses it |
| `message.new` | down | user+host | Launch | 27, 28 | `{ thread_id, message, unread_total }`. The sender gets the stored message back with the same `client_msg_id` |
| `message.delivered` | down | user+host | Launch | 28 | `{ thread_id, message_ids, at }` |
| `message.read` | down | user+host | Launch | 28 | `{ thread_id, up_to_message_id, at }` |
| `chat.typing` | down | user+host | Launch | 28 | `{ thread_id, user_id, typing }`. Not stored |
| `verification.result` | down | user | Launch | 10, 11 | `{ status, reason_code }`. Also sent as a push |
| `moderation.warning` | down | user+host | Launch | 38 | `{ call_id, role, action }`. `role` is `VIOLATOR` or `VIEWER`. `action` is `WARN` or `BLUR` |
| `match.found` | down | user | Launch | 15 | `{ match_id, call_id, host }` |
| `match.failed` | down | user | Launch | 15 | **Proposed.** `{ match_id, reason }`. `reason` is `NO_HOSTS` |
| `media.status` | down | user+host | Launch | 06, 08, 26 | `{ upload_id, status, reason_code }` |
| `account.restricted` | down | user+host | Launch | 56 | `{ status, restriction }`. The server closes the socket afterwards |
| `call.upgrade_request` | down | host | Retain | 18.1 | `{ call_id, video_rate, est_net_diamonds }` |
| `call.upgrade_result` | down | user+host | Retain | 20.1 | **Proposed.** `{ call_id, result }`. `result` is `ACCEPTED`, `DECLINED` or `CANCELLED`. Drives the decline toast |
| `gift.received` | down | user+host | Retain | 21 | **Proposed.** `{ call_id, gift_id, price_diamonds }`. Plays the animation on both sides |
| `notification.unread` | down | user+host | Retain | 44 | **Proposed.** `{ unread_count }`. Keeps the badge in step across devices (PRD screen 44) |
| `auth` | up | user+host | Launch | none | `{ token }`. Must be the first frame |
| `ping` | up | user+host | Launch | 24 | Every 15 s. A host with no ping for 45 s goes offline (`architecture.md` §9.5) |
| `host.presence.set` | up | host | Launch | 24 | `{ online, voice, video, chat }`. Same checks as `POST /host/availability` |
| `feed.subscribe` | up | user | Launch | 13 | `{ host_ids }`: the hosts on screen. Replaces the earlier list |
| `chat.send` | up | user+host | Launch | 28 | `{ thread_id, client_msg_id, text }`. Same rules, quota and dedupe as `POST /chats/{id}/messages`. Prefer REST. The socket path exists for latency |
| `chat.typing` | up | user+host | Launch | 28 | `{ thread_id, typing }` |
| `message.ack` | up | user+host | Launch | 28 | **Proposed.** `{ thread_id, kind, up_to_message_id }`. `kind` is `DELIVERED` or `READ`. `architecture.md` §9.10 says acks come from the client, but §7.4 lists no client message for them |

---

## 3. Rules every endpoint follows

This section starts from `architecture.md` §7 and `backend-and-portability.md` §2 and §5. It fills what they leave open: versioning and deprecation (3.11), webhook handling (3.12) and what an idempotent replay returns (3.8). Where it changes something they say, section 8 lists the change and the reason.

### 3.1 URLs and verbs

1. One version prefix: `/v1` for the app API and `/admin/v1` for the admin API. The version is never in a header or a query string.
2. Paths are lowercase nouns. Collections are plural (`/hosts`, `/chats`). Multi-word segments use kebab-case (`/chat-requests`, `/notification-preferences`). A singleton that belongs to the caller is singular and has no id (`/wallet`, `/host/profile`, `/users/me`).
3. An action that is not create, read, update or delete is `POST /{resource}/{id}/{verb}`. The verbs are a short fixed list: `accept`, `decline`, `end`, `cancel`, `complete`, `ack`, `read`, `approve`, `reject`, `resolve`, `publish`, `verify`, `send`, `start`, `export`. A new verb needs a reason in code review.
4. At most three path levels after the version (`/chats/{id}/messages`). A fourth level means the thing should be top level.
5. Ids in paths are UUIDv7. A phone number, an email or a token never goes in a path or a query string, because URLs end up in logs.
6. `GET` reads and has no side effects. `POST` creates or runs a command. `PUT` replaces a whole singleton (`PUT /host/profile`). `PATCH` changes some fields with JSON Merge Patch: a missing field is unchanged, `null` clears a field that allows it. `DELETE` removes or undoes, and is idempotent: deleting something the caller already deleted is 204, not 404.
7. A query string filters, sorts, pages or selects. It never changes state.

Status codes:

| Code | Use |
|---|---|
| 200 | A read, an update, or a command that returns the new state |
| 201 | A resource was created. `Location` is set |
| 202 | Work accepted for a worker (pattern A). The body names a status resource |
| 204 | Done. Nothing to return |
| 304 | `If-None-Match` matched on a cacheable read |
| 400 | The request could not be parsed: bad JSON, a bad header |
| 401 | No valid token, or the token expired |
| 403 | Signed in but not allowed: wrong role, restricted account, step-up missing, feature off |
| 404 | The resource does not exist, or the caller must not learn that it exists |
| 405 | Method not allowed on this path |
| 409 | The request is valid but the current state forbids it |
| 410 | It existed and is gone: an expired OTP, an expired cursor |
| 413 | Body too large |
| 415 | Wrong content type |
| 422 | The JSON parsed but a value is invalid |
| 426 | The app version is below the minimum |
| 429 | Rate limited. `Retry-After` is set |
| 500 | A bug. Never intended |
| 503 | A dependency is down, maintenance, or the SMS spend cap. `Retry-After` is set |

### 3.2 Headers

Request:

| Header | Rule |
|---|---|
| `Authorization: Bearer <jwt>` | Every route except the public ones |
| `X-Device-Id` | Every app request. The install id. Must equal `device_id` in the token |
| `X-App-Version` | Every app request, for example `1.4.0+57`. Drives `426` and `update_required` |
| `X-App-Check` | Routes marked sensitive: the public auth routes (send, verify, refresh), step-up, purchase verification, withdrawals |
| `Accept-Language` | `en` or `hi`. Default `en`. Localizes error messages and content |
| `Idempotency-Key` | Required on pattern M. A UUID the client makes once per user action. A retry reuses it |
| `X-Step-Up-Token` | Routes that need a step-up proof (section 6.11) |
| `X-Request-Id` | Optional, up to 64 characters. The server makes one if it is missing |
| `If-None-Match` | Cacheable reads |

Response:

| Header | Rule |
|---|---|
| `X-Request-Id` | Always |
| `Retry-After` | 429 and 503, in seconds |
| `ETag` | Cacheable reads |
| `Cache-Control` | `no-store` on every authenticated response and on every `/auth/*` response. `max-age` only on the public reads listed in section 2 |
| `Idempotent-Replayed: true` | On a replayed pattern M response |
| `Deprecation`, `Sunset`, `Link` | Deprecated routes (section 3.11) |
| `Location` | On 201 |

The edge proxy adds `X-Edge-Secret`. The API rejects requests without it, except the health routes (`architecture.md` §6). The client IP is read from `CF-Connecting-IP` only when that secret is valid. Otherwise it is the socket address. IPv6 addresses are limited by their /64 prefix. An IP is hashed with `IP_HASH_KEY` before it reaches a Valkey key or a log. Every IP-based limit depends on this.

### 3.3 Request validation

1. One DTO class per request. `class-validator` decorators. `ValidationPipe` with `whitelist: true`, `forbidNonWhitelisted: true` and `transform: true`, so an unknown field is an error (`architecture.md` §7.1).
2. Strings are trimmed and have a maximum length. Arrays have a maximum size. Numbers have a minimum and a maximum. Enums use `@IsEnum`.
3. The DTO checks the shape. The use case checks the rules (age, balance, state). A DTO never reads the database.
4. The caller's identity comes from the token. It never comes from the body or the path. No request has a field for "my own user id".
5. Bodies are JSON only, with a 100 KB limit. Files never pass through the API; they go to storage by signed URL.
6. All invalid fields are reported in one 422, not one at a time.

### 3.4 Success responses

1. A single resource is the object itself, with no wrapper.
2. A list is `{ "items": [], "next_cursor": null }` (section 3.5).
3. 201 returns the created resource and a `Location` header.
4. A command returns the new state of what it changed (the call status, the order status). When money moved it also returns `balance_diamonds`.
5. 204 has no body. Do not return `{ "ok": true }`.
6. A field documented as nullable is always present, with `null`. A field never appears and disappears with state. Optional request fields may be absent.
7. Response DTOs are separate classes from database entities. A field is added on purpose, never by spreading an entity.

### 3.5 Lists and cursors

1. Query `limit` (1 to 100, default 20) and `cursor` (opaque to the client).
2. Keyset pagination, never offset. The default order is newest first by `id`, because UUIDv7 sorts by time, with a fixed tie-break. The cursor is the base64url of the last row's sort key.
3. `next_cursor` is `null` on the last page. An empty list is 200 with `"items": []`.
4. No total counts. They are slow and wrong by the time they arrive. Admin lists may add `total`.
5. Filters are named query parameters with documented values. An array repeats the parameter: `languages=hi&languages=ta`. An unknown filter is 422.
6. A ranked list (`GET /hosts`) pages over a ranking snapshot named inside the cursor, so a host never shows twice. When the snapshot has expired the answer is 410 `CURSOR_EXPIRED` and the app restarts the list.
7. A malformed cursor is 422 `VALIDATION_FAILED`.

### 3.6 Errors

The envelope keeps the shape in `architecture.md` §7.1 and adds `request_id` and `details`. Both are additive.

```json
{
  "error": {
    "code": "AUTH_OTP_INVALID",
    "message": "That code is not right. Try again.",
    "request_id": "0192f3a1-7c1e-7b52-9a0e-3d5f6c2b1a40",
    "retry_after": null,
    "details": { "attempts_left": 3 }
  }
}
```

Rules:

1. `code` is a stable `UPPER_SNAKE_CASE` string named `<MODULE>_<REASON>`. The app branches on `code`, never on `message`. A code is never renamed or reused for something else.
2. `message` is localized from `Accept-Language`, written for the person using the app, and safe to show. It carries no internal detail.
3. `retry_after` is whole seconds on 429 and 503, otherwise `null`. It is also sent as `Retry-After`.
4. `details` is an object or `null`. A validation error uses `{ "fields": [ { "path": "nickname", "code": "TOO_SHORT", "message": "..." } ] }`.
5. `request_id` equals `X-Request-Id`, so a user can quote it and support finds the log line.
6. A bug or an unknown failure answers `SERVER_ERROR` with a generic message and the request id. No stack trace, SQL or provider text reaches the response. It goes to the log.
7. Someone else's resource answers 404, not 403, so the API does not confirm that it exists. 403 means the caller cannot do this at all.
8. Login errors are uniform. They never reveal whether a number is registered (section 6).

Generic codes, used by every module:

| Code | HTTP | When |
|---|---|---|
| `BAD_REQUEST` | 400 | The request could not be parsed |
| `AUTH_UNAUTHENTICATED` | 401 | No token, a malformed or revoked token, or a bad refresh token |
| `AUTH_TOKEN_EXPIRED` | 401 | The access token expired. The app refreshes once and retries |
| `AUTH_DEVICE_MISMATCH` | 401 | `X-Device-Id` differs from the token |
| `FORBIDDEN` | 403 | Not allowed for this role |
| `ACCOUNT_RESTRICTED` | 403 | The account is BANNED, SUSPENDED, DELETING or UNDERAGE_BLOCKED and the route does not allow that status. `details.status` says which |
| `STEP_UP_REQUIRED` | 403 | The route needs `X-Step-Up-Token` and none was sent. `details.purpose` says which |
| `STEP_UP_INVALID` | 403 | The step-up token is expired, used, for another purpose or for another session |
| `FEATURE_DISABLED` | 403 | A flag turned the feature off. Public webhook routes answer 404 instead |
| `NOT_FOUND` | 404 | Unknown or hidden resource |
| `METHOD_NOT_ALLOWED` | 405 | Wrong verb for the path |
| `CONFLICT` | 409 | State forbids the request and no module code fits |
| `CURSOR_EXPIRED` | 410 | The ranking snapshot behind a cursor is gone |
| `PAYLOAD_TOO_LARGE` | 413 | Body over the limit |
| `UNSUPPORTED_MEDIA_TYPE` | 415 | Not `application/json` |
| `VALIDATION_FAILED` | 422 | One or more fields are invalid. `details.fields` lists them |
| `IDEMPOTENCY_KEY_REQUIRED` | 400 | A pattern M request has no `Idempotency-Key` |
| `IDEMPOTENCY_KEY_REUSED` | 422 | The key was used with a different request body |
| `APP_UPDATE_REQUIRED` | 426 | The app version is below the minimum in `GET /config` |
| `RATE_LIMITED` | 429 | A limit from section 3.10. `retry_after` is set |
| `MAINTENANCE` | 503 | Maintenance mode is on. `retry_after` is set |
| `SERVICE_UNAVAILABLE` | 503 | A dependency is down. `retry_after` is set |
| `SERVER_ERROR` | 500 | A bug |

Module codes use the module name as the prefix. These examples show the style. Each endpoint's pull request adds its own to the OpenAPI file, and the generated list is the registry.

| Prefix | Examples (HTTP) |
|---|---|
| `AUTH_` | `AUTH_PHONE_INVALID` (422), `AUTH_OTP_INVALID` (422), `AUTH_OTP_EXPIRED` (410), `AUTH_OTP_LOCKED` (429), `AUTH_OTP_RATE_LIMITED` (429), `AUTH_OTP_SEND_FAILED` (503), `AUTH_APP_CHECK_FAILED` (403) |
| `USER_`, `ACCOUNT_` | `USER_GENDER_LOCKED` (409), `USER_UNDERAGE` (403), `ACCOUNT_RESTORE_LIMIT` (409) |
| `UPLOAD_` | `UPLOAD_PURPOSE_INVALID` (422), `UPLOAD_TOO_LARGE` (413), `UPLOAD_TYPE_NOT_ALLOWED` (415), `UPLOAD_INCOMPLETE` (409) |
| `HOST_` | `HOST_NOT_READY` (409), `HOST_VERIFICATION_LIMIT` (429), `HOST_RATE_OUT_OF_BAND` (422), `HOST_RATE_CHANGE_LIMIT` (429) |
| `CALL_`, `MATCH_` | `CALL_HOST_OFFLINE` (409), `CALL_HOST_BUSY` (409), `CALL_INSUFFICIENT_BALANCE` (409), `CALL_ALREADY_ACTIVE` (409), `CALL_BLOCKED` (403), `MATCH_ALREADY_SEARCHING` (409) |
| `PURCHASE_`, `WALLET_` | `PURCHASE_RECEIPT_INVALID` (422), `WALLET_INSUFFICIENT_BALANCE` (409) |
| `PAYOUT_` | `PAYOUT_KYC_REQUIRED` (409), `PAYOUT_BELOW_MINIMUM` (422), `PAYOUT_METHOD_MISSING` (409), `PAYOUT_METHOD_COOLDOWN` (409) |
| `CHAT_` | `CHAT_BLOCKED` (403), `CHAT_OFF` (409), `CHAT_INSUFFICIENT_BALANCE` (409) |
| `REPORT_`, `STRIKE_` | `REPORT_DAILY_LIMIT` (429), `STRIKE_ACK_REQUIRED` (403) |
| `APPROVAL_` | `APPROVAL_SAME_ADMIN` (403) |

### 3.7 Request pipeline and guards

Every request passes the same steps in the same order. Cheap checks come before expensive ones.

1. **Edge.** TLS, WAF, a coarse limit on `/v1/auth/*`, and the `X-Edge-Secret` check (`architecture.md` §6).
2. **Request id and access log.** A body size limit.
3. **`AppCheckGuard`**, on routes marked sensitive (section 3.2).
4. **`JwtAuthGuard`**, on by default. Public operations must be explicitly marked and present in `public-routes.ts`. The guard checks ES256, `kid`, issuer, audience, expiry and the device header. The current auth implementation then reads the live session and user from PostgreSQL on every authenticated request. A revoked or expired session is rejected immediately, including after a Valkey restart. A database failure returns 503. This first slice uses the database directly for authoritative revocation. A future cached guard must pass the same revocation and cache-loss tests before replacing this check.
5. **`AccountStatusGuard`.** It checks the user record loaded with the session. Only ACTIVE passes unless the operation explicitly permits restricted accounts. The session and logout operations permit restricted accounts. Feed-specific strike gating is implemented with the feed slice.

6. **`RolesGuard`** with `@Roles('USER')`, `@Roles('HOST')` or nothing for both.
7. **`FeatureFlagGuard`** with `@Feature('<flag>')`.
8. **`StepUpGuard`** with `@RequireStepUp('<purpose>')` (section 6.11). It accepts a token that was already used when the request carries the same `Idempotency-Key` that used it, so a retry reaches the idempotency replay below.
9. **Rate limit** (section 3.10).
10. **`IdempotencyInterceptor`** on pattern M routes (section 3.8).
11. **`ValidationPipe`** (section 3.3).
12. **The controller** calls one use case and nothing else.
13. **Serializer and exception filter.** The filter builds the error envelope.

Statuses that may use a route other than ACTIVE:

| Status | Routes allowed |
|---|---|
| BANNED, SUSPENDED | `GET /auth/session`, `POST /auth/logout`, `GET /help/articles`, `POST /appeals`, `GET /appeals/{id}` |
| DELETING | `GET /auth/session`, `POST /auth/logout`, `POST /account/restore` |
| UNDERAGE_BLOCKED | `GET /auth/session`, `POST /auth/logout` |

The public routes (login, refresh, config, legal, content, health) are open to every status, because they carry no account.

### 3.8 Idempotency

`architecture.md` §7.2 sets the key and the 24-hour window. This section settles what a replay returns.

1. Every pattern M route needs an `Idempotency-Key` header with a UUID made by the client. A missing key answers 400 `IDEMPOTENCY_KEY_REQUIRED`.
2. The scope is `(user_id, route template, key)`. The request fingerprint is a SHA-256 over the method, the route template, the path parameters and the JSON body with its keys sorted.
3. The key lives in PostgreSQL: `idempotency_keys(key, user_id, route, request_hash, status_code, response, location, created_at, expires_at)` with a UNIQUE constraint on `(user_id, route, key)`. A row past `expires_at` counts as absent: the insert is `ON CONFLICT (user_id, route, key) DO UPDATE ... WHERE expires_at <= now()`, so an old row cannot block or replay stale money data. A flag in Valkey is not enough (`backend-and-portability.md` §2 rule 6).
4. The key row is inserted in the same transaction as the business change, and the response is written to it before the commit. Either both exist or neither does.
5. **A replay returns the stored status code, body and `Location`**, plus `Idempotent-Replayed: true`. The body is what the first call returned, including `balance_diamonds` at that moment. A client that needs the current balance reads `GET /wallet`.
6. A duplicate that arrives while the first request is still running waits on the unique index. When the first transaction commits, the duplicate replays its response. When it rolls back, the duplicate runs.
7. The same key with a different fingerprint answers 422 `IDEMPOTENCY_KEY_REUSED`.
8. Only a success (2xx) is stored. A failed request leaves no row, because its transaction rolled back and nothing happened. The same key can be sent again.
9. A row expires after 24 hours. A daily job deletes expired rows. After that the same key runs again.
10. A second line of defense: the ledger journal carries the same key in its own unique column (`backend-and-portability.md` §5), so a bug in the interceptor cannot post twice.
11. Three places use something other than the header: chat messages use `client_msg_id`, unique per thread. Webhooks use the provider's event id. Uploads use the upload row.

### 3.9 Formats

| Thing | Rule |
|---|---|
| Field names | `snake_case` in requests and responses |
| Ids | UUIDv7 as lowercase hyphenated strings, made by the application (`backend-and-portability.md` §2 rule 9) |
| Time | ISO 8601 in UTC with `Z` and milliseconds: `2026-11-24T09:30:00.000Z`. A date without a time (`birth_date`) is `2000-01-31` |
| Durations | Integers with the unit in the name: `expires_in` and `retry_after` in seconds, `ring_timeout_s`, `duration_minutes` |
| Diamonds | Integers. Field names end in `_diamonds`. Never a float |
| Rupees | Integer paise. Field names end in `_paise`. A response with a fiat amount also carries `"currency": "INR"` |
| Percent | An integer, for example `commission_pct`, unless the PRD defines decimals |
| Phone | E.164: `+91` and 10 digits that start with 6 to 9 (the 6 to 9 rule is this guide's choice. The PRD says only `+91`). Only the account owner sees a masked form (`+91XXXXXX3210`). No endpoint returns another person's number |
| Language | ISO 639-1, lowercase: `hi`, `en`, `ta` |
| Enums | `UPPER_SNAKE_CASE` for every value, statuses and options alike: `purpose` is `AVATAR`, not `avatar` |
| Unknown enum value | A client treats a value it does not know as "other" and never crashes. The server adds a value only with a documented default |
| Booleans | JSON `true` and `false`. Never `0`, `1` or `"yes"` |
| Strings | UTF-8, trimmed, with a maximum length. The server never translates user text |

### 3.10 Rate limits

`architecture.md` §7.2 sets the first seven rows. The rest are **Proposed**.

| Limit | Value | Enforced by |
|---|---|---|
| Burst on `/v1/auth/*` | Coarse limit | Edge proxy |
| OTP send | A cooldown of 60 s that doubles with each send in the hour (section 6.7). 5 per hour per phone. 10 per hour per IP and 10 per hour per device | Valkey, API |
| OTP verify | 5 wrong codes lock the phone for 15 minutes | Valkey, API |
| Default, signed in | 120 requests a minute per user (tunable) | `@nestjs/throttler` with a Valkey store |
| Upload sign | 20 per hour per user | API |
| Reports | A daily cap per user (config) | API |
| Tickets | 5 per day (Grow) | API |
| OTP verify, requests | 10 a minute per IP and device | Valkey, API |
| Step-up send | 3 per hour per user and purpose | Valkey, API |
| Public routes without a token | 60 requests a minute per IP | Valkey, API |

A limited call answers 429 `RATE_LIMITED` (or the module code) with `retry_after`. Counters count attempts, not successes, so a failing dependency cannot be used to spin a loop. Limits are config values, not constants.

### 3.11 Versioning and deprecation

Allowed inside `/v1` (additive): a new endpoint, a new optional request field, a new response field, a new optional query parameter, a new error code on an endpoint that already returns errors, a new enum value that has a documented default.

Breaking, never inside `/v1`: removing or renaming a field, a path or a code. Changing a type or a meaning. Making an optional field required. Tightening validation. Changing a status code. A new required header. Removing an enum value.

Steps for a breaking change:

1. Add the new behavior beside the old one, as a new path or a new field. Do not edit the old one.
2. Mark the old one `deprecated: true` in OpenAPI with `x-sunset` set to a date.
3. The API sends `Deprecation: true`, `Sunset: <HTTP date>` and `Link: <new path>; rel="successor-version"` on the old route.
4. A metric counts calls to the old route by app version. Remove the route only after the sunset date **and** when no app version at or above `min_supported_app_version` (from `GET /config`) still calls it.
5. The minimum notice is six months, because installed apps update slowly. A forced update (426) is the last resort and is a product decision.
6. `/v2` is for a rewrite of many routes. It runs beside `/v1`. One route is never versioned alone.

CI enforces this with the contract check in section 3.15.

### 3.12 Webhooks

1. Path `POST /v1/webhooks/{provider}`. No JWT, no App Check, no per-user limit. Bot rules are skipped on this path (`architecture.md` §6). A per-IP flood limit stays.
2. Read the raw body, because a signature covers bytes and not parsed JSON. Verify the signature or token the provider documents, in constant time. Where the provider sends a timestamp, allow 5 minutes. A failure answers 401 with no detail.
3. Deduplicate with `webhook_events(provider, event_id)`, UNIQUE. A repeat answers 200 at once and does nothing.
4. Store the event, queue the work, answer 200 within about 2 seconds. A worker does the processing and retries with backoff. After the retry limit the event is parked and an alert fires.
5. Order is not guaranteed. A handler checks the state machine of what it updates and ignores a transition that would go backwards.
6. Never trust the payload for money. A purchase notification triggers a lookup with the store API. A delivery report only updates `sms_deliveries`.
7. An event type the handler does not know answers 200 and is logged. An error answer would make the provider retry for days.
8. Keep stored events for 90 days. An admin tool can run a stored event again (**Proposed**).
9. A route behind a flag that is off answers 404.
10. `POST /internal/moderation/events` is not a public webhook. It is not routed from the public edge and it uses a service credential.

### 3.13 WebSocket rules

1. Same host as the API. The first frame is `auth`. Nothing else is accepted before `auth.ok`. The frame may carry `last_seq` for a resume: `{ "type": "auth", "token": "...", "last_seq": 123 }` (the guide's choice, because the architecture does not say where `last_seq` goes).
2. Each user's events carry an increasing `seq`. The server keeps the latest events in Valkey for a short window. If the gap is too old the server sends `resync` and the app refetches by REST.
3. **Sockets are hints. REST is the source of truth** (`architecture.md` §7.4). Every event except typing and in-call warnings has a REST read that returns the same fact.
4. Critical signals (an incoming call, a verification result, a payout status) are also sent as a push.
5. Events are emitted after the database commit, from the outbox (`backend-and-portability.md` §2 rule 7). Never from inside a transaction.
6. When the access token expires, the app refreshes it and sends a new `auth` frame on the open socket. A socket whose token is not renewed within 60 seconds of expiry is closed (**Proposed**).
7. A malformed or unknown client message is dropped and counted. Ten in a minute close the socket.
8. Close codes (**Proposed**): 4401 bad or expired token, 4403 account restricted, 4429 too many messages.
9. Rooms and fan-out go through the Redis adapter from the first line of the gateway, so a second api copy works (`backend-and-portability.md` §2 rule 8).

### 3.14 Security, logging and privacy

Security:

1. Authenticated by default. A public route must be on one allow-list file in `platform/`, and CI fails if it is not.
2. Ownership: every query that reads or changes user data filters by the user id from the token. A path id alone is never authorization. Each endpoint with an `{id}` has a test where user B asks for user A's id and gets 404.
3. Mass assignment is blocked by the DTO whitelist (section 3.3).
4. CORS allows only `https://admin.dilki.in` for browser calls.
5. HTTPS only, with HSTS at the edge. `X-Content-Type-Options: nosniff`. No `Server` or framework header.
6. Secrets come from the environment and never appear in code, logs or error messages. The 2Factor API key sits inside the request URL, so the HTTP client must not log URLs (section 6.3).
7. Private media is reached only through short-lived signed URLs, and each view is audited.

Logging:

1. JSON logs. Each request line holds `request_id`, the route template (`/chats/{id}/messages`, not the real URL), method, status, latency in ms, `user_id`, `device_id` and the app version.
2. Never log: OTP codes, tokens, API keys, request bodies of auth, wallet, payout and KYC routes, full phone numbers (log the HMAC hash), or payout details.
3. `audit_log` rows: who, what, which entity, before and after, a hash of the IP and the request id. Written for every admin write, every admin view of private media, every step-up use, and these user actions: account delete, restore, payout method change, withdrawal request.
4. Metrics per route: count, latency, and errors by `code`. Alerts on the 5xx rate, the OTP delivery rate and ledger imbalance.

### 3.15 OpenAPI and CI

1. Code first. `@nestjs/swagger` builds OpenAPI 3.1 from the DTOs and decorators. The file is committed in `packages/contracts` (`repo-structure.md`). CI regenerates it and fails when the committed file is stale.
2. Every operation has an `operationId` (`authSendOtp`), a tag equal to the module, a summary, request and response schemas, every error response by reference to the shared `ErrorResponse`, and a stated `security` (empty for public).
3. CI generates the Dart and TypeScript clients from the file. Nobody edits a generated client.
4. Spectral rules, which are this guide written as checks:
   - `operationId` is camelCase, unique and starts with the module name.
   - Paths are lowercase kebab-case, have no trailing slash and at most three levels.
   - Property names are `snake_case`. Enum values are `UPPER_SNAKE_CASE`.
   - Every 4xx and 5xx response uses `ErrorResponse`.
   - Every operation states `security`. A public one must be on the allow-list.
   - Pattern M operations declare a required `Idempotency-Key` header.
   - List operations take `cursor` and `limit` and return `items` and `next_cursor`.
   - Ids are `format: uuid`. Timestamps are `format: date-time`.
   - Request bodies do not allow additional properties.
   - A deprecated operation has `x-sunset`.
5. A breaking-change check (for example `oasdiff`) compares the regenerated file with `main` and fails on a breaking change (section 3.11).
6. Integration tests validate real responses against the generated schema.
7. Give distinct DTO shapes distinct component names across the generated document. When a module exposes app and admin variants of the same operation, prefix the admin DTO filename and exported class with its audience. For example, `ListWithdrawalsResponse` and `AdminListWithdrawalsResponse` describe different views. Use audience-specific names for controllers that share a feature name.
8. In contract tests, resolve the request and response schema references for both withdrawal lists and both report detail routes. Verify that each operation uses its intended DTO and that app responses omit admin-only fields.

---

## 4. The seven patterns

Each endpoint in section 2 has a pattern letter. The pattern fixes the steps, so two people building two endpoints of the same pattern write the same shape. Every pattern starts with the pipeline in section 3.7 and ends with the error rules in section 3.6.

### 4.1 R: read

1. Validate the path id as a UUID.
2. Load the resource inside the caller's scope: `WHERE id = :id AND <owner or visibility rule>`. Missing or not visible is 404.
3. Map to the response DTO. Never return an entity.
4. A cacheable public read sets `ETag` and answers 304 when `If-None-Match` matches.

Tests: found, not found, another user's id (404), no token (401).

### 4.2 L: list

1. Validate `limit`, `cursor` and every filter.
2. Query `WHERE <scope> AND id < :cursor_id ORDER BY id DESC LIMIT :limit + 1`. The extra row says whether another page exists.
3. Build `next_cursor` from the last returned row, or `null`.
4. Map the items and answer `{ items, next_cursor }`.

Tests: empty list, exactly one page, two pages with a row inserted between them and no duplicate or gap, each filter, and other users' rows never present.

### 4.3 C: command

1. Validate the DTO.
2. Open a transaction. When a state machine is involved, load the aggregate with `SELECT ... FOR UPDATE`.
3. Check the rule and the current state. An illegal move answers 409 with the module's code.
4. Change the state. Write the outbox events (socket, push, jobs) in the same transaction.
5. Commit and return the new state.

Where possible a command is idempotent by nature: repeating `POST /users/gender` with the same value, or `DELETE /blocks/{user_id}` twice, returns the same result.

Tests: the happy path, each rule failure, a repeat, and two calls at once where one wins and the other gets 409.

### 4.4 M: money or call

Everything in C, plus:

1. `Idempotency-Key` is required (section 3.8).
2. Lock the user's wallet row with `FOR UPDATE`. Platform accounts have no locked balance (`backend-and-portability.md` §5, which answers T-21. T-21 is still open).
3. The server works out every amount from a price it owns: the bundle, the rate snapshot, a config value. The client never sends an amount the server can compute. Where the user chooses the amount (a withdrawal), the server checks it against balance and limits.
4. When diamonds move, post one ledger journal with double entry. Its lines sum to zero. It carries the same idempotency key in a unique column. Some pattern M routes move none (`POST /calls` charges only when media is up, and a free chat message posts no journal).
5. Write `balance.update` to the outbox in the same transaction, when the balance changed.
6. Retry the whole transaction on SQLSTATE `40001` and `40P01`.
7. Return `balance_diamonds`.

Tests: a replay returns the same response. The same key with a different body is 422. Two parallel requests post once. Insufficient balance. The journal lines sum to zero. A rolled-back request leaves no key row.

### 4.5 A: async

1. Validate and check ownership.
2. In one transaction record the intent (a row with a status) and an outbox job.
3. Answer 202 with `{ id, status }`.
4. A worker takes the job, does the slow work, updates the row and sends an event (`media.status`, a push).
5. A status route (`GET /uploads/{id}`) is the source of truth for the result.
6. A job is idempotent: running it twice has the effect of running it once. It has a timeout, a retry limit and a failed state that an alert watches.

Tests: success, failure, the job run twice, the status after a worker crash.

### 4.6 W: webhook

The steps are in section 3.12. Tests: valid signature, bad signature (401), a duplicate event, an unknown event type, events out of order.

### 4.7 S: socket

A server event is emitted from the outbox after commit. Its payload is documented in section 2.20, and it has a REST twin where a read makes sense (not for typing or in-call warnings). A client message is validated like a DTO and authorized like REST. When a REST route does the same job, the socket handler calls the same use case, so the rules live in one place. Socket handlers are rate limited like their REST twins.

Tests: the event reaches the right user only. Resume with `last_seq` works. `resync` is sent when the gap is too old. A second api instance delivers through the adapter.

---

## 5. Code layout for one endpoint

`repo-structure.md` §3 sets the backend layout: one package, `apps/backend`, with business areas under `src/modules/<name>/`. A module has `api/`, `application/`, `domain/`, `infrastructure/`, `jobs/` and `index.ts`. `domain/` imports no framework. Another module may import only a module's `index.ts`, and no module reads another module's tables.

Where the auth module's files go:

```text
apps/backend/src/modules/auth/
  api/
    auth.controller.ts             routes and decorators only
    dto/
      send-otp.request.ts
      send-otp.response.ts
      verify-otp.request.ts
      verify-otp.response.ts
      refresh.request.ts
      session.response.ts
  application/
    send-otp.use-case.ts           one class per endpoint, one public method: execute
    verify-otp.use-case.ts
    refresh-session.use-case.ts
    logout.use-case.ts
    get-session.use-case.ts
    ports.ts                       OtpProvider, OtpStore, SessionRepository, AuthEvents, Clock
  domain/
    otp-policy.ts                  limits, code format, HMAC rules. No framework imports
    session.ts                     token family and rotation rules
    auth.errors.ts                 the AUTH_ error codes
  infrastructure/
    two-factor-otp.provider.ts     the 2Factor adapter
    fake-otp.provider.ts           local and test adapter
    valkey-otp.store.ts            codes, attempts, locks, counters
    prisma-session.repository.ts
    token-signer.ts                ES256 access tokens
  jobs/
    purge-expired-sessions.job.ts
    sms-delivery-poll.job.ts       only if 2Factor has no delivery callback
  index.ts                         what other modules may import
```

Steps to add any endpoint:

1. Find its row in section 2. If it is not there, add the row in the same pull request.
2. Write the request and response DTOs in `api/dto/`. The DTO checks shape only.
3. Write the use case in `application/`. It holds the rules and talks to ports, not to Prisma or Valkey directly.
4. Put new ports in `application/ports.ts` and their adapters in `infrastructure/`.
5. Add the controller method. It holds decorators (guards, throttle, OpenAPI) and one call to the use case.
6. Add the error codes to `domain/<module>.errors.ts`.
7. Write the tests the pattern in section 4 asks for.
8. Regenerate the contract and commit it (section 3.15).

The code below illustrates `POST /v1/auth/otp/send`. It shows the shape and is not final code.

```ts
// api/dto/send-otp.request.ts
export class SendOtpRequest {
  @ApiProperty({ example: '+919876543210' })
  @IsString()
  @MaxLength(20)
  phone!: string; // the rules (+91, 10 digits, 6 to 9) are checked in the use case
}

// api/auth.controller.ts
@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(private readonly sendOtp: SendOtpUseCase) {}

  @Public()
  @UseGuards(AppCheckGuard)
  @Post('otp/send')
  @HttpCode(200)
  @ApiOperation({ operationId: 'authSendOtp', summary: 'Send a login code by SMS' })
  @ApiOkResponse({ type: SendOtpResponse })
  @ApiErrors('AUTH_PHONE_INVALID', 'AUTH_APP_CHECK_FAILED', 'AUTH_OTP_RATE_LIMITED', 'AUTH_OTP_LOCKED',
             'AUTH_OTP_SEND_FAILED', 'SERVICE_UNAVAILABLE')
  send(@Body() body: SendOtpRequest, @ClientContext() ctx: ClientContext): Promise<SendOtpResponse> {
    return this.sendOtp.execute({ phone: body.phone, ip: ctx.ip, deviceId: ctx.deviceId, locale: ctx.locale });
  }
}

// application/send-otp.use-case.ts
@Injectable()
export class SendOtpUseCase {
  constructor(
    private readonly policy: OtpPolicy,      // limits, TTLs and hashing, from config
    private readonly store: OtpStore,        // port: Valkey
    private readonly provider: OtpProvider,  // port: TwoFactorOtpProvider or FakeOtpProvider
    private readonly events: AuthEvents,     // port: writes auth_events and sms_deliveries
  ) {}

  async execute(cmd: SendOtpCommand): Promise<SendOtpResult> {
    const phone = parseIndianMobile(cmd.phone);                  // AUTH_PHONE_INVALID
    const phoneHash = this.policy.hashPhone(phone);
    await this.store.assertNotLocked(phoneHash);                 // AUTH_OTP_LOCKED
    await this.store.countSend(cmd.ip, cmd.deviceId);            // AUTH_OTP_RATE_LIMITED (IP and device first)
    await this.store.reserveCaps();                              // AUTH_OTP_SEND_FAILED when a cap is hit
    const cooldown = await this.store.takeCooldownAndCount(phoneHash); // AUTH_OTP_RATE_LIMITED (phone last)
    const code = this.policy.newCode(phone);                     // crypto.randomInt, 6 digits
    await this.store.saveCode(phoneHash, this.policy.hmac(phone, code));
    let sent: { providerMessageId: string | null };
    try {
      sent = await this.provider.send({ phoneE164: phone, code, locale: cmd.locale, purpose: 'LOGIN' });
    } catch (err) {
      await this.store.discardCode(phoneHash);
      await this.store.releaseCooldown(phoneHash);
      throw new AuthError('AUTH_OTP_SEND_FAILED', { cause: err });
    }
    // Best effort: the SMS is already out, so a failed audit write must not discard the code.
    await this.events.otpSent(phoneHash, cmd, sent.providerMessageId).catch(() => undefined);
    return this.policy.sendResult(cooldown);                     // resend_after, expires_in and both timestamps
  }
}
```

---

## 6. Login with an OTP sent through 2Factor

This is build step 1. It covers screens 01 to 03 and the session that every later request relies on. The flow is `architecture.md` §9.1 Mode B, the server-managed OTP. Mode A (Firebase) is not built.

### 6.1 The decision: our server owns the code

Our API makes the 6-digit code, stores a hash of it, checks it, and counts the attempts. 2Factor only delivers an SMS that contains the code we give it. We never call 2Factor's verify endpoints and never ask it to generate a code.

Why:

1. The PRD limits are ours to enforce and to test: a 60-second resend cooldown, 5 sends an hour per phone, 5 wrong codes and then a 15-minute lock, a 5-minute life. If 2Factor checked the code we would depend on limits we cannot see or change.
2. Changing the SMS provider means changing one adapter file. The PRD wants a second provider on failure (screen 02). With our own code, the second provider sends the same code.
3. Local work and tests need no network and no SMS (`FakeOtpProvider`).
4. The price is that we must get the code handling right: hashing, constant-time comparison, single use. Sections 6.7 and 6.8 spell it out.

### 6.2 The flow

```mermaid
sequenceDiagram
    autonumber
    participant App as Dilki app
    participant API as Dilki API
    participant V as Valkey
    participant TF as 2Factor
    participant DB as PostgreSQL
    App->>API: POST /v1/auth/otp/send (phone)
    API->>V: lock, cooldown and counters
    API->>V: store the HMAC of the code, TTL 300 s
    API->>TF: send our code with the template
    TF-->>API: Success and a message id
    API->>DB: auth_events, sms_deliveries
    API-->>App: 200 resend_after, expires_in
    TF-->>App: SMS with the code
    App->>API: POST /v1/auth/otp/verify (phone, code, device)
    API->>V: check lock, compare HMAC, delete the code
    API->>DB: find or create user, device, session, refresh token
    API-->>App: 200 tokens and session
```

### 6.3 The 2Factor provider contract

The supplied [2Factor Postman collection](https://documenter.getpostman.com/view/301893/TWDamFGh#9cd1d2b1-deb6-4eb1-99bc-c1d77a48ec7e) documents the custom OTP operation used by this adapter.

| Item | Contract |
|---|---|
| Request | `GET https://2factor.in/API/V1/{api_key}/SMS/{phone_number}/{otp_value}/{otp_template_name}` |
| Code | Custom 4 to 6 digits. Dilki supplies 6 |
| Template | Optional name. Omit the final segment to use the provider default |
| Phone | The request variable uses an international-format example. Confirm behavior with the configured account |
| Success | HTTP 200 with `Status: Success` and an opaque `Details` identifier |
| Errors | HTTP 400 examples include an invalid API key, phone length and OTP length |

The collection also offers provider generation and verification. Dilki uses its own OTP policy and store for those responsibilities. Custom OTP delivery callbacks and app-hash template behavior need account-specific confirmation.

The URL contains the API key, phone and OTP. Require HTTPS, disable redirects and redact the entire sensitive path from logs, traces and exceptions. Read `TWOFACTOR_API_KEY` from the environment.

The [OTP implementation plan](../planning/otp-auth-implementation.md) specifies the provider timeout policy, migration sequence and Flutter contract changes.

### 6.4 The provider port and the configuration

```ts
// application/ports.ts
export interface OtpProvider {
  send(input: {
    phoneE164: string;
    code: string;
    locale: 'en' | 'hi';
    purpose: 'LOGIN' | 'STEP_UP';
  }): Promise<{ providerMessageId: string | null }>; // opaque text from the provider, may be null
}
export class OtpProviderUnavailable extends Error {} // timeout, network or 5xx: delivery is uncertain
export class OtpProviderRejected extends Error {}    // the provider said no: do not retry
```

Adapters: `TwoFactorOtpProvider` (staging and production), `FakeOtpProvider` (local and tests). When a second provider is chosen (the PRD wants one on failure, screen 02), a `FallbackOtpProvider` wraps both and sends the same code through the second one when the first throws.

Both error classes reach the app as 503 `AUTH_OTP_SEND_FAILED`. Inside, the adapter sorts a rejection by the `Details` text, using the list that section 6.3 asks to confirm. A rejection that means a bad number counts as a plain failure. A rejection that means a bad key, no balance or a template mismatch is a configuration failure, and the on-call is paged after 3 of them in 10 minutes (config). Until the list exists, every rejection counts as a configuration failure.

`FakeOtpProvider` sends nothing and never logs a code. It keeps what it would have sent in an in-memory outbox that tests read. For local work with the real app, `OTP_TEST_NUMBERS` lists numbers whose code is always `000000`. `OtpPolicy.newCode(phone)` returns that code for those numbers, so the stored hash matches. Local and test environments only. This replaces the Firebase test numbers that `backend-and-portability.md` §2 rule 4 mentions, so no Firebase project is needed for this slice.

Configuration, all from the environment (`backend-and-portability.md` §2 rule 1):

| Variable | Default | Meaning |
|---|---|---|
| `OTP_PROVIDER` | none | `two_factor` or `fake` |
| `TWOFACTOR_API_KEY` | none | Secret |
| `TWOFACTOR_BASE_URL` | `https://2factor.in/API/V1` | Must be `https` |
| `TWOFACTOR_TEMPLATE_NAME` | none | The approved template name (section 6.12) |
| `OTP_HMAC_KEY` | none | Secret. Key for the code hash |
| `PHONE_HASH_KEY` | none | Secret. Key for the phone hash. Not the same secret as `OTP_HMAC_KEY` |
| `IP_HASH_KEY` | none | Secret. Key for the IP hash |
| `OTP_TTL_S` | 300 | Life of a code. The SMS text says 5 minutes, so change both together |
| `OTP_RESEND_S` | 60 | Base cooldown. It doubles with each send in the hour, up to 480 |
| `OTP_MAX_ATTEMPTS` | 5 | Wrong codes before the lock |
| `OTP_LOCK_S` | 900 | Lock length, and the window that counts wrong codes |
| `OTP_SEND_PER_PHONE_PER_H` | 5 | |
| `OTP_SEND_PER_IP_PER_H` | 10 | Also used per device |
| `OTP_HOURLY_SEND_CAP` | none | Global sends an hour. Required in production |
| `OTP_DAILY_SEND_CAP` | none | Global sends a UTC day. Required in production |
| `OTP_DENYLIST_DELAY_MS` | 0 | Delay for a deny-listed number. Set to the median provider latency |
| `ANDROID_APP_HASH` | none | The 11-character SMS Retriever hash, per environment |
| `OTP_TEST_NUMBERS` | empty | Fake provider only |
| `APP_CHECK_MODE` | `off` | `off`, `monitor` or `enforce` (T-30) |
| `STEP_UP_TTL_S` | 300 | Life of a step-up token |
| `ACCESS_TOKEN_TTL_S` | 900 | |
| `REFRESH_TOKEN_TTL_S` | 2592000 | 30 days, renewed at each rotation |
| `SESSION_MAX_AGE_S` | 15552000 | Absolute session limit, 180 days (**Proposed**, section 9 row 10) |
| `REFRESH_GRACE_S` | 30 | Section 6.9 |

The API requires an explicit `APP_ENV`. Only local and test allow fake SMS, test numbers or App Check off. Staging and production require validated, explicit proxy CIDRs; `/0` is rejected. Live SMS requires a key and HTTPS provider URL. Production requires enforced app attestation, and send caps are mandatory in every environment. Tests cover unsafe configurations.

### 6.5 Valkey keys

The implemented login keys below are prefixed by the environment namespace (`dilki:` by default). Version 2 binds challenges, failed guesses and locks to a phone hash and install ID. Phone cooldowns and send caps remain shared across devices. Every phone is hashed with `PHONE_HASH_KEY` and every IP/subnet with `IP_HASH_KEY` before it reaches a key or a log. Step-up, prefix monitoring and revocation/status caches remain **Proposed**.

| Key | Type | TTL | Holds |
|---|---|---|---|
| `otp:v2:{phone_hash}:{device_id}` | hash | 300 s | `hmac`, `sent_at`, `challenge_id` |
| `otp:v2:fail:{phone_hash}:{device_id}` | counter | 900 s | Wrong codes. A new code does not reset it. The fifth sets the lock |
| `otp:v2:lock:{phone_hash}:{device_id}` | string | 900 s | The lock |
| `otp:cooldown:{phone_hash}` | string | 60 to 480 s | The resend cooldown |
| `rl:send:phone:{phone_hash}` | counter | 3600 s | Sends this hour |
| `rl:send:ip:{ip_hash}` | counter | 3600 s | Sends from this IP |
| `rl:send:dev:{device_id}` | counter | 3600 s | Sends from this device |
| `rl:verify:ip:{ip_hash}`, `rl:verify:dev:{device_id}` | counters | 60 s | Independent verify limits |
| `rl:send:subnet:{subnet_hash}` | counter | 3600 s | Sends per /24 IPv4 or /48 IPv6 subnet |
| `rl:requests:ip:{ip_hash}` | counter | 60 s | Every matched route except liveness |
| `rl:refresh:{session_id}` | counter | 60 s | Refresh attempts for an existing family |
| `spend:d:{epoch_day}` | counter | Until next UTC day | Sends reserved this day |
| `spend:h:{epoch_hour}` | counter | Until next UTC hour | Sends reserved this hour |
| `otp:prefix:{prefix6}:{yyyymmddhh}` | counter | 2 hours | Sends per number prefix |
| `otp:stepup:{user_id}:{purpose}` | hash | 300 s | Step-up code state |
| `otp:stepup:cooldown:{user_id}:{purpose}` | string | 60 s | Step-up resend cooldown |
| `rl:otp:stepup:{user_id}:{purpose}` | counter | 3600 s | Step-up sends this hour |
| `otp:stepup:fail:{user_id}` | counter | 900 s | Wrong step-up codes |
| `otp:stepup:lock:{user_id}` | string | 900 s | Step-up lock |
| `revoked:sid:{sid}` | string | 900 s | Revoked access tokens |
| `revoked:ready` | string | none | Marker. When it is missing the guard rebuilds the revoked set from PostgreSQL |
| `user:status:{user_id}` | string | 1 hour | Live status for `AccountStatusGuard` |

A counter is one script that increments it and sets the expiry on the first increment, so a crash cannot leave a counter with no expiry. The windows are fixed windows, which allow up to twice the limit across an hour boundary. That is accepted.

Valkey holds only things that can be rebuilt (`backend-and-portability.md` §2 rule 3). Losing it resets the limits and lock timers, so a user can ask for a code sooner. The revoked set and the status cache are rebuilt from PostgreSQL. Losing Valkey never lets anyone in without a code.

### 6.6 Tables

Written as plain SQL migrations first (`backend-and-portability.md` §2 rule 5). Only the columns that login needs are listed.

| Table | Columns | Constraints |
|---|---|---|
| `users` | `id`, `phone_e164`, `phone_hash`, `status`, `role`, `gender`, `onboarding_step`, `created_at` | `phone_e164` unique, `phone_hash` unique |
| `devices` | `id`, `user_id`, `device_id`, `platform`, `model`, `os_version`, `app_version`, `push_token`, `voip_token`, `last_seen_at` | unique `(user_id, device_id)` |
| `sessions` | `id` (the `sid`, and also the token family), `user_id`, `device_id`, `created_at`, `last_used_at`, `expires_at` (the absolute limit), `revoked_at`, `revoked_reason` | Partial unique `(user_id, device_id)` where `revoked_at` is null |
| `refresh_tokens` | `id`, `session_id`, `parent_id`, `token_hash`, `created_at`, `expires_at`, `rotated_at`, `grace_used_at`, `revoked_at` | `token_hash` unique. Partial unique index on `session_id` where `rotated_at IS NULL AND revoked_at IS NULL` permits one current token per session |
| `auth_events` | `id`, `type`, `phone_hash`, `user_id`, `device_id`, `ip_hash`, `result`, `provider_message_id`, `created_at` | Index on `created_at` |
| `sms_deliveries` | `id`, `provider`, `provider_message_id` (nullable), `phone_hash`, `purpose`, `status`, `sent_at`, `delivered_at`, `error` | Unique `(provider, provider_message_id)` where the id is not null |
| `step_up_tokens` | `id`, `user_id`, `session_id`, `purpose`, `token_hash`, `expires_at`, `used_at`, `used_by_key` | `token_hash` unique |

`architecture.md` §10 keeps one `refresh_hash` on `sessions`, with a `family_id` (§9.1 step 8). This guide uses a `refresh_tokens` table instead, one row per token, and the session id is the family. Spotting reuse of an old token needs the history of the family, and one column only knows the current token (section 8).

`auth_events.type` values: `OTP_SENT`, `OTP_SEND_FAILED`, `OTP_DENYLISTED`, `OTP_VERIFY_FAILED`, `OTP_LOCKED`, `LOGIN_SUCCESS`, `REFRESH_ROTATED`, `REFRESH_GRACE`, `REFRESH_REUSE`, `DEVICE_MISMATCH`, `LOGOUT`, `STEP_UP_SENT`, `STEP_UP_OK`, `STEP_UP_FAILED`, `STEP_UP_LOCKED`.

Access token claims: `iss`, `aud` (`dilki-api`), `sub` (user id), `sid` (session id, **added by this guide** so a token can be revoked), `role`, `status` (a hint for the app; the guard reads the live status), `device_id`, `iat`, `exp`. ES256, `kid` in the header, 15 minutes. Signing keys live in the secret store. The previous public key stays published for 30 days (`architecture.md` §9.1 step 9).

### 6.7 `POST /v1/auth/otp/send`

Request headers: `X-App-Check`, `X-Device-Id`, `X-App-Version`, `Accept-Language`. Body:

```json
{ "phone": "+919876543210" }
```

Response 200:

```json
{
  "resend_after": 60,
  "expires_in": 300,
  "resend_at": "2026-11-24T09:31:00.000Z",
  "expires_at": "2026-11-24T09:35:00.000Z"
}
```

The two timestamps let the app count down from server time, which survives the app going to the background (PRD screen 03).

Errors:

| Code | HTTP | `retry_after` | When |
|---|---|---|---|
| `AUTH_PHONE_INVALID` | 422 | none | Not `+91` followed by 10 digits that start with 6 to 9 |
| `AUTH_APP_CHECK_FAILED` | 403 | none | The App Check token is missing or invalid (once enforcement is on, T-30) |
| `AUTH_OTP_RATE_LIMITED` | 429 | seconds left | The cooldown, or a per-phone, per-IP or per-device limit |
| `AUTH_OTP_LOCKED` | 429 | seconds left | The phone is locked after wrong codes. Sending is blocked as well, or a new code could be used to get more guesses |
| `AUTH_OTP_SEND_FAILED` | 503 | seconds to the end of the cap window for a cap, 30 for a provider failure | The provider failed, or a send cap is reached |

Steps:

1. Guards: App Check. The edge applies its burst limit before the request arrives.
2. Parse and normalize the phone. Compute `phone_hash`.
3. If `otp:v2:lock:{phone_hash}:{device_id}` exists, answer `AUTH_OTP_LOCKED`.
4. Count the send against the IP and the device (one script). Over a limit: `AUTH_OTP_RATE_LIMITED`.
5. Count the send against the global hourly cap, the daily cap and the number prefix (the first 6 digits). Over a cap: `AUTH_OTP_SEND_FAILED` and an alert. A number whose prefix is on the config deny-list, or over its automatic threshold (section 6.13), is handled as a deny-listed number in step 7. A real user on a blocked prefix gets no SMS, so support must be able to lift a prefix block.
6. Last, in one script: set `otp:cooldown:{phone_hash}` with `NX` and a life of `60 x 2^(n-1)` seconds, capped at 480, where `n` is the number of this phone's sends in the hour, counting this one. In the same script count the send against the per-phone limit of 5. A set cooldown or a full counter answers `AUTH_OTP_RATE_LIMITED` with the remaining time. The phone goes last so that a blocked IP cannot spend a victim's budget. The doubling cooldown follows the "exponential backoff" of PRD screen 02. `architecture.md` §9.1.1 says a fixed 60 s. This is **Proposed**.
7. If the number is on the fraud deny-list: do steps 8 and 9 with a random HMAC, skip step 10, wait `OTP_DENYLIST_DELAY_MS`, write `auth_events` (`OTP_DENYLISTED`) and go to step 12. A later verify then answers `AUTH_OTP_INVALID` like any wrong code.
8. Make the code: `crypto.randomInt(0, 1_000_000)` padded on the left to 6 digits (`OtpPolicy.newCode(phone)`).
9. Store `otp:{phone_hash}` as `{ hmac, sent_at }` with a TTL of 300 s. `hmac = HMAC-SHA256(OTP_HMAC_KEY, phone_e164 + ":" + code)`. A new code replaces the old one. The wrong-code counter is left alone.
10. Send through the provider with a 3 s timeout. A confirmed rejection conditionally deletes this challenge by its unique challenge ID. A timeout or ambiguous response preserves the code because delivery may already have occurred. Keep cooldown and spend counters on either failure and answer 503. The adapter makes one provider call per accepted send request.
11. Write `auth_events` (`OTP_SENT`) and `sms_deliveries` (`SENT`). This is best effort. The SMS is already out, so a failed write must not discard the code.
12. Answer 200.

The route never tells new, existing and banned numbers apart (`architecture.md` §9.1.1):

1. It never reads the `users` table. The answer depends only on counters, caps, the deny-list and the provider.
2. Every number gets the same 200 body shape and status, and about the same time.
3. A deny-listed number gets the same 200 and no SMS. A real banned user still receives a code and learns the status after a correct code (screen 56). This is the proposal for T-11. The distinct "blocked number" error drawn on PRD screen 02 is not built, and the frame has to change.
4. Log `phone_hash`, never the number and never the code.

### 6.8 `POST /v1/auth/otp/verify`

Body:

```json
{
  "phone": "+919876543210",
  "code": "482913",
  "device": {
    "id": "b6c3f0a2-6f7e-4a40-9d8e-1b2f3c4d5e6f",
    "platform": "ANDROID",
    "model": "Pixel 7",
    "os_version": "15",
    "app_version": "1.0.0+1"
  }
}
```

Response 200:

```json
{
  "access_token": "<access-token>",
  "refresh_token": "<refresh-token>",
  "token_type": "Bearer",
  "expires_in": 900,
  "is_new_user": true,
  "session": {
    "status": "ACTIVE",
    "role": "USER",
    "onboarding_step": "GENDER",
    "legal_acceptance_required": true,
    "strike_pending": false,
    "restriction": null,
    "deletion": null
  }
}
```

Errors:

| Code | HTTP | Extra | When |
|---|---|---|---|
| `AUTH_PHONE_INVALID` | 422 | | Bad phone |
| `AUTH_OTP_INVALID` | 422 | `details.attempts_left` | Wrong code |
| `AUTH_OTP_EXPIRED` | 410 | | No active code: never sent, expired or already used. One answer for all three |
| `AUTH_OTP_LOCKED` | 429 | `retry_after` | The phone is locked |
| `AUTH_OTP_RATE_LIMITED` | 429 | `retry_after` | More than 10 verify requests a minute from this IP and device |
| `AUTH_APP_CHECK_FAILED` | 403 | | App Check failed |
| `VALIDATION_FAILED` | 422 | | `device.id` differs from `X-Device-Id`, or another field is invalid |

Steps:

1. Guards: App Check, then the verify request limit.
2. Check that `device.id` equals `X-Device-Id`.
3. Parse the phone and compute `phone_hash`.
4. If `otp:v2:lock:{phone_hash}:{device_id}` exists, answer `AUTH_OTP_LOCKED` with the remaining TTL.
5. Check the code in one Valkey script, so two requests cannot both pass. Node computes `HMAC-SHA256(OTP_HMAC_KEY, phone_e164 + ":" + code)` and passes it in. The script then:
   - No `otp:{phone_hash}`: returns `AUTH_OTP_EXPIRED`.
   - The two values are equal: deletes the code (single use) and `otp:v2:fail:{phone_hash}:{device_id}`, and continues.
   - They differ: increments `otp:v2:fail:{phone_hash}:{device_id}` (900 s from the first wrong code). Below 5: returns `AUTH_OTP_INVALID` with `attempts_left = 5 - count`. At 5: deletes the code, sets `otp:v2:lock:{phone_hash}:{device_id}` for 900 s and returns `AUTH_OTP_LOCKED`.
6. In one database transaction:
   - Find the user by `phone_hash`, or create one with `INSERT ... ON CONFLICT`: status ACTIVE, role USER, `onboarding_step` GENDER. `is_new_user` is true only when this call created the row.
   - Upsert `devices` on `(user_id, device_id)`.
   - Call `revokeSession` for any earlier active session of this user on this device.
   - Insert the `sessions` row (`expires_at` is now plus `SESSION_MAX_AGE_S`) and the first `refresh_tokens` row. The refresh token is 256 random bits, base64url. Only its SHA-256 is stored. It expires in 30 days.
   - Insert `auth_events` (`LOGIN_SUCCESS`).
7. Sign the access token.
8. Build `session` from the user row (`architecture.md` §9.1 step 7). BANNED or SUSPENDED carries `restriction`, DELETING carries `deletion`, UNDERAGE_BLOCKED carries the status. Tokens are still issued. `AccountStatusGuard` limits what they reach.
9. Answer 200.

Two properties follow from step 5. Wrong codes are counted per phone in `otp:fail`, and a resend does not reset the count, so "send a code, try 4 guesses, send again" does not get around the lock. The comparison is a plain string comparison inside Valkey on an HMAC value, which the caller cannot choose byte by byte, so it leaks nothing a timing attack could use. `architecture.md` §9.1.1 asks for a constant-time comparison. Use `crypto.timingSafeEqual` for any HMAC comparison done in Node.

If the database fails after the code was consumed, the answer is 503 and the user asks for a new code. That is better than leaving a used code valid.

### 6.9 `POST /v1/auth/refresh`

Body `{ "refresh_token": "..." }`. Response 200 `{ access_token, refresh_token, token_type, expires_in }`. A public route that needs App Check, like the other public auth routes. The token is the proof of identity.

1. Look up the presented token's hash to identify its session. For an unknown token return 401 `AUTH_UNAUTHENTICATED`. Start a transaction and lock the session row first. Every refresh and revocation path takes this same lock before changing the token family.
2. Under the lock, reread the presented token and the family's current token. The current token has both `rotated_at` and `revoked_at` null. Check expiry using the time after acquiring the lock. An expired token or an expired or revoked session returns 401. A missing user returns 401.
3. Check `X-Device-Id` against the session's device. For a mismatch, record `DEVICE_MISMATCH`, commit and return 401 `AUTH_DEVICE_MISMATCH`.
4. For normal rotation the presented token must be the current token. Set its `rotated_at` before inserting the replacement.
5. For grace, **all** of these must hold: the presented token was rotated and has never been revoked, its `grace_used_at` is null, the elapsed time since rotation is less than `REFRESH_GRACE_S`, and the current token is unexpired and has `parent_id` equal to the presented token's ID. Mark grace used and revoke that current child before inserting its replacement. Record `REFRESH_GRACE`.
6. Any other reuse of a rotated or revoked token revokes the session and its token family. Persist `REFRESH_REUSE` and the revocation before returning 401. An HTTP error must not roll back that transaction.
7. On either successful path insert one replacement with `parent_id` equal to the presented token's ID. Its expiry is the earlier of 30 days from now and `sessions.expires_at`. Update `last_used_at` and commit before returning the new token pair.

The grace window answers T-20 with a proposal: only the latest rotated token, only once, only for 30 seconds. At most one live token exists per session at any time. It matters because a response lost on a bad network would otherwise log the user out. The app also refreshes in a single flight (`architecture.md` §5.3).

The absolute limit on `sessions.expires_at` is **Proposed**. The documents say only "30 days, rotating". Without a limit, a stolen refresh token that keeps rotating never expires.

### 6.10 `POST /v1/auth/logout` and `GET /v1/auth/session`

Logout accepts `{ "refresh_token": "…" }` with the matching `X-Device-Id`. Resolve its hash to a family, lock the session, revoke the session and every refresh token, clear the device's push tokens and append the audit event. Return 204 for unknown or already revoked refresh tokens as well. This works when the access token has expired. An empty body still requires a valid bearer token; a repeated legacy bearer logout returns 401. Restricted accounts may log out. The current guard checks revocation directly in PostgreSQL; a revocation cache and socket closure are future integrations.

Refresh reuse, a new login on the same device, a ban, account deletion and an admin force-logout call the same `revokeSession`, so every path ends the access token at once.

Session: the app calls it on every launch after a refresh, and again after events such as `account.restricted`. Response 200:

```json
{
  "user": { "id": "0192f3a1-7c1e-7b52-9a0e-3d5f6c2b1a40", "nickname": "Aarav", "avatar_url": null },
  "session": {
    "status": "ACTIVE",
    "role": "USER",
    "onboarding_step": "PROFILE",
    "legal_acceptance_required": false,
    "strike_pending": false,
    "restriction": null,
    "deletion": null
  }
}
```

`onboarding_step` runs GENDER, ROLE, PROFILE, PERMISSIONS, HOST_VERIFICATION, DONE (`06A` / `LIVE_PHOTO` removed). `restriction` is `{ type, reason_category, reference_id, restricted_at, until }` for a ban or suspension. `deletion` is `{ scheduled_for, restores_left, summary }` while the account is DELETING. Maintenance and forced updates are in `GET /config`, not here.

### 6.11 Step-up: a second code before a risky action

Account deletion and withdrawals need a fresh OTP (`architecture.md` §9.12 and §9.13). Phone change and host revert need one in Grow. Both routes below are **Proposed**. They reuse the same code, hash, limits and provider as login. They differ in three ways: the route needs a signed-in user, the SMS goes to the phone stored for that user and never to a number in the request, and a correct code returns a short token for one purpose. Sending to a number the caller chooses would let anyone with an account trigger SMS to any phone, so the step-up route must not accept a phone.

1. `POST /auth/step-up/send { purpose }`. Guards: JWT, App Check. Limits: 60 s cooldown and 3 sends an hour per user and purpose (the keys in section 6.5). The code is kept in `otp:stepup:{user_id}:{purpose}`, hashed over the user id, the purpose and the phone.
2. `POST /auth/step-up/verify { purpose, code }`. The wrong-code rule is the same as login: 5 wrong codes in `otp:stepup:fail:{user_id}` lock step-up for that user for 15 minutes. A correct code inserts a `step_up_tokens` row (256 random bits, only the hash is stored, bound to the user, the session and the purpose, 5 minutes) and returns the token once.
3. The sensitive route declares `@RequireStepUp('WITHDRAWAL')`. `StepUpGuard` reads `X-Step-Up-Token` and checks the row: hash, session, purpose, not expired. A missing header answers 403 `STEP_UP_REQUIRED`. A token that is unknown, expired, for another purpose or for another session answers 403 `STEP_UP_INVALID`. A token that was already used passes only when `used_by_key` equals this request's `Idempotency-Key`.
4. The use case marks the token used in the same transaction as its own change: `UPDATE ... SET used_at = now(), used_by_key = <Idempotency-Key> WHERE used_at IS NULL`. If the command fails first, the token stays valid until it expires. A retry of a withdrawal that already succeeded passes the guard by its key and receives the stored response from the idempotency replay, instead of a 403 that would push the app to start a second withdrawal.

### 6.12 The SMS text and DLT

One English template at Launch, used for login and step-up, which keeps DLT registration to one template. A Hindi SMS would need a second template and costs more because it is Unicode. That is **Proposed**.

```text
<#> {#var#} is your Dilki verification code. It is valid for 5 minutes. Do not share it with anyone. {#var#}
```

The first variable is the code. The second is the app hash. The text must equal the registered DLT template. Whether 2Factor can fill two variables is unconfirmed (section 6.3). If it fills only the code, the app hash must be written into the template text, and each build flavor with its own hash then needs its own DLT template. The text says 5 minutes, so `OTP_TTL_S` stays 300. Change both together.

Android SMS Retriever reads the message only if it starts with `<#>`, ends with the 11-character app hash and is no longer than 140 bytes. The hash depends on the app id and the signing key. Debug, staging and the Play-signed production builds each have their own, so the hash is a per-environment setting (`ANDROID_APP_HASH`). The production app id is `in.dilki.mobile`, the app's current setting, which the owner has not yet confirmed in so many words. Work out the production hash only after that yes. iOS uses `oneTimeCode` autofill and needs no hash.

DLT registration (entity, header, template) follows `architecture.md` §9.1.2. It is not started (T-04) and takes a time nobody knows yet. Local and test work do not wait for it, because they use `FakeOtpProvider`.

### 6.13 Failure handling and cost control

| Failure | What the API does | Alert |
|---|---|---|
| Provider timeout or 5xx | 503 `AUTH_OTP_SEND_FAILED`. Preserve the code and cooldown until their expiry because delivery is uncertain. `retry_after` reflects the cooldown | Failure rate |
| Provider rejects | 503 to the app. Delete only the rejected challenge using its ID. Preserve cooldown and spend counters | Failure rate |
| Provider says success and no SMS arrives | The user resends after the cooldown. The delivery report, or a poll, marks the message FAILED | Delivery rate under its threshold |
| Valkey down | Send and verify answer 503 `SERVICE_UNAVAILABLE`, and `JwtAuthGuard` fails closed. The limits are never skipped | Page |
| A send cap is reached | 503 `AUTH_OTP_SEND_FAILED` with `retry_after` set to the seconds until the cap window resets. Someone can use up a cap to stop new logins, so the hourly cap limits the damage to one hour, and the page goes out at once. Raising a cap is a config change | Page |
| A second provider exists | `FallbackOtpProvider` sends the same code through the second one | Failure rate of the first |

The delivery rate threshold is set after the first week of real data.

SMS pumping is the main cost risk. Someone who triggers sends to numbers they control costs one SMS each. The controls, from `architecture.md` §9.1.1 and §14:

1. `+91` only, and the 6 to 9 prefix rule.
2. App Check on the public auth routes, with limited-use (replay-protected) tokens on send and verify when the SDK supports them, because a device id is a free text header that a bot can rotate. Plus the cooldown and the phone, IP and device limits.
3. A global hourly cap and a daily cap (`OTP_HOURLY_SEND_CAP`, `OTP_DAILY_SEND_CAP`). An alert fires at 80 percent and sending stops at 100 percent. Set them at launch to a small multiple of the expected hourly and daily logins.
4. An alert on the ratio of sends to successful logins over an hour. Many sends and few logins is the signature of pumping.
5. A counter per number prefix (the first 6 digits of the 10-digit number). An alert when one prefix passes a threshold in an hour, and a deny-list of prefixes (config) that blocks sends from a prefix once abuse is confirmed. A prefix over a higher threshold is added to the deny-list automatically.
6. The planning price is about 0.15 rupees an SMS (not contracted, `architecture.md` §9.1.3). One SMS per login means about 150 rupees a day for 1,000 logins. Without these controls an attacker pays nothing and we pay the same per SMS.

### 6.14 First-run call sequence

What the app calls from a clean install, so the first slices are built in an order that can be tested end to end.

| Step | Screen | Calls |
|---|---|---|
| 1 | 01 Splash | `GET /config`. If a refresh token is stored: `POST /auth/refresh`, then `GET /auth/session` |
| 2 | 02 Phone | `POST /auth/otp/send` |
| 3 | 03 Code | `POST /auth/otp/verify`, then `POST /devices` |
| 4 | 03A Restore | `POST /account/restore` (only when `session.status` is DELETING) |
| 5 | 04 Gender | `POST /users/gender` |
| 6 | 05 Role | `PATCH /users/me` with `intended_role` |
| 7 | 06 Profile | `POST /uploads/sign`, a direct upload, `POST /uploads/{id}/complete`, then `media.status` or `GET /uploads/{id}`, then `POST /users/profile` |
| 8 | 68 Legal | `GET /legal/{type}`, `POST /legal/accept` |
| 9 | 12 Permissions | `POST /devices` with the push tokens |
| 10 | 13 Home | `GET /hosts`, `GET /wallet`, then the socket |

A host continues from step 6 to screens 07 to 11A (section 2.6).

### 6.15 Tests for the login slice

Run against real PostgreSQL and Valkey from the local stack (`make stack-up`), with `FakeOtpProvider`. No test needs the internet.

1. Send and verify, new user: `is_new_user` is true, `onboarding_step` is GENDER.
2. Send and verify, returning user: `is_new_user` is false.
3. A wrong code: `attempts_left` counts 4, 3, 2, 1. The fifth wrong code locks. Sending is blocked while locked. The lock ends after 900 s.
4. Four wrong codes, then a resend, then four more: the lock still applies at the fifth wrong code in the window.
5. A used code, an expired code and a never-sent code all answer `AUTH_OTP_EXPIRED`.
6. Two verify requests at the same time with the right code: exactly one succeeds.
7. A new code replaces the old one, and the old one stops working.
8. The doubling cooldown, and the per-phone, per-IP and per-device hourly limits. A request from a limited IP does not use up the phone's budget.
9. The send answer is identical in shape for a new, an existing, a banned and a deny-listed number, and a deny-listed number answers a later verify with `AUTH_OTP_INVALID`. Timing for the deny-listed number stays within a set tolerance of the others.
10. The code and the full phone number appear in no log line and no `auth_events` row.
11. A lost refresh response allows one retry of the immediate predecessor inside the grace window. Its first successor becomes revoked. A second retry or a retry at the expiry boundary revokes the session and closes the socket.
12. Two refreshes of one token at the same time: one rotates normally, the other takes the grace path or is rejected, and the session never holds two live tokens.
13. Logout makes the access token fail at once (revocation list) and the refresh token fail. After a Valkey flush the revoked access token still fails, because the guard rebuilds the set from PostgreSQL.
14. A banned user can log in, `GET /auth/session` shows the restriction, and every other route answers `ACCOUNT_RESTRICTED`.
15. Boot fails when the fake provider or test numbers are set with `APP_ENV=production`, when `APP_CHECK_MODE` is `off` in production, or when the 2Factor base URL is not `https`.
16. The step-up token works once, only for its purpose and only in its session. A retry of the withdrawal with the same `Idempotency-Key` after the token was used replays the stored response.
17. A session past `SESSION_MAX_AGE_S` cannot refresh.
18. The generated OpenAPI file lists every error code above on the right operation.
19. Rotate twice within the grace window. Present the original token while its grandchild is current. Expect 401, committed family revocation and zero current tokens.
20. Race rotation of the current token against a grace retry of its parent, using independent database connections. The result must match one serial ordering. Verify the partial unique index, the committed family state and the absence of usable tokens after revocation.

---

## 7. Rules the endpoints enforce

These business rules come from `architecture.md` §9 and the PRD. Each belongs to one module's use cases, so it is written once and tested at the endpoint that carries it. A value marked "config" comes from `remote_config` and can change without a release.

| Area | Rule | Where it shows up |
|---|---|---|
| Calls | At most one active call per host and one per caller. Two partial unique indexes enforce it | `POST /calls`: `CALL_HOST_BUSY`, `CALL_ALREADY_ACTIVE` |
| Calls | The caller's balance must cover one minute at the host's current rate | `POST /calls`: `CALL_INSUFFICIENT_BALANCE` |
| Calls | The rate and the commission are copied onto the call when it is created. A later rate change does not touch a running call | `PUT /host/profile` |
| Calls | Ringing ends after 30 s as MISSED with no charge. Three missed calls in a row take the host offline | `call.ended`, `presence.update` |
| Calls | Billing starts when both sides are in the room. No media within 15 s means FAILED with no charge | `POST /webhooks/livekit` |
| Calls | Each minute is charged at its start. The host gets `floor(rate x (1 - commission))`. The platform gets the remainder | `billing.tick`, ledger |
| Calls | Fewer than 2 minutes left sends `balance.low`. When the balance cannot cover the next minute, a 15 s grace starts. After it the call ends as `BALANCE_EXHAUSTED` | `balance.low`, `call.ended` |
| Calls | A participant who leaves has 10 s to rejoin before the call ends | `POST /webhooks/livekit` |
| Matching | The invite timeout is config. The PRD says 30 s, and meeting the "route within 10 s" target needs a shorter value. The search stops at 30 s. The same host is not matched again for 60 s | `POST /match/start`, `match.failed` |
| Presence | Going online needs a verified host, accepted terms, languages, permissions, and at least Voice or Video on (chat-only is open, `PRD.md` §16 #11). 45 s without a ping means offline | `POST /host/availability`: `HOST_NOT_READY` |
| Uploads | The purpose table limits size and type. 20 signed URLs an hour. Magic bytes are checked and EXIF is stripped. Nothing is visible before moderation approves it | `POST /uploads/sign`, `GET /uploads/{id}` |
| Host verification | 5 attempts a day and 3 rejections in 30 days. The review target is 2 hours for video and up to 24 hours for voice (voice is Retain). Video is deleted seven elapsed days after either review decision; `purged_at` confirms physical deletion. Pending reviews remain available; unsubmitted uploads expire after 24 hours. See ADR-0004 | `POST /host/verification`: `HOST_VERIFICATION_LIMIT` |
| Wallet | A store transaction credits once (unique platform and transaction id). A refund reverses the credit. A negative balance blocks calls until it is cleared. A purchase pending over 30 minutes raises an alert | `POST /wallet/purchase/verify`, webhooks |
| Chat | The first messages of the day to one host are free, then they cost diamonds. The count, the price and the host share are config, and the PRD still has two free counts, 3 and 10 (`PRD.md` §16 #2, #4 to #6). A request expires after 7 days. Paid messages sent while a request is pending are held in escrow, released on accept and refunded on decline or expiry. That is the proposed default of `PRD.md` §16 #19 and is not decided. Contact details are masked | `POST /chats/{id}/messages` |
| Payouts | Needs KYC VERIFIED, a balance of at least the minimum, a payout method older than the 7-day edit cooldown, the payout hold if one is configured (T-22), and a step-up token. The second admin approves | `POST /host/withdrawals` |
| Account | Deletion starts a 14-day grace. Reminders go out on days 7 and 13. A restore is allowed 3 times in 12 months. After 14 days personal data is anonymized and financial records stay, anonymized | `POST /account/delete`, `POST /account/restore` |
| Profile | The nickname has at most 20 characters from letters, digits, spaces, underscore and Devanagari, with no contact details or profanity, and need not be unique (PRD screen 06). Profile Setup collects 1 to 5 known languages; the API accepts omission for older clients. Age 18 or older, calculated in UTC. Gender cannot change. Under 18 stores a salted hash of phone, device and birth date for 12 months | `POST /users/profile`, `POST /users/gender` |
| Safety | Implemented report/block behavior remains intact. The non-payout completion adds audited owner-issued WARNING/NONE notices with explicit expiry and acknowledgement gates; expired/reversed notices cease blocking. The older three-strike ladder, 90-day default and `AccountStatusService` penalty writer remain proposed future policy, pending Trust and Safety decisions. No numbered penalty or automatic suspension is activated | `POST /reports`, `POST /strikes/{id}/ack` |
| Notifications | Verification, payout and safety messages cannot be turned off | `PUT /notification-preferences` |

---

## 8. Where this guide differs from the documents

This table lists every change, with the reason. Nothing here is final until the team agrees.

| # | The documents say | This guide says | Why |
|---|---|---|---|
| 1 | A `/healthz` route (`architecture.md` §13 and §15) | `GET /v1/health/live` and `GET /v1/health/ready` | `backend-and-portability.md` §2 rule 10 names the new routes. Splitting liveness from readiness (this guide's reason) keeps a database outage from restarting the process |
| 2 | Error body `{ "error": { code, message, retry_after } }` (`architecture.md` §7.1) | The same nesting, plus `request_id` and `details` inside `error` | Additive. A user can quote the request id, and field errors need a place |
| 3 | `DELETE /blocks` with no id (`architecture.md` §7.3, `PRD.md` §15) | `DELETE /blocks/{user_id}` | A delete must say what it deletes |
| 4 | Examples with lowercase option values: `purpose: "avatar"` (`architecture.md` §9.2), `role: "violator"` and `action: "blur"` (§9.8) | `AVATAR`, `VIOLATOR`, `BLUR`: every enum value is `UPPER_SNAKE_CASE` | One rule for the generated Dart and TypeScript enums. Statuses and codes are already upper case |
| 5 | The UI plan proposes reusing OTP send and verify with a `purpose` (UI-B10). `architecture.md` §9.12 and §9.13 say only "OTP re-auth" | Separate `POST /auth/step-up/send` and `/verify` that share the OTP service | The login send route is public and takes a phone from the body. Step-up must be signed in and must never take a phone, or it becomes a way to send SMS to anyone |
| 6 | One `refresh_hash` on `sessions` (`architecture.md` §10), with a `family_id` (§9.1 step 8) | A `refresh_tokens` table, one row per token. The session id is the family | Detecting reuse of an old token needs the family's history. One column only knows the current token |
| 7 | Access token claims `sub`, `role`, `status`, `device_id`, `aud` (`architecture.md` §9.1) | Adds `sid`, `iss`, `iat`, `exp` | `sid` lets logout and bans end a token at once |
| 8 | `POST /auth/phone/exchange` in the Launch REST map (`architecture.md` §7.3). Development uses Firebase Phone Auth with the Auth Emulator (`adr/memory.md`, T-18) | Not built. Development uses `FakeOtpProvider` | Mode A is development only, and `FakeOtpProvider` makes Firebase unnecessary for local work. This reverses the recorded development choice, so the team should confirm it and close T-18 for auth |
| 9 | A distinct "blocked or banned number" error on send (PRD screen 02) | One uniform answer. Banned users see their status after a correct code | `architecture.md` §9.1.1 and T-11. Proposal, not decided |
| 10 | Firebase test numbers as the local OTP fake (`backend-and-portability.md` §2 rule 4, which also writes the provider as 2factor.com) | `FakeOtpProvider` with test numbers. The provider's address is 2factor.in | No Firebase project, no network. The sources in section 6.3 all use 2factor.in |
| 11 | "Cursor-based" lists only (`architecture.md` §7.1) | `{ items, next_cursor }`, with `unread_total` as the one extra on `GET /chats` | The shape was open |
| 12 | Validation errors not specified. NestJS defaults to 400 | 400 for an unparsable request. 422 with `details.fields` for invalid values | Separates "could not read it" from "read it and it is wrong" |
| 13 | The first chat message creates the thread (`architecture.md` §9.10), but the path needs a thread id | `POST /chats` opens a thread first | The first message has no id to put in the path |
| 14 | `PRD.md` §15 gives `DELETE /hosts/{id}/favorite` no phase. Its screen 43 is Retain | Build it at Launch | The heart on Launch screen 16 toggles it |
| 15 | `PRD.md` §15 gives `GET /notifications` no phase. Screen 44 is Retain. `launch_phase.md` §2.5 covers it with a System Notices tab in screen 27 | Build it at Launch | Launch screen 27 has the System Notices tab, and a tab needs a feed |
| 16 | `GET /banners` is Grow | Banners come inside `GET /config` at Launch | Screen 13 shows a carousel and the banner admin module is Grow |
| 17 | The moderation service posts with Cloud Run OIDC (`architecture.md` §9.8) | A service credential, to be decided once T-35 settles where the service runs | `backend-and-portability.md` replaces Cloud Run for the backend. Moderation hosting is still open |
| 18 | `architecture.md` names Drizzle, pg-boss and Redis | Prisma, BullMQ and Valkey, from the newer document | `backend-and-portability.md` §1 and §4. `architecture.md` says the newer document replaces it in part |
| 19 | The attempt count sits inside `otp:{phoneHash}` (`architecture.md` §10.4) | Wrong codes are counted in `otp:v2:fail:{phone_hash}:{device_id}`, which a new code does not reset | A resend replaces the code, so a count kept inside it would reset and "send, try 4, send again" would get around the lock |
| 20 | A constant-time HMAC comparison (`architecture.md` §9.1.1) | The comparison runs inside the Valkey script, on a value the caller cannot choose | The check, the count and the delete must be one atomic step. A script cannot call Node's `timingSafeEqual`, and an HMAC the caller cannot choose leaks nothing to a timing attack |
| 21 | A fixed 60 s resend cooldown (`architecture.md` §9.1.1). "Exponential backoff" (PRD screen 02) | A cooldown that starts at 60 s and doubles with each send in the hour | Meets both texts. The first resend is 60 s |
| 22 | Refresh tokens last 30 days and rotate (`architecture.md` §9.1) | The same, with an absolute session limit (180 days, **Proposed**) | A stolen token that keeps rotating would never expire |

---

## 9. Open questions

| # | Question | What it blocks | Proposed default |
|---|---|---|---|
| 1 | Banned or blocked number on the send screen (T-11) | The final shape of `POST /auth/otp/send` and the screen 02 frame | Uniform answer. Status shown after a correct code. Deny-listed numbers get no SMS |
| 2 | Refresh grace window (T-20) | `POST /auth/refresh` | 30 s, latest rotated token only |
| 3 | SMS provider and DLT registration (T-04, T-05). The owner asked for 2Factor on 24 Nov 2026, but `tasks.md` T-05 still shows the provider as open, and DLT is not started. The PRD also wants a second provider on failure (screen 02), and no task tracks it. Section 6.3 lists what is unconfirmed | Real SMS in staging and production. It does not block the local build | Build the adapter against the confirmed items, keep `FakeOtpProvider` for everything else, and record the provider in T-05 |
| 4 | App Check ramp (T-30) | When `AUTH_APP_CHECK_FAILED` can be returned | A setting `APP_CHECK_MODE` with `off`, `monitor` and `enforce`. Local is `off` |
| 5 | The production app id `in.dilki.mobile` needs the owner's yes before the first store upload | The Android app hash for the SMS, App Check registration | Keep it. Work out hashes after the yes |
| 6 | Can a host also call as a user (`PRD.md` §16 #9) | The `Who` column of calls, wallet, discovery and favorites | No default. The PRD says "Decision needed". Until then the user routes are for the USER role, and `last_mode` on `PATCH /users/me` is stored but does not change the role |
| 7 | Can a host go online with chat only (`PRD.md` §16 #11) | `POST /host/availability` readiness check | Decision needed |
| 8 | Who issues the verification script: the server (`GET /verification/challenge`, PRD screen 08) or the device (`architecture.md` §9.3 says only "randomized prompts") | Two Proposed routes and `challenge_id` | Server-issued, because a replayed video must fail |
| 9 | The phase moves in section 8 rows 14 and 15 (favorite removal and the notifications feed at Launch) | The Launch endpoint count | Accept both |
| 10 | Absolute session lifetime. The documents say only "30 days, rotating" | `POST /auth/refresh` | 180 days (`SESSION_MAX_AGE_S`), then a new login |
| 11 | Moderation service credential. It depends on T-35, where the service runs | `POST /internal/moderation/events` | A shared secret on a private network |
| 12 | Admin route names | Section 2.19 | Lock when the admin screens are designed |
| 13 | Gift catalog and the Retain event shapes | Section 2.10, 2.20 | Design in the Retain phase |
| 14 | A per-phone send limit lets anyone use up a victim's 5 sends an hour and keep that person from logging in for that hour | `POST /auth/otp/send` | Accept it for Launch. IP and device limits and App Check come first, so the attacker needs many devices. Watch the rate in production |

---

## 10. Done means

An endpoint is finished when all of these are true:

- [ ] Its row exists in section 2 and matches the code. A change to the row is in the same pull request.
- [ ] The DTOs whitelist and bound every field (section 3.3).
- [ ] The guards are explicit: `@Public()`, `@Roles(...)`, `@AllowStatus(...)`, `@RequireStepUp(...)` as needed.
- [ ] Every error code is in the OpenAPI file and uses the envelope.
- [ ] A pattern M endpoint reads `Idempotency-Key` and, when diamonds move, posts a ledger journal in the same transaction.
- [ ] Ownership is tested: user B asking for user A's id gets 404.
- [ ] The tests of its pattern in section 4 exist and pass.
- [ ] No secret, token, code or full phone number reaches a log.
- [ ] The OpenAPI file is regenerated and committed. Spectral and the breaking-change check pass. The Dart client is regenerated.
- [ ] A new limit or threshold is a config value, not a constant.

---

## Appendix A. The UI plan's questions

`ui_implementation_phases.md` Appendix B lists 14 UI needs. Most are not named in `architecture.md` §7.3. A few name an existing endpoint and ask the backend to confirm it covers the need. This guide uses the labels UI-B1 to UI-B14. Where each one is answered:

| Label | The UI needs | Answered in this guide |
|---|---|---|
| UI-B1 | A `state` on the profile and the list of states | The list is implemented in `GET /profile/options`. Writing `state` in `POST /users/profile` and `PATCH /users/me` belongs to later profile slices |
| UI-B2 | A server-driven language list | Implemented in `GET /profile/options` |
| UI-B3 | A live photo upload | Removed (replaced by optional avatar presets/upload on screen 06; see reconciliation note below) |
| UI-B4 | Banners on screen 13 | Inside `GET /config` at Launch. `GET /banners` in Grow |
| UI-B5 | Category tabs | The `category` query parameter of `GET /hosts` |
| UI-B6 | Match options | `GET /match/options` |
| UI-B7 | Host reviews with the 5-to-1 breakdown | A summary in `GET /hosts/{id}` and `GET /hosts/{id}/reviews` |
| UI-B8 | Rate bands and limits | `rate_bands` in `GET /host/profile` and values in `GET /config` |
| UI-B9 | Host wallet summary | `GET /host/wallet` |
| UI-B10 | Step-up OTP | `POST /auth/step-up/send` and `/verify` (section 6.11). This differs from the plan's proposal (section 8 row 5) |
| UI-B11 | Safety Center and company content | `GET /content/{key}` |
| UI-B12 | Restriction details on screen 56 | `session.restriction` in `GET /auth/session` |
| UI-B13 | Unread count for the Messages badge | `unread_total` in `GET /chats` and in `message.new` |
| UI-B14 | Store price text | Bundles return product ids only. The price text comes from the store |

### Profile/avatar & permissions-to-home reconciliation (26 Nov 2026)

The implemented profile slice uses `date_of_birth`, `avatar_upload_id` and 200 `{ session }` underage routing to match the app. Upload signing uses `size_bytes` plus `sha256`, purpose AVATAR, 201 tickets with five-minute expiry, 202 completion and the documented owner status route. Avatar limits supersede the older architecture table: 5,000,000 input bytes, 100,000 output bytes, up to 512 square pixels, JPEG/PNG/static WebP only. Twenty reviewed preset IDs exist; profile options expose only the ten matching the confirmed account gender, or none before confirmation. Preset avatars use permanent public URLs; uploaded avatars use authenticated owner image routes. Eligible hosts also have an authenticated shared profile-photo route. Signed URLs authorize uploads only. PostgreSQL asset rows provide durable leased jobs in the existing worker. See the backend README for production scanner/storage setup and operational limits. Other upload purposes remain reserved.

The `06A` (`LIVE_PHOTO`) step is removed; adult `USER` accounts advance from `PROFILE` to `PERMISSIONS` (screen `12`), and `POST /v1/users/permissions` saves per-device `camera`, `microphone`, and `notifications` flags and advances `PERMISSIONS` to `DONE`. Post-onboarding bootstrap routes `GET /v1/shell/summary`, `GET /v1/home`, `GET /v1/hosts`, `GET /v1/hosts/presence`, and `GET /v1/wallet/offer` are implemented. Host discovery and shared profile-photo delivery are database-backed; wallet offers remain empty until that integration lands.
