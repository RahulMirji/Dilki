# Non payout API completion

| Field | Detail |
|---|---|
| Status | Implemented and reviewed for PR #53, 9 December 2026. Production sender/content activation remains configuration-dependent. |
| Purpose | Operate and verify the eleven previously missing non-payout operations, verified receipt export and deletion reminders. |
| Owner decisions | One PR into `dev`; warnings only; numbered penalties, payouts and live payments remain disabled. Operator/contact details are not yet available. |
| Related | [Implementation plan](../planning/non-payout-api-completion-plan.md), [API guide](api-guidelines.md), [account deletion](account-deletion.md), [notification preferences](notification-preferences.md), [delivery rules](../../rules.md). |

## API behavior

All mobile paths use `/v1` and authenticated device-bound sessions. Backend DTOs generate the committed OpenAPI and Dart transport.

| Operation | Behavior |
|---|---|
| `PUT /hosts/{id}/favorite` | Eligible host, unique account/host relationship, 204; repeated writes succeed. |
| `DELETE /hosts/{id}/favorite` | Owned removal, 204 even when already absent or the host is now hidden. Blocks remove both-direction relationships. |
| `POST /calls/{id}/rating` | USER caller, ended paid test call, at least 30 seconds of server-observed media; stars 1–5, supported tags and optional comment. Identical retry succeeds; changed second submission returns 409. Optional favorite is atomic. Friend requests are refused. |
| `GET /help/articles` | Versioned five-language categories/articles. Optional bounded `category` or `q`; locale fallback is explicit. |
| `POST /help/articles/{id}/feedback` | One current helpful/unhelpful vote per account/article, 204. |
| `GET /safety` | Reviewed India resources. Mobile includes reviewed emergency access before the first successful fetch, and scopes saved answers by account/language. |
| `GET /notices` | Owned, localized, newest-first inbox with account-bound keyset cursor. Real recharge order outcomes, verification decisions, warnings and receipt outcomes produce deduplicated notices. |
| `GET /strikes/pending` | Oldest eligible unacknowledged warning, or `{ "strike": null }`. |
| `POST /strikes/{id}/ack` | Owned, idempotent acknowledgement; 200 with the authoritative session. Other restrictions remain in place. |
| `GET /app-info` | Configured operator/contacts and existing legal links. Missing operator fails with 503 outside local/test; local/test identifies its content explicitly. |
| `POST /wallet/receipts/export` | Consumes a verified destination grant and durable idempotency key; 202 with an owned export status resource. A bodyless request is rejected. |

Profile reads now reflect real favorites and rating averages/counts. Existing in-memory rating retries are fenced to the original account. Queued receipt retries keep their grant/key across uncertain responses and temporary authentication/warning gates.

The content catalogue supports `en`, `hi`, `kn`, `ta` and `te`. India emergency resources were reviewed against the [Ministry of Home Affairs ERSS page](https://www.mha.gov.in/emergency-response-support-system-erss) and [government cyber-fraud guidance](https://www.pib.gov.in/PressReleasePage.aspx?PRID=2226441&lang=2&reg=48). Source metadata and review date live beside the backend catalogue. Future country admission must update both API selection and the bundled mobile fallback.

## Warning operations

Only `WARNING` with consequence `NONE` is supported. No automatic ladder, ranking reduction, suspension or ban is inferred. The operator supplies an explicit expiry within the next 366 days. Issuance requires an ended source call containing the target account and an audited reason.

After building the backend, run the controlled command with migration-owner credentials through the existing private environment:

```sh
node apps/backend/dist/scripts/manage-warnings.js warn <account-uuid> <call-uuid> <violation> <expiry-ISO> <reviewer> <operation-uuid> <reason>
node apps/backend/dist/scripts/manage-warnings.js reverse <strike-uuid> <reviewer> <reason>
```

Valid violations are `INAPPROPRIATE_CONTENT`, `HARASSMENT`, `FRAUD` and `IMPERSONATION`. Keep the operation UUID stable when retrying issuance. A matching retry returns the same warning; a conflicting operation is rejected. Reversal retains the original record and appends audit evidence. Runtime app credentials cannot issue/rewrite warnings or moderation audit records.

Pending warnings gate new HTTP and realtime chat admission, discovery/dashboard actions, presence and new call acceptance. Recovery routes remain available for acknowledgement, session refresh/logout, legal/Help/Safety, participant-authorized reporting and blocking, account closure/restoration, existing call media heartbeats/cleanup and payment reconciliation. A warning about a historical call does not terminate a different active call. The app preserves that call and its Safety handoff until its terminal snapshot, then opens the warning; actual account restrictions and legal gates still take precedence. Expired or reversed warnings stop blocking without requiring a worker tick. The registered maintenance job also reconciles cached account flags.

## Verified email receipts

Accounts remain phone-only. Receipt email verification is scoped to this feature and does not create an account email identity.

1. `POST /wallet/receipts/email-challenges` with `{ "email": "..." }` returns challenge ID, masked destination, 60-second resend interval and ten-minute expiry. Account, device and destination budgets each allow at most five challenges per hour.
2. `POST /wallet/receipts/email-challenges/{id}/verify` with the six-digit code returns a five-minute destination grant. Five incorrect attempts lock that challenge. Account, session and device must match.
3. `POST /wallet/receipts/export` with `destination_grant` and a UUID `Idempotency-Key` creates one durable request. Optional `from`/`to` bounds span at most 366 days; the default is the preceding 90 days. The snapshot permits at most 1,000 successful recharge orders and 400,000 bytes. At most three export requests per account/hour are accepted.
4. `GET /wallet/receipts/exports/{id}` returns owned status. `QUEUED`, `PROCESSING`, `ACCEPTED`, `EMPTY`, `FAILED`, `CANCELLED` and `REVIEW` are distinct. `ACCEPTED` means provider acceptance, not confirmed inbox delivery. `captured` comes from persisted provider evidence for an accepted local capture.

The CSV contains the original order, realm, currency, paid paise, package, diamond quantity, credited subunits, saved denomination and purchase time. It is a purchase receipt summary, not a tax invoice. Test purchases remain labeled `TEST`. Formula-like fields are quoted as text. No payout statements or fabricated GST details are generated.

Jobs commit their processing claim, attempt and uncertainty marker before provider I/O, then recheck eligibility under the account/request locks and hold those locks through a bounded send. Stable provider keys survive retries/restarts. Retries stop after five attempts or a 23-hour deduplication window; unresolved outcomes enter `REVIEW`. A later rate limit or rejection cannot erase an earlier uncertain outcome. Contact/snapshot data is cleared after a day for terminal jobs. Erasure cancels unsent jobs and removes receipt contact/snapshot data while retaining underlying financial evidence. Session removal cascades expired email challenges.

The app lets the user select an inclusive local date range of at most 366 days, initially the preceding 90 calendar days including today. It converts the selected end date to an exclusive boundary, capped at the request time, and preserves those exact timestamps with the grant/key when retrying. The app can reopen its most recent export status during the account session and start another export after a definite terminal outcome. `REVIEW` does not offer an immediate duplicate-send path. Destination grants and uncertain request recovery are currently held in memory; force-closing the process does not promise recovery of that temporary client state. Server-side jobs remain durable.

## Outbound configuration

No real environment file is changed by this PR. Outbound delivery defaults to disabled, independently of payment configuration.

| Setting | Use |
|---|---|
| `OUTBOUND_DELIVERY_MODE=disabled` | Default; configured-but-disabled senders cannot send. Missing delivery remains visible as failure. |
| `OUTBOUND_DELIVERY_MODE=capture` | Local/test only; records messages in memory for tests. Staging/production refuse this mode. |
| `OUTBOUND_DELIVERY_MODE=provider` | Explicitly enables configured transactional email/SMS adapters. This does not enable Razorpay or payouts. |
| `RESEND_API_KEY`, `RECEIPT_EMAIL_FROM` | Existing email provider credential and a separately verified receipt sender. Admin OTP template/sender remains separate. |
| `TRANSACTIONAL_SMS_URL`, `TRANSACTIONAL_SMS_KEY` | Approved HTTPS transactional gateway implementing the contract below. |
| `TRANSACTIONAL_SMS_ENTITY_ID`, `DELETION_SMS_TEMPLATE_ID` | Approved entity/template identifiers for non-OTP deletion reminders. |
| `DILKI_OPERATOR_NAME` | Real operator identity before production About activation. |
| `DILKI_SUPPORT_EMAIL`, `DILKI_GRIEVANCE_EMAIL` | Working approved contacts; absent optional rows stay hidden. |
| `DILKI_LATEST_VERSION`, `DILKI_LICENCES_URL` | Optional real release version and HTTPS licence destination. |

The SMS gateway accepts authenticated `POST` with `Idempotency-Key`, `to`, `template_id`, `entity_id`, purpose `ACCOUNT_DELETION_REMINDER` and `variables.delete_at`; it returns JSON `{ "id": "provider-message-id" }` on acceptance. Confirm that this contract and deduplication are supported before configuring a real provider. The existing login OTP endpoint/template is never used for reminder prose. Provider errors and logs never expose credentials, codes or message destinations.

Production delivery acceptance still needs a verified email sender and authorized mailbox, an approved transactional SMS gateway/template and observed provider evidence. Capture tests do not establish real delivery. Operator and support/grievance details remain pending the owner's follow-up.

## Deletion reminders

The worker schedules request-specific day-7/day-13 SMS reminders using persisted `requested_at` and the actual deadline. Deletion already revokes push destinations; no tokens/sessions are retained to make reminders possible.

Each `(deletion_request_id, reminder_day, channel)` has one durable delivery. Workers claim in account/request/delivery lock order and recheck status immediately before dispatch. A restart sends only the latest applicable reminder before the deadline. Restore cancels pending work for the exact old request; a later deletion gets a new schedule. Requests past their deadline do not send, even when erasure is deferred.

Provider acceptance, failure, retry, supersession, cancellation, expiration and ambiguous `REVIEW` remain inspectable in `deletion_reminder_deliveries`. Accepted message IDs are evidence of provider acceptance, not handset delivery. Never reset a `REVIEW` row for a blind resend. An authorized operator may requeue a definitively rejected/configuration-failed row only while its request remains eligible and within its retry window; preserve the original row and provider key. Otherwise wait for the next eligible scheduled reminder or use the provider's documented reconciliation process.

## Migration and verification

Migration `202612080003_non_payout_completion` adds feature tables, constraints, restricted grants, transactional notice producers, restore cancellation and the existing erasure function's additional cleanup. It does not rewrite applied migration files or financial journals. Deploy the additive migration before the new API/worker image. Keep additive tables/evidence if rolling application code back.

Validation covers disposable PostgreSQL migrations, API authorization and generated routes, ownership/retry races, warning expiry/reversal, preserved active calls, realtime admission, receipt snapshots, competing workers, reminder clock boundaries, actual worker startup and mobile recovery flows. Run the full backend suite, generated contract freshness, the full clean mobile gate, dependency audit and repository checks before merging.

The original workspace retains twelve unrelated unfinished paths, including known failing test/mock work. Validate the PR candidate without those files and report that distinction. Never discard their bytes to make the original folder's analysis pass.

No live payment activation, payout workflow, production deployment, APK build or device installation is implied by a passing PR gate. A later APK handoff must use the repository's enforced ARM64 profile build and exact 50,000,000-byte limit. Physical media acceptance remains separate from API/capture evidence.

## Verification record for 8 December 2026

| Check | Observed result |
|---|---|
| `pnpm backend:test` on Node 24 | 409 passed, including the registered worker module, competing sends, warning/realtime gates and active-call preservation. |
| `make mobile-check` in the clean candidate clone | Localization freshness, privacy contracts, analysis, content gate and 1,881 tests passed. 436 image-reference checks skipped because reference PNGs are absent. The receipt flow also passes at 320px with enlarged text in every supported language. |
| `make check` | Documentation, vocabulary, shell, Compose, workflow lint and secret scanning passed. |
| `pnpm audit --prod --audit-level high` | No known vulnerabilities reported. |
| Standalone contract generation | Ran twice against a separately migrated disposable database; OpenAPI and Dart hashes matched. The generated mobile/webhook operation count is 119. |
| Populated upgrade | Applied all prior migrations, created a test account/device/session/refresh family, positive balance, balanced journal/lines and successful purchase; applying the new migration left their row hashes unchanged. |
| Preservation | All twelve original unfinished files match their pre-task SHA-256 hashes and are excluded from the PR. |

The existing application database, account sessions, private environment and published APK were not replaced. Real sender delivery, production operator/contact content, deployment and physical-device acceptance remain outside this verification record.

## PR #53 review verification — 9 December 2026

The final review corrected blank local operator names, receipt date-range selection and retry snapshots, favorite controls before choosing stars, and warning-safe active-call recovery. Participant-authorized report/block actions remain available while new interactions are gated. Delivery workers now persist claims before provider I/O and retain earlier uncertainty through later rejection, exhaustion or a rolled-back completion.

The full backend suite passed **413 tests**. The full clean mobile gate passed **1,887 tests**, localization/privacy/analysis/content checks, with **436 image-reference checks skipped** because reference PNGs are absent. Regression proof includes historical receipt selection through the real date picker, exact range/key retries, warning routing through terminal call recovery, continued media heartbeats, report/block recovery, competing workers and simulated loss after provider acceptance. Repository checks, contract freshness and the production dependency audit passed. All twelve unfinished paths still match their original hashes and remain excluded.
