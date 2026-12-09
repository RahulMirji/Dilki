# Non payout API completion plan

| Field | Detail |
|---|---|
| Status | Implemented for PR review, 8 December 2026. The owner confirmed eleven missing non-payout operations plus deletion reminders and subsequently selected warnings only. See the [implementation record](../engineering/non-payout-api-completion.md) for final behavior and activation gates. |
| Purpose | Complete the existing mobile flows with durable backend behavior and prove them before starting host payouts with Razorpay X. |
| PR target | One draft PR into freshly verified `dev`, proposed branch `codex/non-payout-api-completion`. Use separate commits for the implementation slices below. |
| Baseline | Local `feature/payouts` HEAD and remote `dev` both resolve to `cbb2c19a15af1a3ed10f4cd8dc42412586e6761e`, verified on 8 December 2026. The local branch has twelve unrelated modified or untracked files. |
| Related | [API guidelines](../engineering/api-guidelines.md), [branch context](../engineering/branch-context.md), [account deletion](../engineering/account-deletion.md), [notification preferences](../engineering/notification-preferences.md), [launch backlog](launch-pending-features.md), [mobile delivery rules](../../rules.md). |

The PR completes eleven operations already called by the mobile app, plus day-7 and day-13 deletion reminders. It includes the supporting persistence, event producers, worker registration, mobile changes and delivery configuration needed to make those operations useful. An endpoint returning an empty object without its underlying workflow does not count as completion.

## Confirmed scope

| Area | Operations | Count |
|---|---|---:|
| Favorites | `PUT /hosts/:id/favorite`, `DELETE /hosts/:id/favorite` | 2 |
| Call ratings | `POST /calls/:id/rating` | 1 |
| Help | `GET /help/articles`, `POST /help/articles/:id/feedback` | 2 |
| Safety resources | `GET /safety` | 1 |
| System notices | `GET /notices` | 1 |
| Account strikes | `GET /strikes/pending`, `POST /strikes/:id/ack` | 2 |
| About | `GET /app-info` | 1 |
| Email receipts | `POST /wallet/receipts/export` | 1 |
| Total | All mobile paths are relative to the backend's `/v1` prefix. | **11** |

Deletion reminders are worker behavior, not another mobile API operation. Secure receipt delivery also needs the three supporting operations described under email receipts; these are additional to the eleven audited gaps.

The owner explicitly deferred live Razorpay payments and the scaffolded gifts, referrals, disputes and support-ticket modules. Also excluded: financial KYC, payout methods, withdrawals, withdrawal OTP, payout history, Razorpay X integration, provider refunds, dedicated favorites/friends/reviews screens, a full content-management console, broadcast campaigns and a new automated moderation service. Existing host video verification remains separate from financial KYC.

## Verified implementation gaps

| Existing code | Consequence for implementation |
|---|---|
| [Application module](../../apps/backend/src/app.module.ts) imports Safety and notification preferences, but not Help or Relationships. | Add providers and controllers deliberately. Importing the empty scaffold modules is insufficient. |
| Help and Relationships module/controller/use-case files are empty. Strike list/ack and deletion-reminder job files are also empty. | Implement complete slices rather than assuming these files contain reusable logic. |
| [Discovery presenter](../../apps/backend/src/modules/discovery/application/list-hosts.use-case.ts) returns `favorite: false`, `favorite_enabled: false` and null ratings. | Writes must feed the existing profile and discovery reads. Otherwise the UI remains disabled or resets after reload. |
| [Call service](../../apps/backend/src/modules/calls/application/calls.service.ts) returns `rateable: false`. The mobile local-call path builds its own unrateable non-billable summary. | Enable only genuinely eligible completed paid calls. Preserve non-billable test behavior and existing money summaries. |
| [Rating payload](../../apps/mobile/lib/features/calls/data/calls_models.dart) includes `add_friend` and `add_favorite`. | Implement the favorite side effect. Keep the unsupported friend action unavailable instead of accepting a silent no-op. |
| [Account status guard](../../apps/backend/src/platform/auth/account-status.guard.ts) checks status but not `strike_pending`. | Completing strikes requires server enforcement and a recovery allowlist, not only a mobile interstitial. |
| [Notification module](../../apps/backend/src/modules/notifications/notifications.module.ts) implements preferences only. | Build a real notice store and event producers while preserving preferences. Notices and push delivery are different concerns. |
| [Wallet outbox delivery](../../apps/backend/src/modules/wallet/application/wallet.service.ts) currently consumes every pending outbox row as a chat event. | Never add email/SMS jobs to this unfiltered consumer. Narrow its event types or use separately owned delivery tables. |
| [User schema](../../apps/backend/prisma/schema.prisma) has phone identity but no email address. The [export action](../../apps/mobile/lib/features/wallet/transactions/transactions_screen.dart) sends no destination and immediately says receipts were sent. | Add destination verification and truthful queued/failed status. A backend-only POST cannot safely complete this flow. |
| [Account deletion](../engineering/account-deletion.md) revokes sessions and push destinations immediately. The existing SMS adapter sends OTPs only. | Use an approved non-OTP transactional SMS route for reminders. Do not retain push tokens or misuse the OTP template. |
| [Admin email adapter](../../apps/backend/src/modules/admin-access/infrastructure/admin-email.ts) already uses Resend. | Reuse that provider's transport conventions with a separate receipt sender/template. Do not expose admin OTP behavior to mobile accounts. |

The user's live 404 audit is the starting evidence. This planning pass inspected source and verified remote branch tips; it did not repeat authenticated live requests or build the app. Implementation must inventory the deployed routes again before rollout.

## Implementation rules

1. Keep DTOs and behavior in the owning backend modules. Expose cross-module behavior through `index.ts`. Reuse existing database, auth, block, call, storage, language-negotiation and worker seams.
2. Generate OpenAPI and Dart transport from backend DTOs. The mobile mock API remains illustrative; preserve its unrelated unfinished files.
3. Use additive migrations. Define foreign keys, uniqueness, indexes, runtime grants and retention in the same slice. Never rewrite applied migrations, financial journals or commercial snapshots.
4. Bind authorization to the authenticated account. Validate UUIDs, enums, body sizes, pagination and retry keys. Return the existing typed error envelope with useful retry behavior.
5. Keep new content and UI strings aligned with `en`, `hi`, `kn`, `ta` and `te`. Reuse `preferredLanguage`; define English fallback explicitly. Do not silently label English content as a translated response.
6. Include deletion handling for every new account-owned table and external artifact. Preserve required financial and safety evidence with minimized personal data.
7. Keep this one concern: complete the existing non-payout flows. Do not activate live payment credentials or expose unfinished payout actions.

## Help Safety and About content

Use a versioned backend-owned content catalogue for this PR. Keep stable article/category IDs and validated localized records in source; changes receive normal code review. A new CMS, dynamic publishing service and admin content editor are unnecessary for the agreed scope. Legal text continues to use the existing legal-document system.

### Help contracts and behavior

- `GET /help/articles` returns `{ categories, articles }`, matching the current parser. Category rows contain `id`, `title`, `icon`; article rows contain `id`, `category`, `question`, `answer`.
- Preserve the existing three modes: home questions, `category=<id>`, and `q=<text>`. Bound search length and returned rows. Define deterministic ordering, empty results and unknown-category errors.
- `POST /help/articles/:id/feedback` accepts `{ helpful: boolean }`. Persist one current vote per account and stable article ID; repeat submissions replace that vote rather than inflating counts. Unknown articles return a typed 404.
- Keep current cached home/category behavior and uncached searches. Include locale and catalogue version in cache identity or invalidate incompatible saved data. Never save a failed contract response.
- Ship useful articles reflecting current behavior: calling, recharge history, safety/reporting, account restoration, and the fact that withdrawals remain unavailable. Support/contact links must lead somewhere real.

### Safety contract and behavior

- `GET /safety` returns `{ region, helplines: [{ kind, label, number }], note? }`. Preserve the `EMERGENCY` and `HELPLINE` enum values.
- Select resources from the supported account country, not IP geolocation or the chosen UI language. Current phone eligibility is India; unsupported countries must never receive silently substituted numbers.
- Check emergency resources against authoritative sources during implementation. Store source URL, review date and country with catalogue metadata. Do not ship sample numbers as vetted resources.
- Preserve dialer handoff, cached emergency access, malformed-row tolerance and cache clearing/account-country scoping. For first-launch offline access, bundle the reviewed emergency resource for the known supported country. Unsupported countries receive an explicit unavailable state instead of another country's number.
- Allow authenticated safety/legal/help recovery access where a pending strike or supported restriction would otherwise strand the user. Keep existing reporting and blocks intact.

### App information contract and behavior

- `GET /app-info` returns `company: { name }`, `legal: [{ type, title }]`, optional `support: { email }`, `grievance_officer: { email }`, `latest_version` and `licences_url`.
- Use actual operator identity and approved contacts. Resolve legal types through existing legal routes. Validate external URLs and mail destinations; omit genuinely unavailable optional fields.
- Reuse existing config for store links and version policy. Do not fabricate an update from an unrelated marketing version. Preserve the app's existing About layout.

Acceptance: all three screens load real content through registered routes, respect language fallback, preserve their existing offline behavior, and render no fixture companies, fake contacts or invented service availability. Safety additionally works offline before its first successful fetch for the supported country.

## Favorites and call ratings

### Favorites

- Persist a unique `(account_id, host_id)` relationship with timestamps. `PUT` and `DELETE` return 204 and are naturally idempotent.
- For `PUT`, resolve the host using existing discoverability/approval rules. Reject self-favoriting, nonexistent targets, blocked pairs and ineligible accounts with typed errors. Reuse the interaction lock/version rules so a concurrent block cannot leave a usable new relationship. `DELETE` removes the caller's relationship even if the host is now blocked or unpublished; an already absent relationship remains a success.
- Make profile `favorite` account-specific and `favorite_enabled` reflect real eligibility. Reloading, relogging and a second device must show the committed value.
- Blocking removes relationships between the pair and prevents new ones. Unblocking does not silently recreate them. Deletion removes account-owned favorites and invalid targets.
- Do not add online-presence alerts or a dedicated favorites screen in this PR.

### Ratings

- Persist one rating per `(call_id, rater_id)` with authoritative counterpart, stars, validated tags, optional bounded comment, request fingerprint and creation time.
- Initial eligibility follows the existing UI: the USER caller rates the HOST after an ended paid call with at least 30 seconds of server-confirmed connected media. Ringing, declined, zero-media, short and non-billable probe calls remain ineligible. Use media duration for eligibility, not rounded chargeable minutes.
- Validate integer stars 1–5 and the current tags `FRIENDLY`, `GREAT_VOICE`, `POLITE`. Store comments as text; prevent unsafe rendering and keep contact information out of public projections.
- A matching retry returns the original success. A conflicting second submission returns 409. Retries cannot increase counts or repeat relationship side effects.
- `add_favorite: true` calls the same relationship service in the rating transaction. A retry after a later explicit unfavorite must not reapply that side effect.
- Keep `add_friend` false in the client and make the Friend control unavailable. Reject legacy requests asking for the unsupported friend side effect explicitly; do not report that a friendship was created.
- Derive `summary.rateable` from the same eligibility rules and whether a rating already exists. Feed/profile averages and counts use eligible persisted host ratings. Keep unrated hosts null; do not seed fake reviews or rebuild ranking.
- Scope the existing pending-rating queue to the signed-in account and clear it on logout/account change. Keep connection failures retryable and conflicts final. Do not turn an in-memory queue into a promise of recovery after process death.

Acceptance: a qualifying ended call exposes the rating UI, submits once, updates real profile aggregates and optionally favorites the host. Cross-account writes, duplicate delivery, concurrent block, and a dropped response cannot create unauthorized data or double-count.

## Account strikes and notices

### Strike lifecycle and issuance

Add durable strike records with account, source case/call, level, violation, issue time, expiry, consequence snapshot, acknowledgement time and audited issuer identity. Keep acknowledgement separate from whether a strike still counts toward an enforced penalty.

- `GET /strikes/pending` returns `{ strike: null }` or the oldest unacknowledged notice in stable `(issued_at, id)` order. Match existing fields: `id`, `level`, `violation`, `call_at`, `expires_at`, `consequence`, optional authorized `thumbnail_url`, and numbered-strike fields when applicable.
- `POST /strikes/:id/ack` acknowledges only the caller's notice, once, and returns `{ session }` using the existing session presenter. Recompute `strike_pending` transactionally across all remaining notices. Repeated acknowledgement returns current authoritative session state.
- Add `STRIKE_ACK_REQUIRED` enforcement at the shared account-access layer. Cover direct feed/dashboard, presence, new-call, match and chat admission instead of relying on UI routing. Acknowledgement must never lift a ban, suspension or unrelated restriction.
- Maintain an explicit recovery allowlist: session refresh/read, logout, strike read/ack, legal, Help and Safety; preserve existing account restore and payment-reconciliation exceptions. Existing call termination, cleanup and financial settlement must remain reachable.
- Provide a narrow privileged operator command for issuing and reversing audited strikes against real accounts/cases. Reuse the repository's controlled operator-command pattern; do not expose a user-callable issuer or build a full moderation console.
- Apply consequences through one safety writer. Snapshot the selected policy and enforce supported consequences in the responsible access/discovery paths. Reject unsupported penalty codes rather than displaying unimplemented ranking penalties. Keep suspension, session revocation, active-call termination and chat/presence admission consistent when an actual restriction is applied.
- Register expiry maintenance in the worker and reconcile account flags on reads/acknowledgement so worker delay cannot wedge access. Define expired-unacknowledged behavior explicitly: expired notices cease blocking; retain their audit record. Reversal clears the notice/penalty it owns without erasing evidence.
- Do not create automatic strikes from unreviewed reports or a new detector. The existing report-and-block path remains functional independently.

The exact ladder, expiry and penalty durations remain policy inputs: older product text proposes three strikes and 90 days but marks the policy open. The implementation can establish the lifecycle and warning path immediately. Numbered penalties must use a published policy and real enforcement before activation; inventing an automatic ban duration is outside this plan.

### System notices

- Add account-owned notices containing `id`, `kind`, localized template/version or snapshot, `title`, `body`, source identity and `created_at`. The client currently supports only `RECHARGE`, `VERIFICATION`, `SAFETY` and `ANNOUNCEMENT`.
- `GET /notices?cursor=...` returns `{ items, next_cursor }` with stable newest-first `(created_at, id)` pagination. Scope cursors and rows to the account; bound page size. An empty inbox is valid when no event has occurred.
- Produce notices from actual recharge outcomes, host-verification decisions and strike/warning actions. Use unique source/event keys so callback, webhook, reconciliation and worker retries cannot duplicate them. New producers must share the source transaction or a properly dispatched durable outbox.
- Do not infer successful recharge from every `wallet.updated` event: that event also describes other wallet activity. Define which pending/failure/success transitions deserve notices and preserve the existing payment authority.
- Restrict the current wallet outbox consumer to its known realtime event types before adding other event consumers, or keep notice/email/SMS delivery in dedicated owned tables. Unknown event types must never be marked complete by another worker.
- Keep notices readable regardless of push preference. Push campaigns, unread counts, mark-read APIs and general broadcasts are not required by the current System Notices contract.

Acceptance: an operator can create an audited notice, the correct account receives it, direct API access enforces acknowledgement, and acknowledging multiple notices preserves all other account gates. Real payment and verification events appear once in the correct inbox.

## Email receipt export

### Necessary contract extension

Phone-only accounts cannot use the current bodyless export request safely. Add a small receipt-specific destination-verification flow; do not introduce a general account-email feature.

| Supporting operation | Proposed behavior |
|---|---|
| `POST /wallet/receipts/email-challenges` | Accept an email destination; send a short-lived code with resend, account, device and destination limits. Return challenge metadata, never the code. |
| `POST /wallet/receipts/email-challenges/:id/verify` | Verify code and return a short-lived, account/session-bound, single-use destination grant. Hash stored secrets and cap attempts. |
| `GET /wallet/receipts/exports/:id` | Return only the caller's export status and masked destination. Distinguish queued, processing, provider accepted and failed states. |

Update `POST /wallet/receipts/export` to accept the destination grant and a bounded date range, require a stable `Idempotency-Key`, atomically consume the grant and enqueue an export. Return 202 with `{ export_id, status }`. A retry with the same key returns the same job without requiring a second grant; a changed body returns 409. A legacy bodyless request receives an actionable validation error, never a pretend send.

### Receipt generation and delivery

- Limit exports to the authenticated USER's successful recharge receipts, selected by server-side order ownership. Snapshot the range and cutoff so retries export the same set. Return a clear empty-range result without sending a fake receipt.
- Generate the existing purchase/payment facts: order reference, paid INR amount from immutable paise values, purchase time, package and credited diamond quantity under its original snapshot. Mark test-environment receipts as test records. Do not invent tax invoices, GST details or payout statements.
- Use a bounded CSV purchase-receipt summary attachment for this PR, with safe escaping and no spreadsheet-formula injection. Match the UI copy to that format. A PDF/tax-invoice system is a separate requirement.
- Add a receipt email adapter using the existing Resend provider conventions, a dedicated verified sender and explicit configuration. Share only the narrow transport/error handling when it reduces duplication; keep admin OTP templates and permissions separate.
- Use durable export and delivery rows, bounded worker batches, claim leases, backoff, terminal failure visibility and stable provider idempotency keys. Handle ambiguous provider outcomes without blind duplicate sends beyond the provider's supported deduplication window.
- The mobile action collects/verifies the destination, keeps the export retry key through uncertain requests, shows “queued” after 202, and offers status/retry feedback. Provider acceptance does not prove inbox delivery. Replace the unconditional “Receipts sent to your email” toast.
- Expire destination grants and export artifacts promptly; propose 24-hour artifact retention. Never put raw codes, grants, unmasked destinations or financial attachments in logs/notices. Cancel unsent jobs and purge temporary contact/artifact data on account erasure while retaining required purchase evidence.
- A local capture adapter can verify this workflow in tests. Real delivery acceptance requires a configured verified sender and an authorized test mailbox; implementation does not authorize emailing arbitrary users.

Acceptance: a real signed-in user can verify a destination, request only their own receipts, see truthful status, and receive one accurate test export. Duplicate taps, dropped responses, expired grants, wrong codes and provider outages cannot disclose another account's receipts or claim delivery falsely.

## Deletion reminders

### Schedule and channel

- Calculate reminders from the persisted deletion request: `requested_at + 7 days` and `requested_at + 13 days`. Use database timestamps, not worker start time or device date. Copy includes the actual deletion deadline.
- Key each delivery by `(deletion_request_id, reminder_day, channel)`. A later deletion request gets its own schedule. Restore cancels pending reminders from the old request.
- Use transactional SMS to the registered phone while it is still retained during the grace period. Deletion revokes push destinations; do not preserve those tokens for reminders or restore sessions to send them.
- Add a non-OTP message adapter with approved deletion-reminder template configuration. Reuse the configured SMS vendor only if its actual transactional API supports this use. Never send reminder prose through `OtpProvider.send(phone, code)`.

### Reliability and cancellation

- Register the actual reminder job in a worker module. Run on startup and on a bounded sweep with multi-worker claims, expiring leases, provider delivery IDs, backoff and visible terminal failures.
- Recheck request identity, `restored_at`, `completed_at`, account status, phone availability and `delete_at` before provider dispatch. Serialize the dispatch decision with restore/finalization using the existing account/request locking order. A send authorized before restoration can still arrive afterward; record that timing rather than claiming network delivery can be undone.
- If the worker restarts after a missed window, send only the latest applicable reminder before the deadline. For example, after day 13 do not send both day-7 and day-13 messages. Record superseded or expired attempts.
- Do not send after the scheduled deletion deadline, even if permanent erasure is temporarily deferred by an active call or media lease. Do not keep retrying against an erased or restored account.
- Keep SMS content minimal: pending deletion, deadline and the normal app restore path. Do not include OTPs, balance amounts, KYC or a login-bypass URL.
- Preserve the existing erasure job and financial-claim behavior. New delivery records retain only the audit metadata necessary after the phone and temporary payload are purged.

Acceptance: clock-controlled tests prove days 7 and 13, restart catch-up, repeated deletion requests, restore/erasure races and provider retries. A production reminder claim additionally requires an approved transactional template and observed provider delivery evidence.

## Persistence and migration boundaries

| Owner | Proposed data | Required constraints and cleanup |
|---|---|---|
| Relationships | Favorites | Unique account/host pair; index reverse lookups; delete/inactivate on blocks and account removal. |
| Calls | Ratings and aggregate read strategy | Unique call/rater; eligible-call foreign keys; preserve score provenance while minimizing erased rater/comment data. Derive indexed aggregates first; add a cached counter only if measured need warrants it. |
| Help | Feedback | Unique account/article ID; stable catalogue identity; erase personal vote links as required. |
| Safety | Strikes, acknowledgement and immutable action audit | Account/pending/expiry indexes; auditable issue/reversal; authorized evidence access; retain safety evidence under existing retention rules. |
| Notifications | System notices | Unique account/source/event; keyset index on account/time/ID; erase ordinary content on account removal. |
| Wallet receipts | Email challenges, export requests, delivery attempts | Single-use grant; unique account/idempotency key; due/lease indexes; bounded artifact lifetime and PII cleanup. |
| Account | Reminder deliveries | Unique request/day/channel; due/lease indexes; cancellation tied to the exact deletion request; minimal retained delivery metadata. |

Use dedicated delivery tables unless a narrowly typed shared dispatcher is demonstrably simpler. Do not repurpose the wallet realtime outbox as a generic sender accidentally. Add only the database privileges needed by the runtime; keep operator issuance and immutable audit privileges separated.

Extend the account finalizer and retention jobs in the same PR for the new tables. Add an additive follow-up migration to the existing finalizer rather than editing its already-applied SQL. Test both a fresh database and upgrading an existing populated snapshot. Rollback means returning to compatible application code while retaining additive tables and evidence, not dropping data.

## One PR delivery sequence

| Commit slice | Work | Exit condition |
|---|---|---|
| 1. Contracts and data | Freeze the eleven route contracts plus receipt support routes, auth matrix, additive tables/grants and worker ownership. | DTO/contract fixtures match actual mobile parsers; migration upgrade and runtime-role checks pass. |
| 2. Content routes | Implement Help/feedback, Safety and About with reviewed catalogue records and existing legal links. | Registered routes serve useful localized content; cache/search/feedback and contact links work. |
| 3. Relationships and ratings | Add favorite persistence, profile reads, rating eligibility/submit, aggregates and account-scoped mobile retry behavior. | Ended paid-call rating and favorite reload work; duplicate/block/short-call cases pass. |
| 4. Strikes and notices | Add audited issuer, pending/ack, enforcement/recovery paths, expiry, notice storage and real producers. | Real issued warning/strike flow gates and releases the right account; notices appear once. |
| 5. Receipt export | Add receipt destination verification, export/status APIs, provider adapter, durable worker and mobile action/copy. | Authorized test mailbox receives one correct export; outage/retry cases remain truthful. |
| 6. Deletion reminders | Add transactional SMS adapter/template configuration, schedule/claim/cancel logic and worker registration. | Time-controlled lifecycle tests and configured provider test send pass. |
| 7. Integration and handoff | Regenerate contracts, run full gates, verify deployed route inventory, document runtime dependencies and package the app if requested. | All acceptance conditions below have evidence; no unrelated files or payout activation enter the draft PR. |

The slices stay in one PR as requested. Review each commit's behavior and invariants independently; the final PR description must describe the complete result and list any provider/device acceptance still pending.

## Verification plan

### API and database checks

- Add a registration test enumerating all eleven method/path pairs and the three receipt support operations in both the application router and generated OpenAPI. Missing routes must not be concealed by a generic success controller.
- Run real PostgreSQL integration tests for ownership, validation, idempotency, concurrent writes, source-event deduplication, migrations and least-privilege runtime grants. Use disposable fixtures rather than mutating live accounts.
- Cover new flags against session refresh, role/onboarding gates, legal acceptance, blocks, pending strikes, bans/suspensions and deletion/restoration. Verify the recovery allowlist and existing active-call cleanup explicitly.
- Exercise receipt/reminder workers across a process restart and competing workers. Prove a claim lease expires, a retry does not resend a completed job, and ambiguous provider outcomes remain visible.
- Re-run existing calls, chat, wallet, Safety, host verification and account-deletion tests. The PR may read money evidence but must not change customer charges, host earnings, payment admission or retained claims.

### Mobile checks

- Use real registered backend responses in contract tests for Help, Safety, About, notices, strikes, rating summaries and receipt jobs. Cover every enum and nullable field consumed by current parsers.
- Verify favorite reload and rollback after a failed save; rating eligibility and duplicate submission; multiple strike notices; cache/language/account changes; and receipt queued/failure states.
- Run localization freshness, analysis, content gate and the full mobile test suite from a clean candidate checkout. Preserve the original workspace's twelve unrelated files; report their known failures separately instead of repairing or discarding them implicitly.
- Manually exercise existing screens on the product app with the intended account. Preserve app data and sessions. Physical call/media behavior remains subject to real two-device acceptance when exercised.

### Repository and generated files

Run the repository's existing gates in the implementation checkout:

```sh
pnpm backend:test
pnpm --filter @dilki/backend contract
git diff --exit-code -- packages/contracts/openapi.yaml packages/contracts/clients/dart/lib
make mobile-check
make check
```

Regenerate and intentionally commit contract changes before checking freshness. Repeat generation in CI to prove there is no drift. Include new DTOs/error codes in schema/error contract checks. Update the API guide, endpoint file index, deletion and notification runbooks and the branch guide only where the implementation makes them inaccurate.

### Live and artifact checks

- Verify the deployed API commit/environment and inspect authenticated responses for every read operation. Exercise writes using authorized test accounts; an ordinary resource 404 must be distinguishable from a missing route.
- Verify actual operator-issued strikes, source-generated notices, one email export and day-7/day-13 reminder evidence through provider test/capture paths. Report capture-only evidence separately from observed real delivery.
- If an APK handoff is requested, use `infra/scripts/voice-local.sh build-apk`, then `python3 tools/check-apk-size.py .local/voice/dilki-voice-dev.apk --max-mb 50`. The exact ARM64 profile artifact must remain at or below **50,000,000 bytes**.
- For installation, check active calls, update `in.dilki.mobile.dev` without clearing data, and verify package/version/ABI and delivered-versus-installed artifact identity. Keep release signing guards and the previous published APK intact until the replacement passes.

## Inputs needed before feature activation

These dependencies do not prevent contract, schema and local integration work. They do prevent claiming the affected real service is ready.

| Input | Safe implementation default | Activation requirement |
|---|---|---|
| Operator identity and support/grievance contacts | Optional unavailable fields remain absent; no sample company/contact ships. | Actual approved operator name, working contact destinations and legal links. |
| Help and emergency content | Versioned reviewed catalogue with explicit locale fallback. | Useful approved articles/translations and authoritative review of country resources. |
| Strike policy | Audited warning lifecycle; unsupported penalties refused. | Published ladder, expiry and penalty durations, with corresponding enforcement tested before numbered penalties are enabled. |
| Receipt sender | Local capture adapter and separate receipt configuration. | Verified sender/domain and authorized mailbox; provider failure/retry checks. |
| Deletion SMS | Local capture adapter; delivery attempts visible. | Non-OTP transactional API, approved reminder template/metadata and delivery evidence. |

Do not mark receipt export or deletion reminders production-complete solely because a capture adapter passed. Do not quietly omit either from the PR: keep its configuration/acceptance status explicit.

## Completion and payout handoff

The PR is ready to merge when the eleven audited operations and their supporting flows pass the agreed environment's acceptance checks, the required jobs are registered and recover after restart, reviewed content is present, generated contracts are current, unrelated edits remain intact, and provider/device limitations are stated precisely.

After merge, verify the new `dev` tip and record any remaining production activation dependencies before starting a separate payout PR. That next PR owns financial KYC, bank/UPI details, INR/paise withdrawal contracts, eligible earnings/holds, withdrawal step-up, Razorpay X onboarding/transfers, webhook reconciliation and payout history. Replace the legacy `amount_diamonds` contract there; this PR must not convert host rupee earnings into withdrawal diamonds or imply that money was paid out.
