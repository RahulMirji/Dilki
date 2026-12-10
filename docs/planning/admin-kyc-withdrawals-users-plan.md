# Admin financial KYC, withdrawals and Users plan

## Implementation authorization — 10 December 2026

The owner approved implementing this complete plan with multiple agents and one PR into `dev`. Admin-origin deletion may be cancelled only by an authorized administrator; mobile self-restore must reject it. Preserve the fourteen-day lifecycle, prior restrictions, financial evidence and existing user-origin restoration behavior. The planning checkpoint below remains the original design record; implementation and verification results are recorded in the [admin operations runbook](../engineering/admin-operations.md).

## 1. Status, branch and outcome

| Item | Decision or evidence |
|---|---|
| Status | Planning only, 10 December 2026. No application implementation, migration execution, account action, service restart or APK change is included in this checkpoint. |
| Branch | `codex/admin-financial-kyc-withdrawals-users`, created and checked out directly from freshly fetched `origin/dev` at `82392679977673e77597d240a69b0f312ee122c3`. [PR #54](https://github.com/RahulMirji/Dilki/pull/54) is merged into that base. |
| Owner request | Plan financial KYC and withdrawals, plus a Users section for operations on both normal users and hosts. Use multiple agents. Preserve unfinished work, live-payment disablement and disabled tax deductions. |
| Parallel audit | Separate read-only investigations covered financial KYC, withdrawal operations and account management/lifecycle. Their findings are combined below. |
| Protected state | All twelve unfinished paths in the [branch guide](../engineering/branch-context.md#the-12-preserved-unfinished-files), runtime configuration, existing APK, app data and sessions remain intact. Test mutations must use disposable fixtures. |
| Completion target | An authorized operator can review financial identity, inspect/reconcile an existing withdrawal, and manage an account through explicit, audited actions with reliable conflict/retry handling. |

The existing mobile withdrawal rules remain unchanged: ₹100 minimum, one accepted withdrawal per rolling 24 hours, approved financial KYC and purpose-bound OTP. Admin access does not authorize withdrawing on somebody's behalf or bypassing those rules. Live collections, live payouts, nonzero TDS/GST/host deductions and automatic numbered-strike penalties remain disabled. Manual account restrictions are explicit operator actions, independent of warning counts.

This slice does not include a full moderation/evidence queue, general CMS, support tickets, disputes, gifts/referrals, staff-management UI, impersonation, phone/gender/role overrides, editable ledger balances, arbitrary refunds, immediate permanent erasure or production/provider activation. Existing owner-only age-unblock tooling remains separate from ordinary Unban.

## 2. Audited foundation and missing pieces

| Area | Working seam | Required extension |
|---|---|---|
| Admin transport | [Next server-only API helper](../../apps/admin/lib/api.ts), HttpOnly session cookies, Server Actions, authenticated media routes | Typed financial/User contracts, capability projection and new pages/actions. Keep bearer tokens and backend origin access server-side. |
| Host video verification | [Queue](../../apps/admin/app/(workspace)/kyc/page.tsx), private player, decisions, filters and pagination | Reuse presentation patterns. Rename navigation to **Host verification** while preserving `/kyc` URLs. This is not financial KYC. |
| Admin permissions | [Session principal](../../apps/backend/src/modules/admin-access/application/admin-auth.service.ts) has `finance_read`, `pricing_write`, `kyc_review`, `payout_review` | Expose safe booleans through `/admin/v1/me`; add default-denied Users capabilities. Recheck live permission/session inside every sensitive operation. |
| Financial KYC | [Review controller](../../apps/backend/src/modules/payouts/api/payout-review.controller.ts) and [service](../../apps/backend/src/modules/payouts/application/payout-review.service.ts) already list, inspect private documents and decide | Dashboard UI; bounded search/filter/cursor/history contracts. Current queue stops at fifty active, in-review accounts. |
| KYC reads | Current detail/document/decision transaction requires an active host | Deliberately separate read-only inspection of retained restricted-account metadata from mutation admission. Erased identity stays erased. |
| Withdrawals | Existing latest-fifty list, reason-required reconciliation and simulation-only API | Queue/detail/history projections and a recoverable reconciliation request. No manual settlement controls. |
| Settlement | [WithdrawalsService](../../apps/backend/src/modules/payouts/application/withdrawals.service.ts) owns original request identity, provider evidence, reservations and exactly-once postings | Reuse it. `REVIEW` remains outside automatic polling; transient reads cannot demote completed/processing transfers. |
| Users administration | Named admin Users/account controllers, force-logout use case and `AccountStatusService` are empty scaffolds | Implement a narrow account command boundary rather than wrapping nonexistent services. |
| Database privileges | [AdminDatabase](../../apps/backend/src/modules/admin-access/infrastructure/admin-database.ts) rejects a login with direct `UPDATE users.status` | Preserve this guard. Add bounded, permission-checked procedures/views instead of broad grants or owner credentials in Next.js. |
| Lifecycle | Real deletion/restore lives in [AccountService](../../apps/backend/src/modules/account/account.service.ts); current restoration sets `ACTIVE` | Add origin-aware deletion/restoration and preserve predecessor restrictions. Reuse erasure, settlement and cleanup workers. |
| Tests | Admin build CI and backend integration suites exist | Add browser coverage for these consequential operator workflows; use current installed Next.js guidance and a small Playwright setup. |

The current audit tables do not establish a complete historic withdrawal transition stream. KYC revision/method context is partly prose in old audit rows. New screens must display recorded facts and unknown values honestly; never infer missing history or parse human notes as authoritative versions.

## 3. Navigation and common screen behavior

| Route | Screen and purpose |
|---|---|
| `/` | Existing overview. Add permission-scoped financial queue links/counts; retain current video metrics. Do not label these as total business analytics. |
| `/kyc`, `/kyc/[id]` | Existing Host verification screens, with compatible URLs and behavior. |
| `/financial-kyc` | Financial KYC queue and reviewed records. |
| `/financial-kyc/[accountId]` | Private financial review, correction decision and recorded history. |
| `/withdrawals` | Payout status/exception queue. |
| `/withdrawals/[id]` | Amounts, accepted destination, settlement evidence and reconciliation operation. |
| `/users` | All mobile account roles, search and lifecycle filters. |
| `/users/[id]` | Account summary, access state, calls, warnings, session summary and actions/history. |
| `/commerce` | Existing Wallet payments/pricing/promotions; unchanged by this slice. |

Reuse the current shell, branding, cards, tables, status badges, form/dialog patterns, focus handling and refresh control. Use readable page headings, compact summary cards, filter bar, table and stable pagination. Preserve queue filters when returning from a detail. No bulk financial or destructive account actions in the first build.

All lists need loading, no-results, empty, permission-denied, expired-session and service-unavailable states. A failed refresh retains last confirmed data and visibly marks it stale; it must not turn a missing response into a zero count or terminal status. Store filter/cursor state in URLs only where values are not sensitive. Apply private/no-store handling to financial detail/history responses as well as document bytes. Keep PII/private notes out of page titles, URLs, shared client stores, diagnostics and artifacts containing real data. Show dates in IST with server-supplied UTC timestamps. Avoid promises about review time or transfer completion that the backend cannot establish.

Navigation and counts reflect `/me` capabilities, but hidden links are not authorization. Server page loaders, every Next route/action and every backend read/mutation independently enforce access. Add optional scoped queue counts to the existing dashboard response, or a bounded summary read if needed; unauthorized/unavailable counts must not be represented as real zeroes. The existing bell remains a queue indicator, not a notification inbox.

## 4. Financial KYC screens and workflow

### Queue

Tabs: **In review**, **Verified**, **Rejected**. Filters: public ID/nickname, account status and submission-date range. Do not search PAN, full bank details or document contents. Use a stable composite cursor, 25 rows by default and a maximum of 50. Pending sorts oldest first; reviewed records sort newest first using an explicitly documented timestamp and account-ID tie-breaker.

Columns: applicant/public ID, account status, KYC status, submitted time/elapsed wait, revision, masked destination, beneficiary provisioning state and known decision/reviewer time. Restricted accounts remain inspectable as read-only records when retained metadata permits it.

### Review detail

1. Applicant header: public ID, name, account status, Users link and current KYC revision.
2. Identity panel: submitted legal name/PAN and actual check results. List/User views stay masked. Necessary full identity is revealed only in the authorized review context, with audited access; never in URL parameters, analytics, general client state or persistent browser storage.
3. Private document viewer: fit/zoom, retry and explicit missing/retired/purged states. Use a same-origin authenticated Next proxy with `private, no-store` and `nosniff`, not a CDN, public signed link or Next image optimizer. Recheck document ownership, revision, hash, size, asset state and administrator access on each read.
4. Beneficiary panel: Bank/UPI, masked accepted setup, method version, provisioning state and manual-review basis. No destination editing in admin.
5. Decision panel: **Approve** and **Reject / Request correction**, with confirmation and a required private audit note.
6. Recorded history: actor, event, time, revision/method context where actually recorded, public reason and authorized private note. Reviewed states are read-only. Old or purged images are not reconstructed from current identity.

Manual review must not claim provider PAN verification, Aadhaar-linked-mobile verification or bank ownership checks that did not run. The viewer successfully loading does not itself establish identity validity.

### Decision rules and recovery

Keep the existing request shape: `revision`, `method_version`, `decision`, optional `reason_code`, and `reason` (trimmed private audit note, 1–350 characters). The public correction code and private note are separate. Mobile receives the supported localized code, never the raw private note.

Approve only the current `IN_REVIEW` revision of an active host, with matching current beneficiary/KYC versions, a `READY` method, valid current documents and no outstanding warning acknowledgement. Verify current document availability/integrity at the backend decision boundary as well as the viewer; a UI-only disabled button is insufficient. Current attachment code does not impose a per-revision document count. Define and enforce a bounded document manifest for new submissions, and provide bounded navigation or an explicit limit error for larger existing revisions. Revalidate the explicitly reviewed required document IDs against that exact current manifest under count/byte/time limits. Do not silently omit required evidence or read every attached image while holding the account lock. Serialize decision, immutable audit and review notice atomically after confirming the same manifest/revision is still current.

Reject may proceed for the matching revision even if beneficiary provisioning is `PENDING`, `FAILED` or `REVIEW`; do not incorrectly block correction because approval is unavailable.

| Public reason | Existing mobile correction behavior to preserve |
|---|---|
| `DOCUMENT_UNCLEAR` | New revision and fresh document; existing destination carries forward. |
| `NAME_MISMATCH`, `INVALID_PAN`, `PENNY_DROP_FAILED`, `MANUAL_REVIEW_REJECTED` | Correct payout/identity details, then submit a fresh document. Show only reasons supported by actual review evidence. |
| `UNDER_18` | Current details-correction path; this code does not automatically ban or create an age block. Account enforcement is a separate Users action. |

The confirmation captures the loaded revision/method values. A refresh must not silently retarget a pending decision to a replacement submission. On 409, reload and explain changed/already-reviewed state. On timeout, preserve the submitted context, show unconfirmed outcome and read current state/history. A terminal decision by another reviewer is not reported as this operator's success. If the same revision remains in review, allow a deliberate retry. Existing terminal retries conflict; do not invent idempotent-success semantics without changing and testing that contract.

Initial refresh can be manual; do not repeatedly poll full identity/document reads. A future non-sensitive status projection may refresh while visible. Any loaded-document acknowledgement must reset when account/revision/document changes.

## 5. Withdrawals screens and workflow

### Queue

Tabs: **Needs attention**, **In progress**, **Completed**, **Failed / reversed**, **All**. Attention includes `REVIEW`, uncertain results, evidence mismatches even on a completed transfer, and recorded provider-processing exceptions linked to that withdrawal. An unmatched/orphan webhook investigation screen is outside this slice. `PENDING_APPROVAL` means provider approval; it does not create a new Dilki approval stage.

Filters: application/funds/provider state, account, accepted-date range and exact withdrawal/provider/recorded UTR reference. Use bounded public-ID lookup, stable `(accepted_at,id)` cursor ordering and 25 rows by default, maximum 50.

Columns: reference, host/public ID, gross/net amount, payout state, funds state, masked destination, accepted time, latest recorded update and attention indicator. Keep payout and funds states distinct. A visible queue may refresh reads every 30 seconds; it never posts reconciliation automatically.

### Detail

- Header with withdrawal/account reference, authoritative state, attention flags and Users link.
- Exact breakdown: gross, platform fee, TDS, GST deduction and net. Current host deductions are all ₹0 and net equals gross; label deductions disabled rather than claiming a tax exemption. No tax/rate editor or live-enable control.
- Separate provider-cost section only when costs/tax are actually recorded. Business/provider costs must not be silently deducted from the host amount.
- Immutable destination captured at acceptance, method version and payout rail. Later bank changes never rewrite this panel.
- Provider reference/UTR when known; accepted/completed dates and next eligible withdrawal time.
- Funds section: actual reserved, debited, released or restored state and journal references. No editable balance or arbitrary release.
- Timeline of factual timestamps, available audit/provider-processing metadata and new operator operations. Missing historical transitions stay unknown. Do not expose raw encrypted webhook bodies, OTPs, provider request secrets or full destination/PAN.
- **Run reconciliation**, with required reason and confirmation, only when server-owned `allowed_actions` permits it. Explain whether this checks an existing transfer or can resume a never-attempted request through existing admission/dispatch rules.

An unknown create with prior attempts and no provider ID remains an investigation case with the original request/hold. No Retry payout, Replace payout, Mark paid, manual Refund or new per-withdrawal Approve button. Ordinary admin pages do not expose simulation controls; the existing restricted simulation API remains available to controlled tests.

### Recoverable reconciliation request

The current Next fetch timeout is ten seconds, while the reconciliation transaction can run for twelve seconds. A longer spinner or blind retry does not establish an outcome. Add a small durable request path using the existing payout worker, not a new queue service/process:

1. `POST .../withdrawals/:id/reconcile-requests` takes a UUID `request_key` and reason. Authenticate and recheck `payout_review`.
2. Atomically record the request and immutable audit, then return 202 with operation ID/state. The browser keeps only its opaque request identity through errors/reloads, scoped to the administrator/target; it never stores credentials, private reason text or sensitive payout data. Add an actor/target-bound lookup by `request_key`, because a lost POST response can lose the server operation ID. A provisional not-found is not permission to replace the key while acceptance may still be in flight.
3. Unique `(actor_id, request_key)` plus a target/action/reason fingerprint returns the original operation for identical retries and 409 for altered payloads. One active operation per withdrawal coalesces concurrent tabs or returns the existing operation resource.
4. The existing worker runs ordinary settlement work first, then at most two operator commands per cycle. Claim each immediately before execution, with one active operation per withdrawal, a 30-second fenced lease and completion writes conditional on the same lease owner. Recheck actor/session/auth-version/capability before calling the existing settlement service. Store references, never bearer tokens. Revocation before execution cancels the operator command, not the underlying payout.
5. After a crash/lease expiry, read current withdrawal/provider evidence first. With a provider ID, fetch that transfer. With prior create attempts but no provider ID, preserve `REVIEW` and the reservation; never create again. Allow at most three provider-read retries after the initial attempt, with persisted backoff of 30, 60 and 120 seconds. Set an overall five-minute operation window from acceptance; exhaustion becomes an explicit retryable/investigation outcome. Busy withdrawal leases reschedule after ten seconds within that same window, without claiming a provider check occurred or looping forever.
6. Expose a typed internal result such as reconciled, no change, blocked, review required, busy/retry scheduled or retryable read failure. Existing `void`/swallowed no-op behavior cannot serve as a success receipt.
7. Poll the operation resource while visible, with backoff on read failures, and fetch fresh payout detail separately. “Reconciliation finished; transfer remains processing” is valid. Operation completion is not payout completion.

The existing synchronous endpoint remains compatible. New UI uses the durable path. `REVIEW` stays excluded from automatic payout polling; explicit authorized commands and signed webhooks remain its recovery paths. Completed/processing payouts survive transient reads; completed settlement survives mismatched evidence with an attention flag. All money changes still use the original settlement state machine.

Suspension/deletion blocks new admission/dispatch. Existing provider-backed transfers still settle/reverse against retained records. Only provably never-dispatched requests can cancel/release through existing lifecycle rules; an uncertain transfer cannot be cleared by an account action.

## 6. Users screens and supported operations

### List and detail

**Users** includes both `USER` and `HOST`. Supported account states are `ACTIVE`, `SUSPENDED`, `BANNED`, `UNDERAGE_BLOCKED`, `DELETING` and `DELETED`.

List filters: role, state, created-date range and public ID/nickname. Exact UUID/public-ID lookup is supported. Exact normalized phone lookup uses a POST/server action, not a raw phone number in URLs, browser history or access logs. Audit query type/result metadata without persisting full search text. Never provide broad phone exports. Use stable `(created_at,id)` pagination, 25 default and 50 maximum.

Columns: initials/allowed avatar, name/public ID, role, account status, joined time, masked phone, host verification state and restriction/deletion indicator. Deleted rows show retained reference and erased identity, not recovered historic PII.

Detail sections:

| Section | Contents and boundary |
|---|---|
| Overview | Public reference, masked identity, role/onboarding, current restriction, host availability, deletion state/deadline and server-derived allowed actions. |
| Calls | Bounded call/date/status history and termination/settlement facts needed for account operations. No call recording or unrelated chat-content access. |
| Warnings | Existing call-bound warnings, expiry/acknowledgement/reversal facts and eligible issue/reverse actions. No numbered penalty automation. |
| Sessions | Safe device/app/session timestamps and active/revoked state; no token, OTP or secret values. |
| History | Immutable administrator actions, reasons, outcomes and cleanup/deletion progress. |
| Financial links | Balance summary only with `finance_read`; financial KYC/withdrawal links respect their separate capabilities. Users access does not grant document or full bank/PAN access. |

### Account action matrix

| Action | Authoritative effect |
|---|---|
| Suspend | `ACTIVE → SUSPENDED` with supported public reason, reference and explicit end time. Revoke existing access/refresh sessions and step-up grants; clear host presence and push/VoIP destinations. No ledger reversal or invented earning forfeiture. |
| Resume | Only the current `SUSPENDED` restriction generation may return to `ACTIVE`. Keep host offline and old sessions revoked. Preserve warning, legal-consent and onboarding gates. Never resume another lifecycle state. |
| Ban | `ACTIVE/SUSPENDED → BANNED`, with reason and the same access cleanup. It is not erasure or money settlement. |
| Unban | Only the current `BANNED` generation may return to `ACTIVE`. It cannot clear an age block, approve KYC, reverse warnings or change role. |
| Force logout | Keep account status. Revoke sessions present in the locked command snapshot and their refresh/delivery/step-up state; leave host offline. A later eligible login is allowed. Same-key retry returns the old receipt and cannot revoke that later login. |
| Issue/reverse warning | Reuse the existing ended-call/participant/violation/expiry rules and immutable evidence. Add live administrator authorization around those database-role helpers. Do not turn warnings into automatic suspension. |
| Schedule deletion | Allow `ACTIVE`, `SUSPENDED`, `BANNED` or `UNDERAGE_BLOCKED` accounts of either role; immediately restrict access and schedule the existing 14-day process. Preserve predecessor restrictions, money/evidence and uncertainty. An exact retry for `DELETING` returns its receipt; a new/conflicting request cannot replace its origin or policy. `DELETED` stays immutable. No immediate hard-delete endpoint. |
| Cancel deletion | Before erasure commits, follow the owner-selected recovery policy below. Restore the correct predecessor restriction, never blindly `ACTIVE`; keep sessions revoked and host offline. |

Public restriction reasons must match the existing mobile contract: `INAPPROPRIATE_CONTENT`, `HARASSMENT`, `FRAUD`, `IMPERSONATION`. Keep a separate bounded private note for evidence; do not invent arbitrary mobile reason enums. Suspension end is entered/displayed in IST and persisted as UTC. No arbitrary automatic suspension durations or strike-count policy is introduced.

Each dialog names the target/public ID, action and consequences; requires a reason/private note, expected account revision and stable operation key; and disables repeated submit while pending. Ban/Delete additionally require typed target confirmation. An account action sends `request_key`, `expected_revision`, explicit `action`, `reason_code` where applicable, `private_note`, and `suspended_until` only for suspension. Return the original receipt through an authorized actor/target/request-key lookup after response loss, without persisting the note or repeating an action under a fresh key. Reuse existing password-plus-email-OTP admin login and fresh live session/capability checks; this slice does not introduce another administrator OTP protocol or use the mobile user's OTP to impersonate consent.

### Revocation, calls and expiry

The next authenticated HTTP request already checks the current mobile session/account. Chat revalidates sessions/status on its one-second loop and checks recipients before push delivery. The existing calls sweep detects revoked/non-active participants, ends through the normal billing path and retries RTC cleanup. These are real seams, not a generic `account.restricted` event that can be assumed implemented.

The account transaction must revoke access immediately, but cannot claim same-transaction RTC cutoff. Show access revoked and, when applicable, call termination pending until cleanup is confirmed. Do not terminate calls while holding one participant lock and then acquire a peer lock out of order. Let the existing sorted-lock call worker settle and close them once.

Suspension expiry does not exist today. Add bounded expiry work in the existing account worker process, plus a shared guarded expiry check on authoritative account/session admission paths. Both compare state, restriction generation and server time. An expired old suspension cannot reactivate a newer ban, deletion or age block. Login/session projection and workers must use the same rule; no new sessions are resurrected.

### Deletion policy and lifecycle

**Approved owner choice:** privileged-admin-only cancellation of admin-origin deletion. Mobile self-restoration is unavailable for these requests. Retain immediate access revocation, the existing 14-day period and retained financial records.

Use distinct deletion origin/initiator/generation metadata and preserve predecessor restrictions. Current self-restore unconditionally sets `ACTIVE`; neither a new admin endpoint nor the old mobile restore path may bypass an admin ban/age hold. `can_restore`, actual restore authorization and cancellation must agree. Re-evaluate independent ban/age holds and suspension expiry/generation at cancellation; do not reinstall an expired suspension snapshot or clear a newer restriction. Admin-origin cancellation does not consume the user's three-self-restores-in-twelve-months allowance: record cancellation origin and scope the existing count accordingly, retaining historic user-origin counts. Preserve existing user-origin OTP, active-call refusal, restore limits and reminder behavior.

An explicit admin scheduling path may restrict an account even during a call, allowing the existing call worker to end it; permanent erasure still waits for safe call/media completion. Never forge a mobile session/OTP or silently remove self-delete protections to achieve this.

Existing day-7/day-13 reminders encourage self-restoration. For admin-only cancellation, suppress those self-restore reminders for admin-origin requests until an appropriate informational template is approved. Do not activate a sender, invent template approval or claim delivery. User-origin reminders remain unchanged. Creation/delivery/cancellation checks the same request generation and stops at the deadline.

Reuse [existing finalization and media cleanup](../engineering/account-deletion.md) with the payout migration's newer retention behavior. Active calls/media leases defer erasure; physical deletion retries durably. Erasure removes personal identity and private KYC/destination PII as currently designed, seals retained wallets, and preserves financial reference/evidence and unknown/in-flight transfers. A `DELETED` tombstone is not deletion of every database row. Positive host earnings are not forfeited. The fourteen days are the nominal grace period; permitted cancellation stays available until erasure actually commits, including a due request safely deferred by a call/media lease. Cancellation and finalization serialize on the same account/request lock, and cancellation is unavailable after erasure commits.

## 7. Proposed API and data changes

All backend routes below use `/admin/v1`, existing admin sessions and typed DTOs. Preserve current defaults/fields where compatibility requires them. Add exact error codes, bounds, enum/date/UUID checks and generated contract coverage; arbitrary `additionalProperties` objects are insufficient for the new UI.

| Read/action | Proposed extension |
|---|---|
| `GET /me` | Safe capability booleans alongside current profile. No credentials or database grants. |
| `GET /payouts/kyc` | Status/account/date/public search, cursor/limit and `next_cursor`. |
| `GET /payouts/kyc/:account` | Typed applicant/current submission, recorded decision, account state and allowed actions/block reasons; explicit read-only restricted-account projection. |
| `GET /payouts/kyc/:account/history` | Cursor-paginated authorized audit facts; no fabricated old revision data. |
| Existing KYC document and decision routes | Retain revision-bound reads/decisions; same-origin Next document proxy; no-cache and public/private reason separation. |
| `GET /payouts/withdrawals` | Typed filters, cursor, limit, safe attention projections and exact amount strings. |
| `GET /payouts/withdrawals/:id` and `/:id/events` | Safe detail, recorded funds/provider evidence, bounded audit/operation history and allowed actions. |
| `POST /payouts/withdrawals/:id/reconcile-requests` | Durable, idempotent operation acceptance with reason; 202 operation resource. |
| `GET /payouts/withdrawals/:id/reconcile-requests/by-key/:requestKey` | Actor/target-bound recovery when acceptance response and server operation ID were lost. A temporary not-found cannot authorize another request key. |
| `GET /payouts/withdrawals/operations/:operationId` | Authorized operation result separate from withdrawal result. Register static operation paths before dynamic IDs. |
| `GET /users` and `POST /users/lookup` | Bounded role/state/date/public search; private exact phone lookup without URL/log leakage. |
| `GET /users/:id` | Minimal identity, state/revision, safe cleanup/deletion summary and allowed actions. |
| `GET /users/:id/calls`, `/warnings`, `/sessions`, `/events` | Bounded account-scoped operational projections; independently check access. |
| `GET /users/:id/financial-summary` | Optional bounded summary gated by `finance_read`, separate from ordinary Users detail. |
| `POST /users/:id/actions` | Explicit `SUSPEND`, `RESUME`, `BAN`, `UNBAN`, `FORCE_LOGOUT`, `SCHEDULE_DELETION`, `CANCEL_DELETION`; never arbitrary status assignment. |
| `GET /users/:id/operations/:operationId` | Recover the original action receipt after a lost response. No repeat logout/delete under a fresh key. |
| `GET /users/:id/operations/by-key/:requestKey` | Actor/target-bound lookup when the browser never received the operation ID. Register static recovery paths first. |
| `POST /users/:id/warnings`, `/warnings/:warning/reverse` | Wrap the existing eligible call-bound helpers with fresh permission, actor and audit checks. |

Every money amount in new admin financial DTOs is an exact decimal paise string. Use string/BigInt-safe formatting; do not pass large amounts through JavaScript `Number`. Display INR to two decimals and do not mix customer diamond subunits with host paise. Filters/cursors use parameterized queries, stable composite ordering, validated limits and a bound filter/sort shape. Add indexes after checking actual query plans, not speculative indexes for every field.

Additive storage/procedure work:

1. New Users capabilities (`users_read`, `users_manage`, `users_delete`), all false by default, plus safe profile projection. Existing `kyc_review`, `payout_review`, `finance_read` and `pricing_write` stay separate. Users read is required before management/delete; neither write capability silently grants financial access. Extend the existing owner CLI for explicit provisioning; staff-role management UI remains outside scope.
2. Account administration revision with guarded increments for relevant status/restriction/deletion/role changes, including writes from existing mobile/worker paths. Force logout also advances its command generation. Carry revision as an exact string.
3. Immutable account operation/audit records: actor/session, target, stable request key/hash, action, before/after state reference, supported public reason, private note, server time and receipt. Unique actor/key and exact fingerprint distinguish retries from changed intent. Audit failure rolls back the account mutation and receipt.
4. Deletion origin/initiator/generation and predecessor restriction/recovery policy metadata; preserve old user-origin requests without inventing admin attribution.
5. Structured nullable KYC audit context for new writes: revision, method version and public reason code. Leave old immutable events unchanged; unknown historic versions remain unknown.
6. A narrow durable payout reconciliation-request table with target, actor/session/auth-version references, fingerprint, state/outcome, attempts, fenced lease and timestamps. Use the existing payout worker. Session expiry/purge or administrator deactivation must not cascade-delete commands, receipts or audit history; authorization cancellation is a recorded outcome. Retain safe references with deliberate foreign-key/retention behavior, never bearer tokens or raw provider payloads. It is not a generic new queue framework.
7. Restricted Users reads/commands through safe views/procedures. Use fixed search paths, explicit enum/transition/session/capability/version checks, bounded work and no untrusted dynamic SQL. Revoke PUBLIC/runtime execution where inappropriate. Preserve the admin connection's broad-write rejection and append-only audit protections.

User action mutations lock in existing account/session/host order, recheck current administrator and target revision inside the transaction, then perform one action and persist its receipt/audit. Identical-key retries read that receipt before repeating effects; changed target/payload returns 409. External call/media cleanup is observed through existing durable jobs rather than reversing a committed restriction when a provider is unavailable.

## 8. Implementation order and review boundaries

| Slice | Concrete result and proof |
|---|---|
| 1. Shared contracts/access | Typed DTOs, safe `/me` projection, default-denied Users grants, navigation labels and reusable table/dialog/error patterns. Existing login, host review and Commerce still work. |
| 2. Financial KYC | Queue/detail/private viewer, correction choices, immutable history context and concurrent decision recovery. Existing mobile next-action behavior is proven. |
| 3. Withdrawals | Queue/detail/funds history plus durable reconciliation operation using the existing settlement service. Prove timeout/restart/unknown-provider safety. |
| 4. Users reads | Search/detail, calls/warnings/session/history and permission-separated financial links. No PII/search leakage. |
| 5. Users commands | Versioned suspend/resume/ban/unban/logout, warning wrappers and shared expiry rule. Prove active-call/chat/session cleanup without duplicate settlement. |
| 6. Admin deletion | Implement the selected cancellation policy, origin-aware restoration/reminders, finalizer compatibility and retained financial claims. No real account deletion during validation. |
| 7. End-to-end acceptance | Backend/database/browser/contract/CI checks, synthetic screenshots and preservation evidence. Deploy or build/install an APK only if separately requested. |

These are implementation slices within this feature branch, not instructions to create multiple branches or PRs. Every slice must be coherent through UI, API, permissions, audit and tests; do not ship buttons backed by placeholders. No application coding precedes this planning checkpoint and resolution of the deletion policy needed for that path.

## 9. Rollout, compatibility and rollback

Use new additive migrations; never rewrite already-applied migrations or historical ledger/audit rows. Provision only narrow grants and keep new Users capabilities false until the updated API and worker fleet, contracts and tests are ready. Then enable intended staff accounts deliberately. Keep existing Razorpay/live/tax flags and runtime settings untouched.

The admin frontend deploys after its backend contracts. Existing host video, Commerce and mobile withdrawal APIs remain compatible. If origin-aware restore metadata changes mobile `can_restore`/copy, update generated transport and the relevant mobile screens/tests together; do not route this security rule through frontend-only presentation. User-origin restoration retains its accepted behavior.

Mixed-version deployment must not expose admin-origin deletion while an old API can unconditionally restore it to `ACTIVE` or an old reminder worker can send self-restore instructions. Keep deletion capability disabled until those versions are replaced, and enforce the recovery rule at the authoritative database/command boundary. Test a stale/legacy restore attempt explicitly.

Frontend/capability rollback may hide new actions while retaining additive data, audit history and cleanup jobs. Do not blindly roll back API/workers to a version that ignores active admin-origin requests or reconciliation commands. Keep the compatible lifecycle worker running, or use a reviewed pause/recovery procedure before such a rollback. Never drop pending commands, erase evidence or unseal balances as a rollback shortcut.

## 10. Acceptance and validation matrix

| Area | Required evidence |
|---|---|
| Authorization | Unauthenticated/mobile-token callers fail. Direct URLs/actions/proxies do not bypass capabilities. Session/capability revocation applies to reads and writes, including queued command claim. No broad `users.status` grant. |
| Query correctness | Empty/full queues, stable pagination/ties/filters, invalid/mismatched cursors and dates, exact phone normalization, safe deleted-account projection and authorized private-read audit. |
| KYC review | Two reviewers, stale revision/method, document missing/corrupt/purged, restricted account reads, audit rollback, one notice, private-note isolation and rejection across failed/pending/review beneficiary states. All correction codes preserve existing mobile behavior. |
| Withdrawal recovery | Exact large paise values; original destination after replacement; duplicate/changed commands; lost response plus reload/by-key recovery without persisted private note, provisional not-found, session purge/revocation, worker crash/fenced lease expiry, busy/retry budgets, provider timeout, REVIEW exclusion, completed evidence mismatch, exactly-once debit/restoration and no repeated unknown create. |
| Account commands | Both roles and all lifecycle states; allowed transitions only; revision conflict; identical retry receipt; audit rollback; logout racing new login; suspension expiry racing ban/deletion; host stays offline after resume/unban. |
| Active interactions | Old JWT/refresh fails as appropriate; chat closes/status/push checks hold; calls end and bill once through normal cleanup; RTC failure/restart is observable and retries durably. |
| Deletion | Origin-aware `can_restore` and actual restore agree; restricted-state scheduling, origin-conflict and already-deleted cases; prior bans/age restrictions survive; cancellation re-evaluates expired suspensions and does not consume self-restore quota; existing self-delete OTP/active-call/grace/restore limits stay intact; reminders honor origin/deadline; deferred-erasure cancellation serializes safely with finalization; physical purge retries work. |
| Financial retention | Deletion/suspension does not forfeit earnings or clear uncertainty. Only never-dispatched payout cancellation releases safely; late provider settlement/reversal works once for retained/deleted owners. |
| Policy boundaries | ₹100, rolling 24 hours and withdrawal OTP remain unchanged. Live credentials/modes, nonzero host deductions and automatic numbered penalties remain unavailable. |
| Browser workflows | Capability navigation and direct-route denial; private image proxy/no caching; required reasons/confirmation; keyboard/focus behavior; conflicts and uncertain outcomes; queue-filter retention; operation result distinguished from payout result; expired-session recovery. |
| Preservation | Twelve unfinished files plus runtime/config/APK hashes match. No real user's status/session, KYC approval, payout or database is altered by test fixtures. |

After implementation, run focused backend regressions with disposable PostgreSQL databases and synthetic identities/provider fixtures, then the complete backend suite/build and deterministic OpenAPI/Dart generation. Run admin typecheck/build and browser journeys against the real test backend with intercepted email/provider transports, not solely fake frontend responses. Add browser checks to CI with bounded runtime and useful failure artifacts that contain synthetic data only. Run repository checks, production dependency audit, staged/committed secret scans and exact diff validation. Run affected/full mobile gates when restore/correction contracts or mobile presentation changes. Keep the existing CI shard deadline and required aggregate intact.

For this documentation-only checkpoint, validate repository documents/links, diff/secret checks and preservation hashes. Do not claim application tests ran for code that has not been implemented.

## 11. Decisions and stop condition

- Owner confirmed privileged-admin-only cancellation of admin-origin deletion within the existing fourteen-day lifecycle, up to actual erasure as specified above.
- Keep external RazorpayX account/test acceptance and written CA policy confirmation as separate future prerequisites. This feature does not enable either live payments or deductions.
- Keep underage-unblock evidence policy and sensitive phone/gender/role/balance overrides outside ordinary Unban/Users actions unless separately scoped.

Planning is complete when the fresh branch is verified, these three workflows have concrete screens/contracts/transitions/permissions/retry/retention tests, the deletion choice is visibly recorded, and protected files/runtime are unchanged. Implementation is complete only when the corresponding end-to-end acceptance above and relevant CI checks pass; documentation alone does not satisfy that later stage.
