# Paid wallet calls and chat implementation plan

> **Working MVP update, 5 December 2026:** Use the [MVP pricing and billing update plan](diamond-wallet-mvp-update-plan.md) for the newly supplied packages, whole-diamond rules, 10/60 call rates, four-message paid blocks and independent host earnings. This document retains the earlier implementation baseline. The new plan does not publish prices or alter financial history.

| Field | Detail |
|---|---|
| Status | Implementation in progress, 4 December 2026. Local/test collection and paid usage are implemented; see the runbook for validation and remaining device acceptance. |
| Purpose | Deliver user recharges, exact wallet accounting, paid voice/video, daily free chat, paid messages and host earning accrual across every existing entry point. |
| Source baseline | `codex/razorpay-wallet` at `20dfec4`. A fresh fetch on 4 December confirmed `origin/dev` at the same commit. Existing local changes remain preserved. |
| Commercial status | Temporary development rates. The client meeting is pending; small but important price changes are expected. |
| Related | [Editable rates and meeting checklist](development-wallet-economics.md), [Razorpay collection design](razorpay-wallet-integration-plan.md), [client questions](wallet-commercial-questionnaire.md), [backend rules](../architecture/backend-and-portability.md), [API conventions](../engineering/api-guidelines.md), [calling runbook](../engineering/foreground-voice-calls.md), [chat implementation](../engineering/text-chat.md), [branch context](../engineering/branch-context.md). |

## Accepted product behavior

Show **one diamond/minute for voice and three diamonds/minute for video** on Home host cards and host-profile pricing cards. Show the applicable quote in Quick Match. Keep Message controls unchanged. Keep the conversation header's two call buttons icon-only, without prices or diamonds; calls started there still use the same paid backend admission and settlement as every other call.

Home's balance/plus control opens the existing Recharge Store, screen 30. List one-time diamond packages there. The user's mention of plans refers to recharge packages under the established scope; recurring subscriptions, promotional rewards, transfers, withdrawals, financial KYC and payout execution remain excluded. Host earning accrual and read-only earning totals are included.

The first release of this work uses Razorpay test mode and explicitly enabled development accounts. Existing non-billable calls and free-test chat remain available through their current explicit boundary. Enabling a paid path must not reinterpret an old free-test flag or retroactively charge existing records.

The owner authorized implementation after this plan and explicitly deferred refunds. The [local testing runbook](../engineering/razorpay-wallet-local.md) records the implemented subset, configuration and acceptance boundaries. Refund/chargeback mechanisms below remain future design; there is no refund table, refund reversal or payout execution in this slice. Fifteen new commerce/billing tables are implemented.

## Rates and changeability

The [economics document](development-wallet-economics.md#after-the-client-meeting) owns editable commercial values and calculations. This plan owns implementation coverage.

| Item | Temporary development value |
|---|---|
| Display denomination | One displayed diamond = ₹3; 300 integer subunits per diamond |
| Internal purchase value | One subunit = one paise, without floating-point balances |
| Voice | Five subunits per connected second; one displayed diamond/minute; host earns two paise/second |
| Video | Fifteen subunits per connected second; three displayed diamonds/minute; host earns six paise/second |
| Accepted outgoing user chat | Ten free messages per IST calendar day across all hosts, then five subunits/message |
| Host paid-message earnings | Two paise per qualifying paid user message; host replies remain free |
| Recharge catalog | Twelve provisional packages, normalized to the chosen denomination; no bonus or subscription |

Published pricing versions store customer rates, host rates, denomination, quota and rounding policy independently. The present 40% host share is a derived development assumption, not a permanent constant. All customer amounts come from backend quotes. Recalculate the cost model after the client meeting; never copy prices into independent mobile constants.

Snapshot prices at purchase creation, call admission and paid-message commit. A new rate publication changes future operations, while retries return the original operation's result. A denomination change requires its own value-preserving conversion policy; it must not silently revalue existing balances. If later prices no longer divide into whole paise per second, use cumulative integer/rational accounting with the published rounding rule rather than rounding every tick independently.

## Code findings that determine the work

The mobile screens provide useful structure, but this feature needs a real financial backend and changes to existing call/chat orchestration.

| Current finding | Evidence | Required action |
|---|---|---|
| No commerce foundation exists in the 31-model schema. | [Schema](../../apps/backend/prisma/schema.prisma); wallet controller only returns `offer: null`. | Add pricing, ledger, purchases, recovery and billing persistence. |
| Shared commerce helpers are empty. | Wallet/ledger handlers, generic idempotency, webhook and outbox files are zero-byte scaffolds. | Implement and register the required services; filenames do not establish behavior. |
| Wallet UI requests unimplemented APIs. | [Store repository](../../apps/mobile/lib/features/wallet/store/data/store_repository.dart), [transactions repository](../../apps/mobile/lib/features/wallet/transactions/data/transactions_repository.dart). | Agree one real contract and regenerate its Dart transport. |
| Real mobile media currently depends on non-billable mode. | [In-call controller](../../apps/mobile/lib/features/calls/in_call/in_call_controller.dart), line 330; [media provider](../../apps/mobile/lib/features/calls/in_call/call_media.dart), line 150. | Separate RTC availability from financial billing mode. A paid call must still attach real media. |
| The foreground coordinator and summary transport also assume the free development path. | [Call coordinator](../../apps/mobile/lib/features/calls/foreground_calls.dart), line 76; [call repository](../../apps/mobile/lib/features/calls/data/calls_repository.dart), line 220. | Support explicit paid development calls without breaking background/PiP or free-test recovery. |
| Quick Match creates a call separately from direct-call transport. | [Match repository](../../apps/mobile/lib/features/match/data/match_repository.dart), line 115; [Quick Match backend](../../apps/backend/src/modules/calls/application/quick-match.service.ts), line 122. | Enforce wallet admission inside the shared repository transaction, not just the direct-call controller. |
| In-call top-up treats an order ID as added funds. | [Low-balance controller](../../apps/mobile/lib/features/calls/low_balance/low_balance_controller.dart), line 62; [in-call screen](../../apps/mobile/lib/features/calls/in_call/in_call_screen.dart), line 129. | Replace optimistic credit with server-confirmed fulfillment; pending payment cannot extend a funded call. |
| Existing call duration includes reconnect gaps. Media readiness checks microphone publications only. | [Call service](../../apps/backend/src/modules/calls/application/calls.service.ts), lines 246 and 282; [LiveKit adapter](../../apps/backend/src/modules/calls/infrastructure/livekit.provider.ts), line 34. | Add durable billable media intervals; do not debit from `duration_seconds` or claim two-way media from track presence alone. |
| Chat allows repeated messages while a request is pending. | [Chat service](../../apps/backend/src/modules/chat/application/chat.service.ts), lines 393–418. | Bound free introductions so pending requests cannot bypass paid-chat rules. |
| Balances and prices remain placeholders in aggregate reads. | [Shell](../../apps/backend/src/modules/users/api/shell.controller.ts), line 33; [discovery/profile](../../apps/backend/src/modules/discovery/application/list-hosts.use-case.ts), lines 115 and 397. | Replace zero/null financial fields with a shared authoritative wallet/pricing reader. |
| Admin login has no finance permission model. | [Admin principal](../../apps/backend/src/modules/admin-access/application/admin-auth.service.ts), line 27; [admin guard](../../apps/backend/src/modules/admin-access/api/admin-session.guard.ts), line 34. | Add narrow explicit commercial capabilities, default denied, plus immutable audit records. |

## UI coverage and financial gates

Screen numbers identify existing routes. Keep current theme, presence/channel eligibility, account gating, contact masking, block/report behavior and host consent.

| Existing area | Required visible behavior | Required financial behavior and source |
|---|---|---|
| Home balance pill and plus | Show the formatted authoritative balance; plus opens screen 30. | [Home screen](../../apps/mobile/lib/features/home/home_screen.dart), line 204. Refresh through the shared wallet reader after fulfillment or spending. |
| Home host card | Voice shows gem + `1/min`; Video shows gem + `3/min`; Message stays unchanged. | [Host card](../../apps/mobile/lib/shared/widgets/hosts/host_list_card.dart), line 165, already has a rate-rendering seam. Keep real offline/busy/channel-disabled controls disabled. |
| Host-card tap and profile, screen 16 | Pricing cards show the applicable server voice/video rates. Preserve existing bottom button layout. | [Profile view](../../apps/mobile/lib/features/hosts/profile/host_profile_view.dart), line 461. Replace [controller](../../apps/mobile/lib/features/hosts/profile/host_profile_controller.dart), line 244, whole-minute/display-unit affordability with the shared paid admission response. |
| Quick Match picker, screen 13.1 | Show selected mode's rate and available balance/estimated funded time. No invented candidate price. | [Picker](../../apps/mobile/lib/features/match/quick_match/quick_match_view.dart), line 85. Quote the requested mode before allocation. |
| Match radar, screen 15 | Preserve cancellation and selected mode. | [Radar](../../apps/mobile/lib/features/match/radar/radar_screen.dart), line 40. Use the returned existing call ID; never create or debit a second call when entering screen 17. |
| Conversation header, screen 28 | **No rate text or diamond decoration on either call button.** Keep Message-related controls as they are. | [Header](../../apps/mobile/lib/features/chat/conversation/conversation_widgets.dart), line 115; [call action](../../apps/mobile/lib/features/chat/conversation/conversation_screen.dart), line 191. Route through the same quote/admission and insufficient-balance recovery as Home. |
| Ringing, screen 17 | Preserve the peer/mode and show the existing caller rate disclosure from the accepted quote. | [Ringing controller](../../apps/mobile/lib/features/calls/ringing/ringing_controller.dart), line 115. Handle stale price, insufficient funds and hold cleanup without charging ringing time. |
| Active voice/video, screens 19/20 | Show the existing active-call rate and actual funded time using server snapshots. Keep lifecycle/PiP controls. | [Voice view](../../apps/mobile/lib/features/calls/in_call/voice_call_view.dart), line 164; [video view](../../apps/mobile/lib/features/calls/in_call/video_call_view.dart), line 212. Clients display time; the server owns debit and termination. |
| Voice-to-video request, screens 18.1/20.1 | Existing upgrade confirmation shows the quoted video rate. | [Upgrade UI](../../apps/mobile/lib/features/calls/in_call/video_upgrade_widgets.dart), line 129. Preserve caller request and host acceptance; authorize extra funding before the confirmed video interval begins. |
| Low balance, screen 22, and in-call top-up | Keep the call visible; offer existing packages and a See All path to screen 30. | [In-call top-up](../../apps/mobile/lib/features/calls/in_call/in_call_screen.dart), line 115. Pending Checkout never displays “added” or extends credit; committed fulfillment can extend a still-active call. |
| Call ended, screen 23 | User sees exact charged duration/value. Host sees INR earnings, not fabricated earned spending diamonds. | [Ended view](../../apps/mobile/lib/features/calls/ended/call_ended_view.dart), lines 246/659. Distinguish elapsed, connected and charged time. |
| Call Again on screen 23 | Preserve existing button. | [Redial](../../apps/mobile/lib/features/calls/ended/call_ended_screen.dart), line 130. Request a fresh quote and admission; never reuse an old call's authorization. |
| Accepted chat and in-call chat sheet | Keep header buttons without prices. Use the existing quota/recharge feedback area for free-count and paid-send disclosure; do not add price badges to Message buttons. | [Conversation view](../../apps/mobile/lib/features/chat/conversation/conversation_view.dart), line 194; [in-call sheet](../../apps/mobile/lib/features/chat/conversation/in_call_chat_sheet.dart), line 265. The same composer/backend send path enforces quota and funds. |
| Recharge Store, screen 30 | List one-time packages with actual rupee price and credited diamond value. No subscription/promotional controls. | [Store screen](../../apps/mobile/lib/features/wallet/store/store_screen.dart). Replace unavailable purchase provider; return a durable internal order ID and state. |
| Payment Result, screen 48 | Show pending, verified credited, failed or dismissed state from the backend. | [Order repository](../../apps/mobile/lib/features/wallet/payment_result/data/payment_order_repository.dart). Resume pending recovery after app restart/account restoration. |
| Transactions, screen 31 | Distinguish recharge/payment status from call/chat debits and refund reversals. | [History repository](../../apps/mobile/lib/features/wallet/transactions/data/transactions_repository.dart). Show receipts only when issued; avoid mandatory fake receipt IDs on pending attempts. |
| Drawer, Wallet tab and Settings | Recharge and history reach the same screens; all balances agree. | [Drawer](../../apps/mobile/lib/features/shell/side_drawer_view.dart), [tabs](../../apps/mobile/lib/features/shell/shell_tab.dart), [settings](../../apps/mobile/lib/features/settings/profile/settings_profile_screen.dart). Preserve host/user navigation separation. |
| Host dashboard, history and earnings screen 32 | Read-only earned INR totals and call/message earning entries. Hide unsupported withdrawal actions. | Reuse ledger aggregates and existing host summaries. No bank setup, KYC or payout implementation. |
| Direct route parameters, notification recovery and retry | Resolve current ownership/state; never trust a route-supplied price or balance. | [Route registry](../../apps/mobile/lib/core/routing/routes.dart). Every backend start/send/upgrade independently enforces money rules. |

Search currently returns to Home's filtered cards. Host history opens details and does not redial. Favorites/Friends screen 43 and separate user-history screen 45 are not implemented in this checkout; do not create extra surfaces to satisfy an old screen inventory. Any later caller must use the same backend gate.

### Recharge return behavior

Persist a bounded, account-scoped return intent containing the origin screen, host, selected mode and optional active-call ID. An insufficient-balance response opens screen 30 without losing that context. After confirmed credit, refresh canonical balance and return to the origin; require a deliberate call retry and recheck presence. Do not automatically call a host after Checkout finishes.

If a call ends during Checkout, finish the order normally and credit the wallet, but never resurrect the call. Preserve drafts and existing encrypted account-scoped retries. Signing out or switching accounts cannot move the credit or pending purchase to another account.

## Backend ownership and shared services

Keep the existing modular NestJS API/worker and PostgreSQL architecture. No new payment microservice, alternate database or subscription framework is needed.

- **Wallet module:** catalog, purchase orders, Razorpay adapter, fulfillment, refund observation, account-owned financial history and balances.
- **Ledger module:** posting invariants, owned balance locks, call reservations, diamond debits and INR host accruals. Call/chat services invoke it within their existing database transaction; it must not commit a nested independent transaction.
- **Commercial pricing service:** load one immutable pricing version and issue bounded quotes; publish through an audited admin operation. Provider secrets stay in environment configuration.
- **Calls module:** shared admission, mode consent, media observations, funded time, usage settlement and terminal cleanup. Keep the existing participant reservations, device binding, Safety and presence leases.
- **Chat module:** existing send transaction, consent, deduplication, masking, daily allowance and immutable billing outcome. Keep its durable message events and push rows.
- **Commerce worker:** provider-event inbox, reconciliation, refund completion, wallet-event delivery and ledger checks. Register it explicitly in [WorkerModule](../../apps/backend/src/worker.module.ts).
- **Admin access:** reuse current sessions with limited finance-read and pricing-publish capabilities. No separate finance authentication system or multi-step approval platform.

Calls, Chat and Wallet depend on the Ledger and pricing interfaces; Ledger must not import those feature modules back. A refund-triggered call shutdown is dispatched after the financial commit through a durable event. This keeps the transaction invariant without introducing a module dependency cycle.

## Proposed database changes

The following sixteen logical tables cover this feature. Final SQL names/columns may be refined during migration review, but each invariant and ownership boundary must remain explicit. Reuse ledger accounts for spending and host earnings; do not create a parallel host payout balance.

| New table | Essential content and constraints |
|---|---|
| `wallet_pricing_versions` | Immutable published denomination, voice/video debit rates, separate host INR rates, free quota, message charge, rounding policy, eligibility/channel, publication/effective timestamps and actor. One active version per supported scope; publish atomically. |
| `wallet_bundles` | Rows keyed by pricing version and stable package code; name, exact price paise, credited subunits, currency, order and availability. Unique `(pricing_version_id, code)`; positive amounts. Published financial fields never mutate. |
| `ledger_accounts` | Owner or explicit platform account key, financial realm (test/live), account kind and unit (`DIAMOND_SUBUNIT` or `INR_PAISE`). Unique realm/owner/kind/unit and realm/platform key/unit. Identity/unit fields are immutable after creation. Owned accounts hold cached balance/revision; spending accounts also hold reserved subunits and freeze state. Platform accounts have no hot running balance. |
| `ledger_journals` | Stable operation key, type, source reference, unit, pricing snapshot, optional reversal reference and posting time. Unique business operation; complete posted journals are immutable. |
| `ledger_lines` | Journal/account references and signed bigint amounts. Every nonempty journal balances within one unit. No cross-unit netting; no later insertion into a previously committed journal. |
| `wallet_purchase_orders` | User, merchant/environment, request key/hash, immutable purchase/tax snapshot, provider order mapping, collection state, fulfillment state, journal group and reconciliation lease/deadline. Unique actor/request key and provider order mapping. |
| `wallet_payment_attempts` | Provider payment ID, purchase order, exact amount/currency, observed attempt/capture state and evidence. Unique provider payment claim within merchant/environment. A failed attempt does not fail a later successful payment on the order. |
| `wallet_refunds` | Unique provider refund ID, payment/order, amount, pending/processed/failed progression, allocated reversal, audit reference and reconciliation state. Track external partial refunds even without a partial-refund UI. |
| `webhook_events` | Provider/merchant/environment/event ID, verified payload evidence/hash, received/provider timestamps, processing state, attempts and lease. Unique event identity; bounded retention of sensitive evidence. Shared ingestion mechanics may serve Razorpay and RTC, with separate verification. |
| `outbox_events` | Stable committed wallet/call billing event, bounded payload, recipient/context, attempts, next attempt and lease/completion. Write with the business transaction. Consumers deduplicate; existing chat delivery stays in its current tables. |
| `commercial_audit_events` | Immutable actor, action, target, reason, before/after version references, request ID and time for pricing edits, publish/pause and financial intervention. No secrets or full payment instrument data. |
| `call_billing_states` | One row per paid call, payer and host ledger account references, snapped pricing, mode, reserved amount/remaining connected-time budget, active-media funding deadline, separate control/evidence lease, cumulative charge cursor/totals and settlement state. Old calls remain free. |
| `call_media_intervals` | Ordered, non-overlapping connected intervals by call/mode, open/closed state and evidence references. Preserve reconnect/unknown-media gaps. Closed intervals are immutable; paid time cannot exceed verified/authorized time. |
| `call_usage_charges` | Unique call/settlement sequence and cumulative coverage, charged subunits, INR host accrual and journal references. Batch postings over verified elapsed seconds; no requirement for a row every second. |
| `chat_daily_usage` | Unique `(realm, user_id, IST_date)` with accepted-chat free-message count and separate pending-introduction count. DB time owns the date; increments are atomic across threads/devices. Test usage cannot exhaust a live allowance. |
| `chat_message_billing` | Unique message and sender/client-message references, request hash, pricing version, free reason or charged subunits, host earnings and journal references. Retain financial deduplication independently of short-lived realtime hints or UI history clearing. |

### Existing models to extend

- `CallSession`: persist explicit billing mode and its pricing/billing association. Preserve its current state/version, worker leases, RTC room identity and one-call-per-person reservations in `call_participants`.
- `ChatMessage`: associate the immutable billing outcome with the existing message; do not replace `(sender_id, client_msg_id)` idempotency or conversation sequence uniqueness.
- `Admin` and its principal: add narrow commercial capabilities, default false. Provision through the existing owner-controlled admin management path; never allow self-granting through customer APIs.
- Existing API DTOs and generated clients: add exact-unit monetary/rate fields and preserve free-test behavior. Do not repurpose old integer `diamonds` fields to silently mean subunits.

A generic reservation table is unnecessary for this first slice: one active call per person already exists. Store its bounded hold in `call_billing_states`, mirrored in the spending account's reserved total. Chat can spend only unreserved funds. Reconsider a generic reservation abstraction only when another independently reserved paid product is added.

Keep test/live financial realms isolated even if a development account is reused. A test capture credits only test spending value and creates only test host accrual. Calls, messages, journals and published pricing must agree on the server-selected realm. No client field can turn test value into live money; separate deployment databases remain the preferred environment boundary.

### Database enforcement

Use additive, forward-only SQL migrations, including explicit foreign keys, CHECK constraints and partial/unique indexes. Financial history cannot cascade-delete with account or message cleanup. Separate customer identity retention from required financial evidence.

Revoke `UPDATE`, `DELETE` and `TRUNCATE` on posted journals, lines and commercial audit rows. The repository's [default privileges](../../infra/stack/postgres/init/20-default-privileges.sql) otherwise grant mutable access to new tables. INSERT-only permissions alone are insufficient: prevent later lines being appended to an old journal through a posting function or same-transaction sealing trigger. Deferred checks reject empty/unbalanced journals at commit. Add restore/startup privilege verification.

Cached accounts need narrowly scoped updates to balance, reservation, revision and freeze columns. Forbid changes to owner, realm, account kind and unit through grants/triggers; otherwise changing an account could rewrite the meaning of immutable historical lines.

Reservations are always nonnegative. An unfrozen spending account must have `balance_subunits >= reserved_subunits >= 0`. A verified reversal may atomically freeze the account and create a debt or a balance below existing reservations; spendable value is zero in that state and no new hold or ordinary debit is allowed. Retain the old hold until deterministic cleanup releases it. Settlement rechecks freeze under the wallet lock rather than relying on later asynchronous call shutdown. Freeze records the financial cutoff; only an explicitly audited finalization of already authorized, proven pre-cutoff usage may settle after it, without authorizing new service. A pending external refund can temporarily freeze spending until reconciled.

Extend the established account/pair/session/host/call lock order consistently. Acquire owned ledger accounts in a stable order after the existing identity/interaction locks. Chat uses its existing pair/thread locks, then the global day counter and relevant ledger accounts in a documented order. Never acquire wallet and call locks in opposite order in another path. Provider HTTP requests run outside DB transactions holding locks; bounded retries handle deadlocks with the same operation keys.

## API and realtime contract

Implement controller/DTO source first, then regenerate OpenAPI and Dart together using `pnpm --filter @dilki/backend contract`. Paths below are proposed except where identified as existing.

| Surface | Contract work |
|---|---|
| `GET /v1/wallet/store` | Real user catalog, balance and pricing version. Reuse the current mobile route rather than adding redundant catalog endpoints. |
| `GET /v1/wallet` | Posted, reserved and spendable subunits; revision; denomination; freeze state. |
| `POST /v1/wallet/orders` | Authenticated idempotent purchase creation from bundle/version; backend-calculated amount and credited value; Checkout payload and internal order ID. |
| `POST /v1/wallet/orders/:id/verify` | Account-owned callback evidence verification; return collection and fulfillment separately. |
| `GET /v1/wallet/orders/:id` and `/orders` | Canonical recovery and account-owned purchase history; no fake success from SDK callbacks. |
| `/v1/wallet/transactions`, detail and receipt reads | Reconcile current mobile history needs with the older ledger API design. Implement one canonical shape and required basic receipts; no PDF/export job in this slice. |
| Existing shell, Home, profile and host summaries | Real balances and server price quotes, with explicit units, mode and pricing version. Include INR-paise host earnings only where authorized. |
| Proposed `GET /v1/calls/quote` | Host/mode or Quick Match mode quote with expiry, rates, minimum admission cost and account affordability. A quote does not reserve a host or charge a wallet. |
| Existing `POST /v1/calls` and `/calls/quick-match` | Revalidate quote/version, account, presence and funds in the shared creation transaction. Create one call and one hold. |
| Existing call read/active/summary/upgrade routes | Add billing mode, snapped rates, charged duration, charged subunits, host INR totals, balance revision, active `funded_until` and a separate control-validity deadline. Keep media credentials scoped. |
| Existing chat metadata/send | Authoritative daily quota, next-send price, original retry billing outcome and actionable insufficient-balance result. The send payload cannot choose its own free/paid status. |
| `POST /v1/webhooks/razorpay` and `/webhooks/livekit` | Provider-specific verification and raw-body handling, no mobile JWT/device headers. Durably ingest before acknowledgment. |
| Admin catalog/pricing/payment reads and publish | Minimal finance-authorized routes for drafts, exact validation, audit and activation; actual prefix follows existing `/admin/v1` convention. |

Expose `balance_subunits`, `reserved_subunits`, `spendable_subunits`, `subunits_per_diamond`, rate subunits/time denominator, `earnings_paise`, currency, policy/version and revision explicitly. Define bounded safe JSON integers or decimal-string encoding for bigint; never silently cast an arbitrary database bigint to a JavaScript number. Use one mobile formatter for balances, bundles, rates and summaries. Approximate repeating diamond decimals visibly while retaining the exact subunit remainder.

Use stable errors for insufficient balance, wallet freeze, pricing change, ineligible account/host, pending request and payment processing. A stale quote returns a refreshed quote for deliberate confirmation rather than silently charging a different price. Unchanged-price version updates can be handled without duplicate UI prompts if the server can prove the accepted commercial terms are unchanged.

Require accepted pricing/capability evidence on paid call and message requests. Older installed clients and free-test messages queued before activation must receive an actionable pricing-confirmation response instead of silently incurring a new charge. Preserve their original idempotency keys. Unlabelled chat-header call buttons can use the shared first-use or changed-price confirmation without adding rates to the buttons themselves.

Committed wallet updates and call billing events carry a revision/sequence. Ignore older hints and recover canonical state through authenticated REST after missed events. Reuse current raw WebSocket chat delivery instead of inventing a parallel client connection. Payment notifications honor the existing wallet category; marketing notifications remain out of scope.

The current [OpenAPI generator](../../apps/backend/src/platform/openapi/openapi.ts) adds mobile headers to all non-admin/non-health paths. Explicitly exempt provider webhooks there and in the [public route allowlist](../../apps/backend/src/platform/auth/public-routes.ts). Audit all global guards, including App Check/account/rate guards. Give webhook traffic a separate bounded delivery policy, not a default shared customer-IP quota. Signature verification remains mandatory.

## Recharge and provider recovery

1. Resolve an eligible user and published test catalog. Create a local order with an immutable price/credit snapshot and request fingerprint before contacting Razorpay.
2. Create the provider order outside the financial transaction, save its mapping and return only public Checkout fields. Store merchant/environment context; never ship API secret or webhook secret to Flutter.
3. Open Checkout through the existing `StorePurchases` seam. Preserve the internal order ID before presentation so termination/logout cannot lose ownership. SDK dismissal is not proof that no money was captured.
4. Verify callback evidence on the backend against the stored order ID, payment/order relation, exact currency/amount, merchant/environment and capture status. Webhooks and reconciliation call the same fulfillment operation.
5. Lock the purchase/payment and wallet, inspect already observed refunds, post the single fulfillment and any required compensating reversal journals, update the cached balance and mark fulfillment atomically with an outbox event. A fully refunded payment never becomes spendable; a processed partial refund requires an approved entitlement allocation, otherwise freeze fulfillment for review. Cap cumulative refunds at the captured amount. The account must never receive two credits from callback/webhook races or a retry after a crash.
6. Keep pending/authorized payments recoverable. Match an uncertain provider-create response by its durable local reference before creating another provider order. Unexpected extra captured payments go to explicit refund/review handling.
7. Update all balance surfaces only from committed fulfillment. In-call top-up cannot return `bundle.diamonds` as newly available funds merely because Checkout returned an order ID.
8. Ingest/refetch Dashboard refunds, including partial and out-of-order outcomes. Post compensating wallet and linked earning adjustments under the chosen refund policy; never manually edit balances or delete the purchase. Unknown spent-value recovery freezes spending for review.

Razorpay requires server-created Orders and fulfillment after capture. Its webhooks repeat and can arrive out of order, with raw-body signature verification and event-ID deduplication. See [Flutter integration](https://razorpay.com/docs/payments/payment-gateway/flutter-integration/standard/integration-steps/) and [webhook validation](https://razorpay.com/docs/webhooks/validate-test/). Checkout signature authenticity alone does not establish a committed wallet credit.

## Paid call lifecycle and concurrency

### Admission from every entry point

Route Home, profile, chat header, redial and direct route starts through the existing `CallsRepository.start` transport. Quick Match keeps its own allocation API but invokes the same backend `PrismaCallsRepository.createInTransaction` admission seam. A UI preview is helpful; it is never the financial guard.

Within that shared transaction, retain account/legal/block/session/host-channel/presence/busy checks first, verify quote and paid-mode eligibility, lock payer funds, create a bounded hold, and reserve participants/call. Failed admission leaves no orphan host reservation or held funds. Duplicate attempts return their original call or terminal tombstone.

Development minimum admission is one affordable connected second: five subunits for voice or fifteen for video under the current rates. Reserve up to a short five-second funding window from available funds, allowing a smaller remaining window when less is available. This is a hold, not a charge. Do not compare a rounded displayed diamond balance with a full-minute rate. Release unused holds on cancel, decline, ring/connect timeout, block/revocation and terminal cleanup.

Before connection, the hold follows the existing ring/connect timeout; its funded media clock has not begun. Set the media funding deadline when a verified billable interval starts. Waiting for the host must not consume five seconds of paid service or cause premature wallet exhaustion.

### Media evidence and billable intervals

The current server only observes microphone publication and first connection time. Implement signed LiveKit event ingestion, authenticated participant connection/subscription/reception acknowledgments, provider polling and durable media intervals before charging real money. Bind observations to the admitted room, participant identity, device/session and mode; use server time and bounded freshness rather than trusting arbitrary client timestamps.

LiveKit distinguishes signaling from established media and distinguishes track publication from subscription. Our design uses those signals together; it does not claim that published tracks alone prove two-way receipt. See [LiveKit connection and track events](https://docs.livekit.io/intro/basics/rooms-participants-tracks/webhooks-events/).

Only verified connected intervals are eligible for charges. Ringing and connection setup cost zero. Pause charging on reconnect, absent/stale/contradictory evidence or provider-control failure; end after the existing bounded recovery policy if service cannot be re-established. Mute/silence alone is not a disconnect. No unverified backbilling after an outage. Validate the observation freshness and packet/subscription policy in a technical spike before finalizing the paid engine.

### Settlement and funded cutoff

Accumulate verified connected time by rate/mode and bill completed whole seconds once across reconnect fragments. Settle in bounded batches, initially up to five seconds, and on mode changes/termination. Each settlement has a unique sequence, advances a durable charged-through cursor, consumes the reserved wallet value and posts INR host accrual in the same transaction. No client tick or transient queue owns the money state.

Renew the next short hold only from committed spendable balance. Paid chat cannot consume reserved call funds. Host earnings are separately denominated INR; customer diamond debits and host INR entries each balance in their own ledger unit, linked by one operation group. Failed settlement rolls back both.

The current reaper claims ten calls per pass with fifteen-second leases. Do not reuse those throughput and lease values unchanged for five-second funding windows. Add indexed due-settlement claims, bounded concurrency and backlog monitoring, and measure capacity against the paid-call cutoff requirement. Disable new paid admission when the deadline enforcer cannot keep up.

Persist `funded_until` for active media and reject billing beyond its funded connected-time budget. Keep a separate absolute control/evidence lease. During a proven reconnect/pause, stop billable media and preserve unused reserved connected seconds through the bounded recovery window; the short funding window must not consume money while waiting. On verified resume, lock the billing/wallet state and recompute `funded_until` from the remaining budget, without charging the gap. A stale control lease still fails closed, and no old event can revive a terminal call.

The API and separate call worker enforce these deadlines; clients also stop paid media from the last confirmed active funding/control state if connectivity is lost. Do not rely on the existing 30-second token TTL to disconnect an already joined participant. Reuse the current durable room-deletion/revocation cleanup path, and verify the actual deployed LiveKit behavior.

Before a paid release, prove the media cutoff under worker/API failure. If an independent RTC deadline watchdog is required, deploy it as a small bounded enforcement task using server-written funded deadlines, not as a second billing ledger. Stop new paid admission when enforcement health is unknown. If media briefly outlives funding during a control outage, do not turn the overrun into customer debt; report it as a platform incident. Hard-cutoff behavior remains a release gate, not a capability inferred from token expiry.

### Video transitions and endings

A caller requests upgrade and the host accepts through existing consent. Recheck funds and authorize the video funding window. Close voice billing and begin video billing only when the accepted video service is actually ready; existing logical `mode=video` can precede successful RTC grants. A failed grant must not trigger video pricing. Camera/media failure follows the agreed conservative pause/voice fallback or end policy, without double-charging modes.

At hang-up or server termination, settle only the last proven funded duration, reverse any excess provisional amount, release unused hold, post final host accrual, release participant reservations and persist the terminal state together. Cleanup retries cannot reopen or charge the call again. Summaries must distinguish display duration from billable duration and show meaningful zero-charge reasons.

## Daily chat allowance and paid sends

Extend the existing `ChatService.send` transaction rather than adding a parallel paid-send endpoint. Keep authorization, current host consent, block/legal checks, contact masking, 2,000-character limit, existing spam controls and sender/client-message deduplication.

For an accepted normal-user send: lock the global user/IST-day row, decide free versus paid, lock wallet/earning accounts in the common order, check spendable funds excluding call holds, and atomically persist the message, quota increment, billing result, any debit/host accrual, existing chat events and push rows. Failed work commits none of these. A duplicate message returns the original financial outcome; a changed payload with the same key conflicts.

Use database time to derive `Asia/Kolkata` calendar date. Sends across devices/threads compete for the same ten free slots. Do not charge historical messages, host replies, read receipts, typing or system events. Free messages accrue no host earnings. A refund references and reverses the original paid-message accrual once.

To close the current pending-request loophole, allow one free introduction per pending request and at most ten newly messaged host requests per user per IST day, separately configurable from the accepted-chat allowance. Reject another pending send with `CHAT_REQUEST_PENDING`. Retrying the same introduction does not consume another count; clearing/hiding history does not reset entitlement. Host acceptance never retroactively charges that introduction. Keep normal consent and existing request expiry.

Budget request introductions and host replies as free message deliveries in the economic model. The ten accepted-chat messages alone are not the total free delivery volume; the separate introduction cap permits up to ten additional free user messages, and free host replies add further cost.

No rate badge is added to a Home/profile Message button or to chat-header call buttons. The existing quota/recharge feedback can state ten free messages and the next paid send's five-paise price; do not mislabel five subunits as five displayed diamonds. The in-call chat sheet needs the same recoverable insufficient-funds state instead of silently disabling its composer. Preserve drafts and failed sends across recharge; do not automatically send a previously blocked paid message without the existing retry behavior and original idempotency key.

## Admin and host earning visibility

Provide a small Packages/Pricing page to view the twelve test bundles, create a draft revision, validate exact amounts and publish/pause it with an audit reason. Add read-only payment/order and wallet-history lookup for authorized support. Razorpay Dashboard can initiate customer refunds initially; the backend must still observe and reconcile them. No manual balance overwrite, campaign builder, approval workflow or finance export is needed.

Current admin sessions authenticate but do not authorize financial actions. Add explicit capabilities and restricted database grants through [admin management](../../apps/backend/scripts/manage-admin.ts), extend [startup privilege checks](../../apps/backend/src/modules/admin-access/infrastructure/admin-database.ts), and test default denial. Follow [admin instructions](../../apps/admin/AGENTS.md) and the installed Next.js docs before writing its UI.

Host summaries/dashboard and read-only earnings use INR-paise ledger aggregates, not the customer diamond display conversion. Withdrawals and bank/KYC destinations remain unavailable until their separate feature. Accrued host earnings are an obligation, not a completed bank payment.

## Delivery phases and exit conditions

| Phase | Concrete work | Exit condition |
|---|---|---|
| 1. Contracts and pricing | Exact subunit formatter/model, backend-owned versioned rates, old/free compatibility and explicit paid capability; media-evidence/cutoff spike. | API examples agree across catalog, Home/profile, calls and chat. Paid-mode feasibility is demonstrated without charging existing test calls. |
| 2. Persistence and ledger | Additive migrations, owned balances/holds, immutable balanced journals, audit and restricted grants. | Real PostgreSQL concurrency, rollback, sealing and privilege tests pass. No app data/session reset. |
| 3. Recharge end to end | Catalog, local/provider orders, verification, webhook inbox, single fulfillment, reconciliation, Flutter Checkout/result/history and authoritative balance refresh. | Test capture credits once after restart; pending/cancelled/failed cases recover. Home plus opens real packages. |
| 4. Paid direct calls | Decouple media from non-billable flag; shared admission, observations, holds, connected intervals, settlement, cutoff, upgrades and summaries. | Two devices exchange real media; money/earnings match proven seconds; failure never bills unknown time or double-settles. |
| 5. All call UI and Quick Match | Wire Home/profile rates, picker/radar, chat-header actions, redial, return intent and in-call top-up. | Every entry point uses the same server gate; chat-header controls show no rates; allocation/cancel/retry cannot bypass funds. |
| 6. Paid chat | Global IST quota, pending-request cap, atomic message debit/host accrual, composer recovery and original-key retries. | Tenth/eleventh-message races across threads/devices, offline host delivery and in-call chat pass. |
| 7. Commercial operations | Minimal admin pages, read-only host earnings and independent purchase/admission pause controls. Refund/chargeback processing is deferred. | Operators can trace a payment to journals and inspect a stuck order without editing balances. |
| 8. Acceptance and controlled rollout | Full relevant gates, provider test scenarios, two-phone media/cutoff checks, SDK/native validation and size-controlled APK. | Development acceptance is recorded. Live activation remains separate from pending client commercial/payment-route decisions. |

Implement each phase as a coherent vertical slice on the existing branch, with focused commits/PR scope. No new feature branch or new app framework is needed. Provider credentials are only required for real Razorpay test transactions; ledger, API and recovery tests can use a fake external provider boundary first.

## Verification matrix

| Area | Required proof |
|---|---|
| Pricing and units | One/three displayed diamond rates equal ₹3/₹9; all twelve package credits are exact; repeating decimals retain residual value; later rate versions do not change historical amounts. |
| Collections | Race callback, captured webhook and reconciliation; replay different event IDs for the same payment; test wrong amount/currency/owner/environment, cross-realm credit/spend, uncertain create timeout, API/worker restart and refund-before-credit. |
| Ledger | Reject empty/unbalanced/cross-unit entries and mutations/later inserts; confirm rollback and cached totals; test restore grants and safe bigint transport. |
| Admission | Exercise Home, profile, chat header, Quick Match, redial and direct route requests with insufficient funds, stale quotes, busy/offline hosts and blocked/revoked accounts. |
| Holds and concurrency | Race call reservation with paid chat, top-up, refund/freeze and another call. Verify no negative ordinary spend, no double host reservation and every cancellation releases its hold. |
| Media and billing | No charge before proven connection, no charge for unknown gaps, reconnect longer than the short funding window but within the recovery timeout, stale control lease, worker duplication/restart, elapsed versus charged duration, delayed/out-of-order RTC events, clock skew and actual funded cutoff. |
| Video | Insufficient upgrade funds, host decline, grant failure, camera readiness/failure and repeated acceptance produce correct voice/video intervals and no duplicate earnings. |
| Chat | Ten free globally, eleventh paid, midnight IST, host replies, pending intro limits, contact masking, concurrent duplicate IDs, insufficient funds, blocked send, history clear, pre-activation queued free messages and offline recipient. |
| UI recovery | Pending order ID never means added diamonds; account switch cannot steal credit; call ending during Checkout is not resurrected; drafts and deliberate call retry survive recharge. |
| Admin/earnings | Default-denied capabilities, exact draft/publish audit, restricted database credentials, correct INR host summaries and no active withdrawal path. |
| Existing behavior | Preserve local/test calls, durable chat, Safety, presence/device leases, voice-to-video consent, Android background/PiP and notification preferences. |

Extend [backend call tests](../../apps/backend/test/calls.test.ts), [chat tests](../../apps/backend/test/chat.test.ts), [HTTP contracts](../../apps/backend/test/http-contracts.test.ts) and [admin tests](../../apps/backend/test/admin.test.ts). Add wallet/ledger/payment-specific real PostgreSQL suites; fake only provider/RTC boundaries. Report suites skipped for missing admin/provider credentials.

Extend mobile Home/navigation, profile, Quick Match, ringing/in-call/summary, chat durable/composer, store, payment-result and transaction suites, plus affected layout/localization checks. Use the existing generated-client checks. Meaningful database and device evidence is required in addition to fake widget tests.

For implementation, run the applicable backend build/test and contract generation checks, admin typecheck/build if changed, `make mobile-check` and repository checks. Run them in an isolated clean validation checkout when the twelve preserved unfinished files would affect results. Do not fix or stage those files as part of this feature.

After Razorpay SDK/native changes, verify startup, checkout handoff and affected media/background behavior on actual supported devices. Build the shared ARM64 profile deliverable with `infra/scripts/voice-local.sh build-apk`, then verify its exact artifact with `python3 tools/check-apk-size.py .local/voice/dilki-voice-dev.apk --max-mb 50`. It must remain at or below **50,000,000 bytes**; measure SDK impact rather than assuming available headroom. Preserve app data and release signing. iOS needs its own build/device/purchase-route acceptance; Android evidence does not prove it.

## Rollout controls and remaining inputs

Keep provider environment, new-order creation, new paid-call admission and paid-chat admission independently controllable. Pausing new purchases must not stop verification, webhook handling, reconciliation, refunds or final settlement of existing operations. Pausing new paid usage must not reinterpret historical free records as paid. Fail closed on unknown billing eligibility or wallet state.

Raise bounded operator alerts for captured-but-uncredited payments, unresolved orders/refunds, webhook failures, journal mismatches, leaked holds, stale billing workers and RTC cutoff overruns. Log internal/provider IDs and revisions, never API secrets, card data, chat text or full webhook customer details.

The client meeting will finalize rates/packages, host terms, taxes, refunds/deletion treatment and the production payment route. Adding stored paid chat makes the product broader than a qualifying live-call-only service; these Razorpay costs do not establish Apple/Google payment eligibility. See [Google's one-to-one guidance](https://support.google.com/googleplay/android-developer/answer/10281818?hl=en), [Google's payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en) and [Apple's purchase rules](https://developer.apple.com/app-store/review/guidelines/#business). These pending live decisions do not block implementing the explicit development/test flow.

## Planning verification

The audit covered mobile routing/widgets/controllers/repositories, backend call/chat/payment/pricing/admin seams, Prisma models/migrations, worker registration, guards, generated contracts, infrastructure privileges and existing tests. A fresh fetch confirmed the source baseline above. The original audit was planning-only. Implementation subsequently added test collections, ledger/holds, paid calls/chat, host accrual and admin pricing. Current evidence and pending webhook/native acceptance belong in the [local testing runbook](../engineering/razorpay-wallet-local.md), not inferred from the original plan.


## Spinner and app-open recharge promotions — implementation approved, 5 December 2026

Status: implemented for the explicitly admitted local/test accounts after the owner approved this plan. The wallet module now owns daily spins, persistent rewards, five-minute recharge quotes, real discounted Razorpay orders and the version-2 app-open offer. Commerce administration publishes immutable promotion versions and audited pauses. This extension supersedes the original plan's exclusion of promotional rewards. Live payments, paid spins, subscriptions, referral rewards, cash prizes, refunds and payouts remain outside this slice. Current validation, rollout and recovery details are recorded in the [local wallet runbook](../engineering/razorpay-wallet-local.md#daily-spinner-and-app-open-recharge-promotions--5-december-2026).

### Repository findings before implementation

- `GET /v1/wallet/offer` exists but returns `offer: null`; `GET`/`POST /v1/wallet/spin` are called by the mobile repository but have no implemented backend routes.
- Home returns `banners: []`. Its existing SPIN banner handler already opens the wheel, and its offer hook runs after the first live Home load once per app process.
- Offer Buy Now passes only `bundle_id`. A spin prize's Recharge action only opens Store. Neither path currently conveys or redeems a discount.
- `SpinRemote.spin()` generates a fresh idempotency key on every call despite its retry comment. Transport retries need one retained key per logical attempt. The wheel also falls back to the closest displayed percentage if a result is absent from its segments; real rewards require an exact versioned segment match.
- Offer diamonds are formatted as plain integers, and INR prices use zero decimal places. Version-2 offer payloads need the nominal percentage, cap and actual saving as separate fields; deriving a rounded percentage from the capped saving can otherwise produce a misleading 0% label on a large bundle. Real offers need the shared 300-subunit denomination and exact paise display so, for example, 14,900 subunits are not advertised as 14,900 displayed diamonds and ₹134.10 is not shown as ₹134.
- The once-per-process popup state is not account-scoped, and a failed optional fetch marks it attempted before any popup is shown. Add account isolation and bounded retry for an initial transient fetch failure without opening repeated dialogs.

### Development defaults, pending the client meeting

These implemented development defaults remain editable test values, not final commercial terms. They live in versioned campaign data; record later client decisions in [development economics](development-wallet-economics.md).

| Rule | Proposed default |
|---|---|
| Spin entry | Free; one accepted spin per normal-user account per India calendar day, across devices and campaign versions |
| Six wheel segments | 2%, 3%, 4%, 5%, 7%, 10%, each with probability 1/6; display these probabilities |
| Spin grant | A one-use recharge discount valid for 24 hours after its server-recorded award |
| Discount ceiling | ₹20 per recharge, with the cap visible beside percentage claims |
| Minimum recharge | ₹62; allowed package codes configured explicitly |
| Welcome grant | 5% off, up to ₹20, for an account with no successful recharge when its welcome checkout is first bound |
| Stacking | One promotion per order; choose the greatest eligible saving and show the applied reward |
| App-open popup | Once per authenticated account per cold app launch, after Home loads; a tab change or return from Razorpay does not trigger it again |
| Returning account without a promotion | Show an ordinary recharge reminder using the same popup layout and honest copy; no discount tag, crossed-out price or countdown |
| Test campaign budget | ₹1,000 per India day, as a development control; no production budget is inferred |
| Money/diamonds | Discount INR paid, preserve the package's exact credited subunits; do not reduce host usage earnings |

The six equal-probability segments average 31/6 ≈ 5.17% before the ₹20 cap. Server selection uses cryptographic integer randomness. Mobile randomness only controls cosmetic stopping jitter. A disabled or exhausted campaign advertises no new spin. Reserve the maximum possible subsidy before accepting a spin so a prize is never drawn and then rejected for budget exhaustion. The daily budget controls maximum commitments issued on that India date; late captures can settle on a later date and remain attributed to their original reservation cohort. A captured order's actual discount consumes the relevant campaign reservation; release unused reservation on unbound grant expiry. A grant already bound to a recoverable provider order retains its subsidy reservation until settled or definitively resolved.

### API contract

Keep these routes inside the existing wallet module. Promotion reads/awards use the same active, onboarded, USER-role and paid-test admission checks as wallet purchases. Existing owner-authorized order recovery continues during purchase/promotion pauses.

| Route | Request and behavior |
|---|---|
| `GET /v1/wallet/spin` | Return `wheel.version`, ordered segment IDs/percentages/probabilities, `spins_left`, `reset_at`, `server_time`, min purchase/cap/expiry terms and the latest recoverable prize. No spin is consumed. |
| `POST /v1/wallet/spin` | Body includes the displayed wheel version; UUID `Idempotency-Key` required. Atomically enforce the India-day limit, reserve budget, select a displayed segment, and persist the spin plus reward. Return the same prize on replay. Reject a changed wheel before spending a spin. |
| `GET /v1/wallet/rewards` | Return this account's usable and bound rewards with expiry, terms and any resumable order. Supports restart recovery without another spin. |
| `GET /v1/wallet/offer?version=2` | Return the best eligible welcome/spin/promotion offer, otherwise a regular recharge reminder. Include denomination, exact INR quote preview, terms and persistent expiry. Return null if purchases are unavailable. Legacy requests retain only shapes/kinds the old app supports. |
| `POST /v1/wallet/recharge-quotes` | Body: bundle ID, optional reward ID, and observed campaign/pricing version. Return an owned quote valid for five minutes with list price, discount, amount payable, credited subunits, denomination, selected reward and terms. Preview does not spend a reward. |
| `POST /v1/wallet/orders` | Accept a quote ID for new promotion-capable clients. Retain the current bundle-only request for ordinary legacy purchases. UUID idempotency required; never accept client-supplied amounts, percentages, balances or prize results. Replays recover the original order before rechecking quote expiry. |
| Existing order read/verify/close/webhook routes | Preserve their ownership, signature checks and provider reconciliation. Confirmed fulfillment consumes the bound reward and posts the existing exact wallet credit in one transaction. |

The new reminder kind requires mobile support before enabling it. Old clients currently parse unknown kinds as a limited-time promotion; do not send a generic reminder through that fallback. Add `RECHARGE_REMINDER` to the version-2 offer model and use matching localized copy within the existing visual design.

Offer fetch must be read-only: it previews eligibility without creating or consuming a welcome entitlement. Persist an earned spin grant in the spin transaction. Create the one-account welcome entitlement when its checkout is bound. A quote preview may reference the immutable welcome campaign instead of an issued reward. Do not restart welcome countdowns whenever a page is opened; use a campaign end or a fixed server-owned account eligibility deadline.

### Four additive database tables

1. `wallet_promotion_campaigns`: immutable configuration versions with stable campaign key, TEST realm, type, allowed bundle codes, start/end, percentage/cap/minimum, segment configuration and subsidy budget. Published versions remain auditable; pause state can stop new awards/checkouts without altering bound orders.
2. `wallet_spin_attempts`: immutable user/realm/campaign version, logical attempt key, India date, exact segment/result, resulting grant ID and timestamps. Unique `(user_id, realm, india_date)` enforces the daily entitlement across campaign changes; unique logical attempt key protects retries.
3. `wallet_promotion_grants`: owned spin/welcome entitlement, immutable benefit/expiry terms, budget reservation, bound order and redeemed timestamp. The welcome campaign has one logical entitlement per user and realm. Awarding or viewing a grant never changes the spending ledger.
4. `wallet_recharge_quotes`: immutable owned price preview with pricing/bundle/campaign snapshot, optional existing grant, list/discount/payable paise, exact credited subunits and five-minute expiry. One accepted quote produces at most one purchase order.

Extend `wallet_purchase_orders` additively with quote/grant references and list-price/discount snapshots; its existing `amount_paise` remains the amount actually sent to Razorpay. Keep existing journal/account, payment-attempt, webhook, outbox and reconciliation tables. No second wallet or separate payment provider is required.

Use PostgreSQL foreign keys, nonnegative money checks, `list_price - discount = payable`, positive credited subunits and unique quote/order bindings. Serialize daily spin, budget and grant/order decisions in real database transactions using the repository's existing lock style. Preserve runtime-role journal immutability and admin audit privileges. Expiry reads use the database clock and India timezone; REST responses include server time for countdowns.

### Purchase and reward lifecycle

1. Home requests the version-2 popup payload after its first eligible live load. A close dismisses the popup only; it does not consume a reward. The SPIN banner is emitted only when the server can accept a spin.
2. Spin atomically saves the outcome and owned reward before replying. A lost response is recovered through the same attempt key or reward read. The animation must land on the exact returned segment ID, never a nearby substitute.
3. Buy Now or a Store selection requests a quote. Show the exact discounted INR amount and unchanged diamond credit before native Checkout. A newly changed price or reward requires a refreshed quote and deliberate selection.
4. Order creation locks account, entitlement and applicable budget in a consistent order. It creates an immutable purchase snapshot, binds the reward and then creates/reconciles the provider order through the existing boundary. Do not hold a database lock during a provider network call.
5. Once a provider order may exist, the reward stays bound to that one order. Cancellation, a failed attempt or checkout-lease expiry cannot release it for another order: the original can still capture later. Retry resumes that original discounted checkout. Changing bundles starts a separate ordinary order unless another unbound reward is used.
6. A provider-confirmed rejection before any provider order exists can release the binding. An uncertain create response keeps the binding and uses receipt-based recovery. An unbound expired grant can release its budget; an unresolved bound grant cannot silently release it.
7. Fulfillment verifies captured status, stored provider order, currency and the discounted amount paid. Its existing ledger transaction credits the full package subunits once, marks the grant redeemed and finalizes the campaign subsidy. Repeated/out-of-order provider signals cannot create another credit or spend the same reward twice.
8. A capture after coupon/quote expiry or campaign pause honors the already-created order snapshot. Campaign edits affect future awards and checkouts only. A pause must leave recovery working.

Razorpay orders use the smallest currency unit and enforce a positive minimum order amount; keep the discounted payable at least ₹1 and reject invalid promotion configurations. No zero-value Checkout is introduced. Promotion IDs belong to Dilki; do not pass them as Razorpay `offer_id` values. Our backend sends the final discounted amount through the existing provider order API, without depending on Razorpay's separate offers product. See [Razorpay Create Order](https://razorpay.com/docs/api/orders/create/). Existing exactly-once fulfillment must retain duplicate and out-of-order delivery protection described in [Razorpay webhook best practices](https://razorpay.com/docs/webhooks/best-practices/).

Example: the ₹149 bundle credits 14,900 subunits. At 10% off, list price is 14,900 paise, discount 1,490 paise and Razorpay amount 13,410 paise (₹134.10). Captured fulfillment still credits 14,900 subunits, displayed as approximately 49.67 diamonds or rounded consistently where the wallet design calls for whole diamonds. Voice/video/message host accrual stays based on exact usage; the company funds the promotional discount. Reporting stores both the cash collected and discount subsidy, rather than treating the list price as revenue.

### Admin, client work and rollout

Add `GET /admin/v1/commerce/promotions`, `POST /admin/v1/commerce/promotions/publish` and `POST /admin/v1/commerce/promotions/:id/pause` in the existing Commerce area. Publication takes the previous version and audit reason; pause requires an audit reason and blocks new awards/checkouts only. Reuse `finance_read` for viewing and `pricing_write` for publication/pause, with audit reasons and stale-version rejection. Publish campaign versions and term data instead of hardcoding commercial values in Flutter. Keep the initial spin uniform; unequal probabilities require matching published disclosures before adoption.

Reuse OfferPopup, SpinWheelPopup and SpinCongrats. Required mobile work is contract integration, exact denomination/paise formatting, visible cap/minimum/expiry terms, stable spin attempt keys, exact segment matching, account-scoped popup state, quote-aware purchases and resumable bound rewards. Do not label an ordinary reminder as a limited-time offer. Show at most one optional promotion modal, and never interrupt onboarding, a live call, checkout, a mandatory account screen or another foreground route.

Implement in order: additive schema/contracts; real spin/grant service; quote and order integration; app-open offer selection; admin configuration and final Home/UI wiring. Keep banners and popups disabled until redemption works through captured Razorpay test payments. Existing webhook secret setup remains optional for local provider polling, with signed delivery acceptance still pending.

Acceptance requires real PostgreSQL tests for simultaneous devices, changed wheel versions, idempotency/restart recovery, India midnight, award/quote expiry, cap/paise rounding, welcome eligibility races, budget exhaustion, campaign pauses, uncertain provider creation, cancellation followed by late capture, order replay and exactly-once grant/ledger settlement. Mobile tests cover all five locales, exact wheel landing, retained keys, account changes, popup frequency, honest reminder copy and quote/Checkout amount parity. Native acceptance must prove a discounted Test-mode order charges the quoted amount and credits the promised subunits exactly once. Apply the mandatory profile ARM64 size gate and preserve installed sessions.

Client confirmation remains needed for the spin probabilities, daily allowance, discount cap, minimum/allowed bundles, reward expiry, welcome eligibility, global budget, reminder frequency and cancellation/resume terms. The defaults above are development proposals and must be revised as versioned future configuration after that meeting.
