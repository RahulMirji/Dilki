# RazorpayX host payouts, financial KYC and withdrawal OTP

| Field | Detail |
|---|---|
| Status | Audited implementation proposal, 9 December 2026. Planning only; no payout routes, schema or provider configuration changed. |
| Working branch | `codex/razorpayx-payouts-kyc`, created and checked out directly from freshly fetched `origin/dev` at `9313edc2f3c3aff8d1b318c0a83f66c0474c0001`. |
| Confirmed owner decisions | Hosts withdraw earned INR to their bank account or another supported payout destination only after KYC approval and withdrawal OTP. Minimum withdrawal is ₹100. One new withdrawal is allowed per rolling 24 hours from the previous accepted withdrawal. Evaluate all RazorpayX payout methods and expose those actually enabled and suitable. Keep live payments disabled. No RazorpayX account/test access exists yet: setup first, with audited manual financial KYC plus available checks. |
| First implementation target | A complete local/test host withdrawal lifecycle, followed by an explicitly configured RazorpayX test integration using synthetic beneficiaries. No real-money transfers. |
| Preserved work | All twelve unfinished paths in the [branch guide](../engineering/branch-context.md) remain byte-for-byte unchanged. The unfinished mock payout module is not a provider adapter. |
| Related | [Wallet implementation](razorpay-wallet-integration-plan.md), [wallet economics](development-wallet-economics.md), [MVP billing](diamond-wallet-mvp-update-plan.md), [non-payout completion](../engineering/non-payout-api-completion.md), [account deletion](../engineering/account-deletion.md), [API conventions](../engineering/api-guidelines.md), [mobile delivery rules](../../rules.md). |

## 1. Outcome and boundaries

An eligible approved host can see settled INR earnings, complete financial KYC, save a supported beneficiary, select a rupee amount, review a server quote, verify a purpose-bound OTP and submit one durable withdrawal. The app can recover the same request after a lost response or process restart. History reports the provider outcome and the actual disposition of the earnings reservation separately. A delayed reversal restores the claim exactly once.

This slice covers the nine missing client operations, the necessary recovery/admin/provider support, private KYC documents, beneficiaries, exact paise accounting, worker reconciliation, notices and mobile integration. Existing consumer recharges, call/chat prices, whole-diamond charging, historic earning rates and release signing remain unchanged.

Live collection payments and live payouts remain unavailable. Do not change the existing `rzp_test_*` acceptance guard, turn on a live flag, convert TEST balances into LIVE claims, transfer real funds, collect real identity documents during tests or reuse real beneficiary data as fixtures. Razorpay Route, subscriptions, gift/referral payouts, unsupported PayPal/local-wallet integrations, a new moderation console and a full accounting system are outside this slice. Additional provider payout types must be assessed against actual account entitlement and cash-disbursement suitability rather than assumed available.

The implementation is complete only after both the local tests and the separate provider-test acceptance in section 16 pass. A simulation demonstrates local behavior; it does not establish bank delivery or identity verification.

## 2. Code audit: what exists and what is missing

The payout directory contains **69 files, of which 68 are empty**. Its only nonempty file is the current host-wallet response DTO. Names such as `request-withdrawal`, `reconcile-withdrawals`, `handle-kyc-webhook` and the admin payout controller are scaffolds, not operating services. No financial KYC, beneficiary, withdrawal or payout-policy tables exist in [schema.prisma](../../apps/backend/prisma/schema.prisma).

| Evidence | Observed behavior | Planning consequence |
|---|---|---|
| [HostsController](../../apps/backend/src/modules/hosts/api/hosts.controller.ts), line 28; [HostEarningsController](../../apps/backend/src/modules/wallet/api/host-earnings.controller.ts), line 23 | `GET /host/wallet` and `GET /host/earnings` work. The nine KYC/method/withdrawal operations do not have registered handlers. | Extend the existing wallet route. Do not register a second competing `/host/wallet` handler through the payout scaffold. |
| [WalletService](../../apps/backend/src/modules/wallet/application/wallet.service.ts), lines 113–162 | Accounts/postings use TEST. Earnings use `EARNINGS/INR_PAISE`; pending earnings are credits from unsettled calls. Withdrawals are explicitly disabled. | TEST payout claims only. No diamond conversion and no cash-out of these balances through live keys. |
| Same service, line 143 | Available earnings ignore payout reservations and frozen state. Lifetime earnings sum all positive lines. | Add a real availability projection. A payout reversal must not become new lifetime income. |
| [HostEarningsService](../../apps/backend/src/modules/wallet/application/host-earnings.service.ts), line 113 | History reads TEST earnings-account lines and groups them as earnings. | Separate payout debits/restorations from income summaries; otherwise a withdrawal distorts the earnings screen. |
| [Wallet billing migration](../../apps/backend/prisma/migrations/202612040001_wallet_billing/migration.sql), lines 28–76 | Bigint balances/reservations, realm/unit constraints, immutable journals and balanced lines already exist. | Reuse these invariants. Customer `reserve` includes diamond/pricing rules and cannot serve as the host paise reservation unchanged. |
| [HostWallet parser](../../apps/mobile/lib/features/payouts/data/host_wallet_repository.dart), line 24 | The INR branch rejects `withdrawals_enabled: true` and invents pending KYC/null method placeholders. | Replace the temporary read-only contract with typed INR eligibility and real KYC/method state. |
| [Host wallet screen](../../apps/mobile/lib/features/payouts/wallet/host_wallet_screen.dart), line 62 | INR hosts use `HostEarningsView`, without setup/KYC/history/cash-out actions. Those actions belong to the older diamond view. | Integrate actions into the current INR earnings design; adding backend routes alone is insufficient. |
| [Withdrawal repository](../../apps/mobile/lib/features/payouts/withdraw/data/withdraw_repository.dart), lines 33–135; [history repository](../../apps/mobile/lib/features/payouts/history/data/withdrawal_history_repository.dart), line 39 | Options, quote, create and history require diamond amounts. | Migrate every withdrawal input/output and all five locales to exact INR paise. |
| [Withdrawal controller](../../apps/mobile/lib/features/payouts/withdraw/withdraw_controller.dart), lines 208–267 | Every 4xx clears uncertain identity; pending keys are global, in memory and keyed only by amount. | Account-scoped durable request recovery with an immutable body/key; authentication, warnings and rate limits cannot imply that no payout exists. |
| [Account controller](../../apps/backend/src/modules/account/account.controller.ts), line 28; [AccountService](../../apps/backend/src/modules/account/account.service.ts), lines 25, 118–225 | Real step-up supports account deletion only. It already binds account/session/device and consumes a token inside the mutation. Resend currently invalidates all session purposes. | Generalize the real implementation carefully. Empty auth use-case/guard scaffolds are not reusable behavior. Preserve deletion semantics and purpose isolation. |
| [Step-up client](../../apps/mobile/lib/features/payouts/reauth/data/step_up_repository.dart), lines 77–88 | Sends `WITHDRAWAL`, with no amount, quote or destination binding. | Send a server-issued intent and bind OTP/token to that exact withdrawal. |
| [KYC client](../../apps/mobile/lib/features/payouts/data/kyc_repository.dart), line 257; [upload DTO](../../apps/backend/src/modules/uploads/api/dto/avatar-upload.dto.ts), line 13 | Mobile uploads `KYC_DOCUMENT`, but the signer permits only avatar and verification-video purposes. | Implement the complete private document lifecycle, not only a new enum. Financial KYC is separate from host video verification. |
| [Admin authentication](../../apps/backend/src/modules/admin-access/application/admin-auth.service.ts), line 27 | Existing capabilities are `finance_read` and `pricing_write`. | Add explicit financial-KYC/payout permissions; neither a mobile host nor a pricing editor may approve KYC or fabricate completion. |
| [RazorpayGateway](../../apps/backend/src/modules/wallet/infrastructure/razorpay-gateway.ts), line 129 | Existing gateway is for test customer collections. Its webhook secret and reconciliation belong to purchases. | Add an independent RazorpayX boundary, credentials/configuration namespace, webhook and jobs. Keep collections disabled for live use. |
| [Receipt worker](../../apps/backend/src/modules/wallet/application/receipt-exports.service.ts), line 338 | Durable preclaim, exact lease, account-first recheck and cumulative uncertainty now exist. | Reuse the worker structure and failure discipline for payouts, with financial holds and provider-specific idempotency. |
| [AccountService](../../apps/backend/src/modules/account/account.service.ts), lines 64, 109, 239; [current erasure function](../../apps/backend/prisma/migrations/202612080003_non_payout_completion/migration.sql), line 197 | Pending withdrawals are null; retained earnings aggregate realms; erasure freezes ledger accounts and releases phone identity. Generic posting refuses frozen/deleted owners. | Preserve realm-specific claims, add withdrawal/deletion coordination and permit only controlled late financial settlement after erasure. |

This audit used current source, registered modules and committed contracts. It did not change a database, call a provider or claim that a deployed endpoint had been tested.

## 3. RazorpayX findings verified for this plan

Provider facts below were checked on 9 December 2026. Confirm the enabled product/bank after account creation; documentation does not establish account entitlement.

| Provider finding | Design implication and source |
|---|---|
| Payouts use Contacts and Fund Accounts. API payouts require IP allowlisting and idempotency. | Plan beneficiary provisioning and a fixed outbound IP before the provider test. [Payout APIs](https://razorpay.com/docs/api/x/payouts). |
| Test mode has separate objects and a dummy balance. Some transitions require Dashboard actions; approval-workflow states are unavailable there. | Keep synthetic test data separate. Cover unavailable states with signed fixtures and record which transitions were actually observed. [Test mode](https://razorpay.com/docs/x/dashboard/test-mode). |
| The payout API takes integer paise in INR. Its amount excludes the provider fee/tax debited from the business account. | Distinguish host deductions from provider operating costs. The source debit account is the merchant's account, not the host's bank account. [Idempotent request API](https://razorpay.com/docs/api/x/payout-idempotency/make-request). |
| `X-Payout-Idempotency` must remain identical with the request body when retrying one payout. UUID v4 fits the documented header constraints. | Use a persisted provider-attempt UUID; do not replace its key after a timeout. Contact/fund-account creation does not automatically inherit this payout guarantee. [Payout idempotency](https://razorpay.com/docs/api/x/payout-idempotency), [request contract](https://razorpay.com/docs/api/x/payout-idempotency/make-request). |
| Current-account UPI access is account/bank dependent. New merchants cannot assume access to RazorpayX Lite. | Bank payout first; advertise UPI only after the chosen account supports it. [Payouts and account modes](https://razorpay.com/docs/x/payouts). |
| The legacy Fund Account Validation guide limits that service to Lite. A completed validation transaction alone does not mean the beneficiary is valid. | Do not promise penny-drop/PAN checks for an uncreated account. Confirm a currently available verification service; inspect its actual validation result and name evidence. [Fund Account Validation](https://razorpay.com/docs/x/fund-account-validation). |
| Merchant activation/KYC enables the business to make live payouts. It does not approve each Dilki host. | Keep merchant onboarding, host financial KYC and beneficiary validation as separate records/decisions. [API keys and activation](https://razorpay.com/docs/x/dashboard/api-keys). |
| Payout events can be duplicated/out of order. Signature validation uses the raw bytes; event ID deduplication is separate. | Persist authenticated events first, then reconcile asynchronously. [Webhook validation](https://razorpay.com/docs/webhooks/validate-test). |
| A processed payout can later reverse. A failed current-account payout may still await a reversal credit. | Preserve late-reversal handling; never release a hold merely because a failure label arrived. [Payout lifecycle](https://razorpay.com/docs/x/payouts/states-life-cycle). |

There is a material documentation inconsistency: the generic [webhook guide](https://razorpay.com/docs/webhooks/validate-test) describes ignoring events after terminal states, while the dedicated [payout lifecycle](https://razorpay.com/docs/x/payouts/states-life-cycle) explicitly permits late reversals. The implementation must fetch authoritative payout/reversal evidence, retain the audit trail and support `COMPLETED → REVERSED`. Confirm this behavior for the selected bank during provider acceptance rather than suppressing reversal events.

## 4. Money and eligibility contract

All financial quantities use **integer paise**, with `currency: "INR"` and `realm: "TEST"` in responses. Examples: ₹500 is `50000`; ₹500.25 is `50025`. No endpoint accepts consumer diamonds as a withdrawal amount. No floating-point multiplication or revaluation using today's earning rate is allowed.

Internally use bigint; validate positive safe integers at the API boundary and tighter published policy/provider limits. Preserve the existing exact-number checks. The server selects the permitted realm; a client cannot choose LIVE. Reject legacy `amount_diamonds` with a typed validation/update error instead of silently converting it.

Define these fields explicitly in the extended wallet and options responses:

| Field | Meaning |
|---|---|
| `earnings_balance_paise` | Posted earnings-account balance, including unsettled accrual and excluding already posted withdrawal debits. |
| `pending_earnings_paise` | Posted credits whose earning service has not settled yet. This is the old wallet's `pending_paise`; it is not a withdrawal. |
| `reserved_withdrawal_paise` | Sum of active withdrawal holds. |
| `available_paise` | `max(0, earnings_balance - pending_earnings - reserved_withdrawal)`; zero for a frozen/ineligible account. Rechecked under locks. |
| `lifetime_earned_paise` | Economic earnings under the existing earning policy. Payout reversal credits do not increase this total. |
| `withdrawals_enabled` | Current TEST capability and host eligibility, not just presence of credentials. |
| `blocked_reasons` | Stable codes such as KYC required, method unverified, cooldown, restricted account, disabled provider or unpublished policy. |
| `minimum_paise` | Owner-approved minimum: `10000` (₹100). |
| `withdrawal_interval_seconds` | Owner-approved rolling interval: `86400`, independent of midnight or calendar dates. |
| `next_withdrawal_at` | Authoritative timestamp when a new withdrawal may be accepted; null before the first accepted withdrawal. |

Keep existing `available_paise`/`approved_paise` compatibility where their meaning remains valid. Deprecate the ambiguous `pending_paise` display in favor of separate pending-earning and reserved-withdrawal labels. Version the capability/contract response so old app builds retain read-only earnings rather than failing when withdrawals become available.

An eligible host must have an active account, completed/approved host onboarding, current legal consent, approved financial KYC, a verified current beneficiary version, no active withdrawal or method-change cooldown, at least ₹100 of available settled earnings and an enabled TEST payout policy. Each requested withdrawal must also be at least ₹100. Recheck account/session/device and all mutable conditions at submission. A warning gates a new request; it does not confiscate money or prevent reconciliation of an already accepted payout.

### Confirmed withdrawal timing

Allow one new accepted withdrawal per host/account and realm every **24 hours**, measured from the database timestamp at which the previous withdrawal request and reservation committed. A request accepted at 3:00 pm opens the next slot at 3:00 pm the following day, not at midnight and not 24 hours after delayed bank processing.

Persist `accepted_at` and its `next_withdrawal_at = accepted_at + 24 hours` on the withdrawal. Under the account lock, check the most recent accepted withdrawal before creating another; this serializes simultaneous attempts from multiple devices. Neither logout, editing the beneficiary nor a calendar-day change resets this deadline. Return the deadline and server time for the countdown; enforce it server-side at quote/OTP eligibility and final submission, with a typed `WITHDRAWAL_COOLDOWN` error and retry time.

An idempotent retry or recovery of the same withdrawal does not create another withdrawal or move the clock. Validation failures before acceptance never start it. A later provider failure does not restart or extend it; an exception allowing an early new request after a definitively unsuccessful payout would require an explicit policy decision. Pending/unknown results must never reset eligibility merely to permit another transfer. This rolling withdrawal interval is separate from any proposed beneficiary-change security cooldown or optional amount caps.

## 5. Proposed mobile API surface

All paths below are relative to `/v1`. Use the current authenticated device-bound session, typed errors and generated OpenAPI/Dart transport.

| Operation | Request and authoritative result |
|---|---|
| `GET /host/kyc` | Real status, revision, required next action, masked identity, beneficiary check, rejection/review reason and dated timeline. No full PAN or document URL. |
| `POST /host/kyc` | `START` creates/retrieves a draft; `SUBMIT` freezes the current identity/document/method revision for review; `RESUBMIT` creates a replacement revision. Mutations require a stable idempotency key. |
| `POST /host/kyc/documents` | Attach an owned, completed private upload to a draft revision using `{upload_id, kyc_revision}`. No cross-owner/reused/rejected assets. |
| `GET /host/payout-method` | Current method ID/version, masked destination, verification state, supported rails and authoritative cooldown. |
| `POST /host/payout-method` | Save BANK/UPI fields with holder identity, expected revision, idempotency key and beneficiary-change step-up where required. Store PAN only in the identity record, not duplicate destination records. Return a new version and pending verification state. |
| `GET /host/withdrawals/options` | Available/reserved/pending earning paise, ₹100 minimum, policy version, `withdrawal_interval_seconds`, `next_withdrawal_at`, server time, optional amount caps, supported rails, current masked method and eligibility reasons. |
| `POST /host/withdrawals/quote` | `{amount_paise, currency:"INR", payout_method_id, payout_method_version}`. Return a persisted short-lived quote with exact deductions/net, expiry, TEST realm and method/policy/KYC revisions. |
| `POST /host/withdrawals` | `{quote_id}` plus `Idempotency-Key` and `X-Step-Up-Token`. Consume the proof and reserve money in one transaction; return 202 and the owned withdrawal resource. |
| `GET /host/withdrawals` | Account-owned newest-first keyset history with INR amounts, stable application status, funds status, masked destination, timestamps, failure/review reason and UTR when actually available. |

These are the **nine missing operations**. The quote intentionally changes the unfinished client's GET to POST because it creates an immutable server snapshot. No implemented GET contract is being removed. The client and tests must change together; diamond requests remain unsupported.

Required support operations:

- Extend existing `GET /host/wallet`; retain `GET /host/earnings` with accurate income-only aggregation.
- `GET /host/withdrawals/:id` for owned detail/status and `GET /host/withdrawals/by-request/:key` for recovery after a lost create response. Register the static recovery path ahead of `:id`. A 404 alone is not permission to replace a request key.
- Add owned status/history/recovery reads to the explicit warning/restricted-account recovery allowlists where an authenticated session can read retained financial state. This does not admit a new quote, beneficiary change or transfer for a restricted/deleting account.
- Extend `/auth/step-up/send` and `/auth/step-up/verify` for purpose plus protected intent. Preserve the existing deletion request shape and operation IDs.
- Add a separate signed `POST /webhooks/razorpayx` inbox. Do not route payout payloads through the collections webhook.
- Add narrowly permissioned KYC review, withdrawal inspection/reconciliation and test-policy administration. A provider-specific KYC webhook is unnecessary for the selected manual review flow; add one only for a selected verification service with a real contract.

### Quote and OTP example

The following is a proposed TEST contract, not approved commercial pricing:

```json
{
  "quote": {
    "id": "server-generated-uuid",
    "realm": "TEST",
    "currency": "INR",
    "amount_paise": 50000,
    "fee_paise": 0,
    "withholding_paise": 0,
    "net_paise": 50000,
    "payout_method_id": "server-generated-method-uuid",
    "payout_method_version": 2,
    "policy_version": 1,
    "kyc_revision": 1,
    "expires_at": "server-generated-ISO-timestamp"
  }
}
```

`amount_paise` is the total earnings debit. `net_paise = amount_paise - fee_paise - withholding_paise` is the beneficiary transfer. Provider fees/tax are separate business costs unless an approved policy explicitly charges a disclosed host fee. A zero test deduction is not a conclusion about live tax treatment.

## 6. Withdrawal OTP and retry sequence

1. Persist the chosen quote and a UUID withdrawal request key in encrypted account-scoped recovery storage before requesting OTP. The confirmation UI displays the quote's amount, deductions, net and masked beneficiary, not a recomputed estimate.
2. Send `{purpose:"WITHDRAWAL", quote_id, request_key}` to step-up/send. The backend constructs an intent fingerprint including account, session, device, realm, quote amount/net, method version, KYC/policy revisions and request key. Reject an expired/ineligible quote before sending.
3. Use the registered phone and existing OTP provider/policy. Reuse shared phone/account/device/IP/subnet and spend budgets, with a purpose/intent-specific namespace. Proposed initial limits match current safeguards: six digits, five guesses, 60-second resend, five-minute challenge and five-minute verified proof. Quote expiry remains independently authoritative.
4. Verify `{purpose, intent_id, challenge_id, code}`. Return a hashed-at-rest, single-use token bound to that intent. Login/deletion codes, another session/device, another amount or a changed beneficiary cannot authorize the withdrawal.
5. Submit `{quote_id}` with the original request key and proof. Lock account/session, beneficiary, earnings account, quote and step-up in a consistent order. Recheck approved KYC, the ₹100 minimum, the rolling 24-hour deadline, optional amount limits and available funds. Atomically create one withdrawal/hold/job, persist the next eligible time and consume the proof. Invalid requests must not leave a partial hold or consumed proof.
6. For an already accepted key, return the same owned result after validating the request fingerprint, before checking expired quote/token or consuming another OTP. A changed quote under that key returns 409. Reading an existing result does not authorize a second transfer.
7. After an uncertain response, authentication refresh, warning gate, 429, timeout or parser failure, preserve the key/quote. Recover status or retry the exact request. Do not generate a new key merely because status temporarily returns 404: the original request may still be in flight. The create transaction's unique key and lock must converge both attempts.
8. After process restart or sign-in, first recover any stored account attempt. A new session may read its account's existing withdrawal; an old proof cannot create a new one. Persist the key/quote and safe status, never OTP codes, bearer tokens or full destination details. Clear proofs/sensitive drafts on logout and fence every late response with `expectedAccountId` and a generation check.

Generalize the actual AccountService step-up implementation through a small shared protected-action service; retain deletion behavior and tests. Add purpose-specific SQL constraints/intent fields in a new migration. Resend must invalidate only the relevant purpose/intent, while rate/guess budgets cannot reset by switching purposes. The account deletion path must still reject a withdrawal token and vice versa.

Saving/replacing a beneficiary is another sensitive protected action. Use a separate `PAYOUT_METHOD_CHANGE` intent bound to the normalized draft fingerprint and expected version. It cannot authorize withdrawal. Do not enable the currently unimplemented biometric path as a substitute for server proof.

## 7. Ledger, reservations and payout state

Use the existing INR earnings account's reservation aggregate plus one durable hold per withdrawal. Do not borrow customer diamond reservations or move old earnings to a new unit.

| Event | Required accounting |
|---|---|
| Accepted local request | Increase `reserved` by the quoted total debit; insert the unique ACTIVE hold and durable provider intent in the same transaction. Balance remains unchanged. |
| Definitive rejection before any transfer, or confirmed safe cancellation | Release the ACTIVE hold exactly once. Do not add a compensating earning credit because no earnings debit was posted. |
| Confirmed processed payout | Consume/reduce the reservation and post the earnings debit once, in one transaction. Balanced INR lines allocate beneficiary net, explicit host fee and withholding to their respective clearing/liability accounts. |
| Reversal before a debit was posted | Release the reservation after provider/reversal reconciliation. |
| Reversal after completion | Post one linked compensating journal using the saved fee/withholding reversal policy; TEST fixtures restore the full original debit. Never rewrite the original journal. |
| Unknown create/send/result, processing delay or unresolved provider failure | Retain the hold and expose REVIEW/processing with the correct funds status. A timeout or exhausted retry budget is not proof of a refund. |

Prove `sum(ACTIVE holds) = earnings_account.reserved`, per account and realm. Daily limits use the request's immutable Asia/Kolkata date and include unresolved reservations, not only completed requests; an idempotent retry consumes no additional daily allowance. Concurrent calls settling earnings and concurrent withdrawals serialize on the same account/ledger locks. Snapshot the policy; later pricing changes cannot alter an accepted withdrawal.

The payout ledger writer should reuse balanced-journal mechanics with source IDs such as WITHDRAWAL and WITHDRAWAL_REVERSAL. Journal operation keys include realm, withdrawal and action; unique constraints fence duplicates. Pricing references are nullable for payout journals: do not invent a call-pricing version for a transfer. Existing financial rows remain immutable.

Update both lifetime calculations and earning-history queries so a withdrawal debit/restoration does not become negative/new operating income. Preserve actual call/chat earning adjustments and their original denominations. Add regressions for lifetime/history before withdrawal, after completion and after late reversal.

### Stable application states

Keep `provider_status` separate from application `status` and `funds_status`:

| Provider/local condition | App state | Funds state |
|---|---|---|
| Durable request, not dispatched | REQUESTED / SUBMITTING | RESERVED |
| Provider pending/queued/processing | PENDING_APPROVAL / QUEUED / PROCESSING | RESERVED |
| Confirmed processed and journal committed | COMPLETED | DEBITED |
| Definitive no-transfer rejection | FAILED | RELEASED |
| Confirmed safe cancellation | CANCELLED | RELEASED |
| Reversal reconciled | REVERSED | RELEASED or RESTORED, depending on whether a debit existed |
| Ambiguous result or failed transfer awaiting financial resolution | REVIEW | RESERVED, or DEBITED if a prior completion is unresolved |

Provider `failed` does not itself prove that cash has returned. Fetch the payout and relevant reversal/transaction evidence before releasing/recrediting. Stale processing events cannot regress a completed state; a verified late reversal remains valid. Use one transactional transition service for worker, webhook and operator-triggered reconciliation.

## 8. Financial KYC and private documents

Keep three independent concepts: host video approval, host financial identity review and beneficiary verification. A created Contact/Fund Account, a syntactically valid PAN, a successful document upload or an OTP is not a verified host identity.

The confirmed first implementation uses audited manual review. Use synthetic identity/documents in local/provider tests. An external bank/PAN check is supplementary only when a documented, enabled service exists; do not build a fictional RazorpayX KYC/PAN endpoint or infer a PAN result from a bank name.

Proposed lifecycle: NOT_STARTED → DRAFT → IN_REVIEW → VERIFIED or REJECTED. MANUAL_REVIEW means an explicitly escalated decision, not an automatic approval after three failed checks. START/RESUBMIT establish a draft; SUBMIT locks the identity, consent version, document set and beneficiary revision reviewed. Changes create a new revision and invalidate affected quotes/proofs. An unchanged normalized identity need not be re-collected for every retry.

Store legal name and PAN in a dedicated encrypted identity record with key version and masked projection. Validate syntax, existing adult eligibility and ownership; show verification evidence separately from a review decision. Do not add an Aadhaar collection flow or duplicate full documents simply because a scaffold mentions KYC. Required document types, retention and the real review checklist require the policy decisions in section 15 before real identity data is collected.

Extend uploads end to end for KYC_DOCUMENT: purpose authorization, bounded JPEG/PNG formats for the current camera flow, byte/content/hash checks, private quarantine/final keys, scan status, expiry and cleanup. PDF support can wait unless an approved document checklist requires it. No avatar URL, public media route, image preset, shared CDN cache or verification-video publication rule may expose financial documents.

Only the owner may attach an owned completed upload to the matching draft. Reviewers receive short-lived access through authenticated, audited least-privilege grants; tokens/URLs/documents must not appear in logs or general API projections. Separate financial-document retention from the existing seven-day verification-video policy. Delete abandoned/rejected uploads according to the approved schedule and implement access revocation/erasure for every storage key.

## 9. Beneficiary provisioning and cooldown

Keep the existing BANK/UPI form seam, but persist normalized, encrypted destination details and a versioned masked summary. PAN belongs to KYC identity storage even if the existing setup form submits it alongside beneficiary details. Never return the full account/PAN/VPA after save.

Create one realm-scoped provider Contact mapping per host and immutable Fund Account versions per destination. Use the host's audited legal-name snapshot. Preserve the exact beneficiary version for every quote, proof and payout. A later edit cannot redirect an in-flight transfer; do not deactivate an older provider fund account until related transfers are resolved.

Serialize provisioning per host/version and persist attempts/reference IDs. Do not assume the payout idempotency header protects Contact/Fund Account creation. After an uncertain provisioning result, reconcile under the selected provider contract or require review before another create. A provider object ID alone does not mark beneficiary ownership verified.

Bank details include the beneficiary's account-holder name, account number and IFSC. Support enabled bank transfer modes (IMPS, NEFT and RTGS) within their actual amount and operating constraints; ₹100 does not make every bank mode eligible. Support UPI to a saved UPI ID when actual account capabilities and test acceptance prove it. Discover all RazorpayX-supported cash-disbursement methods during setup and expose every enabled method that has a complete verified beneficiary/authorization flow. Evaluate any card/wallet product separately: a gift-card product is not automatically a cash withdrawal. Unsupported PayPal/local-wallet selections remain unavailable. Expose available methods and blocked reasons from the server so the app does not promise a rail that cannot run. [Provider payout modes](https://razorpay.com/docs/x/payouts), [Fund Accounts](https://razorpay.com/docs/api/x/fund-accounts).

A replacement requires step-up, expected-version checking and a policy cooldown. Existing UI's seven-day language is a proposal, not an approved live rule. Suggested TEST fixture: seven days for replacement, no delay for first setup; inject time in tests. Record `changed_at`/`withdraw_after` on the server. An idempotent retry must not restart the clock. Method changes invalidate unsubmitted quotes/proofs, not accepted withdrawals.

## 10. Provider adapter, jobs and webhooks

Use a small server-only RazorpayX adapter for provision/fetch beneficiary, create/fetch payout and supported reconciliation/cancellation actions. Reuse native HTTP, bounded timeouts, sanitized errors and raw-body HMAC mechanics; adding an SDK is unnecessary unless it provides required functionality. No provider secret enters Dart or web client bundles.

Persist the provider request body, hash, UUID key, source account binding, mode and local reference before I/O. Commit a leased SUBMITTING/uncertain claim before dispatch; then reacquire account-first locks, recheck eligibility and require the exact lease. Disabling new submissions must not disable status fetches, webhooks or settlement. A worker crash after provider acceptance cannot erase the evidence that money may have moved.

Retry the same logical attempt with the same `X-Payout-Idempotency` and byte-equivalent financial fields. Provider lookup is authoritative when an ID exists. If create timed out without an ID, reconcile or replay under the verified idempotency contract; `reference_id` alone is not a uniqueness guarantee. Do not invent a provider retention window: confirm it during setup, persist the deadline, and move unresolved work to REVIEW without releasing funds or generating a new key after that bound. Retain cumulative ambiguity through later rate limits or rejection.

The webhook route authenticates raw bytes against its dedicated TEST secret before parsing. Add only this signed provider endpoint to the explicit JWT/App Check public exceptions, with bounded body size and request limits; a public route is not an unsigned route. Bind the event to configured merchant/realm, deduplicate `(provider, realm, event_id)` and reject a changed payload under the same ID. Persist the inbox before returning 2xx; process financial work asynchronously. Match owned payout/fund account/reference/net/currency and fetch provider state on conflicts. Handle webhook-before-create-response, duplicates, out-of-order events and secret rotation.

Reconciliation runs independently of app sessions, polling due unresolved payouts with capped batches, backoff, leases and observable review reasons. Register the actual jobs in WorkerModule and exercise startup. Emit sanitized counts/ages for unresolved holds, mismatched amounts, disabled webhooks, provider balance issues and late reversals. Do not expose beneficiary/PAN/OTP/provider credentials in metrics or errors.

## 11. Additive schema proposal

| Record | Minimum invariant |
|---|---|
| `host_kyc_profiles` / `host_kyc_submissions` | Account ownership, encrypted identity/key version, immutable submission revision/consent/policy, review status and masked projections. |
| `host_kyc_documents` / `host_kyc_review_events` | Owned private media link and revision; append-only reviewer/action/reason/evidence time. No runtime ability to rewrite review evidence. |
| `host_payout_methods` / `payout_beneficiary_attempts` | Realm, current version, encrypted destination/fingerprint, Contact/Fund Account IDs, actual check result, cooldown and unique operation identity. |
| `payout_policy_versions` | Immutable versioned ₹100 minimum and 86400-second withdrawal interval, optional amount limits, fee/withholding rules, rail/method-change/review requirements and effective time. No unpublished LIVE defaults. |
| `withdrawal_quotes` | Owner/session, exact amounts, method/KYC/policy versions, request fingerprint, expiry and single consumption. |
| `host_withdrawals` / `host_withdrawal_holds` | Unique `(account, realm, client_key)`; immutable quote/destination snapshot, `accepted_at` and `next_withdrawal_at`; account/realm/accepted-time index; one hold and one financial action per transition. |
| `payout_provider_attempts` / `payout_webhook_events` | Unique provider key and provider payout ID per realm, immutable body/hash, durable claims/uncertainty, inbox deduplication and reconciliation evidence. |
| Existing step-up/ledger/outbox | Add purpose/intent binding and narrowly scoped payout references/permissions; retain existing records, constraints and balanced history. |

Deploy additive migrations before registering routes/jobs. Do not edit an applied migration. Restrict database grants as well as HTTP capabilities. Audit/update startup privilege/schema checks for the new evidence. Prove account/session, wallet, call/chat, pricing and existing journal hashes remain unchanged through a populated upgrade. Rolling back the app keeps financial tables, holds and a reconciliation-capable worker; it never resets balances or deletes provider identity.

## 12. Mobile work beyond endpoint wiring

- Extend the current INR HostEarningsView with available/reserved/pending summaries and setup, KYC, withdraw and history navigation. Preserve artwork and income filtering. Remove the parser's hardcoded disabled/KYC placeholders.
- Replace `amountDiamonds`, minimum/available diamond fields and fiat-conversion estimates across withdrawal/options/quote/create/history. Use exact localized rupee input with up to two fractional digits; map to paise without a floating-point parse. Preserve server limits and distinguish invalid precision, below minimum and insufficient settled funds.
- Display the ₹100 minimum and the next withdrawal time/countdown. Disable a new submission during the rolling 24-hour interval while preserving status/retry access for the existing withdrawal. KYC must be approved before money can be requested; a submitted or rejected KYC state is insufficient.
- Freeze the visible quote during OTP. Changing amount, method or expired quote requires a new quote/intent. Never submit the controller's newer mutable amount with an older proof.
- Replace global amount-keyed pending requests with encrypted account-scoped recovery. Reuse the existing account-generation and expected-account fencing patterns in host earnings, chat and receipt exports for setup, camera uploads, KYC, OTP and history too.
- Extend history enums for queued, cancelled, reversed and review. Replace the current blanket “diamonds refunded” failure text with authoritative INR funds status. Provider acceptance, completed bank processing, released reservation and restored debit are distinct messages.
- Remove unsupported automatic PAN/penny-drop/three-failures/instant-transfer promises. Update Help, notices and all five locale files with actual manual review, cooldown and TEST semantics. A technical mock must never display “verified” as a real check.
- Preserve existing approved-host routing, legal/warning restrictions and active-call lifecycle. Account changes must clear sensitive drafts and prevent a late upload, OTP or transfer result from populating the next account.

## 13. Admin, notices and account deletion

Add explicit `kyc_review` and payout review/reconciliation capabilities to the separate admin identity system, with minimum database grants. Reviewers must inspect a frozen submission revision, record a reason and never approve their own beneficiary through a mobile session. Reconciliation actions request provider verification; the empty “complete/fail withdrawal” scaffolds must not become arbitrary manual money/status setters. A full new admin console is unnecessary; use narrowly scoped existing admin surfaces or an authenticated operator tool first.

Extend the mandatory payouts/KYC notice category with real transition producers and localized templates. Select an explicit consumer for new outbox event types; the wallet consumer intentionally processes only `wallet.updated`. Inbox/history remains the source of truth if optional push delivery is unavailable. Notifications must not claim a real transfer in simulation or TEST mode.

Account deletion continues to preserve financial claims without forcing a host to abandon earnings or wait indefinitely for a provider. Under the same account-first lock order, stop new withdrawals/method changes after deletion begins. Cancel only provably unsent jobs and release their holds once. Keep dispatched/uncertain transfers, original account UUID and minimum provider evidence reconcilable after session revocation and PII erasure.

Add realm-specific pending-withdrawal/unpaid-earning summaries to the deletion response. Never attach an old payout to a new account registered with the same phone. Define a controlled settlement path for frozen/deleted earnings accounts: late processing may consume the original hold, and a late reversal may restore the sealed claim, without reopening general spending, identity or login access. Delete/restrict documents and unnecessary bank/PAN data under the approved retention policy; preserve only the evidence needed for financial reconciliation/legal holds. Provider Fund Accounts are not assumed deletable: confirm provider retention/erasure procedures and deactivate only when outstanding transfers permit it. Do not promise that deleting a Dilki profile deletes provider-held financial evidence. Test restore, erase, late webhook and reversal races together.

## 14. Implementation order and reviewable slices

| Slice | Work | Exit proof |
|---|---|---|
| 0. Account and policy preparation | Create RazorpayX test access; record actual account/bank/rail/verification capability matrix. Approve synthetic fixtures and TEST-only policy. Keep live credentials absent. Account access can progress in parallel with local work in slices 1–6. | Test keys/source identifier and webhook setup procedure documented privately; no real transfer; missing entitlement shown honestly. |
| 1. Contracts and persistence | Add DTOs, typed errors, versioned capabilities, additive tables/constraints/grants and exact money semantics. Extend the existing host wallet route. | Populated upgrade preservation; schema/ownership checks; generated contracts stable. |
| 2. Financial KYC and beneficiary | Private documents, manual review, versioned destination provisioning, protected replacement/cooldown and audited decisions. | Owner/reviewer authorization, missing checks, rejected/resubmitted revisions and account-switch tests pass. |
| 3. Quote, withdrawal OTP and reservation | Generalize real step-up without weakening deletion; bind quote/key/method; atomic unique request/hold/job. | Competing withdrawals, proof replay, mixed purposes, changed methods, expiry and lost-response recovery pass with the real database. |
| 4. RazorpayX test execution | Adapter, committed dispatch claims, signed webhook inbox, transition writer, provider fetch/reconciliation and late reversal. | Crash/timeout/duplicate/out-of-order fixtures pass; no double transfer/debit/recredit; worker module actually starts. |
| 5. INR mobile integration | Current earnings actions, rupee forms, frozen quote/OTP, durable account recovery, history and five-language content. | Existing INR host can reach all screens; narrow/large-text, precision, stale response and account replacement tests pass. |
| 6. Lifecycle and operations | Deletion/erasure settlement, notices, permissioned review/reconcile actions, alerts, retention and rollback procedure. | No lost financial claim; no document exposure; unresolved outcomes remain visible and funded. |
| 7. Full gates and provider acceptance | Clean-candidate backend/mobile/repository checks, dependency audit, migration/contract proof and explicit provider TEST exercise. | Evidence matrix below complete; unresolved provider entitlements are reported, never represented as successful acceptance. |

Slices are an implementation/review order, not a commitment to independent deployable partial payout features. Keep the capability disabled until the coherent host-to-ledger-to-provider recovery path exists. The implementation PR target remains `dev`; opening/publishing a PR or activating providers is not part of this planning-only change.

## 15. Decisions and setup still needed

Confirmed: **₹100 minimum; one new accepted withdrawal every rolling 24 hours; approved KYC required; bank details plus enabled supported payout methods; no account access yet; setup first; manual KYC plus available checks; live payments remain disabled**. No credentials should be pasted into a chat, committed or included in screenshots/logs.

| Input | TEST planning proposal | Before any future live use |
|---|---|---|
| RazorpayX product/bank and API entitlement | Discover during setup; bank-first rail; UPI unavailable until confirmed. | Provider approves actual business/category and enabled bank/rails; funded source account and fixed egress verified. |
| KYC policy/checklist | Audited manual review of synthetic identity/documents; real external checks only when enabled. | Confirm required host identity/tax/ownership evidence, reviewer authority, verification provider/contract and retention before collecting real documents. |
| Minimum and withdrawal interval | Confirmed ₹100 minimum and one new accepted withdrawal per 86400 seconds, starting at the previous accepted request. Apply to all supported payout destinations. | Preserve these owner-approved rules; any future change needs a new published policy version. |
| Optional upper amount caps | ₹10,000/request and ₹20,000/day remain synthetic test fixture proposals only, not approved commercial caps. Calendar-day amount caps do not replace the rolling 24-hour rule. | Confirm actual caps; configured rail limits may be tighter. |
| Fees and withholding | Zero host fee/withholding in clearly labeled TEST fixtures; store separate provider fees/tax. | Finance determines actual classification, deductions, rounding, tax documents, fee treatment on failure/reversal and responsibility for provider costs. Do not infer a legal tax rate from this plan. |
| Method-change cooldown | Proposed seven days for replacement, none for first setup; server-time fixture. | Approve duration, exemptions and secure recovery process. Existing UI wording is not approval. |
| Approval/risk holds | Direct TEST dispatch after verified KYC/proof/limits, with explicit review for uncertainty. | Decide thresholds, fraud holds and any maker/checker requirements; provider approval workflow is a distinct capability. |
| Operator identity and contacts | Continue explicit local/test content. | Legal operator, working support/grievance contacts and published payout terms/privacy are still pending from the earlier follow-up. |
| LIVE payable earnings | None. Existing earning balances remain TEST. | Separate approved source/funding/migration policy for LIVE liabilities. Live payouts cannot be enabled against TEST earnings, even if live collections are still intentionally deferred. |

Use configurable fixtures for tests, not environment defaults that silently become live policy. Unknown live policy or provider capability must fail closed. These inputs do not prevent implementing and proving the local TEST lifecycle; absent RazorpayX access does prevent claiming the external TEST acceptance is complete.

## 16. Validation and acceptance matrix

| Area | Required proof |
|---|---|
| Money | Exact paise input/output; no float/diamond conversion; no cross-realm writes; pending call income excluded; frozen account unavailable; balance/hold invariants; lifetime/history unaffected by payout reversal. |
| Authorization | HOST/approved onboarding/legal checks, UUID/owner/session/device binding, cross-account denial, scoped admin capabilities and immutable review/journal grants. |
| KYC documents | Unsupported purpose/MIME/size, unowned/reused/stale upload, private storage/reviewer URL access, malware/quarantine failure, log redaction and deletion cleanup. |
| OTP | Shared budgets, resend and five guesses; expiry; login/deletion/withdrawal/method-change separation; exact intent binding; token single use; logout/device replacement; no token consumption after rejected reservation. |
| Concurrency | Same-key duplicate taps; different-key/device withdrawals competing for one 24-hour slot; settlement versus hold; method edit versus submission; quote expiry; conflicting key payloads; exact 24-hour boundary and midnight not resetting eligibility. |
| Provider delivery | Timeout before/after acceptance, durable preclaim, process loss after send, expired lease, webhook before HTTP response, repeated/mutated events, wrong merchant/realm/amount/method, late reversal and failed-to-reversed flow. |
| Recovery | No new key/hold after ambiguous result; preserve identity across 401/403/429/5xx/parser errors; restart/relogin status lookup; no replay into another account; REVIEW never implies returned money. |
| Lifecycle | Deleting/restoring during each dispatch phase; no send after proven unsent cancellation; retained frozen-account processing/reversal; reused phone cannot inherit claims. |
| Mobile | Enabled INR wallet navigation; ₹99.99 rejected/₹100 accepted when eligible; 24-hour countdown and KYC-required states; exact decimals/Max, stale quote/method/OTP, unsupported rails, pending/review/reversal history, offline retry and all five languages at small width/enlarged text. |
| Infrastructure | Actual API/worker registration, bounded retries, signed raw-body route, explicit outbox ownership, webhook-disabled alerts and stable regeneration of OpenAPI/Dart. |

Run full `pnpm backend:test`, clean-candidate `make mobile-check`, `make check` and `pnpm audit --prod --audit-level high` for implementation. Preserve the twelve unfinished paths and exclude them from the candidate rather than repairing/discarding them. Repeat generated-contract comparison after independent generation and prove populated migrations preserve existing account/session, pricing and financial rows.

The separate provider acceptance must record: TEST key/source identifier configured privately; fixed egress allowlisted; synthetic Contact/Fund Account created; dummy balance funded; one exact-paise test payout; authenticated webhook and provider fetch matched; observed processing/completion/reversal recorded in local history; correct journal/hold balances; and unsupported states explicitly covered only by fixtures. Manual Dashboard state advancement is a TEST action, not evidence of automatic bank settlement. A missing provider product or account remains a named acceptance gap.

No APK is required for this planning task. Any later shared artifact must use `infra/scripts/voice-local.sh build-apk`, preserve sessions/data and pass the exact 50,000,000-byte gate. Physical-device OTP/document/call acceptance is separate from HTTP and provider-fixture evidence.

## 17. Configuration, rollout and stop condition

Proposed configuration is a separate `PAYOUTS_MODE=disabled|simulation|razorpayx_test` plus private `RAZORPAYX_*` key, secret, source-account and webhook settings. Simulation is explicit local/test behavior. The test adapter rejects live keys, non-test realm and unsupported environments. There is **no live payout mode in this slice**, and the existing collection gateway's live rejection stays intact.

Separate admission from drain/reconciliation controls. A kill switch stops new beneficiaries/quotes/withdrawals or dispatch, while already accepted transfers retain status/webhook/reconciliation and financial settlement. Default insufficient-provider-funds behavior should fail visibly without indefinite automatic queuing; handle queued events defensively if the account/product returns them. A provider shortage never deletes a host claim.

Roll out additive schema, API/worker, then capable mobile UI behind the TEST capability. Inspect migrations/permissions, idempotency and holds before enabling the allowlisted test accounts. Roll back admission first; keep the financial state and reconciliation worker. Reconcile every unresolved provider request before retiring an adapter or source account. Do not delete/reuse provider keys, ledger evidence or withdrawal request identities to make the dashboard look clean.

Stop after the test-only end-to-end acceptance is proven and documented, or report the exact unprovided provider entitlement needed for external acceptance. Live activation requires a separate owner instruction and a reviewed LIVE earning/funding/compliance plan; it is not the next automatic step after this implementation.
