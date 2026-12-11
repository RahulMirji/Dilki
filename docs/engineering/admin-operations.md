# Admin financial and account operations

This implements the approved [admin operations plan](../planning/admin-kyc-withdrawals-users-plan.md). The dashboard adds Financial KYC, Withdrawals and Users alongside existing Host verification and Wallet payments. Live payments, tax deductions and automatic numbered-warning penalties remain disabled. The mobile ₹100 minimum, rolling 24-hour withdrawal interval, approved financial KYC and withdrawal OTP remain unchanged.

## Dashboard design

The overview adapts the supplied App1 template: a collapsible sidebar, compact sticky header, four independent stat cards, a fourteen-day activity chart, operational queue links, recent decisions and the oldest pending applications. It uses the existing Next.js/TypeScript stack, shared card primitives under `apps/admin/components/ui`, bundled Dilki branding and icons, and scoped workspace CSS. Auth screens keep their existing design. No stock staff profiles, synthetic growth percentages or project-management demo data enter the application.

Chart submissions and review decisions come from a bounded daily aggregation in India time. Seven/fourteen-day controls, keyboard-accessible values and a data table expose the same real series. Queue counts remain capability-scoped; unavailable counts are labeled unavailable. Workspace search navigates authorized sections and does not search or export private account identity. Narrow screens use a dismissible navigation drawer with focus handling.

## Access and deployment order

Deploy migrations before the new API/worker, then refresh restricted database grants, assign capabilities explicitly, and deploy the admin UI. The two additive migrations are `202612100001_admin_users` and `202612100002_admin_financial_operations`. They add account revisions, deletion origin and predecessor restrictions, default-denied Users capabilities, immutable account receipts/events, structured KYC audit context and durable reconciliation operations. Existing audit rows may have unknown revision context; the UI does not reconstruct it from notes.

Use the existing owner-only maintenance CLI with the migration connection; never place owner credentials in Next.js or `ADMIN_DATABASE_URL`:

```sh
pnpm backend:build
pnpm --filter @dilki/backend migrate
pnpm --filter @dilki/backend admin:manage grant
pnpm --filter @dilki/backend admin:manage users reviewer@example.com users_read on
pnpm --filter @dilki/backend admin:manage users reviewer@example.com users_manage on
pnpm --filter @dilki/backend admin:manage users reviewer@example.com users_delete on
```

Each Users grant is separate. Read access alone cannot change accounts; manage access does not authorize scheduling/cancelling deletion. Financial KYC requires `kyc_review`, withdrawal operations require `payout_review`, and financial summaries require `finance_read`. Existing `payouts` and `finance` CLI commands manage those permissions. The capabilities are projected as booleans in `/admin/v1/me`; navigation, server loaders/actions, authenticated proxies and the API check them independently. Revocation applies to already-open pages and queued reconciliation commands.

The restricted admin database login still cannot directly update `users.status`. Users reads and commands use bounded `SECURITY DEFINER` functions with a fixed search path, explicit execute grants and live session/capability checks. Account changes and audit receipts commit together. Do not broaden the admin login to an owner or disable its startup privilege check.

This implementation does not run these deployment commands against an existing application database. Before rollout, take the usual database backup and exercise migration, grant and capability setup in staging. To back out application behavior, revoke the new capabilities and stop accepting reconciliation commands before rolling back UI/API code. Keep additive schema, receipts, financial records and the origin-aware deletion guard. An older self-restore client cannot bypass that guard. Do not drop tables or rewrite admin-origin deletion records to make an older server restore them.

## Financial KYC

The queue supports pending, verified and rejected states, scoped search/date/account filters and stable pagination. Review shows current masked payout details, deliberately revealed private identity, private documents and recorded history. Restricted-account metadata remains inspectable where retained, but approval admission remains strict.

New revisions accept at most three documents. Larger legacy manifests produce an explicit limit block. Approval verifies the exact current manifest, revision and beneficiary version. It reads bounded private document bytes outside the account lock, checks integrity, then rechecks the manifest and versions inside the decision transaction. Missing, erased, changed or corrupt evidence cannot approve. Browser acknowledgements reset on revision/document changes and require each image to load before review confirmation.

Approval and correction require a private audit note. A rejection also requires a supported public correction code; mobile receives that code, never the private note. Approval represents audited manual review only. It does not assert Aadhaar-linked-mobile verification, provider PAN checks or bank ownership checks that did not occur. Reviewed records are read-only. Changed submissions produce a conflict rather than silently redirecting a pending decision.

## Withdrawals and reconciliation

The withdrawal queue separates application, provider and funds status. Detail shows exact paise-based gross, platform fee, TDS, GST and net amounts, accepted destination/version, recorded provider costs, settlement journals and available history. Host deductions remain zero. Provider approval is not a new Dilki approval step. No live-mode switch, rate editor, manual mark-paid/refund control, balance editor or admin withdrawal-on-behalf action is provided.

An authorized operator can submit one durable reconciliation request with a reason and UUID request key. An identical retry returns the original receipt; a changed payload conflicts. The UI retains only opaque recovery references and nonsensitive concurrency context in session storage. It never stores private notes or credentials there. A lost response is recovered by actor/target/request key before another action is offered.

The existing payout worker processes ordinary settlement first, then at most two operator commands per cycle. Commands use fenced 30-second leases, recheck live actor/session/authentication version and capability, and retain their outcome independently of payout state. Provider-read failures allow an initial check and at most three retries, with 30/60/120-second backoff within five minutes. A busy withdrawal reschedules after ten seconds without consuming a provider check. Revoked authorization cancels the command, not the payout.

An existing provider transfer is queried through the original settlement service. An uncertain earlier create without a provider ID remains held for investigation; reconciliation cannot create a replacement transfer. Completed settlement survives transient provider-read failures and mismatched evidence remains visible for attention. Operation success does not mean the transfer completed. The existing provider-backed settlement/reversal paths continue after account restriction or deletion.

## Users and account lifecycle

### Registration and payment reporting

Registration reporting retains today, yesterday, the last three calendar days, the last seven calendar days and all-time cohorts. Boundaries use `Asia/Kolkata`; three/seven days include today. The report counts retained accounts, including hosts and deleted accounts, and shows the user/host split. These are registration cohorts: paid means that an account registered in that row has at least one successful wallet recharge, at any time. Repeat successful orders increase the amount but do not count the account twice. Pending, failed and review orders do not count as paid.

The main presentation is a grouped bar chart, defaulting to the last seven days. Blue bars represent registrations, green bars paying accounts, and amber bars accounts yet to pay. The date filter sits at the top right and offers today, yesterday, last three days and last seven days. Totals above the graph link to the selected cohort; hover/focus reads individual days, and an expandable data table gives accessible exact values. Empty days remain zero. The API retains the earlier cohort summaries for compatibility and adds seven zero-filled daily rows; no sample activity is invented.

Counts link to the matching directory using explicit inclusive-from/exclusive-to timestamps. The directory retains role/status/search/date filters and pagination, adds Paid/Not paid filters and shows the full matching count. Custom date filters remain available. Account summaries add profile fields, last device activity, call/message counts and payment status. The Financial tab adds exact paise-based recharge totals and first/last payment times; Payments shows paginated order history. No chat text, device tokens, raw provider payloads or financial identity is added.

Payment figures currently use TEST orders only and say so in the UI. Live payments and taxes remain disabled. Registration reporting needs `users_read`; monetary values, paid/not-paid counts, filters and histories additionally need live `finance_read`. Without finance access those fields are unavailable rather than invented zeros. Refreshing after revocation clears previously visible payment counts.

Deploy additive migrations `202612110001_admin_user_insights` and `202612110002_admin_registration_chart` before the updated API and dashboard. They add two reporting indexes and restricted reporting helpers, and extend the existing authorized read function without changing records, sessions, balances or action ownership. Existing function grants remain valid. Roll back UI/API first and retain the additive functions/indexes; old callers continue reading their existing keys. No data backfill or payment activation is required.

Users covers both normal users and hosts. It provides scoped public-ID/name search, role/status/date filters, stable pagination, masked phone numbers and private POST-only exact phone lookup. Detail includes calls, warnings, safe session metadata, immutable admin history and permission-scoped financial links. It does not expose chat contents, tokens, full bank details, identity documents or unrestricted exports.

Supported commands are suspend, resume, ban, unban, force logout, schedule deletion, cancel deletion, issue a call-bound warning and reverse a warning. Each uses an expected account revision, stable request key, private audit note and immutable receipt. Public restriction reasons use existing mobile codes. Ban and deletion require typed target confirmation. There are no bulk destructive actions or immediate permanent-erasure controls.

Suspension and ban immediately revoke existing sessions, refresh/step-up state, delivery destinations and host presence. Existing call workers finish active calls through normal billing and cleanup; the UI does not claim instantaneous RTC teardown. Force logout preserves account status; replaying the original receipt cannot revoke a later login. Suspension expiry is bounded in the existing worker and checked on admission, comparing the current admin restriction generation. An expired old suspension cannot clear a newer ban, age block or deletion.

Deletion uses the existing fourteen-day lifecycle. Admin-origin deletion can be cancelled only by an authorized administrator before erasure commits. Mobile reports administrator-managed deletion in all five languages and cannot self-restore it. Cancellation restores the correct predecessor restriction, keeps sessions revoked and the host offline, and does not consume the user's self-restore allowance. Existing user-origin deletion, OTP, active-call refusal, reminder and restore-limit rules remain intact. Self-restore reminders are suppressed for admin-origin requests; no informational template or live sender is activated.

Financial evidence, uncertain transfers and retained records stay with existing retention/finalization workers. Warnings remain explicit, reversible and tied to an eligible ended call. Warning counts do not trigger numbered penalties.

## Validation

Run checks from a clean checkout so Next.js-generated files do not overwrite unrelated local work:

```sh
pnpm install --frozen-lockfile
pnpm backend:test
pnpm --filter @dilki/admin typecheck
pnpm admin:build
tools/test-admin-browser.sh
PARITY_CAPTURE_MISSING=0 tools/check-mobile.sh
pnpm audit --prod --audit-level high
make check
```

Backend integration uses disposable PostgreSQL databases and synthetic users. Local admin tests require `ADMIN_TEST_DATABASE_URL` pointing to a dedicated restricted reviewer login; CI creates its own reviewer. The browser runner uses real HTTP API/Next.js builds, synthetic documents/video, captured email OTP, simulated payouts and isolated databases/media. It stops only its own processes. No real SMS, email, provider payment, application data reset or service restart is required.

Coverage includes permission denial/revocation, account revisions and retries, receipt recovery, access cleanup, deletion predecessor policy, warning reversal, KYC manifest/integrity races, restricted grants, exactly-once settlement, uncertain transfer holds, command fencing/retry bounds and browser workflows. Generated OpenAPI remains authoritative; admin operations stay excluded from the mobile Dart transport.

Initial validation of the implementation candidate passed 516 backend tests, 2,027 mobile tests, 14 Chromium browser workflows, the production admin build/typecheck, deterministic OpenAPI generation, the production dependency audit and repository gates. The mobile suite reported 436 missing-reference visual skips. Desktop and narrow-screen renders were inspected. All twelve preserved unfinished files and five runtime/artifact hashes stayed unchanged. No APK build/install, existing-database migration, provider activation or application-data reset was performed during that initial validation.

The 11 December registration-reporting follow-up passed 517 backend tests, 22 Chromium workflows, admin production build/typecheck, deterministic contracts and repository checks. All 904 tracked mobile files, twelve unfinished paths and five runtime/artifact hashes were preserved. A private PostgreSQL 18 backup preceded the reporting migration on the existing local database; hashes of users, mobile/admin sessions, ledger balances and financial KYC matched afterward. The local API was reloaded without resetting data or login. Production remains undeployed.
